import 'dart:async'; // Tambahan untuk fitur Timer berjalan di latar belakang
import 'package:flutter/material.dart';
import 'manajemen_meja_screen.dart';
import 'pesanan_screen.dart';
import 'manajemen_menu_screen.dart';
import 'ringkasan_dashboard_screen.dart';
import '../services/api_service.dart'; // Tambahan untuk memanggil API

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;
  
  // Variabel untuk menyimpan jumlah pesanan aktif di dapur
  int _jumlahPesananAktif = 0; 
  Timer? _timer;

  final List<Widget> _pages = [
    const RingkasanDashboardScreen(), 
    const PesananScreen(),
    const ManajemenMenuScreen(),
    const ManajemenMejaScreen(), 
  ];

  @override
  void initState() {
    super.initState();
    _fetchNotifikasi(); // Tarik data pertama kali saat aplikasi dibuka
    
    // Sistem Polling: Cek pesanan baru secara diam-diam setiap 10 detik
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _fetchNotifikasi();
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // Wajib dihentikan saat keluar layar agar memori tidak bocor
    super.dispose();
  }

  // Fungsi untuk menarik jumlah pesanan aktif dari API Service
  Future<void> _fetchNotifikasi() async {
    try {
      final activeOrders = await ApiService.getActiveOrders();
      if (mounted) {
        setState(() {
          // Hitung berapa banyak pesanan yang ditarik (belum Lunas)
          _jumlahPesananAktif = activeOrders.length; 
        });
      }
    } catch (e) {
      // Abaikan error agar layar tidak terganggu jika Wi-Fi putus sesaat
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    
    // Segarkan ulang notifikasi setiap kali pengguna mengeklik sembarang tab
    _fetchNotifikasi();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.deepOrange,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed, 
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dasbor'),
          
          // ===== TAB PESANAN DENGAN BADGE (ANGKA MERAH) =====
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: _jumlahPesananAktif > 0, // Sembunyikan jika angka 0
              label: Text(
                _jumlahPesananAktif.toString(), 
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
              ),
              backgroundColor: Colors.red,
              child: const Icon(Icons.receipt_long),
            ),
            label: 'Pesanan',
          ),
          
          const BottomNavigationBarItem(icon: Icon(Icons.fastfood), label: 'Menu'),
          const BottomNavigationBarItem(icon: Icon(Icons.table_restaurant), label: 'Meja & QR'),
        ],
      ),
    );
  }
}