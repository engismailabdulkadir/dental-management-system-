enum UserRole { admin, dentist, staff, patient }

class User {
  final String id;
  final String name;
  final String email;
  final UserRole role;

  User({required this.id, required this.name, required this.email, required this.role});

  factory User.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] ?? 'patient').toString().toLowerCase();
    return User(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: roleStr == 'admin'
          ? UserRole.admin
          : roleStr == 'dentist'
              ? UserRole.dentist
          : roleStr == 'staff'
              ? UserRole.staff
              : UserRole.patient,
    );
  }
}
