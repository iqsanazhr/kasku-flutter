/// Model profil pengguna terautentikasi (Supabase Auth / Mode Lokal).
class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final bool isLocalDemo;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.isLocalDemo = false,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ??
          (json['fullName'] as String?) ??
          'Pengguna KasKu',
      isLocalDemo: (json['is_local_demo'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'is_local_demo': isLocalDemo,
      };

  UserProfile copyWith({
    String? id,
    String? email,
    String? fullName,
    bool? isLocalDemo,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      isLocalDemo: isLocalDemo ?? this.isLocalDemo,
    );
  }
}
