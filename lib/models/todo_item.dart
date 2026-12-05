class TodoItem {
  int? id;
  String title;
  String category;
  String priority;
  String dueDate;
  String notes;
  bool isDone;

  TodoItem({
    this.id,
    required this.title,
    required this.category,
    this.priority = 'Sedang',
    this.dueDate = '',
    this.notes = '',
    this.isDone = false,
  });

  /// Mengonversi objek [TodoItem] menjadi [Map] untuk disimpan ke SQLite / JSON.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category,
      'priority': priority,
      'dueDate': dueDate,
      'notes': notes,
      // SQLite tidak punya tipe bool murni, sehingga disimpan sebagai 1 atau 0
      'isDone': isDone ? 1 : 0,
    };
  }

  /// Membuat objek [TodoItem] dari baris hasil query SQLite / JSON [Map].
  factory TodoItem.fromMap(Map<String, dynamic> map) {
    final dynamic rawDone = map['isDone'];
    final bool doneValue = rawDone is bool ? rawDone : (rawDone == 1);

    return TodoItem(
      id: map['id'] as int?,
      title: (map['title'] ?? '') as String,
      category: (map['category'] ?? '') as String,
      priority: (map['priority'] ?? 'Sedang') as String,
      dueDate: (map['dueDate'] ?? '') as String,
      notes: (map['notes'] ?? '') as String,
      isDone: doneValue,
    );
  }

  /// Membuat salinan [TodoItem] dengan beberapa field yang diperbarui.
  TodoItem copyWith({
    int? id,
    String? title,
    String? category,
    String? priority,
    String? dueDate,
    String? notes,
    bool? isDone,
  }) {
    return TodoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      notes: notes ?? this.notes,
      isDone: isDone ?? this.isDone,
    );
  }
}
