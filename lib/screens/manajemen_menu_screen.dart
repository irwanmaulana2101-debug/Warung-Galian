import 'dart:convert';
import 'dart:typed_data'; // <-- TAMBAHAN BARU UNTUK BACA BYTES DI WEB
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class ManajemenMenuScreen extends StatefulWidget {
  const ManajemenMenuScreen({super.key});

  @override
  State<ManajemenMenuScreen> createState() => _ManajemenMenuScreenState();
}

class _ManajemenMenuScreenState extends State<ManajemenMenuScreen> {
  List<dynamic> _menus = [];
  bool _isLoading = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchMenus();
  }

  Future<void> _fetchMenus() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('${ApiService.baseUrl}/menu'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _menus = data['data'] ?? data; 
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // UPDATE: Fungsi simpan menu disesuaikan agar menerima File Bytes untuk dukungan Web
  Future<void> _simpanMenu(String id, String nama, String harga, String kategori, String stok, Uint8List? imageBytes, String? fileName) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final isEdit = id.isNotEmpty;

    final url = isEdit 
        ? Uri.parse('${ApiService.baseUrl}/menus/$id')
        : Uri.parse('${ApiService.baseUrl}/menus');

    var request = http.MultipartRequest('POST', url);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    request.fields['nama_menu'] = nama;
    request.fields['harga'] = harga;
    request.fields['kategori'] = kategori;
    request.fields['stok'] = stok;

    if (isEdit) {
      request.fields['_method'] = 'PUT';
    }

    // Jika ada gambar baru yang diupload, kirim sebagai Bytes (Bisa di Web & Mobile)
    if (imageBytes != null && fileName != null) {
      request.files.add(http.MultipartFile.fromBytes('foto', imageBytes, filename: fileName));
    }

    try {
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        _fetchMenus();
        if (mounted) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEdit ? 'Menu diperbarui' : 'Menu ditambahkan'), backgroundColor: Colors.green),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal: ${response.body}'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan jaringan: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _tampilkanFormMenu({Map<String, dynamic>? menu}) {
    final bool isEdit = menu != null;
    final idController = TextEditingController(text: isEdit ? menu['id_menu'].toString() : '');
    final namaController = TextEditingController(text: isEdit ? menu['nama_menu'] : '');
    final hargaController = TextEditingController(text: isEdit ? menu['harga'].toString() : '');
    final kategoriController = TextEditingController(text: isEdit ? menu['kategori'] : 'Makanan');
    final stokController = TextEditingController(text: isEdit ? menu['stok'].toString() : '100');
    
    // Gunakan Uint8List untuk Web, bukan dart:io File
    Uint8List? selectedImageBytes; 
    String? selectedImageName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(isEdit ? 'Edit Menu' : 'Tambah Menu Baru', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    
                    // AREA UPLOAD FOTO (Kompatibel untuk Web Browser)
                    GestureDetector(
                      onTap: () async {
                        final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
                        if (pickedFile != null) {
                          // Ubah gambar jadi Bytes agar bisa dibaca browser
                          final bytes = await pickedFile.readAsBytes(); 
                          setModalState(() { 
                            selectedImageBytes = bytes; 
                            selectedImageName = pickedFile.name;
                          });
                        }
                      },
                      child: Container(
                        height: 120,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey),
                        ),
                        // Menampilkan gambar menggunakan Image.memory (Bukan Image.file)
                        child: selectedImageBytes != null
                            ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(selectedImageBytes!, fit: BoxFit.cover))
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                                  Text('Tap untuk Upload Foto', style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(controller: namaController, decoration: const InputDecoration(labelText: 'Nama Menu', border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(controller: hargaController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga (Rp)', border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(controller: kategoriController, decoration: const InputDecoration(labelText: 'Kategori (Makanan/Minuman)', border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(controller: stokController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok', border: OutlineInputBorder())),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _simpanMenu(
                          idController.text, 
                          namaController.text, 
                          hargaController.text, 
                          kategoriController.text, 
                          stokController.text, 
                          selectedImageBytes, // Kirim bytes
                          selectedImageName   // Kirim nama file
                        ),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                        child: Text(isEdit ? 'Simpan Perubahan' : 'Tambahkan Menu', style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Menu', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepOrange,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchMenus,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _menus.length,
                itemBuilder: (context, index) {
                  final menu = _menus[index];
                  final hasFoto = menu['foto'] != null;
                  final fotoUrl = hasFoto ? '${ApiService.baseUrl.replaceAll('/api', '')}/storage/${menu['foto']}' : '';

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      // ===== BAGIAN YANG DIPERBAIKI (ERROR BUILDER) =====
                      leading: hasFoto 
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8), 
                            child: Image.network(
                              fotoUrl, 
                              width: 50, 
                              height: 50, 
                              fit: BoxFit.cover,
                              // Jika gambar diblokir/gagal load, tampilkan kotak abu-abu ini:
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 50, 
                                  height: 50, 
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.image_not_supported, color: Colors.grey),
                                );
                              },
                            )
                          )
                        : CircleAvatar(
                            backgroundColor: Colors.orange[100], 
                            child: Icon(menu['kategori'] == 'Minuman' ? Icons.local_drink : Icons.fastfood, color: Colors.deepOrange)
                          ),
                      // ===================================================
                      
                      title: Text(menu['nama_menu'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Rp ${menu['harga']} | Stok: ${menu['stok']}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _tampilkanFormMenu(menu: menu)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _tampilkanFormMenu(),
        backgroundColor: Colors.deepOrange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}