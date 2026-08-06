import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cloud_ai.dart';
import 'cloud_backend.dart';
import 'student_auth_service.dart';

class CloudAiActionResult {
  const CloudAiActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}

class CloudAiService extends ChangeNotifier {
  CloudAiService({
    required StudentAuthService authService,
    DateTime Function()? nowProvider,
  }) : _authService = authService,
       _nowProvider = nowProvider ?? DateTime.now {
    _authService.addListener(_authChanged);
  }

  static const _storageKey = 'hs_music_cloud_ai_v1';
  static const _deviceIdKey = 'hs_music_cloud_device_id_v1';

  final StudentAuthService _authService;
  final DateTime Function() _nowProvider;
  final List<CloudDeviceRecord> _devices = [];

  CloudEntitlement _entitlement = const CloudEntitlement();
  CloudPlan _selectedPlan = CloudPlan.premiumYearly;
  String _deviceId = '';
  String _deviceName = 'My music phone';
  bool _autoBackupEnabled = true;
  bool _checkoutPending = false;
  bool _busy = false;
  bool _loaded = false;
  int _dataRevision = 0;

  CloudEntitlement get entitlement => _effectiveEntitlement();
  CloudPlan get selectedPlan => _selectedPlan;
  String get deviceId => _deviceId;
  String get deviceName => _deviceName;
  bool get autoBackupEnabled => _autoBackupEnabled;
  bool get checkoutPending => _checkoutPending;
  bool get isBusy => _busy;
  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  bool get isPremium => entitlement.isPremiumAt(_nowProvider());
  bool get canStartTrial => !_entitlement.trialUsed;
  List<CloudDeviceRecord> get devices {
    final values = [..._devices]
      ..sort((a, b) => b.lastSeenAt.compareTo(a.lastSeenAt));
    return List.unmodifiable(values);
  }

