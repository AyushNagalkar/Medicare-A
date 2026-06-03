import 'package:flutter/material.dart';
import 'package:temp/pages/splash.dart';
import 'package:temp/theme_manager.dart';
var Theme_color = const Color.fromARGB(255, 60, 152, 232);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeManager = ThemeManager();
  await themeManager.loadTheme();
  runApp(MyApp(themeManager: themeManager));
}

class MyApp extends StatelessWidget {
  final ThemeManager themeManager;
  const MyApp({super.key, required this.themeManager});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: themeManager.isDarkMode,
      builder: (context, isDark, _) {
        final colorScheme = ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 60, 152, 232),
          brightness: isDark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: const Color.fromARGB(255, 60, 152, 232),
          secondary: const Color.fromARGB(255, 155, 251, 176),
        );

        final themeData = ThemeData(
          useMaterial3: true,
          colorScheme: colorScheme,
          scaffoldBackgroundColor: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
          appBarTheme: AppBarTheme(
            backgroundColor: colorScheme.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
          ),
          cardTheme: const CardThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            elevation: 2,
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themeData,
          darkTheme: themeData,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const splash(),
        );
      },
    );
  }
}