/// Konfigurasi aplikasi.
///
/// Nilai bisa ditimpa saat build, contoh:
/// flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
///
/// Publishable key Supabase aman berada di aplikasi karena akses data
/// tetap dibatasi oleh Row Level Security. JANGAN pernah menaruh secret key
/// (sb_secret_...) di dalam kode aplikasi.
class Env {
  Env._();

  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rsynicssgyrelhccsbel.supabase.co',
  );

  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_mXGDJP8r2RpORS2W0jQE9A_11ahDmcc',
  );

  /// Web Client ID dari Google Cloud Console (tipe "Web application").
  /// Dipakai sebagai serverClientId untuk login Google dan akses Gmail.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const appName = 'DompetSync';
  static const appVersion = '1.0.0';
}