  int get trialDaysRemaining {
    final expiry = entitlement.validUntil;
    if (expiry == null || entitlement.status != CloudEntitlementStatus.trial) {
      return 0;
    }
    final difference = expiry.difference(_nowProvider());
    if (difference.isNegative) return 0;
    return (difference.inHours / 24).ceil();
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    _deviceId = preferences.getString(_deviceIdKey) ?? _newDeviceId();
    await preferences.setString(_deviceIdKey, _deviceId);
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        _resetState();
      }
    }
    _touchCurrentDevice();
    _loaded = true;
    await _persist(incrementRevision: false);
    notifyListeners();
    if (_authService.canCloudSync) {
      unawaited(refreshVerifiedSubscription());
    }
  }

  Future<void> setAutoBackup(bool enabled) async {
    if (_autoBackupEnabled == enabled) return;
    _autoBackupEnabled = enabled;
    await _persist();
  }

  Future<void> renameDevice(String name) async {
    final cleanName = name.trim();
    if (cleanName.length < 2 || cleanName.length > 40) return;
    _deviceName = cleanName;
    _touchCurrentDevice();
    await _persist();
  }

  Future<void> selectPlan(CloudPlan plan) async {
    if (plan == CloudPlan.free) return;
    _selectedPlan = plan;
    _checkoutPending = true;
    await _persist();
  }

  Future<void> cancelPendingCheckout() async {
    if (!_checkoutPending) return;
    _checkoutPending = false;
    await _persist();
  }

  Future<CloudAiActionResult> startTrial() async {
    if (!_authService.isSignedIn) {
      return const CloudAiActionResult(
        success: false,
        message: 'Sign in or create an account before starting the trial.',
      );
    }
    if (!canStartTrial) {
      return const CloudAiActionResult(
        success: false,
        message: 'The one-time premium trial has already been used.',
      );
    }
    final now = _nowProvider();
    _entitlement = CloudEntitlement(
      plan: _selectedPlan,
      status: CloudEntitlementStatus.trial,
      validUntil: now.add(const Duration(days: 7)),
      trialUsed: true,
      serverVerified: false,
    );
    _checkoutPending = false;
    await _persist();
    return const CloudAiActionResult(
      success: true,
      message: 'Your 7-day Premium trial is active on this device.',
    );
  }

  Future<CloudAiActionResult> refreshVerifiedSubscription() async {
    if (!_authService.canCloudSync || CloudBackend.client == null) {
      return const CloudAiActionResult(
        success: false,
        message: 'Connect a secure cloud account to verify purchases.',
      );
    }
    _busy = true;
    notifyListeners();
    try {
      final row = await CloudBackend.client!
          .from('student_subscriptions')
          .select('plan, status, valid_until')
          .eq('user_id', _authService.profile!.id)
          .maybeSingle();
      if (row == null) {
        return const CloudAiActionResult(
          success: true,
          message: 'No verified store subscription was found.',
        );
      }
      final statusName = row['status'] as String? ?? 'expired';
      final status = statusName == 'active'
          ? CloudEntitlementStatus.active
          : statusName == 'trialing'
          ? CloudEntitlementStatus.trial
          : CloudEntitlementStatus.expired;
      final planName = row['plan'] as String? ?? 'premium_yearly';
      final plan = planName == 'premium_monthly'
          ? CloudPlan.premiumMonthly
          : CloudPlan.premiumYearly;
      _entitlement = CloudEntitlement(
        plan: plan,
        status: status,
        validUntil: DateTime.tryParse(row['valid_until'] as String? ?? ''),
        trialUsed:
            _entitlement.trialUsed || status == CloudEntitlementStatus.trial,
        serverVerified: true,
      );
      _checkoutPending = false;
      await _persist();
      return CloudAiActionResult(
        success: true,
        message: isPremium
            ? 'Your Premium subscription is verified.'
            : 'The store subscription is not active.',
      );
    } catch (_) {
      return const CloudAiActionResult(
        success: false,
        message: 'Subscription verification is unavailable right now.',
      );
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> exportForSync() {
    _touchCurrentDevice();
    return {
      'auto_backup_enabled': _autoBackupEnabled,
      'selected_plan': _selectedPlan.name,
      'devices': _devices.map((device) => device.toMap()).toList(),
    };
  }

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _autoBackupEnabled = map['auto_backup_enabled'] as bool? ?? true;
    _selectedPlan = CloudPlan.values.firstWhere(
      (value) => value.name == map['selected_plan'],
      orElse: () => _selectedPlan,
    );
    final incoming = (map['devices'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              CloudDeviceRecord.fromMap(Map<String, dynamic>.from(item as Map)),
        )
        .where((device) => device.id.isNotEmpty);
    final merged = <String, CloudDeviceRecord>{
      for (final device in _devices) device.id: device,
    };
    for (final device in incoming) {
      final existing = merged[device.id];
      if (existing == null || device.lastSeenAt.isAfter(existing.lastSeenAt)) {
        merged[device.id] = device;
      }
    }
    _devices
      ..clear()
      ..addAll(merged.values);
    _touchCurrentDevice();
    await _persist();
  }

  void _authChanged() {
    if (_loaded && _authService.canCloudSync && !_busy) {
      unawaited(refreshVerifiedSubscription());
    }
  }

  CloudEntitlement _effectiveEntitlement() {
    final expiry = _entitlement.validUntil;
    if (expiry != null &&
        !expiry.isAfter(_nowProvider()) &&
        (_entitlement.status == CloudEntitlementStatus.trial ||
            _entitlement.status == CloudEntitlementStatus.active)) {
      return CloudEntitlement(
        plan: _entitlement.plan,
        status: CloudEntitlementStatus.expired,
        validUntil: expiry,
        trialUsed: _entitlement.trialUsed,
        serverVerified: _entitlement.serverVerified,
      );
    }
    return _entitlement;
  }

  void _applyMap(Map<String, dynamic> map) {
    _deviceName = map['device_name'] as String? ?? _deviceName;
    _autoBackupEnabled = map['auto_backup_enabled'] as bool? ?? true;
    _checkoutPending = map['checkout_pending'] as bool? ?? false;
    _selectedPlan = CloudPlan.values.firstWhere(
      (value) => value.name == map['selected_plan'],
      orElse: () => CloudPlan.premiumYearly,
    );
    final entitlement = map['entitlement'];
    if (entitlement is Map) {
      _entitlement = CloudEntitlement.fromMap(
        Map<String, dynamic>.from(entitlement),
      );
    }
    _devices
      ..clear()
      ..addAll(
        (map['devices'] as List<dynamic>? ?? const [])
            .map(
              (item) => CloudDeviceRecord.fromMap(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .where((device) => device.id.isNotEmpty),
      );
  }

  void _resetState() {
    _entitlement = const CloudEntitlement();
    _selectedPlan = CloudPlan.premiumYearly;
    _deviceName = 'My music phone';
    _autoBackupEnabled = true;
    _checkoutPending = false;
    _devices.clear();
  }

  void _touchCurrentDevice() {
    if (_deviceId.isEmpty) return;
    _devices.removeWhere((device) => device.id == _deviceId);
    _devices.add(
      CloudDeviceRecord(
        id: _deviceId,
        name: _deviceName,
        lastSeenAt: _nowProvider().toUtc(),
      ),
    );
    if (_devices.length > 8) {
      _devices.sort((a, b) => b.lastSeenAt.compareTo(a.lastSeenAt));
      _devices.removeRange(8, _devices.length);
    }
  }

  Future<void> _persist({bool incrementRevision = true}) async {
    _touchCurrentDevice();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode({
        'device_name': _deviceName,
        'auto_backup_enabled': _autoBackupEnabled,
        'checkout_pending': _checkoutPending,
        'selected_plan': _selectedPlan.name,
        'entitlement': _effectiveEntitlement().toMap(),
        'devices': _devices.map((device) => device.toMap()).toList(),
      }),
    );
    if (incrementRevision) _dataRevision++;
    notifyListeners();
  }

  String _newDeviceId() {
    final random = Random.secure().nextInt(0x7fffffff).toRadixString(16);
    return 'device_${DateTime.now().microsecondsSinceEpoch}_$random';
  }

  @override
  void dispose() {
    _authService.removeListener(_authChanged);
    super.dispose();
  }
}
