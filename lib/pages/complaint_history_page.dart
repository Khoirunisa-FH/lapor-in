import 'package:flutter/material.dart';

class ComplaintHistoryPage extends StatefulWidget {
  const ComplaintHistoryPage({super.key});

  @override
  State<ComplaintHistoryPage> createState() => _ComplaintHistoryPageState();
}

class _ComplaintHistoryPageState extends State<ComplaintHistoryPage> {
  final bool _isOffline = false;
  DateTime? _lastCacheTime = DateTime.now();

  final List<Map<String, String>> _complaints = [
    {
      'title': 'Fasilitas toilet rusak',
      'date': '28/11/2026',
      'status': 'Diproses',
    },
    {
      'title': 'Lampu ruang kelas mati',
      'date': '27/11/2026',
      'status': 'Selesai',
    },
    {
      'title': 'Kebersihan lingkungan',
      'date': '25/11/2026',
      'status': 'Menunggu',
    },
  ];

  Future<void> _refreshComplaints() async {
    // Sementara menggunakan simulasi refresh.
    // Nantinya diganti dengan pengambilan data dari API.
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

  Color _statusColor(String status) {
    switch (status) {
      case 'Selesai':
        return Colors.green;
      case 'Diproses':
        return Colors.orange;
      case 'Menunggu':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Pengaduan')),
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
              onRefresh: _refreshComplaints,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _complaints.length,
                itemBuilder: (context, index) {
                  final complaint = _complaints[index];
                  final status = complaint['status']!;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.assignment_outlined),
                      ),
                      title: Text(complaint['title']!),
                      subtitle: Text('Tanggal: ${complaint['date']}'),
                      trailing: Chip(
                        label: Text(status),
                        labelStyle: TextStyle(
                          color: _statusColor(status),
                          fontSize: 12,
                        ),
                        backgroundColor: _statusColor(status).withAlpha(30),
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
