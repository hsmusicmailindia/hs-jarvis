enum CloudPlan { free, premiumMonthly, premiumYearly }

extension CloudPlanData on CloudPlan {
  String get title => switch (this) {
    CloudPlan.free => 'Free Artist',
    CloudPlan.premiumMonthly => 'Premium Monthly',
    CloudPlan.premiumYearly => 'Premium Yearly',
  };

  String get billingLabel => switch (this) {
    CloudPlan.free => 'Free forever',
    CloudPlan.premiumMonthly => 'Billed monthly by the app store',
    CloudPlan.premiumYearly => 'Billed yearly by the app store',
  };
}

enum CloudEntitlementStatus { free, trial, active, expired }

extension CloudEntitlementStatusData on CloudEntitlementStatus {
  String get label => switch (this) {
    CloudEntitlementStatus.free => 'Free plan',
    CloudEntitlementStatus.trial => 'Premium trial',
    CloudEntitlementStatus.active => 'Premium active',
    CloudEntitlementStatus.expired => 'Premium expired',
  };
}

class CloudEntitlement {
  const CloudEntitlement({
    this.plan = CloudPlan.free,
    this.status = CloudEntitlementStatus.free,
    this.validUntil,
    this.trialUsed = false,
    this.serverVerified = false,
  });

  final CloudPlan plan;
  final CloudEntitlementStatus status;
  final DateTime? validUntil;
  final bool trialUsed;
  final bool serverVerified;

  bool isPremiumAt(DateTime now) {
    if (status != CloudEntitlementStatus.trial &&
        status != CloudEntitlementStatus.active) {
      return false;
    }
    final expiry = validUntil;
    return expiry == null || expiry.isAfter(now);
  }

  Map<String, dynamic> toMap() => {
    'plan': plan.name,
    'status': status.name,
    'valid_until': validUntil?.toUtc().toIso8601String(),
    'trial_used': trialUsed,
    'server_verified': serverVerified,
  };

  factory CloudEntitlement.fromMap(Map<String, dynamic> map) {
    return CloudEntitlement(
      plan: CloudPlan.values.firstWhere(
        (value) => value.name == map['plan'],
        orElse: () => CloudPlan.free,
      ),
      status: CloudEntitlementStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => CloudEntitlementStatus.free,
      ),
      validUntil: DateTime.tryParse(map['valid_until'] as String? ?? ''),
      trialUsed: map['trial_used'] as bool? ?? false,
      serverVerified: map['server_verified'] as bool? ?? false,
    );
  }
}

class CloudDeviceRecord {
  const CloudDeviceRecord({
    required this.id,
    required this.name,
    required this.lastSeenAt,
  });

  final String id;
  final String name;
  final DateTime lastSeenAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'last_seen_at': lastSeenAt.toUtc().toIso8601String(),
  };

  factory CloudDeviceRecord.fromMap(Map<String, dynamic> map) {
    return CloudDeviceRecord(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'HS MUSIC device',
      lastSeenAt:
          DateTime.tryParse(map['last_seen_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}
