import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/todo_item.dart';
import 'db_factory_stub.dart'
    if (dart.library.io) 'db_factory_io.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper() => instance;

  DatabaseHelper._internal();

  static const String _databaseName = 'kopdes_todo.db';
  static const int _databaseVersion = 1;
  static const String tableName = 'todos';

  // Kunci penyimpanan khusus fallback Web
  static const String _webStorageKey = 'kopdes_todos_web_db';
  static const String _webSeededKey = 'kopdes_todos_web_seeded';

  Database? _database;
  String? _customPathForTest;

  /// Data awal (seed) yang otomatis dimasukkan saat database dibuat pertama kali.
  static List<TodoItem> get initialSeedData => [
        TodoItem(
          title: 'Rapat koordinasi koperasi',
          category: 'Rapat',
          priority: 'Tinggi',
          dueDate: '2026-12-07',
          notes: 'Membahas program kerja triwulan dan evaluasi unit usaha.',
          isDone: false,
        ),
        TodoItem(
          title: 'Periksa stok barang sembako',
          category: 'Inventori',
          priority: 'Tinggi',
          dueDate: '2026-12-08',
          notes: 'Cek ketersediaan beras, minyak goreng, dan gula pasir di gudang.',
          isDone: false,
        ),
        TodoItem(
          title: 'Update laporan keuangan bulanan',
          category: 'Administrasi',
          priority: 'Sedang',
          dueDate: '2026-12-10',
          notes: 'Rekap pemasukan simpan pinjam dan arus kas bulan November.',
          isDone: false,
        ),
        TodoItem(
          title: 'Hubungi supplier beras premium',
          category: 'Pengadaan',
          priority: 'Sedang',
          dueDate: '2026-12-12',
          notes: 'Konfirmasi jadwal pengiriman 50 karung beras 5 kg.',
          isDone: false,
        ),
        TodoItem(
          title: 'Distribusi sembako ke anggota',
          category: 'Distribusi',
          priority: 'Rendah',
          dueDate: '2026-12-04',
          notes: 'Paket sembako tahap pertama telah diterima seluruh anggota.',
          isDone: true,
        ),
      ];

  /// Mengonfigurasi database in-memory untuk kebutuhan unit/widget testing.
  @visibleForTesting
  Future<void> initForTesting() async {
    await close();
    initializeDesktopDatabaseFactory();
    _customPathForTest = inMemoryDatabasePath;
    await database;
  }

  /// Membuka atau mengembalikan instance [Database] SQLite yang sudah aktif.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Inisialisasi database SQLite dan pembuatan tabel `todos`.
  Future<Database> _initDatabase() async {
    initializeDesktopDatabaseFactory();

    final String dbPath;
    if (_customPathForTest != null) {
      dbPath = _customPathForTest!;
    } else {
      final databasesPath = await getDatabasesPath();
      dbPath = p.join(databasesPath, _databaseName);
    }

    return openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  /// Dipanggil satu kali saat file database pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        priority TEXT NOT NULL,
        dueDate TEXT NOT NULL,
        notes TEXT NOT NULL,
        isDone INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Masukkan data awal agar tampilan langsung informatif saat pertama dibuka
    for (final item in initialSeedData) {
      await db.insert(tableName, item.toMap());
    }
  }


  // Menampilkan seluruh data tugas dari database lokal
  Future<List<TodoItem>> getTodos() async {
    if (kIsWeb) {
      return _getTodosWeb();
    }

    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      orderBy: 'id DESC',
    );
    return maps.map((map) => TodoItem.fromMap(map)).toList();
  }
 
  // Menambahkan satu tugas baru ke database lokal
  Future<TodoItem> insertTodo(TodoItem todo) async {
    if (kIsWeb) {
      return _insertTodoWeb(todo);
    }

    final db = await database;
    final int generatedId = await db.insert(
      tableName,
      todo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return todo.copyWith(id: generatedId);
  }

  // UPDATE — Memperbarui data tugas yang sudah ada di database lokal
  Future<int> updateTodo(TodoItem todo) async {
    if (todo.id == null) return 0;

    if (kIsWeb) {
      return _updateTodoWeb(todo);
    }

    final db = await database;
    return db.update(
      tableName,
      todo.toMap(),
      where: 'id = ?',
      whereArgs: [todo.id],
    );
  }

  //  DELETE — Menghapus satu tugas dari database lokal berdasarkan ID
  Future<int> deleteTodo(int id) async {
    if (kIsWeb) {
      return _deleteTodoWeb(id);
    }

    final db = await database;
    return db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menutup koneksi database SQLite.
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  // Fallback khusus platform Web (Chrome)
  Future<List<TodoItem>> _getTodosWeb() async {
    final prefs = await SharedPreferences.getInstance();
    final isSeeded = prefs.getBool(_webSeededKey) ?? false;

    if (!isSeeded) {
      int nextId = 1;
      final seeded = initialSeedData
          .map((item) => item.copyWith(id: nextId++))
          .toList();
      await _saveTodosWeb(seeded);
      await prefs.setBool(_webSeededKey, true);
      return seeded.reversed.toList();
    }

    final rawJson = prefs.getString(_webStorageKey);
    if (rawJson == null || rawJson.isEmpty) return [];

    final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
    final list = decoded
        .map((e) => TodoItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    list.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return list;
  }

  Future<void> _saveTodosWeb(List<TodoItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await prefs.setString(_webStorageKey, encoded);
  }

  Future<TodoItem> _insertTodoWeb(TodoItem todo) async {
    final items = await _getTodosWeb();
    final maxId = items.fold<int>(
      0,
      (prev, el) => (el.id ?? 0) > prev ? (el.id ?? 0) : prev,
    );
    final newItem = todo.copyWith(id: todo.id ?? (maxId + 1));
    items.insert(0, newItem);
    await _saveTodosWeb(items);
    return newItem;
  }

  Future<int> _updateTodoWeb(TodoItem todo) async {
    final items = await _getTodosWeb();
    final idx = items.indexWhere((el) => el.id == todo.id);
    if (idx == -1) return 0;
    items[idx] = todo;
    await _saveTodosWeb(items);
    return 1;
  }

  Future<int> _deleteTodoWeb(int id) async {
    final items = await _getTodosWeb();
    final before = items.length;
    items.removeWhere((el) => el.id == id);
    await _saveTodosWeb(items);
    return before - items.length;
  }
}
