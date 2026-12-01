import 'package:flutter/material.dart';
import '../repositories/lapor_in_repository.dart';

class FacilityListPage extends StatefulWidget {
  const FacilityListPage({super.key});

  @override
  State<FacilityListPage> createState() => _FacilityListPageState();
}

class _FacilityListPageState extends State<FacilityListPage> {
  final LaporInRepository _repository = LaporInRepository();
  List<dynamic> _facilities = [];
  bool _isLoading = true;
  String? _error;
  DateTime? _lastCacheTime;

  @override
  void initState() {
    super.initState();
    _loadFacilities();
  }

  Future<void> _loadFacilities({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _repository.getFacilities(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _facilities = data;
        _lastCacheTime = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Fasilitas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadFacilities(forceRefresh: true),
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
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text('Gagal memuat: $_error'))
                : RefreshIndicator(
                    onRefresh: () => _loadFacilities(forceRefresh: true),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _facilities.length,
                      itemBuilder: (context, index) {
                        final item = _facilities[index] as Map<String, dynamic>;
                        final id = item['id']?.toString() ?? '-';
                        final name =
                            item['name']?.toString() ??
                            item['nama_fasilitas']?.toString() ??
                            'Fasilitas #$id';
                        final location =
                            item['location']?.toString() ??
                            item['lokasi']?.toString() ??
                            '';
                        final status = item['status']?.toString() ?? 'Tersedia';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(child: Text(id)),
                            title: Text(name),
                            subtitle: Text(
                              location.isEmpty ? 'ID: $id' : location,
                            ),
                            trailing: Chip(
                              label: Text(status),
                              backgroundColor: Colors.green.shade100,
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
