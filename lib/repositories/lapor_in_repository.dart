import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../services/api_client.dart';

class PendingComplaintItem {
  final String clientRef;
  final String facilityId;
  final String category;
  final String title;
  final String description;
  final String? photoPath;
  final String createdAt;

  PendingComplaintItem({
    required this.clientRef,
    required this.facilityId,
    required this.category,
    required this.title,
    required this.description,
    this.photoPath,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'client_ref': clientRef,
      'facility_id': facilityId,
      'category': category,
      'title': title,
      'description': description,
      'photo_path': photoPath,
      'created_at': createdAt,
    };
  }

  factory PendingComplaintItem.fromJson(Map<String, dynamic> json) {
    return PendingComplaintItem(
      clientRef: json['client_ref']?.toString() ?? '',
      facilityId: json['facility_id']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      photoPath: json['photo_path']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class SyncResult {
  final int syncedCount;
  final int remainingCount;
  final List<String> errors;

  SyncResult({
    required this.syncedCount,
    required this.remainingCount,
    required this.errors,
  });
}

class LaporInRepository {
  static const String _tokenKey = 'lapor_in_auth_token';
  static const String _roleKey = 'lapor_in_user_role';
  static const String _facilitiesCacheKey = 'lapor_in_cache_facilities';
  static const String _myComplaintsCacheKey = 'lapor_in_cache_my_complaints';
  static const String _allComplaintsCacheKey = 'lapor_in_cache_all_complaints';
  static const String _pendingQueueKey = 'lapor_in_pending_complaints';

  final ApiClient _apiClient;
  final Uuid _uuid;

  LaporInRepository({ApiClient? apiClient, Uuid? uuid})
    : _apiClient = apiClient ?? ApiClient(),
      _uuid = uuid ?? const Uuid();

  Future<void> saveToken(String token) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> getToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> clearToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<void> saveRole(String role) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey, role.trim().toLowerCase());
  }

  Future<String?> getRole() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  Future login({
    required String nimNip,
    required String password,
    String deviceName = 'flutter_client',
  }) async {
    final dynamic data = await _apiClient.post(
      '/login',
      body: {
        'nim_nip': nimNip,
        'password': password,
        'device_name': deviceName,
      },
    );

    if (data is Map) {
      final dynamic nestedData = data['data'];
      final dynamic rawToken =
          data['token'] ?? (nestedData is Map ? nestedData['token'] : null);
      if (rawToken is String && rawToken.isNotEmpty) {
        await saveToken(rawToken);
      }

      final dynamic userObj =
          data['user'] ?? (nestedData is Map ? nestedData['user'] : null);
      final dynamic rawRole =
          data['role'] ??
          (userObj is Map ? userObj['role'] : null) ??
          (nestedData is Map ? nestedData['role'] : null);

      if (rawRole is String && rawRole.isNotEmpty) {
        await saveRole(rawRole);
      }
      return data;
    }

    return {'raw': data};
  }

  Future<void> logout() async {
    final String? token = await getToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _apiClient.post('/logout', token: token);
      } catch (_) {}
    }
    await clearToken();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_roleKey);
    await prefs.remove(_myComplaintsCacheKey);
    await prefs.remove(_allComplaintsCacheKey);
    await prefs.remove(_facilitiesCacheKey);
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map) {
      if (response['data'] is List) return response['data'] as List;
      if (response['data'] is Map && response['data']['data'] is List) {
        return response['data']['data'] as List;
      }
    }
    return [];
  }

  Future<List<dynamic>> getFacilities({bool forceRefresh = false}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final String? cachedRaw = prefs.getString(_facilitiesCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final dynamic decoded = jsonDecode(cachedRaw);
        if (decoded is List) return decoded;
      }
    }

    try {
      final String? token = await getToken();
      final dynamic response = await _apiClient.get(
        '/facilities',
        token: token,
      );
      final List<dynamic> list = _extractList(response);
      await prefs.setString(_facilitiesCacheKey, jsonEncode(list));
      return list;
    } catch (_) {
      final String? cachedRaw = prefs.getString(_facilitiesCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final dynamic decoded = jsonDecode(cachedRaw);
        if (decoded is List) return decoded;
      }
      rethrow;
    }
  }

  Future<List<dynamic>> getMyComplaints({bool forceRefresh = false}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final String? cachedRaw = prefs.getString(_myComplaintsCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final dynamic decoded = jsonDecode(cachedRaw);
        if (decoded is List) return decoded;
      }
    }

    try {
      final String? token = await getToken();
      final dynamic response = await _apiClient.get(
        '/complaints/me',
        token: token,
      );
      final List<dynamic> list = _extractList(response);
      await prefs.setString(_myComplaintsCacheKey, jsonEncode(list));
      return list;
    } catch (_) {
      final String? cachedRaw = prefs.getString(_myComplaintsCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final dynamic decoded = jsonDecode(cachedRaw);
        if (decoded is List) return decoded;
      }
      rethrow;
    }
  }

  Future<List<dynamic>> getAllComplaints({bool forceRefresh = false}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final String? cachedRaw = prefs.getString(_allComplaintsCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final dynamic decoded = jsonDecode(cachedRaw);
        if (decoded is List) return decoded;
      }
    }

    try {
      final String? token = await getToken();
      final dynamic response = await _apiClient.get(
        '/complaints',
        token: token,
      );
      final List<dynamic> list = _extractList(response);
      await prefs.setString(_allComplaintsCacheKey, jsonEncode(list));
      return list;
    } catch (_) {
      final String? cachedRaw = prefs.getString(_allComplaintsCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final dynamic decoded = jsonDecode(cachedRaw);
        if (decoded is List) return decoded;
      }
      rethrow;
    }
  }

  Future<void> updateComplaintStatus({
    required String complaintId,
    required String status,
    String? note,
  }) async {
    final String? token = await getToken();
    final Map<String, dynamic> body = {'status': status};
    if (note != null && note.trim().isNotEmpty) {
      body['note'] = note.trim();
    }

    await _apiClient.patch(
      '/complaints/$complaintId/status',
      token: token,
      body: body,
    );
  }

  Future<List<PendingComplaintItem>> getPendingComplaints() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_pendingQueueKey);
    if (raw == null || raw.isEmpty) return [];

    final dynamic decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    final List<PendingComplaintItem> result = [];
    for (final dynamic item in decoded) {
      if (item is Map<String, dynamic>) {
        result.add(PendingComplaintItem.fromJson(item));
      }
    }
    return result;
  }

  Future<void> _savePendingComplaints(List<PendingComplaintItem> items) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_pendingQueueKey, encoded);
  }

  Future<PendingComplaintItem> enqueueComplaint({
    required String facilityId,
    required String category,
    required String title,
    required String description,
    String? photoPath,
  }) async {
    final List<PendingComplaintItem> queue = await getPendingComplaints();
    final PendingComplaintItem item = PendingComplaintItem(
      clientRef: _uuid.v4(),
      facilityId: facilityId,
      category: category,
      title: title,
      description: description,
      photoPath: photoPath,
      createdAt: DateTime.now().toIso8601String(),
    );
    queue.add(item);
    await _savePendingComplaints(queue);
    return item;
  }

  Future<SyncResult> syncPending() async {
    final List<PendingComplaintItem> queue = await getPendingComplaints();
    if (queue.isEmpty) {
      return SyncResult(syncedCount: 0, remainingCount: 0, errors: []);
    }

    final String? token = await getToken();
    final List<PendingComplaintItem> remaining = [];
    final List<String> errors = [];
    int syncedCount = 0;

    for (final PendingComplaintItem item in queue) {
      try {
        await _apiClient.postMultipart(
          '/complaints',
          token: token,
          fields: {
            'client_ref': item.clientRef,
            'facility_id': item.facilityId,
            'category': item.category,
            'title': item.title,
            'description': item.description,
          },
          fileField: 'photo',
          filePath: item.photoPath,
        );
        syncedCount++;
      } on ApiException catch (e) {
        if (e.statusCode == 409) {
          syncedCount++;
        } else if (e.statusCode == 422) {
          errors.add('${item.title}: ${e.message}');
        } else {
          remaining.add(item);
          errors.add('${item.title}: ${e.message}');
        }
      } catch (e) {
        remaining.add(item);
        errors.add('${item.title}: $e');
      }
    }

    await _savePendingComplaints(remaining);

    return SyncResult(
      syncedCount: syncedCount,
      remainingCount: remaining.length,
      errors: errors,
    );
  }
}
