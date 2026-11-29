import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Service utama untuk komunikasi REST API antara aplikasi PediaGrow
/// dan backend PHP yang tersambung ke database MySQL 'pediagrow'.
class ApiService {
  /// Default IP WiFi laptop / PC untuk testing di HP Android fisik
  static const String defaultDeviceIp = '192.168.110.107';

  /// Mendapatkan Base URL yang sesuai dengan platform yang sedang menjalankan aplikasi.
  /// - Windows Desktop: http://127.0.0.1/pediagrow_api
  /// - Android Emulator: http://10.0.2.2/pediagrow_api
  /// - Android Device Fisik: http://192.168.110.107/pediagrow_api
  /// - Web: http://localhost/pediagrow_api
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost/pediagrow_api';
    }
    try {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        return 'http://127.0.0.1/pediagrow_api';
      } else if (Platform.isAndroid) {
        return 'http://$defaultDeviceIp/pediagrow_api';
      }
    } catch (_) {}
    return 'http://$defaultDeviceIp/pediagrow_api';
  }

  /// Base URL dinamis yang dapat membaca override dari SharedPreferences jika user mengatur IP custom
  static Future<String> getEffectiveBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final customUrl = prefs.getString('custom_api_base_url');
      if (customUrl != null && customUrl.trim().isNotEmpty) {
        return customUrl.trim().replaceAll(RegExp(r'/+$'), '');
      }
    } catch (_) {}
    return baseUrl;
  }

  static const Duration _timeoutDuration = Duration(seconds: 8);

  // ---------------------------------------------------------------------------
  // FASYANKES (Tabel: fasyankes)
  // ---------------------------------------------------------------------------

  /// Mengambil daftar fasilitas pelayanan kesehatan dari database MySQL
  static Future<List<Map<String, dynamic>>> getFasyankes() async {
    final root = await getEffectiveBaseUrl();
    try {
      final response = await http
          .get(Uri.parse('$root/pengguna/get_fasyankes.php'))
          .timeout(_timeoutDuration);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.cast<Map<String, dynamic>>();
        }
      }
    } catch (e) {
      debugPrint('ApiService.getFasyankes error: $e');
    }
    return [];
  }
}
