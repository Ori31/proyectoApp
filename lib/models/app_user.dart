/// Perfil del usuario sincronizado entre Firebase Authentication y PostgreSQL.
class AppUser {
  final int userId;
  final String firebaseUid;
  final String email;
  final String name;
  final String role;
  final DateTime? createdAt;

  const AppUser({
    required this.userId,
    required this.firebaseUid,
    required this.email,
    required this.name,
    required this.role,
    this.createdAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      userId: (json['userId'] as num).toInt(),
      firebaseUid: (json['firebaseUid'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      role: (json['role'] ?? 'CUSTOMER') as String,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
