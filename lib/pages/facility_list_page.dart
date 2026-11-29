import 'package:flutter/material.dart';

class FacilityListPage extends StatefulWidget {
  const FacilityListPage({super.key});

  @override
  State<FacilityListPage> createState() => _FacilityListPageState();
}

class _FacilityListPageState extends State<FacilityListPage> {
  final bool _isOffline = false;
  DateTime? _lastCacheTime = DateTime.now();

  final List<Map<String, String>> _facilities = [
    {'name': 'Ruang Pelayanan', 'location': 'Lantai 1', 'status': 'Tersedia'},
    {'name': 'Ruang Pengaduan', 'location': 'Lantai 1', 'status': 'Tersedia'},
    {
      'name': 'Ruang Administrasi',
      'location': 'Lantai 2',
      'status': 'Tersedia',
    },
  ];

  Future<void> _refreshFacilities() async {
    // Sementara menggunakan simulasi refresh.
    // Nanti diganti dengan pengambilan data dari API.
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    setState(() {
      _lastCacheTime = DateTime.now();
    });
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
      appBar: AppBar(title: const Text('Daftar Fasilitas')),
      body: Column(
        children: [
          if (_isOffline)
            Container(
              width: double.infinity,
              color: Colors.orange.shade100,
              padding: const EdgeInsets.all(12),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off, color: Colors.deepOrange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mode offline - menampilkan data tersimpan',
                      style: TextStyle(color: Colors.deepOrange),
                    ),
                  ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.access_time, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Terakhir disimpan: '
                    '${_formatCacheTime(_lastCacheTime)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshFacilities,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _facilities.length,
                itemBuilder: (context, index) {
                  final facility = _facilities[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.business_outlined),
                      ),
                      title: Text(facility['name']!),
                      subtitle: Text(facility['location']!),
                      trailing: Chip(
                        label: Text(facility['status']!),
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
