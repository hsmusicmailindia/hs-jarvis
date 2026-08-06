import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import 'cloud_backend.dart';

class AuthActionResult {
  const AuthActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}

class StudentAuthService extends ChangeNotifier {
  static const _localAccountKey = 'hs_music_local_student_account_v1';
  static const _localSessionKey = 'hs_music_local_student_session_v1';
  static const _cachedProfileKey = 'hs_music_cached_student_profile_v1';

  StudentProfile? _profile;
  bool _busy = false;
  bool _loaded = false;
  bool _cloudSession = false;
  String? _errorMessage;

  StudentProfile? get profile => _profile;
  bool get isSignedIn => _profile != null;
  bool get isBusy => _busy;
  bool get isLoaded => _loaded;
  bool get cloudEnabled => CloudBackend.isAvailable;
  bool get hasCloudSession => _cloudSession;
  bool get canCloudSync => cloudEnabled && _cloudSession && isSignedIn;
  String? get errorMessage => _errorMessage;

  String get accountModeLabel {
    if (canCloudSync) return 'Secure cloud account';
    if (isSignedIn) return 'Device student account';
    return cloudEnabled ? 'Cloud login available' : 'Device mode available';
  }

  Future<void> load() async {
    if (_loaded) return;
    _setBusy(true);
    try {
      final client = CloudBackend.client;
      final user = client?.auth.currentUser;
      if (client != null && user != null) {
        try {
          _profile = await _loadCloudProfile(user);
          _cloudSession = true;
          await _cacheProfile(_profile!);
        } catch (error) {
          final cached = await _loadCachedProfile();
          if (cached == null || cached.id != user.id) rethrow;
          _profile = cached.copyWith(cloudBacked: true);
          _cloudSession = true;
          _errorMessage = _friendlyError(error);
        }
      } else {
        await _loadLocalSession();
      }
      _errorMessage = null;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      await _loadLocalSession();
    } finally {
      _loaded = true;
      _setBusy(false);
    }
  }

  Future<AuthActionResult> createAccount({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String course,
    required String branch,
  }) async {
    final validation = _validateCredentials(
      fullName: fullName,
      email: email,
      password: password,
    );
    if (validation != null) {
      return AuthActionResult(success: false, message: validation);
    }

    _setBusy(true);
    try {
      if (CloudBackend.client != null) {
        return await _createCloudAccount(
          fullName: fullName,
          email: email,
          password: password,
          phone: phone,
          course: course,
          branch: branch,
        );
      }
      return await _createLocalAccount(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        course: course,
        branch: branch,
      );
    } catch (error) {
      final message = _friendlyError(error);
      _errorMessage = message;
      return AuthActionResult(success: false, message: message);
    } finally {
      _setBusy(false);
    }
  }

  Future<AuthActionResult> signIn({
    required String email,
    required String password,
  }) async {
    if (!_looksLikeEmail(email)) {
      return const AuthActionResult(
        success: false,
        message: 'Enter a valid email address.',
      );
    }
    if (password.length < 6) {
      return const AuthActionResult(
        success: false,
        message: 'Password must contain at least 6 characters.',
      );
    }

    _setBusy(true);
    try {
      final client = CloudBackend.client;
      if (client != null) {
        final response = await client.auth.signInWithPassword(
          email: email.trim().toLowerCase(),
          password: password,
        );
        final user = response.user;
        if (user == null) {
          return const AuthActionResult(
            success: false,
            message: 'Unable to sign in. Please try again.',
          );
        }
        _profile = await _loadCloudProfile(user);
        _cloudSession = true;
        _errorMessage = null;
        await _cacheProfile(_profile!);
        notifyListeners();
        return const AuthActionResult(
          success: true,
          message: 'Welcome back. Your cloud account is connected.',
        );
      }
      return await _signInLocally(email: email, password: password);
    } catch (error) {
      final message = _friendlyError(error);
      _errorMessage = message;
      return AuthActionResult(success: false, message: message);
    } finally {
      _setBusy(false);
    }
  }

