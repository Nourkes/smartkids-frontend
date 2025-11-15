import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../config/api_config.dart';

class AuthService extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';
  static const String _userKey  = 'user_data';

  User? _currentUser;
  String? _token;
  bool _isLoading = false;
  String? lastError; // ✅ <—
  // Getters
  User? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null && _token != null;

  // Rôles
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isEducateur => _currentUser?.isEducateur ?? false;
  bool get isParent => _currentUser?.isParent ?? false;

  AuthService() {
    _loadStoredAuth();
  }


  Future<void> hydrate() async {
    _isLoading = true; notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final user  = prefs.getString('user_data');
      if (token != null && user != null) {
        _token = token;
        _currentUser = User.fromJson(jsonDecode(user));
        ApiConfig.setToken(token);
        ApiConfig.setCurrentUser(id: _currentUser?.id, name: _currentUser?.name);

        // ← indispensable pour Authorization
        // (optionnel) ping /auth/me pour rafraîchir
      }
    } finally {
      _isLoading = false; notifyListeners();
    }
  }
  Future<void> _loadStoredAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);
      final userData = prefs.getString(_userKey);

      if (_token != null && userData != null) {
        _currentUser = User.fromJson(jsonDecode(userData));
        ApiConfig.setToken(_token); // resynchronise l’en-tête global
        ApiConfig.setCurrentUser(id: _currentUser?.id, name: _currentUser?.name);

        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erreur chargement auth: $e');
    }
  }

  Future<void> _saveAuth(String token, User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
      _token = token;
      _currentUser = user;
      ApiConfig.setToken(token); // important pour les appels suivants
      ApiConfig.setCurrentUser(id: user.id, name: user.name);
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur sauvegarde auth: $e');
    }
  }

  Future<AuthResult> login(String email, String password) async {
    _isLoading = true;
    lastError = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      // ✅ LOG 1 : Statut de la réponse
      print('🔍 Login response status: ${response.statusCode}');
      print('🔍 Login response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'] ?? data['access_token'];
        final userData = data['user'];

        // ✅ LOG 2 : Données reçues
        print('🔍 Token: ${token != null ? "✅" : "❌"}');
        print('🔍 UserData: $userData');
        print('🔍 force_password_change: ${data['force_password_change']}');
        print('🔍 must_change_password: ${userData?['must_change_password']}');

        if (token != null && userData != null) {
          final user = User.fromJson(userData);
          await _saveAuth(token, user);

          final mustChange = (data['force_password_change'] == true) ||
              (userData['must_change_password'] == true);

          // ✅ LOG 3 : Résultat final
          print('🔍 mustChange calculé: $mustChange');
          print('✅ Login réussi avec forcePasswordChange=$mustChange');

          _isLoading = false;
          notifyListeners();
          return AuthResult.success(forcePasswordChange: mustChange);
        }
      }

      final msg = (jsonDecode(response.body)['message']) ?? 'Erreur de connexion';
      lastError = msg;
      print('❌ Erreur login: $msg');
      _isLoading = false;
      notifyListeners();
      return AuthResult.error(msg);

    } catch (e) {
      lastError = 'Erreur réseau: $e';
      print('❌ Exception login: $e');
      _isLoading = false;
      notifyListeners();
      return AuthResult.error(lastError!);
    }
  }



  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'role': role,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final token = data['token'] ?? data['access_token'];
        final userData = data['user'];
        if (token != null && userData != null) {
          final user = User.fromJson(userData);
          await _saveAuth(token, user);
          _isLoading = false;
          notifyListeners();
          return AuthResult.success();
        }
      }

      final msg = (jsonDecode(response.body)['message']) ?? 'Erreur d\'inscription';
      _isLoading = false; notifyListeners();
      return AuthResult.error(msg);

    } catch (e) {
      _isLoading = false; notifyListeners();
      return AuthResult.error('Erreur réseau: $e');
    }
  }

  Future<void> logout() async {
    try {
      if (_token != null) {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_token',
          },
        );
      }
    } catch (e) {
      debugPrint('Erreur logout API: $e');
    } finally {
      ApiConfig.clearToken(); // nettoie l’en-tête global
      ApiConfig.clearCurrentUser();
      await _clearAuth();
    }
  }

  Future<bool> checkAuthStatus() async {
    if (_token == null) return false;
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      );
      if (response.statusCode == 200) {
        _currentUser = User.fromJson(jsonDecode(response.body));
        ApiConfig.setToken(_token);
        notifyListeners();
        return true;
      } else {
        await _clearAuth();
        ApiConfig.clearToken();
        return false;
      }
    } catch (e) {
      debugPrint('Erreur vérification auth: $e');
      await _clearAuth();
      ApiConfig.clearToken();
      return false;
    }
  }
  // ✅ envoi du code (email ou sms)
  Future<bool> sendFirstLoginCode({String channel = 'email', String? destination}) async {
    try {
      final body = <String, dynamic>{'channel': channel};
      if (destination != null && destination.isNotEmpty) {
        body['destination'] = destination;
      }
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/first-login/send-code'),
        headers: authHeaders,
        body: jsonEncode(body),
      );
      if (res.statusCode == 200) return true;
      lastError = _extractError(res.body);
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

// ✅ vérification du code
  Future<bool> verifyFirstLoginCode(String code) async {
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/first-login/verify'),
        headers: authHeaders,
        body: jsonEncode({'code': code}),
      );
      if (res.statusCode == 200) return true;
      lastError = _extractError(res.body);
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

// ✅ changement du mot de passe
  Future<bool> resetFirstLoginPassword(String newPwd, String confirm) async {
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/first-login/reset-password'),
        headers: authHeaders,
        body: jsonEncode({
          'new_password': newPwd,
          'new_password_confirmation': confirm,
        }),
      );
      if (res.statusCode == 200) {
        // met à jour le flag local
        if (_currentUser != null) {
          _currentUser = _currentUser!.copyWith(mustChangePassword: false);
          await _saveAuth(_token!, _currentUser!); // persiste la maj
        }
        return true;
      }
      lastError = _extractError(res.body);
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  Future<void> _clearAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
      _token = null;
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur suppression auth: $e');
    }
  }
  String? _extractError(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['message'] is String) return j['message'] as String;
      if (j is Map && j['error'] is String) return j['error'] as String;
    } catch (_) {}
    return null;
  }

  Map<String, String> get authHeaders => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  String get homeRoute {
    if (_currentUser == null) return '/login';
    switch (_currentUser!.role) {
      case 'admin':     return '/admin/dashboard';
      case 'educateur': return '/educateur/dashboard';
      case 'parent':    return '/parent/dashboard';
      default:          return '/';
    }
  }
}

class AuthResult {
  final bool success;
  final String? error;
  final bool forcePasswordChange;              // ⬅️ NEW
  AuthResult._({required this.success, this.error, this.forcePasswordChange = false});
  factory AuthResult.success({bool forcePasswordChange = false})
  => AuthResult._(success: true, forcePasswordChange: forcePasswordChange);
  factory AuthResult.error(String message)
  => AuthResult._(success: false, error: message);
}

