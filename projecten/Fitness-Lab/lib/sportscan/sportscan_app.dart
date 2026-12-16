import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'sport_scan_screen.dart';

class SportScanLabApp extends StatefulWidget {
  const SportScanLabApp({super.key});

  @override
  State<SportScanLabApp> createState() => _SportScanLabAppState();
}

class _SportScanLabAppState extends State<SportScanLabApp> {
  Locale _locale = const Locale('nl');

  void _setLanguage(String languageCode) {
    if (!const {'nl', 'ar'}.contains(languageCode)) return;
    setState(() => _locale = Locale(languageCode));
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1E4964);
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ).copyWith(
          primary: seed,
          secondary: const Color(0xFF4E9B91),
          surface: Colors.white,
          error: const Color(0xFFB44949),
        );
    return MaterialApp(
      title: 'SportScan Lab',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: const [Locale('nl'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF4F6F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1B2A38),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(0xFF263645),
          displayColor: const Color(0xFF182A3A),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF7F9FB),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE3E9)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE3E9)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: seed, width: 1.5),
          ),
        ),
      ),
      home: SportScanLabScreen(onLanguageChanged: _setLanguage),
    );
  }
}