  Future<AuthActionResult> updateProfile({
    required String fullName,
    required String phone,
    required String course,
    required String branch,
  }) async {
    final current = _profile;
    if (current == null) {
      return const AuthActionResult(
        success: false,
        message: 'Sign in before updating your profile.',
      );
    }
    if (fullName.trim().length < 2) {
      return const AuthActionResult(
        success: false,
        message: 'Enter the student’s full name.',
      );
    }

    _setBusy(true);
    try {
      final updated = current.copyWith(
        fullName: fullName.trim(),
        phone: phone.trim(),
        course: course,
        branch: branch,
      );
      final client = CloudBackend.client;
      if (_cloudSession && client != null) {
        await client.auth.updateUser(
          UserAttributes(
            data: {
              'full_name': updated.fullName,
              'phone': updated.phone,
              'course': updated.course,
              'branch': updated.branch,
            },
          ),
        );
        await client.from('student_profiles').upsert(updated.toCloudMap());
      } else {
        await _updateLocalAccountProfile(updated);
      }
      _profile = updated;
      await _cacheProfile(updated);
      _errorMessage = null;
      notifyListeners();
      return const AuthActionResult(
        success: true,
        message: 'Student profile updated.',
      );
    } catch (error) {
      final message = _friendlyError(error);
      _errorMessage = message;
      return AuthActionResult(success: false, message: message);
    } finally {
      _setBusy(false);
    }
  }

  Future<AuthActionResult> sendPasswordReset(String email) async {
    if (CloudBackend.client == null) {
      return const AuthActionResult(
        success: false,
        message: 'Password reset becomes available after cloud setup.',
      );
    }
    if (!_looksLikeEmail(email)) {
      return const AuthActionResult(
        success: false,
        message: 'Enter your registered email address.',
      );
    }

    _setBusy(true);
    try {
      await CloudBackend.client!.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
      );
      return const AuthActionResult(
        success: true,
        message: 'Password reset instructions have been sent.',
      );
    } catch (error) {
      return AuthActionResult(success: false, message: _friendlyError(error));
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    _setBusy(true);
    try {
      if (_cloudSession && CloudBackend.client != null) {
        await CloudBackend.client!.auth.signOut();
      }
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_localSessionKey, false);
      _profile = null;
      _cloudSession = false;
      _errorMessage = null;
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  Future<AuthActionResult> _createCloudAccount({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String course,
    required String branch,
  }) async {
    final client = CloudBackend.client!;
    final response = await client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'course': course,
        'branch': branch,
      },
    );
    final user = response.user;
    if (user == null) {
      return const AuthActionResult(
        success: false,
        message: 'Unable to create the account. Please try again.',
      );
    }

    if (response.session == null) {
      return const AuthActionResult(
        success: true,
        message: 'Account created. Verify your email, then sign in.',
      );
    }

