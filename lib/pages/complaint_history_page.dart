import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/lapor_in_repository.dart';

class ComplaintHistoryPage extends StatefulWidget {
  const ComplaintHistoryPage({super.key});

  @override
  State<ComplaintHistoryPage> createState() => ComplaintHistoryPageState();
}

class ComplaintHistoryPageState extends State<ComplaintHistoryPage> {
  static const String _cacheKey = 'lapor_in_cache_my_complaints';

  final LaporInRepository _repository = LaporInRepository();
  List<dynamic> _complaints = [];
  bool _isLoading = true;
  String? _error;
  DateTime? _lastCacheTime;

  @override
  void initState() {
    super.initState();
    loadComplaints();
  }

  Future<void> _loadFromLocalCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List && mounted) {
        setState(() {
          _complaints = decoded;
        });
      }
    }
  }

  Future<void> loadComplaints({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    await _loadFromLocalCache();

    try {
      final data = await _repository.getMyComplaints(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _complaints = data;
        _lastCacheTime = DateTime.now();
        _error = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _complaints.isEmpty
            ? 'Gagal memuat riwayat dari server: $e'
            : 'Endpoint riwayat server masih bermasalah (500), menampilkan data tersimpan di perangkat.';
        _isLoading = false;
      });
    }
  }

  String _formatCacheTime(DateTime? time) {
    if (time == null) return 'Belum tersedia';
    final date = time.day.toString().padLeft(2, '0');
    final month = time.month.toString().padLeft(2, '0');
    final year = time.year;
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$date/$month/$year pukul $hour:$minute';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pengaduan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => loadComplaints(forceRefresh: true),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.access_time, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Terakhir disimpan: ${_formatCacheTime(_lastCacheTime)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_error!, style: const TextStyle(fontSize: 12)),
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _complaints.isEmpty
                ? const Center(child: Text('Belum ada pengaduan.'))
                : RefreshIndicator(
                    onRefresh: () => loadComplaints(forceRefresh: true),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _complaints.length,
                      itemBuilder: (context, index) {
                        final item = _complaints[index] as Map<String, dynamic>;
                        final title =
                            item['title']?.toString() ??
                            item['judul']?.toString() ??
                            'Tanpa Judul';
                        final date = item['created_at']?.toString() ?? '-';
                        final status = item['status']?.toString() ?? 'Menunggu';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.assignment_outlined),
                            ),
                            title: Text(title),
                            subtitle: Text('Tanggal: $date'),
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
