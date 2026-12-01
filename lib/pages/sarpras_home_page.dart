import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import 'login_page.dart';

class SarprasHomePage extends StatefulWidget {
  final Future<void> Function()? onLogout;

  const SarprasHomePage({super.key, this.onLogout});

  @override
  State<SarprasHomePage> createState() => _SarprasHomePageState();
}

class _SarprasHomePageState extends State<SarprasHomePage> {
  final LaporInRepository _repository = LaporInRepository();

  List<dynamic> _complaints = [];
  bool _isLoading = true;
  bool _isLoggingOut = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAllComplaints();
  }

  Future<void> _loadAllComplaints({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _repository.getAllComplaints(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _complaints = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat pengaduan masuk: $e';
        _isLoading = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'resolved':
        return Colors.green;
      case 'diproses':
      case 'in_progress':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  String _normalizeStatusValue(String status) {
    switch (status.toLowerCase()) {
      case 'diproses':
      case 'in_progress':
        return 'in_progress';
      case 'selesai':
      case 'resolved':
        return 'resolved';
      default:
        return 'pending';
    }
  }

  Future<void> _openUpdateStatusDialog(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;

    String selectedStatus = _normalizeStatusValue(
      item['status']?.toString() ?? 'pending',
    );
    final noteController = TextEditingController();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tindak Lanjut Pengaduan'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(labelText: 'Status Baru'),
                    items: const [
                      DropdownMenuItem(
                        value: 'pending',
                        child: Text('Menunggu (pending)'),
                      ),
                      DropdownMenuItem(
                        value: 'in_progress',
                        child: Text('Diproses (in_progress)'),
                      ),
                      DropdownMenuItem(
                        value: 'resolved',
                        child: Text('Selesai (resolved)'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedStatus = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Sarpras (opsional)',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      try {
        await _repository.updateComplaintStatus(
          complaintId: id,
          status: selectedStatus,
          note: noteController.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status pengaduan berhasil diperbarui.'),
          ),
        );
        await _loadAllComplaints(forceRefresh: true);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal update status: $e')));
      }
    }

    noteController.dispose();
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun Sarpras'),
        content: const Text('Yakin ingin logout dari panel Sarpras?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isLoggingOut = true);

    if (widget.onLogout != null) {
      try {
        await widget.onLogout!();
      } finally {
        if (mounted) setState(() => _isLoggingOut = false);
      }
      return;
    }

    await _repository.logout();
    if (!mounted) return;
    setState(() => _isLoggingOut = false);

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF11152F),
        foregroundColor: Colors.white,
        title: const Text('LAPOR-IN • Panel Sarpras'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadAllComplaints(forceRefresh: true),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _handleLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFFF2FAF8),
            child: Row(
              children: [
                const Icon(Icons.admin_panel_settings_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daftar Semua Pengaduan Masuk (${_complaints.length} tiket) — Ketuk laporan untuk ubah status',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
                  )
                : _complaints.isEmpty
                ? const Center(child: Text('Belum ada pengaduan masuk.'))
                : RefreshIndicator(
                    onRefresh: () => _loadAllComplaints(forceRefresh: true),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _complaints.length,
                      itemBuilder: (context, index) {
                        final item = _complaints[index] as Map<String, dynamic>;
                        final title =
                            item['title']?.toString() ??
                            item['judul']?.toString() ??
                            'Tanpa Judul';
                        final category = item['category']?.toString() ?? '-';
                        final status = item['status']?.toString() ?? 'pending';
                        final date = item['created_at']?.toString() ?? '-';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.build_outlined),
                            ),
                            title: Text(title),
                            subtitle: Text('Kategori: $category • $date'),
                            trailing: Chip(
                              label: Text(status),
                              labelStyle: TextStyle(
                                color: _statusColor(status),
                                fontSize: 12,
                              ),
                              backgroundColor: _statusColor(
                                status,
                              ).withAlpha(30),
                            ),
                            onTap: () => _openUpdateStatusDialog(item),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
