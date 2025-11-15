// lib/models/paginated_response.dart

class PaginatedResponse<T> {
  final List<T> data;
  final int currentPage;
  final int lastPage;
  final int? perPage;
  final int? total;

  const PaginatedResponse({
    required this.data,
    required this.currentPage,
    required this.lastPage,
    this.perPage,
    this.total,
  });

  /// Parse n'importe quel format courant (Laravel, liste brute, etc.)
  static PaginatedResponse<T> fromAny<T>(
      dynamic res,
      T Function(Map<String, dynamic>) fromJson,
      ) {
    // 1) Réponse = liste brute
    if (res is List) {
      final list = res
          .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return PaginatedResponse<T>(
        data: list,
        currentPage: 1,
        lastPage: 1,
        perPage: list.length,
        total: list.length,
      );
    }

    // 2) Réponse = map avec data + meta/pagination
    if (res is Map) {
      final map = Map<String, dynamic>.from(res);

      // data peut être directement une liste, ou data.data
      final dynamic d = map['data'];
      final List rawList = d is List
          ? d
          : (d is Map && d['data'] is List)
          ? d['data'] as List
          : <dynamic>[];

      final list = rawList
          .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      // meta peut s’appeler 'pagination' ou 'meta'
      Map<String, dynamic>? meta;
      if (map['pagination'] is Map) {
        meta = Map<String, dynamic>.from(map['pagination']);
      } else if (map['meta'] is Map) {
        meta = Map<String, dynamic>.from(map['meta']);
      }

      int _toInt(dynamic v, int def) {
        if (v is int) return v;
        final p = int.tryParse('$v');
        return p ?? def;
      }

      return PaginatedResponse<T>(
        data: list,
        currentPage: _toInt(meta?['current_page'], 1),
        lastPage: _toInt(meta?['last_page'], 1),
        perPage: _toInt(meta?['per_page'], list.length),
        total: _toInt(meta?['total'], list.length),
      );
    }

    // 3) fallback
    return PaginatedResponse<T>(
      data: const [],
      currentPage: 1,
      lastPage: 1,
      perPage: 0,
      total: 0,
    );
  }
}
