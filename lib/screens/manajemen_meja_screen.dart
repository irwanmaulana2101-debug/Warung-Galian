import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/api_service.dart';

class ManajemenMejaScreen extends StatefulWidget {
  const ManajemenMejaScreen({super.key});

  @override
  State<ManajemenMejaScreen> createState() => _ManajemenMejaScreenState();
}

class _ManajemenMejaScreenState extends State<ManajemenMejaScreen> {
  List<dynamic> _mejas = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMejas();
  }

  Future<void> _fetchMejas() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/mejas'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _mejas = data['data'] ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _simpanMeja(String nomorMeja) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/mejas'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'nomor_meja': nomorMeja}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _fetchMejas();
        if (mounted) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meja berhasil ditambahkan'), backgroundColor: Colors.green),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal: ${jsonDecode(response.body)['message'] ?? response.body}'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error jaringan'), backgroundColor: Colors.red));
    }
  }

  Future<void> _hapusMeja(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.delete(
      Uri.parse('${ApiService.baseUrl}/mejas/$id'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      _fetchMejas();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Meja dihapus'), backgroundColor: Colors.red),
      );
    }
  }

  void _tampilkanFormMeja() {
    final nomorController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tambah Meja Baru'),
          content: TextField(
            controller: nomorController,
            decoration: const InputDecoration(
              labelText: 'Nomor/Nama Meja',
              hintText: 'Contoh: Meja 6',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => _simpanMeja(nomorController.text),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
              child: const Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _tampilkanQRCode(dynamic meja) {
    // KODE YANG SUDAH DIPERBAIKI: Menambahkan port :8000
    // Pastikan IP 192.168.1.2 ini memang IP laptop Anda saat ini
    final String urlWebPelanggan = 'http://192.168.1.9:8000/pesan/${meja['id_meja']}';

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: const Color(0xFFF6E8E3), 
          child: Container(
            width: 350, 
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'QR Code - ${meja['nomor_meja']}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.all(Radius.circular(4)), 
                  ),
                  child: QrImageView(
                    data: urlWebPelanggan,
                    version: QrVersions.auto,
                    size: 200.0,
                    foregroundColor: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Silakan cetak dan tempelkan\nQR Code ini di atas meja.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Tutup', style: TextStyle(color: Colors.redAccent, fontSize: 16)),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Mempersiapkan dokumen untuk dicetak...')),
                        );
                      },
                      icon: const Icon(Icons.print, color: Colors.white, size: 20),
                      label: const Text('Cetak', style: TextStyle(color: Colors.white, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  ],
                ),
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
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Manajemen Meja & QR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color.fromARGB(255, 81, 65, 60),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            onPressed: _tampilkanFormMeja,
            tooltip: 'Tambah Meja',
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchMejas,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _mejas.length,
                itemBuilder: (context, index) {
                  final meja = _mejas[index];
                  
                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 12),
                    color: const Color(0xFFFFF6F2), 
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade300, width: 1),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: ListTile(
                        leading: const CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.orangeAccent,
                          child: Icon(Icons.table_restaurant, color: Colors.white),
                        ),
                        title: Text(
                          meja['nomor_meja'],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: const Text('Status: Aktif', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _tampilkanQRCode(meja),
                              icon: const Icon(Icons.qr_code, color: Colors.white, size: 16),
                              label: const Text('Lihat QR', style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4285F4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22),
                              tooltip: 'Hapus Meja',
                              onPressed: () => showDialog(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Hapus Meja?'),
                                  content: Text('Yakin ingin menghapus ${meja['nomor_meja']}?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
                                    TextButton(
                                      onPressed: () { 
                                        Navigator.pop(c); 
                                        _hapusMeja(meja['id_meja'].toString()); 
                                      }, 
                                      child: const Text('Hapus', style: TextStyle(color: Colors.red))
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _tampilkanFormMeja,
        backgroundColor: Colors.deepOrange,
        tooltip: 'Tambah Meja',
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}