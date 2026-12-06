# Pemrograman-Mobile

Aplikasi **To Do List Interaktif – Kopdes Merah Putih** untuk **Assessment II** Mata Kuliah **KBPR303 – Pemrograman Mobile** (Universitas Ary Ginanjar).

## Fitur Utama
- **CRUD Lengkap**: Menampilkan, menambah, memperbarui (edit & toggle selesai), dan menghapus tugas koperasi (dilengkapi *Undo*).
- **Pencarian & Filter**: Mencari tugas berdasarkan judul atau catatan, serta memfilter status dan kategori.
- **Indikator Tenggat**: Menandai tugas yang jatuh tempo hari ini atau sudah terlambat.
- **Database Lokal SQLite (`sqflite`)**: Seluruh data tugas disimpan secara persisten di database lokal `kopdes_todo.db` (7 atribut: `id`, `title`, `category`, `priority`, `dueDate`, `notes`, `isDone`).
- **`SharedPreferences`**: Menyimpan preferensi pengguna secara persisten (Nama Pengurus, Filter Status, Urutan Daftar, dan Mode Tampilan Ringkas).

## Cara Menjalankan
```bash
flutter pub get
flutter run
```
