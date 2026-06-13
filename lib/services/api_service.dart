import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // 1. Logika Pintar Penentu URL API Berdasarkan Device Tes
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api'; // Jika di-run di Web Browser
    } else if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000/api'; // Jika di-run di Emulator Android
    } else {
      // GANTI dengan IP WiFi laptop Anda jika menggunakan HP Fisik (misal: 192.168.1.5)
      return 'http://192.168.1.9:8000/api'; 
    }
  }

  // 2. Fungsi Login Terpusat
  static Future<Map<String, dynamic>> login(String username, String password) async {
    final url = Uri.parse('$baseUrl/login');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Langsung simpan token di sini agar UI tidak perlu repot
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('token', data['data']['access_token']);
        await prefs.setString('role', data['data']['role']);
        await prefs.setString('user_name', data['data']['user']);

        return {'success': true, 'message': 'Berhasil login'};
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['message'] ?? 'Kredensial salah'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server Laravel.'};
    }
  }

  // Nanti fungsi getOrders(), updateStatus(), dll tinggal ditambahkan di bawah sini.
  // Fungsi untuk Mengambil Pesanan Aktif
  static Future<List<dynamic>> getActiveOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/orders/active'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token', // Kirim kunci akses
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'];
    } else {
      throw Exception('Gagal memuat pesanan');
    }
  }

  // Fungsi untuk Mengubah Status Pesanan
  static Future<bool> updateOrderStatus(int idPesanan, String statusBaru) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.put(
      Uri.parse('$baseUrl/orders/$idPesanan/status'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'status': statusBaru}),
    );

    return response.statusCode == 200;
  }
}