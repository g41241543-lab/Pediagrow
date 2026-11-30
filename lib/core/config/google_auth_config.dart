/// Konfigurasi Google Authentication untuk PediaGrow.
///
/// Berisi informasi sertifikat SHA-1, Package Name, dan Web Client ID
/// yang dibutuhkan agar Google Play Services dapat mengenali aplikasi.
class GoogleAuthConfig {
  /// Nama package Android resmi aplikasi
  static const String androidPackageName = 'com.pediagrow.app';

  /// SHA-1 Debug Certificate Fingerprint dari mesin/keystore pengembangan
  static const String debugSha1 =
      'E2:97:71:3B:16:5D:42:D0:45:42:20:B4:E0:64:DC:C5:49:D0:D8:CA';

  /// SHA-256 Debug Certificate Fingerprint
  static const String debugSha256 =
      '7F:F2:20:9F:0E:1C:73:4E:DF:0D:B1:79:BA:DE:07:69:09:65:29:F6:60:F4:7F:C1:2D:AC:1C:21:89:70:C6:DD';

  /// Web Client ID (OAuth 2.0 Web Application) dari Google Cloud Console.
  /// Isi ini jika Anda sudah membuat Web Client ID di Google Cloud Console.
  static const String webClientId =
      '174123262665-shn3fiqdqlt88oaoingeoetsi4l4af7k.apps.googleusercontent.com';
}
