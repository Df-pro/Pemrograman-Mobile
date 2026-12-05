import 'package:flutter/material.dart';

import 'pages/todo_list_page.dart';

export 'models/todo_item.dart';
export 'pages/todo_list_page.dart';

/// Entry point standar aplikasi Flutter (`lib/main.dart`).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KopdesTodoApp());
}

/// Widget root aplikasi To Do List Interaktif - Kopdes Merah Putih.
class KopdesTodoApp extends StatelessWidget {
  const KopdesTodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'To Do List Interaktif - Kopdes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC62828),
          primary: const Color(0xFFC62828),
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: Colors.black87,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFC62828),
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 2,
          shadowColor: Colors.black26,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFC62828),
          foregroundColor: Colors.white,
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.green.shade600;
            }
            return null;
          }),
        ),
      ),
      home: const TodoListPage(),
    );
  }
}
