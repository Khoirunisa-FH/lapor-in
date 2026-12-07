import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../services/api_client.dart';

class UserProfile {
  final String name;
  final String nimNip;
  final String role;

  const UserProfile({
    required this.name,
    required this.nimNip,
    required this.role,
  });

  bool get isSarpras {
    final lower = role.toLowerCase();
    return lower.contains('sarpras') || lower.contains('admin');
  }
}

class PendingComplaintItem {
  final String clientRef;
  final String facilityId;
  final String category;
  final String title;
  final String description;
  final String? photoBase64;
  final String? photoName;
  final String createdAt;

  PendingComplaintItem({
    required this.clientRef,
    required this.facilityId,
    required this.category,
    required this.title,
    required this.description,
    this.photoBase64,
    this.photoName,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'client_ref': clientRef,
      'facility_id': facilityId,
      'category': category,
      'title': title,
      'description': description,
      'photo_base64': photoBase64,
      'photo_name': photoName,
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
      photoBase64: json['photo_base64']?.toString(),
      photoName: json['photo_name']?.toString(),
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
  static const String _userNameKey = 'lapor_in_user_name';
  static const String _userNimNipKey = 'lapor_in_user_nim_nip';

  static const String _facilitiesCacheKey = 'lapor_in_cache_facilities';
  static const String _facilitiesCacheTimeKey = 'lapor_in_cache_facilities_ts';
  static const String _myComplaintsCacheKey = 'lapor_in_cache_my_complaints';
  static const String _myComplaintsCacheTimeKey =
      'lapor_in_cache_my_complaints_ts';
  static const String _allComplaintsCacheKey = 'lapor_in_cache_all_complaints';
  static const String _allComplaintsCacheTimeKey =
      'lapor_in_cache_all_complaints_ts';
  static const String _pendingQueueKey = 'lapor_in_pending_complaints';

  final ApiClient _apiClient;
  final Uuid _uuid;

  LaporInRepository({ApiClient? apiClient, Uuid? uuid})
    : _apiClient = apiClient ?? ApiClient(),
      _uuid = uuid ?? const Uuid();

  String generateClientRef() => _uuid.v4();

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<void> saveRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey, role.trim().toLowerCase());
  }

  Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  Future<UserProfile?> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString(_roleKey);
    if (role == null || role.isEmpty) return null;
    return UserProfile(
      name: prefs.getString(_userNameKey) ?? 'Pengguna Kampus',
      nimNip: prefs.getString(_userNimNipKey) ?? '-',
      role: role,
    );
  }

  Future<DateTime?> getLastSyncTime(String cacheType) async {
    final prefs = await SharedPreferences.getInstance();
    final key = switch (cacheType) {
      'facilities' => _facilitiesCacheTimeKey,
      'my_complaints' => _myComplaintsCacheTimeKey,
      'all_complaints' => _allComplaintsCacheTimeKey,
      _ => null,
    };
    if (key == null) return null;
    final raw = prefs.getString(key);
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  Future<Map<String, dynamic>> login({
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
      final prefs = await SharedPreferences.getInstance();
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

      if (userObj is Map) {
        final name = userObj['name']?.toString();
        final identifier = userObj['nim_nip']?.toString() ?? nimNip;
        if (name != null && name.isNotEmpty) {
          await prefs.setString(_userNameKey, name);
        }
        await prefs.setString(_userNimNipKey, identifier);
      }

      return Map<String, dynamic>.from(data);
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_roleKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userNimNipKey);
    await prefs.remove(_myComplaintsCacheKey);
    await prefs.remove(_myComplaintsCacheTimeKey);
    await prefs.remove(_allComplaintsCacheKey);
    await prefs.remove(_allComplaintsCacheTimeKey);
    await prefs.remove(_facilitiesCacheKey);
    await prefs.remove(_facilitiesCacheTimeKey);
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

  Map<String, dynamic> _extractObject(dynamic response) {
    if (response is Map<String, dynamic>) {
      if (response['data'] is Map<String, dynamic>) {
        return Map<String, dynamic>.from(response['data'] as Map);
      }
      return Map<String, dynamic>.from(response);
    }
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    return {};
  }

  Future<List<dynamic>> getFacilities({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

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
      await prefs.setString(
        _facilitiesCacheTimeKey,
        DateTime.now().toIso8601String(),
      );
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

  Future<Map<String, dynamic>> createFacility({
    required String code,
    required String name,
    String? location,
    bool isVital = false,
  }) async {
    final String? token = await getToken();
    final Map<String, dynamic> body = {
      'code': code.trim(),
      'name': name.trim(),
      'is_vital': isVital,
    };
    if (location != null && location.trim().isNotEmpty) {
      body['location'] = location.trim();
    }

    final dynamic response = await _apiClient.post(
      '/facilities',
      token: token,
      body: body,
    );
    final created = _extractObject(response);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_facilitiesCacheKey);
    await prefs.remove(_facilitiesCacheTimeKey);

    return created;
  }

  Future<List<dynamic>> getMyComplaints({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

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
      await prefs.setString(
        _myComplaintsCacheTimeKey,
        DateTime.now().toIso8601String(),
      );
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
    final prefs = await SharedPreferences.getInstance();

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
      await prefs.setString(
        _allComplaintsCacheTimeKey,
        DateTime.now().toIso8601String(),
      );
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

  Future<Map<String, dynamic>> getComplaintDetail(String complaintId) async {
    final String? token = await getToken();
    final dynamic response = await _apiClient.get(
      '/complaints/$complaintId',
      token: token,
    );
    return _extractObject(response);
  }

  Future<Map<String, dynamic>> createComplaint({
    required String clientRef,
    required String facilityId,
    required String category,
    required String title,
    required String description,
    required Uint8List photoBytes,
    required String photoName,
  }) async {
    final String? token = await getToken();
    final dynamic response = await _apiClient.postMultipart(
      '/complaints',
      token: token,
      fields: {
        'client_ref': clientRef,
        'facility_id': facilityId,
        'category': category,
        'title': title,
        'description': description,
      },
      fileField: 'photo',
      fileBytes: photoBytes,
      fileName: photoName,
    );

    final created = _extractObject(response);
    await _prependToMyComplaintsCache(
      created.isNotEmpty
          ? created
          : {
              'client_ref': clientRef,
              'facility_id': facilityId,
              'category': category,
              'title': title,
              'description': description,
              'status': 'Menunggu',
              'created_at': DateTime.now().toIso8601String(),
            },
    );
    return created;
  }

  Future<void> _prependToMyComplaintsCache(Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_myComplaintsCacheKey);
    final List<dynamic> list = (raw != null && raw.isNotEmpty)
        ? List<dynamic>.from(jsonDecode(raw) as List)
        : [];
    list.insert(0, item);
    await prefs.setString(_myComplaintsCacheKey, jsonEncode(list));
    await prefs.setString(
      _myComplaintsCacheTimeKey,
      DateTime.now().toIso8601String(),
    );
  }

  Future<Map<String, dynamic>> updateComplaintStatus({
    required String complaintId,
    required String status,
    String? notes,
  }) async {
    final String? token = await getToken();
    final Map<String, dynamic> body = {'status': status};
    if (notes != null && notes.trim().isNotEmpty) {
      body['notes'] = notes.trim();
    }

    final dynamic response = await _apiClient.patch(
      '/complaints/$complaintId/status',
      token: token,
      body: body,
    );
    return _extractObject(response);
  }

  Future<void> resetComplaints() async {
    final String? token = await getToken();
    await _apiClient.delete('/complaints/reset', token: token);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_allComplaintsCacheKey);
    await prefs.remove(_allComplaintsCacheTimeKey);
    await prefs.remove(_myComplaintsCacheKey);
    await prefs.remove(_myComplaintsCacheTimeKey);
  }

  Future<Map<String, dynamic>> getMonthlyReport({
    int? month,
    int? year,
  }) async {
    final String? token = await getToken();
    final query = <String, String>{};
    if (month != null) query['month'] = month.toString();
    if (year != null) query['year'] = year.toString();

    final dynamic response = await _apiClient.get(
      '/reports/monthly',
      token: token,
      queryParameters: query.isEmpty ? null : query,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    return _extractObject(response);
  }

  Future<List<PendingComplaintItem>> getPendingComplaints() async {
    final prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_pendingQueueKey);
    if (raw == null || raw.isEmpty) return [];

    final dynamic decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    final List<PendingComplaintItem> result = [];
    for (final dynamic item in decoded) {
      if (item is Map<String, dynamic>) {
        result.add(PendingComplaintItem.fromJson(item));
      } else if (item is Map) {
        result.add(
          PendingComplaintItem.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }
    return result;
  }

  Future<void> _savePendingComplaints(List<PendingComplaintItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_pendingQueueKey, encoded);
  }

  Future<PendingComplaintItem> enqueueComplaint({
    String? clientRef,
    required String facilityId,
    required String category,
    required String title,
    required String description,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final List<PendingComplaintItem> queue = await getPendingComplaints();
    final String ref = (clientRef != null && clientRef.isNotEmpty)
        ? clientRef
        : _uuid.v4();

    if (queue.any((item) => item.clientRef == ref)) {
      return queue.firstWhere((item) => item.clientRef == ref);
    }

    final PendingComplaintItem item = PendingComplaintItem(
      clientRef: ref,
      facilityId: facilityId,
      category: category,
      title: title,
      description: description,
      photoBase64: photoBytes != null ? base64Encode(photoBytes) : null,
      photoName: photoName,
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
        Uint8List? bytes;
        if (item.photoBase64 != null && item.photoBase64!.isNotEmpty) {
          bytes = base64Decode(item.photoBase64!);
        }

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
          fileField: bytes != null ? 'photo' : null,
          fileBytes: bytes,
          fileName: item.photoName ?? 'offline_photo.jpg',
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