    final profile = StudentProfile(
      id: user.id,
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      course: course,
      branch: branch,
      createdAt: DateTime.now(),
      cloudBacked: true,
    );
    await client.from('student_profiles').upsert(profile.toCloudMap());
    _profile = profile;
    _cloudSession = true;
    _errorMessage = null;
    await _cacheProfile(profile);
    notifyListeners();
    return const AuthActionResult(
      success: true,
      message: 'Student cloud account created successfully.',
    );
  }

  Future<AuthActionResult> _createLocalAccount({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String course,
    required String branch,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getString(_localAccountKey)?.isNotEmpty == true) {
      return const AuthActionResult(
        success: false,
        message: 'A device account already exists. Please sign in.',
      );
    }

    final salt = _createSalt();
    final profile = StudentProfile(
      id: 'device_${DateTime.now().microsecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      course: course,
      branch: branch,
      createdAt: DateTime.now(),
      cloudBacked: false,
    );
    final account = {
      'profile': profile.toMap(),
      'salt': salt,
      'password_hash': _hashPassword(password, salt),
    };
    await preferences.setString(_localAccountKey, jsonEncode(account));
    await preferences.setBool(_localSessionKey, true);
    await _cacheProfile(profile);
    _profile = profile;
    _cloudSession = false;
    _errorMessage = null;
    notifyListeners();
    return const AuthActionResult(
      success: true,
      message: 'Student account created and saved securely on this device.',
    );
  }

  Future<AuthActionResult> _signInLocally({
    required String email,
    required String password,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_localAccountKey);
    if (raw == null || raw.isEmpty) {
      return const AuthActionResult(
        success: false,
        message: 'No device account found. Create an account first.',
      );
    }
    final account = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final profile = StudentProfile.fromMap(
      Map<String, dynamic>.from(account['profile'] as Map),
    );
    final salt = account['salt'] as String? ?? '';
    final storedHash = account['password_hash'] as String? ?? '';
    final valid =
        profile.email.toLowerCase() == email.trim().toLowerCase() &&
        _hashPassword(password, salt) == storedHash;
    if (!valid) {
      return const AuthActionResult(
        success: false,
        message: 'Incorrect email or password.',
      );
    }
    await preferences.setBool(_localSessionKey, true);
    _profile = profile;
    _cloudSession = false;
    _errorMessage = null;
    notifyListeners();
    return const AuthActionResult(
      success: true,
      message: 'Welcome back to HS MUSIC AI.',
    );
  }

  Future<void> _loadLocalSession() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_localSessionKey) != true) return;
    final raw = preferences.getString(_localAccountKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final account = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      _profile = StudentProfile.fromMap(
        Map<String, dynamic>.from(account['profile'] as Map),
      );
      _cloudSession = false;
    } catch (_) {
      _profile = null;
      _cloudSession = false;
      await preferences.setBool(_localSessionKey, false);
    }
  }

  Future<StudentProfile> _loadCloudProfile(User user) async {
    final client = CloudBackend.client!;
    final row = await client
        .from('student_profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row != null) {
      return StudentProfile.fromMap({
        ...Map<String, dynamic>.from(row),
        'cloud_backed': true,
      });
    }

    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final profile = StudentProfile(
      id: user.id,
      fullName: metadata['full_name'] as String? ?? 'HS MUSIC Artist',
      email: user.email ?? '',
      phone: metadata['phone'] as String? ?? '',
      course: metadata['course'] as String? ?? 'Singing',
      branch: metadata['branch'] as String? ?? 'Preetam Nagar',
      createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      cloudBacked: true,
    );
    await client.from('student_profiles').upsert(profile.toCloudMap());
    return profile;
  }

  Future<void> _updateLocalAccountProfile(StudentProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_localAccountKey);
    if (raw == null || raw.isEmpty) return;
    final account = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    account['profile'] = profile.toMap();
    await preferences.setString(_localAccountKey, jsonEncode(account));
  }

  Future<void> _cacheProfile(StudentProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cachedProfileKey, jsonEncode(profile.toMap()));
  }

  Future<StudentProfile?> _loadCachedProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_cachedProfileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return StudentProfile.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  String? _validateCredentials({
    required String fullName,
    required String email,
    required String password,
  }) {
    if (fullName.trim().length < 2) return 'Enter the student’s full name.';
    if (!_looksLikeEmail(email)) return 'Enter a valid email address.';
    if (password.length < 6) {
      return 'Password must contain at least 6 characters.';
    }
    return null;
  }

  bool _looksLikeEmail(String value) {
    final normalized = value.trim();
    return normalized.contains('@') &&
        normalized.contains('.') &&
        normalized.length >= 5;
  }

  String _createSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(18, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    return sha256.convert(utf8.encode('$salt::$password')).toString();
  }

  String _friendlyError(Object error) {
    if (error is AuthException) return error.message;
    if (error is PostgrestException) return error.message;
    return 'Something went wrong. Please try again.';
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
