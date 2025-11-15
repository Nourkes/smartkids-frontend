// lib/models/auth_response.dart
import 'user.dart';

class AuthResponse {
  final String token;
  final User user;
  final String message;

  AuthResponse({required this.token, required this.user, required this.message});

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
    token: json['token'],
    user: User.fromJson(json['user']),
    message: json['message'] ?? 'Connexion réussie',
  );
}
