import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk mengelola penyimpanan data sederhana menggunakan [SharedPreferences].
///
/// Data sederhana yang disimpan secara persisten (tetap tersimpan meski aplikasi ditutup):
/// 1. `userName`      : Nama pengurus / pengguna Kopdes Merah Putih yang tampil di header
/// 2. `selectedFilter`: Filter status daftar terakhir ('Semua', 'Belum', 'Selesai')
/// 3. `sortBy`        : Urutan daftar terakhir ('Terbaru', 'Prioritas', 'Judul A-Z')
/// 4. `isCompactView` : Preferensi tampilan kartu ringkas atau lengkap
class PreferencesService {
  static const String _keyUserName = 'kopdes_user_name';
  static const String _keySelectedFilter = 'kopdes_selected_filter';
  static const String _keySortBy = 'kopdes_sort_by';
  static const String _keyIsCompactView = 'kopdes_is_compact_view';

  static const String defaultUserName = 'Pengurus Kopdes';
  static const String defaultFilter = 'Semua';
  static const String defaultSortBy = 'Terbaru';
  static const bool defaultCompactView = false;

  /// Membaca seluruh preferensi sekaligus saat aplikasi dibuka.
  static Future<UserPreferences> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    return UserPreferences(
      userName: prefs.getString(_keyUserName) ?? defaultUserName,
      selectedFilter: prefs.getString(_keySelectedFilter) ?? defaultFilter,
      sortBy: prefs.getString(_keySortBy) ?? defaultSortBy,
      isCompactView: prefs.getBool(_keyIsCompactView) ?? defaultCompactView,
    );
  }

  /// Menyimpan nama pengguna/pengurus ke SharedPreferences.
  static Future<void> setUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = name.trim();
    await prefs.setString(
      _keyUserName,
      trimmed.isEmpty ? defaultUserName : trimmed,
    );
  }

  /// Menyimpan filter status yang sedang aktif ('Semua', 'Belum', 'Selesai').
  static Future<void> setSelectedFilter(String filter) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedFilter, filter);
  }

  /// Menyimpan pilihan pengurutan daftar ('Terbaru', 'Prioritas', 'Judul A-Z').
  static Future<void> setSortBy(String sortBy) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySortBy, sortBy);
  }

  /// Menyimpan preferensi mode tampilan ringkas.
  static Future<void> setCompactView(bool isCompact) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsCompactView, isCompact);
  }
}

/// Objek data sederhana yang menampung hasil pembacaan dari [SharedPreferences].
class UserPreferences {
  final String userName;
  final String selectedFilter;
  final String sortBy;
  final bool isCompactView;

  const UserPreferences({
    required this.userName,
    required this.selectedFilter,
    required this.sortBy,
    required this.isCompactView,
  });
}
