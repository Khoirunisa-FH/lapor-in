import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/lapor_in_repository.dart';
import '../services/api_client.dart';

class CreateComplaintScreen extends StatefulWidget {
  final LaporInRepository repository;
  final ApiClient apiClient;

  CreateComplaintScreen({
    super.key,
    LaporInRepository? repository,
    ApiClient? apiClient,
  }) : repository = repository ?? LaporInRepository(),
       apiClient = apiClient ?? ApiClient();

  @override
  State<CreateComplaintScreen> createState() => _CreateComplaintScreenState();
}

class _CreateComplaintScreenState extends State<CreateComplaintScreen>
    with WidgetsBindingObserver {
  static const String _myComplaintsCacheKey = 'lapor_in_cache_my_complaints';

  final _formKey = GlobalKey<FormState>();
  final _facilityIdController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  String _selectedCategory = 'fasilitas';
  String? _photoPath;
  bool _isSubmitting = false;
  bool _isSyncing = false;
  int _pendingCount = 0;
  String? _generalMessage;
  Map<String, String> _fieldErrors = {};

  final List<String> _categories = const [
    'fasilitas',
    'kebersihan',
    'keamanan',
    'akademik',
    'lainnya',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPendingCount();
    _autoSyncIfNeeded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _facilityIdController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _autoSyncIfNeeded();
    }
  }

  Future<void> _autoSyncIfNeeded() async {
    await _refreshPendingCount();
    if (!mounted || _pendingCount == 0 || _isSubmitting || _isSyncing) return;
    await _handleSyncPending(silentSnackBar: true);
  }

  Future<void> _refreshPendingCount() async {
    final pending = await widget.repository.getPendingComplaints();
    if (!mounted) return;
    setState(() {
      _pendingCount = pending.length;
    });
  }

  Future<void> _appendToLocalHistoryCache({
    required dynamic response,
    required String facilityId,
    required String category,
    required String title,
    required String description,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_myComplaintsCacheKey);
    final List<dynamic> list = (raw != null && raw.isNotEmpty)
        ? List<dynamic>.from(jsonDecode(raw) as List)
        : [];

    Map<String, dynamic> newItem = {
      'facility_id': facilityId,
      'category': category,
      'title': title,
      'description': description,
      'status': 'Menunggu',
      'created_at': DateTime.now().toIso8601String(),
    };

    if (response is Map<String, dynamic>) {
      if (response['data'] is Map<String, dynamic>) {
        newItem = Map<String, dynamic>.from(response['data'] as Map);
      } else if (response.containsKey('title') || response.containsKey('id')) {
        newItem = Map<String, dynamic>.from(response);
      }
    }

    list.insert(0, newItem);
    await prefs.setString(_myComplaintsCacheKey, jsonEncode(list));
  }

  Future<void> _pickPhoto() async {
    if (_isSubmitting) return;
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null && mounted) {
      setState(() {
        _photoPath = picked.path;
        _fieldErrors.remove('photo');
      });
    }
  }

  Map<String, String> _parse422Errors(dynamic rawErrors) {
    final Map<String, String> parsed = {};
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        final String fieldName = key.toString();
        if (value is List && value.isNotEmpty) {
          parsed[fieldName] = value.first.toString();
        } else if (value != null) {
          parsed[fieldName] = value.toString();
        }
      });
    }
    return parsed;
  }

  Future<void> _submitComplaint() async {
    if (_isSubmitting) return;

    setState(() {
      _fieldErrors = {};
      _generalMessage = null;
    });

    final bool isValidLocal = _formKey.currentState?.validate() ?? false;
    if (!isValidLocal) return;

    final String facilityId = _facilityIdController.text.trim();
    final String category = _selectedCategory;
    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();

    setState(() {
      _isSubmitting = true;
    });

    try {
      final String? token = await widget.repository.getToken();
      final response = await widget.apiClient.postMultipart(
        '/complaints',
        token: token,
        fields: {
          'facility_id': facilityId,
          'category': category,
          'title': title,
          'description': description,
        },
        fileField: 'photo',
        filePath: _photoPath,
      );

      await _appendToLocalHistoryCache(
        response: response,
        facilityId: facilityId,
        category: category,
        title: title,
        description: description,
      );

      if (!mounted) return;
      _titleController.clear();
      _descriptionController.clear();
      setState(() {
        _photoPath = null;
        _generalMessage = 'Pengaduan berhasil dikirim ke server.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaduan berhasil dikirim.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 422) {
        final parsed = _parse422Errors(e.fieldErrors);
        setState(() {
          _fieldErrors = parsed;
          _generalMessage = parsed.isEmpty
              ? e.message
              : 'Periksa kembali isian form yang ditandai merah.';
        });
      } else {
        await _saveToOfflineQueue(
          facilityId: facilityId,
          category: category,
          title: title,
          description: description,
          reason: e.message,
        );
      }
    } catch (e) {
      if (!mounted) return;
      await _saveToOfflineQueue(
        facilityId: facilityId,
        category: category,
        title: title,
        description: description,
        reason: e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _saveToOfflineQueue({
    required String facilityId,
    required String category,
    required String title,
    required String description,
    required String reason,
  }) async {
    final savedItem = await widget.repository.enqueueComplaint(
      facilityId: facilityId,
      category: category,
      title: title,
      description: description,
      photoPath: _photoPath,
    );

    await _refreshPendingCount();
    if (!mounted) return;

    setState(() {
      _generalMessage =
          'Disimpan ke antrean offline (${savedItem.clientRef.substring(0, 8)}...). Alasan: $reason';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Koneksi bermasalah. Pengaduan disimpan ke antrean offline.',
        ),
      ),
    );
  }

  Future<void> _handleSyncPending({bool silentSnackBar = false}) async {
    if (_isSyncing || _isSubmitting) return;

    setState(() {
      _isSyncing = true;
      _generalMessage = null;
    });

    try {
      final result = await widget.repository.syncPending();
      await _refreshPendingCount();
      if (!mounted) return;

      final String summary =
          'Sinkronisasi selesai: ${result.syncedCount} terkirim, ${result.remainingCount} tersisa.';
      setState(() {
        _generalMessage = result.errors.isEmpty
            ? summary
            : '$summary\nCatatan: ${result.errors.join(" | ")}';
      });

      if (!silentSnackBar) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(summary)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canInteract = !_isSubmitting && !_isSyncing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Pengaduan'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan Antrean Offline',
            onPressed: canInteract ? () => _handleSyncPending() : null,
            icon: Badge(
              isLabelVisible: _pendingCount > 0,
              label: Text('$_pendingCount'),
              child: const Icon(Icons.sync),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_pendingCount > 0)
                Card(
                  color: Colors.amber.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_off, color: Colors.orange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ada $_pendingCount pengaduan di antrean offline.',
                          ),
                        ),
                        TextButton(
                          onPressed: canInteract
                              ? () => _handleSyncPending()
                              : null,
                          child: _isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Sync Sekarang'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_generalMessage != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_generalMessage!),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _facilityIdController,
                enabled: canInteract,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'ID Fasilitas',
                  hintText: 'Contoh: 1 atau 2',
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['facility_id'],
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'ID fasilitas wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Kategori',
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['category'],
                ),
                items: _categories
                    .map(
                      (cat) => DropdownMenuItem<String>(
                        value: cat,
                        child: Text(cat),
                      ),
                    )
                    .toList(),
                onChanged: canInteract
                    ? (val) {
                        if (val != null) {
                          setState(() {
                            _selectedCategory = val;
                            _fieldErrors.remove('category');
                          });
                        }
                      }
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                enabled: canInteract,
                decoration: InputDecoration(
                  labelText: 'Judul Pengaduan',
                  hintText: 'Contoh: AC Ruang Lab 2 Tidak Dingin',
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['title'],
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Judul pengaduan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                enabled: canInteract,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Deskripsi',
                  hintText: 'Jelaskan detail kondisi atau kendala...',
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['description'],
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Deskripsi wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: canInteract ? _pickPhoto : null,
                icon: const Icon(Icons.photo_camera),
                label: Text(
                  _photoPath == null
                      ? 'Pilih Foto Bukti (Opsional)'
                      : 'Ganti Foto Bukti',
                ),
              ),
              if (_fieldErrors['photo'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  _fieldErrors['photo']!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
              if (_photoPath != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(_photoPath!),
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: canInteract ? _submitComplaint : null,
                  child: _isSubmitting
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text('Mengirim...'),
                          ],
                        )
                      : const Text('Kirim Pengaduan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
