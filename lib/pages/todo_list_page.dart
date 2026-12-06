import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/todo_item.dart';
import '../services/preferences_service.dart';

export '../models/todo_item.dart';

class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});

  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  static const Color _primaryRed = Color(0xFFC62828);

  static const List<String> _priorityOptions = ['Tinggi', 'Sedang', 'Rendah'];
  static const List<String> _filterOptions = ['Semua', 'Belum', 'Selesai'];
  static const List<String> _sortOptions = [
    'Terbaru',
    'Prioritas',
    'Judul A-Z',
  ];
  static const List<String> _categoryOptions = [
    'Rapat',
    'Inventori',
    'Administrasi',
    'Pengadaan',
    'Distribusi',
    'Keuangan',
    'Lainnya',
  ];
  static const String _allCategoriesLabel = 'Semua kategori';
  static const List<String> _categoryFilterOptions = [
    _allCategoriesLabel,
    ..._categoryOptions,
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _categoryController;
  late TextEditingController _dueDateController;
  late TextEditingController _notesController;
  late TextEditingController _userNameController;
  late TextEditingController _searchController;

  /// State utama: daftar tugas yang dimuat dari database lokal SQLite.
  List<TodoItem> _todoList = [];
  bool _isLoading = true;

  /// State sederhana yang disimpan dan dimuat menggunakan SharedPreferences.
  String _userName = PreferencesService.defaultUserName;
  String _selectedFilter = PreferencesService.defaultFilter;
  String _selectedCategoryFilter = _allCategoriesLabel;
  String _searchQuery = '';
  String _sortBy = PreferencesService.defaultSortBy;
  bool _isCompactView = PreferencesService.defaultCompactView;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _categoryController = TextEditingController();
    _dueDateController = TextEditingController();
    _notesController = TextEditingController();
    _userNameController = TextEditingController();
    _searchController = TextEditingController();
    _loadInitialData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _dueDateController.dispose();
    _notesController.dispose();
    _userNameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // MEMUAT DATA AWAL (Database Lokal SQLite + SharedPreferences)

  Future<void> _loadInitialData() async {
    final prefs = await PreferencesService.loadAll();
    final items = await DatabaseHelper.instance.getTodos();

    if (!mounted) return;
    setState(() {
      _userName = prefs.userName;
      _selectedFilter = _filterOptions.contains(prefs.selectedFilter)
          ? prefs.selectedFilter
          : PreferencesService.defaultFilter;
      _sortBy = _sortOptions.contains(prefs.sortBy)
          ? prefs.sortBy
          : PreferencesService.defaultSortBy;
      _isCompactView = prefs.isCompactView;
      _todoList = items;
      _isLoading = false;
    });
  }

  // TAMBAH DATA (CREATE ke SQLite + update List via setState)
  Future<void> _simpanTugasBaru(String selectedPriority) async {
    if (!_formKey.currentState!.validate()) return;

    final newTodo = TodoItem(
      title: _titleController.text.trim(),
      category: _categoryController.text.trim(),
      priority: selectedPriority,
      dueDate: _dueDateController.text.trim(),
      notes: _notesController.text.trim(),
      isDone: false,
    );

    final savedTodo = await DatabaseHelper.instance.insertTodo(newTodo);

    if (!mounted) return;
    setState(() {
      _todoList.insert(0, savedTodo);
    });

    Navigator.of(context).pop();
    _showFeedback(
      'Tugas "${savedTodo.title}" berhasil disimpan ke database lokal!',
      _primaryRed,
    );
  }

  // UPDATE DATA (UPDATE ke SQLite + update List via setState)
  Future<void> _perbaruiTugas(
    TodoItem existing,
    String selectedPriority,
  ) async {
    if (!_formKey.currentState!.validate()) return;

    final updatedTodo = existing.copyWith(
      title: _titleController.text.trim(),
      category: _categoryController.text.trim(),
      priority: selectedPriority,
      dueDate: _dueDateController.text.trim(),
      notes: _notesController.text.trim(),
    );

    await DatabaseHelper.instance.updateTodo(updatedTodo);

    if (!mounted) return;
    setState(() {
      final index = _todoList.indexWhere((t) => t.id == existing.id);
      if (index != -1) {
        _todoList[index] = updatedTodo;
      }
    });

    Navigator.of(context).pop();
    _showFeedback(
      'Tugas "${updatedTodo.title}" berhasil diperbarui!',
      Colors.blue.shade700,
    );
  }

  //  TOGGLE STATUS SELESAI (UPDATE atribut `isDone` ke SQLite)
  Future<void> _toggleSelesai(TodoItem item, bool? value) async {
    final updatedItem = item.copyWith(isDone: value ?? false);
    await DatabaseHelper.instance.updateTodo(updatedItem);

    if (!mounted) return;
    setState(() {
      final index = _todoList.indexWhere((t) => t.id == item.id);
      if (index != -1) {
        _todoList[index] = updatedItem;
      }
    });

    final pesan = updatedItem.isDone
        ? '"${updatedItem.title}" ditandai selesai.'
        : '"${updatedItem.title}" ditandai belum selesai.';

    _showFeedback(
      pesan,
      updatedItem.isDone ? Colors.green.shade700 : Colors.orange.shade700,
    );
  }

  //  HAPUS DATA (DELETE dari SQLite + hapus dari List via setState)
  Future<void> _hapusTugas(TodoItem item) async {
    final removedIndex = _todoList.indexWhere((t) => t.id == item.id);
    if (removedIndex == -1) return;

    if (item.id != null) {
      await DatabaseHelper.instance.deleteTodo(item.id!);
    }

    if (!mounted) return;
    setState(() {
      _todoList.removeAt(removedIndex);
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tugas "${item.title}" telah dihapus.'),
        backgroundColor: Colors.red.shade700,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Batalkan',
          textColor: Colors.white,
          onPressed: () async {
            final restored = await DatabaseHelper.instance.insertTodo(
              item.copyWith(id: null),
            );
            if (!mounted) return;
            setState(() {
              final insertIdx = removedIndex.clamp(0, _todoList.length);
              _todoList.insert(insertIdx, restored);
            });
          },
        ),
      ),
    );
  }

  // SHARED PREFERENCES HANDLERS
  Future<void> _ubahFilter(String filter) async {
    setState(() {
      _selectedFilter = filter;
    });
    await PreferencesService.setSelectedFilter(filter);
  }

  Future<void> _ubahUrutan(String sortBy) async {
    setState(() {
      _sortBy = sortBy;
    });
    await PreferencesService.setSortBy(sortBy);
  }

  Future<void> _tampilkanDialogPengaturan() async {
    _userNameController.text = _userName;
    bool tempCompact = _isCompactView;
    String tempSort = _sortBy;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(Icons.tune, color: _primaryRed, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'Pengaturan Profil',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pengaturan di bawah ini disimpan secara otomatis menggunakan SharedPreferences.',
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('profile-name-field'),
                      controller: _userNameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pengurus / Pengguna',
                        hintText: 'Misal: Budi Santoso',
                        prefixIcon: Icon(
                          Icons.person_outline,
                          color: _primaryRed,
                        ),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: tempSort,
                      decoration: const InputDecoration(
                        labelText: 'Urutan Daftar Default',
                        prefixIcon: Icon(Icons.sort, color: _primaryRed),
                        border: OutlineInputBorder(),
                      ),
                      items: _sortOptions
                          .map(
                            (option) => DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => tempSort = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _primaryRed,
                      title: const Text(
                        'Mode Tampilan Ringkas',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Sembunyikan catatan pada kartu daftar tugas',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: tempCompact,
                      onChanged: (val) {
                        setDialogState(() => tempCompact = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () async {
                    final newName = _userNameController.text.trim().isEmpty
                        ? PreferencesService.defaultUserName
                        : _userNameController.text.trim();

                    await PreferencesService.setUserName(newName);
                    await PreferencesService.setCompactView(tempCompact);
                    await PreferencesService.setSortBy(tempSort);

                    if (!mounted) return;
                    setState(() {
                      _userName = newName;
                      _isCompactView = tempCompact;
                      _sortBy = tempSort;
                    });
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    _showFeedback(
                      'Preferensi berhasil disimpan ke SharedPreferences!',
                      Colors.green.shade700,
                    );
                  },
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // DIALOG FORM TAMBAH & EDIT TUGAS (AlertDialog)
  Future<void> _tampilkanDialogForm({TodoItem? existingItem}) async {
    final isEditMode = existingItem != null;

    _titleController.text = existingItem?.title ?? '';
    _categoryController.text = existingItem?.category ?? '';
    _dueDateController.text = existingItem?.dueDate ?? _formatToday();
    _notesController.text = existingItem?.notes ?? '';

    String selectedPriority =
        existingItem != null && _priorityOptions.contains(existingItem.priority)
        ? existingItem.priority
        : 'Sedang';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    isEditMode ? Icons.edit_note : Icons.add_task,
                    color: _primaryRed,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isEditMode ? 'Edit Tugas' : 'Tambah Tugas',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditMode
                            ? 'Perbarui detail tugas koperasi di bawah ini:'
                            : 'Lengkapi informasi tugas koperasi di bawah ini:',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Atribut 1: Judul Tugas
                      TextFormField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Judul Tugas *',
                          hintText: 'Misal: Rapat koordinasi bulanan',
                          prefixIcon: Icon(Icons.task_alt, color: _primaryRed),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Judul tugas tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Atribut 2: Kategori Tugas
                      DropdownButtonFormField<String>(
                        key: const ValueKey('task-category-field'),
                        initialValue:
                            _categoryOptions.contains(_categoryController.text)
                            ? _categoryController.text
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Kategori *',
                          hintText: 'Pilih kategori',
                          prefixIcon: Icon(
                            Icons.category_outlined,
                            color: _primaryRed,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        items: _categoryOptions.map((category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            _categoryController.text = value ?? '';
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Kategori tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Atribut 3: Prioritas
                      DropdownButtonFormField<String>(
                        initialValue: selectedPriority,
                        decoration: const InputDecoration(
                          labelText: 'Prioritas *',
                          prefixIcon: Icon(
                            Icons.flag_outlined,
                            color: _primaryRed,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        items: _priorityOptions.map((priority) {
                          return DropdownMenuItem<String>(
                            value: priority,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 10,
                                  color: _getPriorityColor(priority),
                                ),
                                const SizedBox(width: 8),
                                Text(priority),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => selectedPriority = value);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Atribut 4: Tenggat Waktu (dengan DatePicker)
                      TextFormField(
                        controller: _dueDateController,
                        decoration: InputDecoration(
                          labelText: 'Tenggat Waktu *',
                          hintText: 'YYYY-MM-DD',
                          prefixIcon: const Icon(
                            Icons.calendar_today_outlined,
                            color: _primaryRed,
                          ),
                          suffixIcon: IconButton(
                            tooltip: 'Pilih Tanggal',
                            icon: const Icon(Icons.date_range),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: dialogContext,
                                initialDate:
                                    _parseDate(_dueDateController.text) ??
                                    DateTime.now(),
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  _dueDateController.text = _formatDate(picked);
                                });
                              }
                            },
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Tenggat waktu tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Atribut 5: Catatan Tambahan
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan (Opsional)',
                          hintText: 'Tambahkan detail atau arahan singkat...',
                          prefixIcon: Icon(
                            Icons.notes_outlined,
                            color: _primaryRed,
                          ),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    if (isEditMode) {
                      _perbaruiTugas(existingItem, selectedPriority);
                    } else {
                      _simpanTugasBaru(selectedPriority);
                    }
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // HELPER FILTER, SORTING, WARNA, TANGGAL, DAN SNACKBAR
  List<TodoItem> get _filteredAndSortedTodos {
    final filtered = _todoList.where((item) {
      if (_selectedFilter == 'Belum' && item.isDone) return false;
      if (_selectedFilter == 'Selesai' && !item.isDone) return false;
      if (_selectedCategoryFilter != _allCategoriesLabel &&
          item.category != _selectedCategoryFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty &&
          !item.title.toLowerCase().contains(_searchQuery) &&
          !item.notes.toLowerCase().contains(_searchQuery)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'Prioritas':
        int rank(String p) {
          if (p == 'Tinggi') return 0;
          if (p == 'Sedang') return 1;
          return 2;
        }
        filtered.sort((a, b) {
          if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
          return rank(a.priority).compareTo(rank(b.priority));
        });
        break;
      case 'Judul A-Z':
        filtered.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        break;
      case 'Terbaru':
      default:
        filtered.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
        break;
    }

    return filtered;
  }

  int get _jumlahSelesai => _todoList.where((t) => t.isDone).length;
  int get _jumlahBelum => _todoList.where((t) => !t.isDone).length;
  int get _jumlahPrioritasTinggi =>
      _todoList.where((t) => !t.isDone && t.priority == 'Tinggi').length;

  double get _progressRatio =>
      _todoList.isEmpty ? 0.0 : _jumlahSelesai / _todoList.length;

  void _showFeedback(String message, Color color) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatToday() => _formatDate(DateTime.now());

  String? _deadlineLabel(TodoItem item) {
    if (item.isDone) return null;

    final dueDate = _parseDate(item.dueDate);
    if (dueDate == null) return null;

    final today = DateTime.now();
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final todayDay = DateTime(today.year, today.month, today.day);

    if (dueDay.isBefore(todayDay)) return 'Terlambat';
    if (dueDay == todayDay) return 'Hari ini';
    return null;
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  DateTime? _parseDate(String text) {
    try {
      return DateTime.parse(text.trim());
    } catch (_) {
      return null;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'Tinggi':
        return Colors.red.shade700;
      case 'Sedang':
        return Colors.orange.shade800;
      case 'Rendah':
      default:
        return Colors.teal.shade700;
    }
  }

  IconData _getCategoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('rapat')) return Icons.groups;
    if (lower.contains('inventori') || lower.contains('stok')) {
      return Icons.inventory_2;
    }
    if (lower.contains('admin') || lower.contains('laporan')) {
      return Icons.description;
    }
    if (lower.contains('pengadaan') || lower.contains('supplier')) {
      return Icons.local_shipping;
    }
    if (lower.contains('distribusi')) return Icons.delivery_dining;
    if (lower.contains('keuangan')) return Icons.account_balance_wallet;
    return Icons.work_outline;
  }

  // BUILD UI
  @override
  Widget build(BuildContext context) {
    final visibleTodos = _filteredAndSortedTodos;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 8.0, bottom: 8.0),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.asset(
                'assets/images/kopdes_logo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.storefront, color: _primaryRed),
              ),
            ),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'To Do List Interaktif',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            Text(
              'Kopdes Merah Putih',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white70,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Pengaturan & Profil',
            icon: const Icon(Icons.tune),
            onPressed: _tampilkanDialogPengaturan,
          ),
        ],
      ),
      body: Column(
        children: [
          //Banner Ringkasan, Sapaan SharedPreferences, & Statistik
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, $_userName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Daftar Tugas Koperasi',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _primaryRed,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Total: ${_todoList.length} Tugas',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildStatBadge(
                      icon: Icons.check_circle,
                      label: 'Selesai',
                      count: _jumlahSelesai,
                      color: Colors.green.shade700,
                      bgColor: Colors.green.shade50,
                    ),
                    _buildStatBadge(
                      icon: Icons.radio_button_unchecked,
                      label: 'Belum',
                      count: _jumlahBelum,
                      color: Colors.orange.shade800,
                      bgColor: Colors.orange.shade50,
                    ),
                    _buildStatBadge(
                      icon: Icons.priority_high,
                      label: 'Prioritas Tinggi',
                      count: _jumlahPrioritasTinggi,
                      color: Colors.red.shade700,
                      bgColor: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progressRatio,
                    minHeight: 6,
                    backgroundColor: Colors.red.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.green.shade600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: TextField(
              key: const ValueKey('task-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari judul atau catatan',
                prefixIcon: const Icon(Icons.search, color: _primaryRed),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value.trim().toLowerCase());
              },
            ),
          ),

          // Bar Filter & Pengurutan (Tersimpan di SharedPreferences)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filterOptions.map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              filter,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: _primaryRed,
                            backgroundColor: Colors.white,
                            showCheckmark: false,
                            side: BorderSide(
                              color: isSelected
                                  ? _primaryRed
                                  : Colors.grey.shade300,
                            ),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => _ubahFilter(filter),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Urutkan Daftar',
                  initialValue: _sortBy,
                  onSelected: _ubahUrutan,
                  itemBuilder: (context) => _sortOptions
                      .map(
                        (option) => PopupMenuItem<String>(
                          value: option,
                          child: Row(
                            children: [
                              Icon(
                                _sortBy == option ? Icons.check : Icons.sort,
                                size: 16,
                                color: _sortBy == option
                                    ? _primaryRed
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Text(option),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.sort, size: 15, color: _primaryRed),
                        const SizedBox(width: 4),
                        Text(
                          _sortBy,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: DropdownButtonFormField<String>(
              key: const ValueKey('category-filter'),
              initialValue: _selectedCategoryFilter,
              decoration: const InputDecoration(
                labelText: 'Filter kategori',
                prefixIcon: Icon(Icons.category_outlined, color: _primaryRed),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: _categoryFilterOptions.map((category) {
                return DropdownMenuItem<String>(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategoryFilter = value);
                }
              },
            ),
          ),

          const SizedBox(height: 4),
          const Divider(height: 1),

          //Area Daftar Tugas (ListView.builder)
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : visibleTodos.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 92),
                    itemCount: visibleTodos.length,
                    itemBuilder: (BuildContext context, int index) {
                      final item = visibleTodos[index];
                      return _buildTodoCard(item);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _primaryRed,
        foregroundColor: Colors.white,
        onPressed: () => _tampilkanDialogForm(),
        icon: const Icon(Icons.add_task),
        label: const Text(
          'Tambah Tugas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isListTrulyEmpty = _todoList.isEmpty;
    final emptyTitle = isListTrulyEmpty
        ? 'Belum Ada Tugas'
        : _searchQuery.isNotEmpty
        ? 'Tidak ditemukan tugas'
        : _selectedCategoryFilter != _allCategoriesLabel
        ? 'Tidak ada tugas kategori "$_selectedCategoryFilter"'
        : 'Tidak Ada Tugas pada Filter "$_selectedFilter"';
    final emptyMessage = isListTrulyEmpty
        ? 'Daftar tugas masih kosong.\nTekan tombol "+ Tambah Tugas" untuk menambahkan tugas baru.'
        : _searchQuery.isNotEmpty
        ? 'Coba kata kunci lain atau hapus pencarian.'
        : 'Ubah filter di atas atau tambah tugas baru.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isListTrulyEmpty
                  ? Icons.checklist_rounded
                  : Icons.filter_alt_off_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              emptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Membangun satu kartu item tugas menggunakan Card, Row, Checkbox, Text, dan IconButton.
  Widget _buildTodoCard(TodoItem item) {
    final priorityColor = _getPriorityColor(item.priority);
    final deadlineLabel = _deadlineLabel(item);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      elevation: item.isDone ? 0.5 : 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: item.isDone ? Colors.green.shade200 : Colors.grey.shade200,
        ),
      ),
      color: item.isDone ? Colors.green.shade50 : Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Checkbox status selesai
            Checkbox(
              value: item.isDone,
              activeColor: Colors.green.shade600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              onChanged: (bool? value) => _toggleSelesai(item, value),
            ),

            // Konten utama item (Judul, Kategori, Prioritas, Tenggat, Catatan)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _toggleSelesai(item, !item.isDone),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          decoration: item.isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: item.isDone
                              ? Colors.grey.shade600
                              : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          // Badge Kategori
                          _buildItemBadge(
                            icon: _getCategoryIcon(item.category),
                            text: item.category,
                            color: item.isDone
                                ? Colors.grey.shade500
                                : _primaryRed,
                            bgColor: item.isDone
                                ? Colors.grey.shade100
                                : Colors.red.shade50,
                            borderColor: item.isDone
                                ? Colors.grey.shade300
                                : Colors.red.shade200,
                          ),

                          // Badge Prioritas
                          _buildItemBadge(
                            icon: Icons.flag,
                            text: item.priority,
                            color: item.isDone
                                ? Colors.grey.shade500
                                : priorityColor,
                            bgColor: item.isDone
                                ? Colors.grey.shade100
                                : priorityColor.withValues(alpha: 0.1),
                            borderColor: item.isDone
                                ? Colors.grey.shade300
                                : priorityColor.withValues(alpha: 0.35),
                          ),

                          // Badge Tenggat Waktu
                          if (item.dueDate.isNotEmpty)
                            _buildItemBadge(
                              icon: Icons.calendar_today,
                              text: item.dueDate,
                              color: Colors.grey.shade700,
                              bgColor: Colors.grey.shade100,
                              borderColor: Colors.grey.shade300,
                            ),

                          if (deadlineLabel != null)
                            _buildItemBadge(
                              icon: deadlineLabel == 'Terlambat'
                                  ? Icons.warning_amber_rounded
                                  : Icons.today,
                              text: deadlineLabel,
                              color: deadlineLabel == 'Terlambat'
                                  ? Colors.red.shade800
                                  : Colors.orange.shade900,
                              bgColor: deadlineLabel == 'Terlambat'
                                  ? Colors.red.shade50
                                  : Colors.orange.shade50,
                              borderColor: deadlineLabel == 'Terlambat'
                                  ? Colors.red.shade200
                                  : Colors.orange.shade200,
                            ),

                          // Badge Status Selesai
                          if (item.isDone)
                            _buildItemBadge(
                              icon: Icons.check_circle,
                              text: 'Selesai',
                              color: Colors.green.shade700,
                              bgColor: Colors.green.shade50,
                              borderColor: Colors.green.shade300,
                            ),
                        ],
                      ),

                      // Catatan tambahan (disembunyikan jika mode ringkas aktif)
                      if (!_isCompactView && item.notes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.notes,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: item.isDone
                                ? Colors.grey.shade500
                                : Colors.black54,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Tombol Aksi: IconButton Edit (Update) & IconButton Hapus (Delete)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit Tugas',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.edit_outlined,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                  onPressed: () => _tampilkanDialogForm(existingItem: item),
                ),
                IconButton(
                  tooltip: 'Hapus Tugas',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_outline,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                  onPressed: () => _hapusTugas(item),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemBadge({
    required IconData icon,
    required String text,
    required Color color,
    required Color bgColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: borderColor, width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: color),
          const SizedBox(width: 3.5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadge({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 4),
          Text(
            '$count $label',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
