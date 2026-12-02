import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../repositories/lapor_in_repository.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';

class CreateComplaintScreen extends StatefulWidget {
  final LaporInRepository repository;
  final String? initialFacilityId;

  CreateComplaintScreen({
    super.key,
    LaporInRepository? repository,
    this.initialFacilityId,
  }) : repository = repository ?? LaporInRepository();

  @override
  State<CreateComplaintScreen> createState() => _CreateComplaintScreenState();
}

class _CreateComplaintScreenState extends State<CreateComplaintScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _facilityManualController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  late String _clientRef;
  String? _selectedFacilityId;
  String _selectedCategory = 'fasilitas';

  List<Map<String, dynamic>> _facilities = [];
  bool _loadingFacilities = true;

  XFile? _pickedFile;
  Uint8List? _photoBytes;
  bool _isSubmitting = false;
  bool _isSyncing = false;
  int _pendingCount = 0;
  String? _generalError;
  Map<String, String> _fieldErrors = {};

  static const List<Map<String, dynamic>> _categories = [
    {
      'value': 'fasilitas',
      'label': 'Fasilitas',
      'icon': Icons.meeting_room_outlined,
    },
    {
      'value': 'kebersihan',
      'label': 'Kebersihan',
      'icon': Icons.cleaning_services_outlined,
    },
    {'value': 'keamanan', 'label': 'Keamanan', 'icon': Icons.shield_outlined},
    {'value': 'akademik', 'label': 'Akademik', 'icon': Icons.school_outlined},
    {'value': 'lainnya', 'label': 'Lainnya', 'icon': Icons.more_horiz_rounded},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clientRef = widget.repository.generateClientRef();
    _selectedFacilityId = widget.initialFacilityId;
    if (widget.initialFacilityId != null) {
      _facilityManualController.text = widget.initialFacilityId!;
    }
    _loadFacilities();
    _refreshPendingCount();
    _autoSyncIfNeeded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _facilityManualController.dispose();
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

  bool get _isSelectedFacilityVital {
    if (_selectedFacilityId == null) return false;
    for (final fac in _facilities) {
      if (fac['id']?.toString() == _selectedFacilityId) {
        return fac['is_vital'] == true;
      }
    }
    return false;
  }

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '0 KB';
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(0)} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _loadFacilities() async {
    setState(() => _loadingFacilities = true);
    try {
      final list = await widget.repository.getFacilities();
      if (!mounted) return;
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _facilities = parsed;
        if (_selectedFacilityId != null &&
            !parsed.any((f) => f['id']?.toString() == _selectedFacilityId)) {
          _selectedFacilityId = null;
        }
        if (_selectedFacilityId == null && parsed.isNotEmpty) {
          _selectedFacilityId = parsed.first['id']?.toString();
        }
        _loadingFacilities = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingFacilities = false);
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
    setState(() => _pendingCount = pending.length);
  }

  /// Langsung membuka file picker / galeri tanpa menampilkan bottom sheet.
  Future<void> _pickPhoto() async {
    if (_isSubmitting) return;
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked == null) return;

    final Uint8List bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedFile = picked;
      _photoBytes = bytes;
      _fieldErrors.remove('photo');
    });
  }

  Map<String, String> _parse422Errors(Map<String, List<String>>? rawErrors) {
    final Map<String, String> parsed = {};
    if (rawErrors != null) {
      rawErrors.forEach((key, value) {
        if (value.isNotEmpty) {
          parsed[key] = value.first;
        }
      });
    }
    return parsed;
  }

  Future<void> _submitComplaint() async {
    if (_isSubmitting) return;

    setState(() {
      _fieldErrors = {};
      _generalError = null;
    });

    final bool isValidForm = _formKey.currentState?.validate() ?? false;
    final bool hasPhoto = _photoBytes != null && _photoBytes!.isNotEmpty;
    if (!hasPhoto) {
      setState(() {
        _fieldErrors['photo'] =
            'Foto bukti kondisi fasilitas wajib dilampirkan.';
      });
    }
    if (!isValidForm || !hasPhoto) return;

    final String facilityId = _facilities.isNotEmpty
        ? (_selectedFacilityId ?? '').trim()
        : _facilityManualController.text.trim();
    if (facilityId.isEmpty) {
      setState(() {
        _fieldErrors['facility_id'] = 'Pilih fasilitas kampus terlebih dahulu.';
      });
      return;
    }

    final String category = _selectedCategory;
    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();
    final Uint8List photoBytes = _photoBytes!;
    final String photoName = _pickedFile?.name ?? 'complaint_photo.jpg';

    setState(() => _isSubmitting = true);

    try {
      await widget.repository.createComplaint(
        clientRef: _clientRef,
        facilityId: facilityId,
        category: category,
        title: title,
        description: description,
        photoBytes: photoBytes,
        photoName: photoName,
      );

      if (!mounted) return;
      _clientRef = widget.repository.generateClientRef();
      AppSnackbar.show(
        context,
        'Pengaduan berhasil dikirim ke tim Sarpras.',
        isSuccess: true,
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 422) {
        final parsed = _parse422Errors(e.fieldErrors);
        setState(() {
          _fieldErrors = parsed;
          _generalError = parsed.isEmpty
              ? e.message
              : 'Periksa kembali isian form yang ditandai merah.';
        });
      } else if (e.statusCode == 409) {
        _clientRef = widget.repository.generateClientRef();
        AppSnackbar.show(
          context,
          'Pengaduan ini sudah tercatat sebelumnya.',
          isSuccess: true,
        );
        Navigator.of(context).pop(true);
      } else if (e.statusCode == 401 || e.statusCode == 403) {
        setState(() => _generalError = e.message);
        AppSnackbar.show(context, e.message, isError: true);
      } else {
        await _saveToOfflineQueue(
          facilityId: facilityId,
          category: category,
          title: title,
          description: description,
          photoBytes: photoBytes,
          photoName: photoName,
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
        photoBytes: photoBytes,
        photoName: photoName,
        reason: e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _saveToOfflineQueue({
    required String facilityId,
    required String category,
    required String title,
    required String description,
    required Uint8List photoBytes,
    required String photoName,
    required String reason,
  }) async {
    final savedItem = await widget.repository.enqueueComplaint(
      clientRef: _clientRef,
      facilityId: facilityId,
      category: category,
      title: title,
      description: description,
      photoBytes: photoBytes,
      photoName: photoName,
    );
    _clientRef = widget.repository.generateClientRef();

    await _refreshPendingCount();
    if (!mounted) return;

    AppSnackbar.show(
      context,
      'Koneksi bermasalah. Laporan disimpan ke antrean (${savedItem.clientRef.substring(0, 8)}).',
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _handleSyncPending({bool silentSnackBar = false}) async {
    if (_isSyncing || _isSubmitting) return;

    setState(() {
      _isSyncing = true;
      _generalError = null;
    });

    try {
      final result = await widget.repository.syncPending();
      await _refreshPendingCount();
      if (!mounted) return;

      final String summary =
          'Sinkronisasi selesai: ${result.syncedCount} terkirim, ${result.remainingCount} tersisa.';
      if (result.errors.isNotEmpty) {
        setState(
          () => _generalError = '$summary (${result.errors.join(" | ")})',
        );
      }

      if (!silentSnackBar) {
        AppSnackbar.show(
          context,
          summary,
          isSuccess: result.errors.isEmpty,
          isError: result.errors.isNotEmpty,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canInteract = !_isSubmitting && !_isSyncing;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Buat Pengaduan'),
        actions: [
          if (_pendingCount > 0)
            IconButton(
              tooltip: 'Sinkronkan Antrean Offline',
              onPressed: canInteract ? () => _handleSyncPending() : null,
              icon: Badge(
                label: Text('$_pendingCount'),
                child: const Icon(Icons.sync_rounded),
              ),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_pendingCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.amberBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.amberBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: AppColors.amberText,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ada $_pendingCount pengaduan di antrean offline.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberText,
                              ),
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
                                : const Text('Sync'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_generalError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.roseBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.roseBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.roseText,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _generalError!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.roseText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  _sectionCard(
                    title: '1. Lokasi & Kategori',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_loadingFacilities)
                          const ShimmerBlock(height: 54, radius: 14)
                        else if (_facilities.isNotEmpty)
                          DropdownButtonFormField<String>(
                            initialValue: _selectedFacilityId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Lokasi Gedung & Ruangan',
                              prefixIcon: const Icon(
                                Icons.apartment_rounded,
                                size: 20,
                                color: AppColors.inkMuted,
                              ),
                              errorText: _fieldErrors['facility_id'],
                            ),
                            items: _facilities.map((fac) {
                              final id = fac['id']?.toString() ?? '';
                              final code = fac['code']?.toString() ?? '';
                              final name =
                                  fac['name']?.toString() ?? 'Fasilitas #$id';
                              final isVital = fac['is_vital'] == true;
                              final label = code.isNotEmpty
                                  ? '$code • $name'
                                  : name;
                              return DropdownMenuItem<String>(
                                value: id,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        label,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (isVital)
                                      Container(
                                        margin: const EdgeInsets.only(left: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.coralSoft,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: AppColors.coralBorder,
                                          ),
                                        ),
                                        child: const Text(
                                          'VITAL',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.coral,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: canInteract
                                ? (val) {
                                    setState(() {
                                      _selectedFacilityId = val;
                                      _fieldErrors.remove('facility_id');
                                    });
                                  }
                                : null,
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Fasilitas kampus wajib dipilih';
                              }
                              return null;
                            },
                          )
                        else
                          TextFormField(
                            controller: _facilityManualController,
                            enabled: canInteract,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'ID Fasilitas',
                              hintText: 'Contoh: 1 atau 2',
                              prefixIcon: const Icon(Icons.apartment_rounded),
                              errorText: _fieldErrors['facility_id'],
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'ID fasilitas wajib diisi';
                              }
                              return null;
                            },
                          ),
                        const SizedBox(height: 16),
                        const Text(
                          'Kategori Masalah',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _categories.map((cat) {
                            final value = cat['value'] as String;
                            final label = cat['label'] as String;
                            final icon = cat['icon'] as IconData;
                            final isSelected = _selectedCategory == value;
                            return ChoiceChip(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    icon,
                                    size: 15,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.inkSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(label),
                                ],
                              ),
                              selected: isSelected,
                              showCheckmark: false,
                              onSelected: canInteract
                                  ? (_) {
                                      setState(() {
                                        _selectedCategory = value;
                                        _fieldErrors.remove('category');
                                      });
                                    }
                                  : null,
                              selectedColor: AppColors.obsidian,
                              backgroundColor: AppColors.surfaceSubtle,
                              labelStyle: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.inkSecondary,
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.obsidian
                                    : AppColors.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            );
                          }).toList(),
                        ),
                        if (_fieldErrors['category'] != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _fieldErrors['category']!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.roseText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _sectionCard(
                    title: '2. Detail Kerusakan / Kendala',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _titleController,
                          enabled: canInteract,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Judul Keluhan',
                            hintText: 'Contoh: AC Ruang Kuliah 204 Mati',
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
                            labelText: 'Deskripsi Kerusakan',
                            hintText:
                                'Jelaskan detail kerusakan, lokasi spesifik di ruangan, dan dampaknya...',
                            alignLabelWithHint: true,
                            errorText: _fieldErrors['description'],
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Deskripsi wajib diisi';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _sectionCard(
                    title: '3. Foto Bukti (Wajib)',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_photoBytes == null)
                          Material(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: canInteract ? _pickPhoto : null,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 26,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _fieldErrors['photo'] != null
                                        ? AppColors.roseText
                                        : AppColors.borderStrong,
                                    width: 1.3,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: AppColors.cobaltSoft,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: AppColors.cobalt,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Unggah Foto Bukti Kondisi',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Klik untuk memilih foto dari perangkat',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Maks. 2 MB (JPG / PNG)',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.inkPlaceholder,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Image.memory(
                                      _photoBytes!,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 16,
                                      color: AppColors.emeraldText,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _pickedFile?.name ??
                                                'foto_bukti.jpg',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                          Text(
                                            '${_formatFileSize(_photoBytes!.length)} • Maks. 2 MB (JPG/PNG)',
                                            style: AppTheme.tabularNumber
                                                .copyWith(
                                                  fontSize: 11,
                                                  color: AppColors.inkMuted,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: canInteract
                                          ? _pickPhoto
                                          : null,
                                      icon: const Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 17,
                                      ),
                                      label: const Text('Ganti'),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus foto',
                                      onPressed: canInteract
                                          ? () {
                                              setState(() {
                                                _pickedFile = null;
                                                _photoBytes = null;
                                              });
                                            }
                                          : null,
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.roseText,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        if (_fieldErrors['photo'] != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _fieldErrors['photo']!,
                            style: const TextStyle(
                              color: AppColors.roseText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _isSelectedFacilityVital
                          ? AppColors.coralSoft
                          : AppColors.cobaltSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isSelectedFacilityVital
                            ? AppColors.coralBorder
                            : AppColors.cobaltBorder,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_rounded,
                          size: 18,
                          color: _isSelectedFacilityVital
                              ? AppColors.coral
                              : AppColors.cobalt,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _isSelectedFacilityVital
                                ? 'Fasilitas terpilih berstatus Vital. Sistem otomatis menetapkan Prioritas Tinggi untuk penanganan lebih cepat.'
                                : 'Sistem otomatis menetapkan Prioritas Tinggi untuk fasilitas vital seperti ruang kuliah atau laboratorium.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: _isSelectedFacilityVital
                                  ? AppColors.coralDark
                                  : AppColors.cobaltDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cobalt,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: canInteract ? _submitComplaint : null,
                    child: _isSubmitting
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Mengirim Laporan...'),
                            ],
                          )
                        : const Text('Kirim Pengaduan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
