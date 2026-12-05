import 'dart:io' show Platform;
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

bool _isDesktopFactoryInitialized = false;

/// Menginisialisasi SQLite FFI factory untuk platform Desktop (Windows & Linux).
/// Pada Android, iOS, dan macOS, `sqflite` langsung menggunakan SQLite bawaan OS.
void initializeDesktopDatabaseFactory() {
  if (_isDesktopFactoryInitialized) return;
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    _isDesktopFactoryInitialized = true;
  }
}
