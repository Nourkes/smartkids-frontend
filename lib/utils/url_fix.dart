// lib/utils/url_fix.dart
import '../config/api_config.dart';

/// Remplace localhost par l’host de baseUrl (utile sur l’émulateur Android).
String fixLocalhost(String url) {
  if (url.isEmpty) return url;

  late Uri u;
  try { u = Uri.parse(url); } catch (_) { return url; }

  // On extrait schéma/host/port à partir de ApiConfig.baseUrl (qui peut finir par /api)
  final base = Uri.parse(ApiConfig.baseUrl);
  final baseOrigin = Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
  );

  if (u.hasAuthority && (u.host == 'localhost' || u.host == '127.0.0.1')) {
    return u.replace(
      scheme: baseOrigin.scheme,
      host:   baseOrigin.host,
      port:   baseOrigin.port,
    ).toString();
  }
  return url;
}

/// Si on reçoit juste un chemin (ex: "/storage/..."), fabrique l’URL publique.
/// Si c’est déjà une URL absolue, on la “fixe” via fixLocalhost().
String publicUrl(String? pathOrUrl) {
  final v = (pathOrUrl ?? '').trim();
  if (v.isEmpty) return '';
  if (v.startsWith('http://') || v.startsWith('https://')) return fixLocalhost(v);

  final base = Uri.parse(ApiConfig.baseUrl);
  final origin = Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
  ).toString().replaceAll(RegExp(r'/$'), '');

  final normalized = v.startsWith('/') ? v : '/$v';
  return '$origin$normalized';
}
