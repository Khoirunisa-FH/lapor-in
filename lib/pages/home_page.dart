import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../screens/create_complaint_screen.dart';
import 'complaint_history_page.dart';
import 'facility_list_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  final Future<void> Function()? onLogout;

  const HomePage({super.key, this.onLogout});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  bool _isLoggingOut = false;

  final LaporInRepository _repository = LaporInRepository();
  final GlobalKey<ComplaintHistoryPageState> _historyKey =
      GlobalKey<ComplaintHistoryPageState>();

  late final List<Widget> _pages = [
    const FacilityListPage(),
    ComplaintHistoryPage(key: _historyKey),
  ];

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Yakin ingin logout dari sesi aplikasi?'),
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

    setState(() {
      _isLoggingOut = true;
    });

    if (widget.onLogout != null) {
      try {
        await widget.onLogout!();
      } finally {
        if (mounted) {
          setState(() {
            _isLoggingOut = false;
          });
        }
      }
      return;
    }

    await _repository.logout();

    if (!mounted) return;
    setState(() {
      _isLoggingOut = false;
    });

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LAPOR-IN'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _handleLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => CreateComplaintScreen()));
          if (!mounted) return;
          setState(() {
            _selectedIndex = 1;
          });
          _historyKey.currentState?.loadComplaints(forceRefresh: true);
        },
        icon: const Icon(Icons.add),
        label: const Text('Buat Pengaduan'),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
          if (index == 1) {
            _historyKey.currentState?.loadComplaints(forceRefresh: true);
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.business_outlined),
            label: 'Fasilitas',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        ],
      ),
    );
  }
}
