import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; 
import '../services/api_service.dart';

class RingkasanDashboardScreen extends StatefulWidget {
  const RingkasanDashboardScreen({super.key});

  @override
  State<RingkasanDashboardScreen> createState() => _RingkasanDashboardScreenState();
}

class _RingkasanDashboardScreenState extends State<RingkasanDashboardScreen> {
  bool _isLoading = true;
  int _omzet = 0;
  int _totalPesanan = 0;
  int _pesananAktif = 0;
  int _totalMenu = 0;
  
  // MENGGUNAKAN DATETIME RANGE UNTUK RENTANG TANGGAL
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now(),
    end: DateTime.now(),
  ); 
  List<dynamic> _riwayatTransaksi = [];

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  // MEMUNCULKAN KALENDER RENTANG TANGGAL
  Future<void> _pilihTanggal(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: _selectedDateRange,
      firstDate: DateTime(2023), 
      lastDate: DateTime.now(),  
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.deepOrange),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDateRange) {
      setState(() {
        _selectedDateRange = picked;
      });
      _fetchDashboardData(); 
    }
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // FORMAT DUA TANGGAL
      String startDate = DateFormat('yyyy-MM-dd').format(_selectedDateRange.start);
      String endDate = DateFormat('yyyy-MM-dd').format(_selectedDateRange.end);

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/dashboard?start_date=$startDate&end_date=$endDate'), 
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];
        setState(() {
          _omzet = int.tryParse(data['omzet'].toString()) ?? 0;
          _totalPesanan = int.tryParse(data['total_pesanan'].toString()) ?? 0;
          _pesananAktif = int.tryParse(data['pesanan_aktif'].toString()) ?? 0;
          _totalMenu = int.tryParse(data['total_menu'].toString()) ?? 0;
          _riwayatTransaksi = data['riwayat_transaksi'] ?? []; 
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  String formatRupiah(int number) {
    String str = number.toString();
    String result = '';
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      count++;
      result = str[i] + result;
      if (count % 3 == 0 && i != 0) result = '.$result';
    }
    return 'Rp $result';
  }

  Widget _buildModernCard(String title, String value, IconData icon, List<Color> gradientColors) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 2; 
    double childAspectRatio = 1.0;

    if (screenWidth >= 1100) {
      crossAxisCount = 4; 
      childAspectRatio = 1.2;
    } else if (screenWidth >= 700) {
      crossAxisCount = 3; 
      childAspectRatio = 1.1;
    }

    // LOGIKA TEKS INFO TANGGAL
    String startStr = DateFormat('dd MMM yyyy').format(_selectedDateRange.start);
    String endStr = DateFormat('dd MMM yyyy').format(_selectedDateRange.end);
    
    String textTanggal = startStr == endStr ? startStr : "$startStr - $endStr";
    
    if (_selectedDateRange.start.day == DateTime.now().day && 
        _selectedDateRange.start.month == DateTime.now().month && 
        startStr == endStr) {
      textTanggal = "Hari Ini";
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text('Dashboard', 
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w800, fontSize: 24)
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range_rounded, color: Colors.blueAccent),
            tooltip: 'Filter Tanggal',
            onPressed: () => _pilihTanggal(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.black87),
            onPressed: _fetchDashboardData,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.deepOrange))
          : RefreshIndicator(
              onRefresh: _fetchDashboardData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 1200), 
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Halo, Pemilik Warung! 👋",
                              style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
                            ),
                            Text(
                              "Data: $textTanggal",
                              style: const TextStyle(fontSize: 14, color: Colors.deepOrange, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: crossAxisCount, 
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                          childAspectRatio: childAspectRatio, 
                          children: [
                            _buildModernCard('Total Omzet', formatRupiah(_omzet), 
                                Icons.account_balance_wallet_rounded, [const Color(0xFF11998e), const Color(0xFF38ef7d)]),
                            _buildModernCard('Riwayat Pesanan', _totalPesanan.toString(), 
                                Icons.receipt_long_rounded, [const Color(0xFF4e54c8), const Color(0xFF8f94fb)]),
                            _buildModernCard('Pesanan Masuk', _pesananAktif.toString(), 
                                Icons.restaurant_rounded, [const Color(0xFFf093fb), const Color(0xFFf5576c)]),
                            _buildModernCard('Menu Produk', _totalMenu.toString(), 
                                Icons.fastfood_rounded, [const Color(0xFFf2994a), const Color(0xFFf2c94c)]),
                          ],
                        ),
                        
                        const SizedBox(height: 30),

                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))
                            ],
                          ),
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Color(0xFFFFF0E0),
                                radius: 25,
                                child: Icon(Icons.insights_rounded, color: Colors.deepOrange),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Analisis Cepat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text('Performa periode ini terpantau stabil. Pastikan stok bahan baku selalu aman.', 
                                      style: const TextStyle(color: Colors.grey, fontSize: 13)
                                    ),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),

                        const Text(
                          "Riwayat Pesanan Lunas",
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87),
                        ),
                        const SizedBox(height: 16),
                        
                        _riwayatTransaksi.isEmpty
                            ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(32),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: Colors.grey.shade200)
                                ),
                                child: Column(
                                  children: [
                                    Icon(Icons.history_toggle_off_rounded, size: 48, color: Colors.grey.shade400),
                                    const SizedBox(height: 12),
                                    Text('Belum ada transaksi lunas di hari ini.', style: TextStyle(color: Colors.grey.shade600)),
                                  ],
                                ),
                              )
                            // ===== PERBAIKAN TABEL RESPONSIF =====
                            : Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      // LayoutBuilder membaca lebar layar (constraints.maxWidth)
                                      return SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: ConstrainedBox(
                                          // Paksa tabel untuk membentang minimal selebar layar
                                          constraints: BoxConstraints(minWidth: constraints.maxWidth),
                                          child: DataTable(
                                            // Beri jarak antar kolom lebih lega jika di Web/Tablet
                                            columnSpacing: constraints.maxWidth > 800 ? 40 : 20,
                                            headingRowColor: MaterialStateProperty.resolveWith((states) => Colors.grey.shade100),
                                            dataRowMaxHeight: 65, 
                                            columns: const [
                                              DataColumn(label: Text('Pesanan', style: TextStyle(fontWeight: FontWeight.bold))),
                                              DataColumn(label: Text('Dipesan Oleh', style: TextStyle(fontWeight: FontWeight.bold))),
                                              DataColumn(label: Text('Menu', style: TextStyle(fontWeight: FontWeight.bold))),
                                              DataColumn(label: Text('Total Item', style: TextStyle(fontWeight: FontWeight.bold))),
                                              DataColumn(label: Text('Harga', style: TextStyle(fontWeight: FontWeight.bold))),
                                            ],
                                            rows: _riwayatTransaksi.map((item) {
                                              int hargaBulat = double.tryParse(item['total_harga'].toString())?.toInt() ?? 0;

                                              return DataRow(
                                                cells: [
                                                  DataCell(Text(item['id_pesanan'].toString(), style: const TextStyle(fontWeight: FontWeight.w600))),
                                                  DataCell(Text(item['nama_pelanggan'].toString())),
                                                  DataCell(
                                                    SizedBox(
                                                      // Lebar kolom menu dinamis: Panjang di Web, Pendek di HP
                                                      width: constraints.maxWidth > 800 ? 350 : 180, 
                                                      child: Text(item['menu'].toString(), overflow: TextOverflow.ellipsis)
                                                    )
                                                  ),
                                                  DataCell(Text(item['total_item'].toString())),
                                                  DataCell(Text(formatRupiah(hargaBulat), style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                                                ],
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      );
                                    }
                                  ),
                                ),
                              ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}