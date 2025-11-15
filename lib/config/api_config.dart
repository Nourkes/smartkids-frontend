// lib/config/api_config.dart
import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConfig {
  /// Base URL selon la plateforme
  static String baseUrl = kIsWeb
      ? 'http://localhost:8000/api'
      : Platform.isAndroid
      ? 'http://10.0.2.2:8000/api' // Android Emulator
      : 'http://localhost:8000/api'; // iOS sim / desktop

  static String? _token;
  static int? currentUserId;
  static String? currentUserName;

  static void setCurrentUser({int? id, String? name}) {
    currentUserId = id;
    currentUserName = name;
  }

  static void clearCurrentUser() {
    currentUserId = null;
    currentUserName = null;
  }
  /// En-têtes standard pour JSON + Auth
  static Map<String, String> get headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
  };

  /// Pour les appels multipart/form-data
  static Map<String, String> get multipartHeaders => {
    'Accept': 'application/json',
    if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
  };

  static void setToken(String? token) => _token = token;
  static String? get token => _token;
  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  static void clearToken() => _token = null;
  static String fileUrl(String attachmentPath) {
    final origin = baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    // Par défaut Laravel: Storage::url() -> /storage/xxx
    return '$origin/storage/$attachmentPath';
  }
  static Duration get timeout => const Duration(seconds: 30);
}
