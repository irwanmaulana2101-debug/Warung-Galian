import 'package:flutter/material.dart';
import '../services/api_service.dart';

class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen> {
  List<dynamic> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPesanan();
  }

  Future<void> _fetchPesanan() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getActiveOrders();
      setState(() {
        _orders = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menarik data pesanan.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _ubahStatus(int idPesanan, String statusBaru) async {
    final success = await ApiService.updateOrderStatus(idPesanan, statusBaru);
    if (success) {
      _fetchPesanan();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status diubah ke $statusBaru'), backgroundColor: Colors.green),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending': return Colors.red;
      case 'Sedang Dimasak': return Colors.orange;
      case 'Siap Saji': return Colors.green;
      default: return Colors.grey;
    }
  }

  // FUNGSI MEMUNCULKAN STRUK
  void _tampilkanStruk(dynamic order) {
    final detailPesanans = order['detail_pesanans'] as List? ?? [];
    final totalHarga = order['total_harga'];
    final nomorMeja = order['meja'] != null ? order['meja']['nomor_meja'] : 'Meja ID: ${order['id_meja']}';
    
    // === MENGAMBIL DATA NAMA PEMBELI ===
    final namaPembeli = order['nama_pelanggan'] ?? 'Pelanggan';
    
    final waktuMentah = order['waktu_pesan'].toString();
    final waktuFormat = waktuMentah.length > 16 ? waktuMentah.substring(0, 16) : waktuMentah;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
          backgroundColor: Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    'WARUNG GALIAN\nMasakan Nikmat, Harga Bersahabat',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('--------------------------------', maxLines: 1, style: TextStyle(fontFamily: 'monospace', letterSpacing: 2)),
                Text('Waktu : $waktuFormat', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                Text('Lokasi: $nomorMeja', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                // === MENAMPILKAN NAMA PEMBELI DI STRUK ===
                Text('Nama  : $namaPembeli', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')), 
                Text('Order : #${order['id_pesanan']}', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                const Text('--------------------------------', maxLines: 1, style: TextStyle(fontFamily: 'monospace', letterSpacing: 2)),
                const SizedBox(height: 8),
                
                ...detailPesanans.map((item) {
                  final namaMenu = item['menu']['nama_menu'];
                  final qty = item['jumlah'];
                  final subtotal = item['subtotal'];
                  final levelPedas = item['level_pedas'] != null ? "\n  > ${item['level_pedas']}" : "";
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$namaMenu$levelPedas', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('  $qty x', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                            Text('Rp $subtotal', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
                
                const Text('--------------------------------', maxLines: 1, style: TextStyle(fontFamily: 'monospace', letterSpacing: 2)),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('TOTAL:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                    Text('Rp $totalHarga', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                const Center(
                  child: Text(
                    'Terima Kasih Atas Kunjungan Anda\nSilakan Datang Kembali',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  ),
                ),
                const SizedBox(height: 24),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Simulasi: Mencetak struk ke Printer Bluetooth... 🖨️'), 
                          backgroundColor: Colors.blue
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[800],
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.print, color: Colors.white, size: 18),
                    label: const Text('Cetak via Bluetooth', style: TextStyle(color: Colors.white)),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pantauan Pesanan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchPesanan,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? const Center(child: Text('Tidak ada pesanan aktif saat ini.', style: TextStyle(fontSize: 16, color: Colors.grey)))
              : RefreshIndicator(
                  onRefresh: _fetchPesanan,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final order = _orders[index];
                      final nomorMeja = order['meja'] != null ? order['meja']['nomor_meja'] : 'Meja ID: ${order['id_meja']}';
                      final status = order['status_pesanan'];
                      
                      // === MENGAMBIL DATA NAMA PEMBELI UNTUK CARD ===
                      final namaPembeli = order['nama_pelanggan'] ?? 'Pelanggan';

                      return Card(
                        elevation: 3,
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // KONTROL HEADER CARD: NAMA MEJA & NAMA PEMBELI ADA DI SINI
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // === MENAMPILKAN MEJA + NAMA PEMBELI ===
                                  Expanded(
                                    child: Text(
                                      '$nomorMeja - $namaPembeli', 
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis, // Agar tidak error jika nama terlalu panjang
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      // === INI TOMBOL PRINTERNYA ===
                                      IconButton(
                                        icon: const Icon(Icons.print, color: Colors.blueGrey),
                                        tooltip: 'Cetak Struk',
                                        onPressed: () => _tampilkanStruk(order),
                                      ),
                                      const SizedBox(width: 4),
                                      // === INI BADGE STATUS ===
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _getStatusColor(status),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          status,
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Divider(height: 16, thickness: 1),
                              
                              const Text('Detail Pesanan:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                              const SizedBox(height: 8),
                              
                              order['detail_pesanans'] != null 
                              ? Column(
                                  children: (order['detail_pesanans'] as List).map<Widget>((item) {
                                    return Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('• ${item['jumlah']}x ', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Expanded(
                                          child: Text(
                                            '${item['menu']['nama_menu']} ${item['level_pedas'] != null ? "(${item['level_pedas']})" : ""}'
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                )
                              : const Text('Menunggu data item...', style: TextStyle(fontStyle: FontStyle.italic)),
                              
                              const SizedBox(height: 16),
                              
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (status == 'Pending')
                                    ElevatedButton(
                                      onPressed: () => _ubahStatus(order['id_pesanan'], 'Sedang Dimasak'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                                      child: const Text('Masak Sekarang', style: TextStyle(color: Colors.white)),
                                    ),
                                  if (status == 'Sedang Dimasak')
                                    ElevatedButton(
                                      onPressed: () => _ubahStatus(order['id_pesanan'], 'Siap Saji'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                      child: const Text('Selesai Dimasak', style: TextStyle(color: Colors.white)),
                                    ),
                                  if (status == 'Siap Saji')
                                    ElevatedButton(
                                      onPressed: () => _ubahStatus(order['id_pesanan'], 'Lunas'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                                      child: const Text('Bayar & Selesai (Lunas)', style: TextStyle(color: Colors.white)),
                                    ),
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}