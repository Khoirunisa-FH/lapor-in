import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  static const String _facilitiesCacheKey = 'lapor_in_cache_facilities';
  static const String _myComplaintsCacheKey = 'lapor_in_cache_my_complaints';
  static const String _pendingQueueKey = 'lapor_in_pending_complaints';

  final ApiClient _apiClient;
  final FlutterSecureStorage _secureStorage;
  final Uuid _uuid;

  LaporInRepository({
    ApiClient? apiClient,
    FlutterSecureStorage? secureStorage,
    Uuid? uuid,
  })  : _apiClient = apiClient ?? ApiClient(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _uuid = uuid ?? const Uuid();

  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return await _secureStorage.read(key: _tokenKey);
  }

  Future<void> clearToken() async {
    await _secureStorage.delete(key: _tokenKey);
  }

  login({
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

    if (data is Map<String, dynamic>) {
      final dynamic rawToken = data['token'] ??
          (data['data'] is Map<String, dynamic> ? data['data']['token'] : null);
      if (rawToken is String && rawToken.isNotEmpty) {
        await saveToken(rawToken);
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
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map<String, dynamic>) {
      if (response['data'] is List) return response['data'] as List;
      if (response['data'] is Map<String, dynamic> &&
          response['data']['data'] is List) {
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
      final dynamic response = await _apiClient.get('/facilities', token: token);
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
      final dynamic response =
          await _apiClient.get('/complaints/me', token: token);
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
