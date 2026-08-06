class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.course,
    required this.branch,
    required this.createdAt,
    required this.cloudBacked,
  });

  static const courseOptions = [
    'Singing',
    'Guitar',
    'Piano',
    'Dance',
    'Multiple Courses',
  ];

  static const branchOptions = ['Preetam Nagar', 'Kalindipuram', 'Online'];

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String course;
  final String branch;
  final DateTime createdAt;
  final bool cloudBacked;

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Artist' : parts.first;
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'HS';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  StudentProfile copyWith({
    String? fullName,
    String? phone,
    String? course,
    String? branch,
    bool? cloudBacked,
  }) {
    return StudentProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      course: course ?? this.course,
      branch: branch ?? this.branch,
      createdAt: createdAt,
      cloudBacked: cloudBacked ?? this.cloudBacked,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'full_name': fullName,
    'email': email,
    'phone': phone,
    'course': course,
    'branch': branch,
    'created_at': createdAt.toUtc().toIso8601String(),
    'cloud_backed': cloudBacked,
  };

  Map<String, dynamic> toCloudMap() => {
    'id': id,
    'full_name': fullName,
    'email': email,
    'phone': phone,
    'course': course,
    'branch': branch,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  factory StudentProfile.fromMap(Map<String, dynamic> map) {
    return StudentProfile(
      id: map['id'] as String? ?? '',
      fullName: map['full_name'] as String? ?? 'HS MUSIC Artist',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      course: map['course'] as String? ?? 'Singing',
      branch: map['branch'] as String? ?? 'Preetam Nagar',
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      cloudBacked: map['cloud_backed'] as bool? ?? false,
    );
  }
}
