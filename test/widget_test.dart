import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopping_list_app/database/database_helper.dart';
import 'package:shopping_list_app/main.dart';
import 'package:shopping_list_app/services/preferences_service.dart';

/// Helper untuk menunggu operasi SQLite FFI (isolate async nyata) selesai
/// lalu merender ulang frame di dalam WidgetTester.
Future<void> _settleWithRealAsync(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pumpAndSettle();
}

String _formatTestDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.initForTesting();
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
  });

  group('Database Lokal SQLite (CRUD)', () {
    test(
      'Read seed data, Insert, Update, dan Delete berfungsi dengan benar',
      () async {
        // 1. Read data awal (5 seed data)
        final initialTodos = await DatabaseHelper.instance.getTodos();
        expect(initialTodos.length, 5);

        // 2. Create / Insert item baru dengan seluruh atribut (6 atribut konten + id)
        final created = await DatabaseHelper.instance.insertTodo(
          TodoItem(
            title: 'Audit kas koperasi',
            category: 'Keuangan',
            priority: 'Tinggi',
            dueDate: '2026-12-20',
            notes: 'Verifikasi buku kas dan nota pembelian.',
            isDone: false,
          ),
        );
        expect(created.id, isNotNull);

        var allTodos = await DatabaseHelper.instance.getTodos();
        expect(allTodos.length, 6);
        expect(allTodos.any((t) => t.title == 'Audit kas koperasi'), isTrue);

        // 3. Update item
        final updated = created.copyWith(
          title: 'Audit kas koperasi Q4',
          priority: 'Sedang',
          isDone: true,
        );
        final updatedCount = await DatabaseHelper.instance.updateTodo(updated);
        expect(updatedCount, 1);

        allTodos = await DatabaseHelper.instance.getTodos();
        final fetched = allTodos.firstWhere((t) => t.id == created.id);
        expect(fetched.title, 'Audit kas koperasi Q4');
        expect(fetched.priority, 'Sedang');
        expect(fetched.isDone, isTrue);

        // 4. Delete item
        final deletedCount = await DatabaseHelper.instance.deleteTodo(
          created.id!,
        );
        expect(deletedCount, 1);

        allTodos = await DatabaseHelper.instance.getTodos();
        expect(allTodos.length, 5);
      },
    );
  });

  group('SharedPreferences Service', () {
    test('Menyimpan dan memuat preferensi pengguna', () async {
      await PreferencesService.setUserName('Ani Wijaya');
      await PreferencesService.setSelectedFilter('Belum');
      await PreferencesService.setSortBy('Prioritas');
      await PreferencesService.setCompactView(true);

      final loaded = await PreferencesService.loadAll();
      expect(loaded.userName, 'Ani Wijaya');
      expect(loaded.selectedFilter, 'Belum');
      expect(loaded.sortBy, 'Prioritas');
      expect(loaded.isCompactView, isTrue);
    });
  });

  group('Widget Test - TodoListPage (To Do List Kopdes)', () {
    testWidgets('Render daftar, tambah, edit/update, dan hapus tugas', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const KopdesTodoApp());
      await _settleWithRealAsync(tester);

      // Verifikasi tampilan awal & data dari SQLite
      expect(find.byType(TodoListPage), findsOneWidget);
      expect(find.text('To Do List Interaktif'), findsOneWidget);
      expect(find.text('Halo, Pengurus Kopdes'), findsOneWidget);
      expect(find.text('Total: 5 Tugas'), findsOneWidget);

      // 1. Tambah tugas baru lewat FloatingActionButton
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Tugas'), findsWidgets);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Sosialisasi anggota baru');
      await tester.tap(find.byKey(const ValueKey('task-category-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rapat').last);
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(1), '2026-12-18');
      await tester.enterText(fields.at(2), 'Siapkan materi presentasi.');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await _settleWithRealAsync(tester);

      expect(find.text('Total: 6 Tugas'), findsOneWidget);
      expect(find.text('Sosialisasi anggota baru'), findsOneWidget);

      // 2. Update tugas pertama (item yang baru ditambahkan ada di paling atas)
      await tester.tap(find.byTooltip('Edit Tugas').first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Tugas'), findsOneWidget);

      final editFields = find.byType(TextFormField);
      await tester.enterText(editFields.at(0), 'Sosialisasi anggota baru v2');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await _settleWithRealAsync(tester);

      expect(find.text('Sosialisasi anggota baru v2'), findsOneWidget);
      expect(find.text('Total: 6 Tugas'), findsOneWidget);

      // 3. Hapus tugas pertama
      await tester.tap(find.byTooltip('Hapus Tugas').first);
      await _settleWithRealAsync(tester);

      expect(find.text('Total: 5 Tugas'), findsOneWidget);
      expect(find.text('Sosialisasi anggota baru v2'), findsNothing);
    });

    testWidgets('Pencarian judul/catatan dan filter kategori bekerja', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const KopdesTodoApp());
      await _settleWithRealAsync(tester);

      final searchField = find.byKey(const ValueKey('task-search-field'));
      await tester.enterText(searchField, 'supplier');
      await tester.pumpAndSettle();
      expect(find.text('Hubungi supplier beras premium'), findsOneWidget);
      expect(find.text('Rapat koordinasi koperasi'), findsNothing);

      await tester.enterText(searchField, '50 karung');
      await tester.pumpAndSettle();
      expect(find.text('Hubungi supplier beras premium'), findsOneWidget);

      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('category-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inventori').last);
      await tester.pumpAndSettle();

      expect(find.text('Periksa stok barang sembako'), findsOneWidget);
      expect(find.text('Rapat koordinasi koperasi'), findsNothing);
    });

    for (final category in const [
      'Rapat',
      'Inventori',
      'Administrasi',
      'Pengadaan',
      'Distribusi',
      'Keuangan',
      'Lainnya',
    ]) {
      testWidgets('Kategori "$category" dapat dipilih dan tersimpan', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(const KopdesTodoApp());
        await _settleWithRealAsync(tester);

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('task-category-field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(category).last);
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Tes kategori $category');
        await tester.enterText(fields.at(1), _formatTestDate(DateTime.now()));
        await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
        await _settleWithRealAsync(tester);

        final todos = await tester.runAsync(
          () => DatabaseHelper.instance.getTodos(),
        );
        expect(
          todos!.any(
            (todo) =>
                todo.title == 'Tes kategori $category' &&
                todo.category == category,
          ),
          isTrue,
        );
      });
    }

    testWidgets('Menampilkan status tenggat hari ini dan terlambat', (
      WidgetTester tester,
    ) async {
      final today = DateTime.now();
      await tester.runAsync(() async {
        await DatabaseHelper.instance.insertTodo(
          TodoItem(
            title: 'Tugas tenggat hari ini',
            category: 'Rapat',
            dueDate: _formatTestDate(today),
          ),
        );
        await DatabaseHelper.instance.insertTodo(
          TodoItem(
            title: 'Tugas tenggat lewat',
            category: 'Administrasi',
            dueDate: _formatTestDate(today.subtract(const Duration(days: 1))),
          ),
        );
      });

      await tester.pumpWidget(const KopdesTodoApp());
      await _settleWithRealAsync(tester);

      final searchField = find.byKey(const ValueKey('task-search-field'));
      await tester.enterText(searchField, 'Tugas tenggat hari ini');
      await tester.pumpAndSettle();
      expect(find.text('Hari ini'), findsOneWidget);

      await tester.enterText(searchField, 'Tugas tenggat lewat');
      await tester.pumpAndSettle();
      expect(find.text('Terlambat'), findsOneWidget);
    });

    testWidgets('Pengaturan profil menyimpan nama ke SharedPreferences', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const KopdesTodoApp());
      await _settleWithRealAsync(tester);

      await tester.tap(find.byTooltip('Pengaturan & Profil'));
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('profile-name-field'));
      await tester.enterText(nameField, 'Dwi Prasetyo');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await _settleWithRealAsync(tester);

      expect(find.text('Halo, Dwi Prasetyo'), findsOneWidget);
      final prefs = await PreferencesService.loadAll();
      expect(prefs.userName, 'Dwi Prasetyo');
    });

    testWidgets('Validasi form wajib diisi saat tambah tugas', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const KopdesTodoApp());
      await _settleWithRealAsync(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Kosongkan field tenggat waktu dan kategori untuk menguji validatornya
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), '');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
      expect(find.text('Kategori tidak boleh kosong'), findsOneWidget);
      expect(find.text('Tenggat waktu tidak boleh kosong'), findsOneWidget);
    });
  });
}
