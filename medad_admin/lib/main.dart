import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'firebase_options.dart';
import 'models/app_appearance.dart';
import 'services/app_settings_store.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('ar');
  AppAppearance _appearance = const AppAppearance();

  @override
  void initState() {
    super.initState();
    final savedLanguage = readAppSetting('medad.admin.locale');
    if (savedLanguage == 'ar' || savedLanguage == 'en') {
      _locale = Locale(savedLanguage!);
    }

    final savedAppearance = readAppSetting('medad.admin.appearance');
    if (savedAppearance != null) {
      try {
        final settings = jsonDecode(savedAppearance) as Map<String, dynamic>;
        final themeModeName = settings['themeMode'];
        final themeMode = ThemeMode.values.firstWhere(
          (mode) => mode.name == themeModeName,
          orElse: () => ThemeMode.light,
        );
        final accentColor = settings['accentColor'];
        final backgroundColor = settings['backgroundColor'];
        final foregroundColor = settings['foregroundColor'];

        _appearance = AppAppearance(
          themeMode: themeMode,
          accentColor: Color(accentColor is int ? accentColor : 0xFF168C83),
          backgroundColor: backgroundColor is int
              ? Color(backgroundColor)
              : null,
          foregroundColor: foregroundColor is int
              ? Color(foregroundColor)
              : null,
          themePreset: settings['themePreset'] is String
              ? settings['themePreset'] as String
              : 'Medad',
        );
      } catch (_) {
        // Ignore invalid saved data and start with the default appearance.
      }
    }
  }

  void _changeLocale(Locale locale) {
    writeAppSetting('medad.admin.locale', locale.languageCode);
    setState(() => _locale = locale);
  }

  void _changeAppearance(AppAppearance appearance) {
    writeAppSetting(
      'medad.admin.appearance',
      jsonEncode({
        'themeMode': appearance.themeMode.name,
        'accentColor': appearance.accentColor.toARGB32(),
        'backgroundColor': appearance.backgroundColor?.toARGB32(),
        'foregroundColor': appearance.foregroundColor?.toARGB32(),
        'themePreset': appearance.themePreset,
      }),
    );
    setState(() => _appearance = appearance);
  }

  ThemeData _buildTheme(Brightness brightness) {
    final customBackground = _appearance.backgroundColor;
    final customForeground = _appearance.foregroundColor ??
        (customBackground == null
            ? null
            : customBackground.computeLuminance() > .5
                ? const Color(0xFF193243)
                : const Color(0xFFEAF0F4));
    final baseTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _appearance.accentColor,
        brightness: brightness,
      ).copyWith(
        onSurface: customForeground,
        onSurfaceVariant: customForeground,
      ),
      fontFamily: 'Cairo',
      useMaterial3: true,
    );
    return baseTheme.copyWith(
      scaffoldBackgroundColor: customBackground ?? baseTheme.colorScheme.surface,
      canvasColor: customBackground ?? baseTheme.colorScheme.surface,
      cardColor: baseTheme.colorScheme.surface,
      textTheme: baseTheme.textTheme.apply(
        bodyColor: baseTheme.colorScheme.onSurface,
        displayColor: baseTheme.colorScheme.onSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مدد - لوحة التحكم',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      themeMode: _appearance.themeMode,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      initialRoute: '/',
      routes: {
        '/': (context) => StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasData) {
              return DashboardScreen(
                onLocaleChanged: _changeLocale,
                appearance: _appearance,
                onAppearanceChanged: _changeAppearance,
              );
            }

            return AdminLoginScreen(
              onLocaleChanged: _changeLocale,
            );
          },
        ),
      },
    );
  }
}
