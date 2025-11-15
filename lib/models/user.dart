// lib/models/user.dart
class User {
  final int? id;
  final String name;
  final String email;
  final String role; // 'admin' | 'educateur' | 'parent'
  final DateTime? emailVerifiedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool mustChangePassword;
  User({
    this.id,
    required this.name,
    required this.email,
    required this.role,
    this.emailVerifiedAt,
    this.createdAt,
    this.updatedAt,
    this.mustChangePassword = false, // par défaut
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    name: json['name'] ?? '',
    email: json['email'] ?? '',
    role: json['role'] ?? '',
    emailVerifiedAt: json['email_verified_at'] != null
        ? DateTime.tryParse(json['email_verified_at'].toString())
        : null,
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString())
        : null,
    updatedAt: json['updated_at'] != null
        ? DateTime.tryParse(json['updated_at'].toString())
        : null,
    // ✅ lu depuis l’API: "must_change_password": true|false
    mustChangePassword: (json['must_change_password'] ?? false) == true,
  );

  /// Convertir en JSON (pour la sauvegarde locale)
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'email_verified_at': emailVerifiedAt?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    // ✅ persister localement
    'must_change_password': mustChangePassword,
  };

  /// Pour création côté API (register parent user)
  Map<String, dynamic> toCreateJson(String password) => {
    'name': name,
    'email': email,
    'password': password,
    'role': role,
  };

  // Getters pour les rôles
  bool get isAdmin => role == 'admin';
  bool get isEducateur => role == 'educateur';
  bool get isParent => role == 'parent';

  // Permissions basées sur les rôles
  bool get canAccessAdminDashboard => isAdmin;
  bool get canAccessEducateurDashboard => isEducateur;
  bool get canAccessParentDashboard => isParent;

  bool get canManageUsers => isAdmin;
  bool get canManageParents => isAdmin;
  bool get canManageEnfants => isAdmin;
  bool get canMarkPresence => isEducateur;
  bool get canViewOwnChildrenOnly => isParent;

  /// Copier avec modifications
  User copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
    DateTime? emailVerifiedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? mustChangePassword, // ✅

  }) => User(
    id: id ?? this.id,
    name: name ?? this.name,
    email: email ?? this.email,
    role: role ?? this.role,
    emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
  );

  @override
  String toString() => 'User(id: $id, name: $name, email: $email, role: $role)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is User &&
              runtimeType == other.runtimeType &&
              id == other.id &&
              email == other.email;

  @override
  int get hashCode => id.hashCode ^ email.hashCode;
}