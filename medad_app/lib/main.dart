
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/appwrite_service.dart';
import 'services/auth_service.dart';
import 'auth_wrapper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Load environment variables
  await _loadEnvironment();

  // 2. Initialize Firebase
  await _initializeFirebase();

  // 3. Activate Firebase App Check
  await _activateAppCheck();

  // 4. Launch application immediately
  runApp(const MyApp());

  // 5. Run network diagnostics without blocking the UI
  unawaited(_runStartupDiagnostics());
}

/// Load environment variables
Future<void> _loadEnvironment() async {
  try {
    await dotenv.load(fileName: '.env.development');
    debugPrint('✅ Environment loaded');
  } catch (e) {
    debugPrint('❌ Environment load failed: $e');
  }
}

/// Initialize Firebase
Future<void> _initializeFirebase() async {
  try {
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android uses google-services.json
      await Firebase.initializeApp();
    } else {
      // Other configured platforms use Firebase options
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    debugPrint(
      '✅ Firebase initialized: '
      '${Firebase.app().options.projectId}',
    );
  } catch (e, stackTrace) {
    debugPrint('❌ Firebase initialization failed: $e');
    debugPrintStack(stackTrace: stackTrace);
    rethrow;
  }
}

/// Activate Firebase App Check
Future<void> _activateAppCheck() async {
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),

      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );

    debugPrint('✅ App Check activation completed');
  } catch (e, stackTrace) {
    debugPrint('❌ App Check activation failed: $e');
    debugPrintStack(stackTrace: stackTrace);
  }
}

/// Run startup diagnostics
Future<void> _runStartupDiagnostics() async {
  debugPrint('========== MEDAD SERVICE DIAGNOSTICS ==========');

  // Firebase App Check token verification
  await _verifyAppCheckToken();

  // Appwrite connection verification
  await _verifyAppwriteConnection();

  debugPrint('========== DIAGNOSTICS COMPLETED ==========');
}

/// Verify App Check token without exposing the token
Future<void> _verifyAppCheckToken() async {
  try {
    final token = await FirebaseAppCheck.instance
        .getToken()
        .timeout(const Duration(seconds: 12));

    if (token != null && token.isNotEmpty) {
      debugPrint('✅ App Check token acquired successfully');
    } else {
      debugPrint('⚠️ App Check token is unavailable');
    }
  } on TimeoutException {
    debugPrint('⏱️ App Check token request timed out');
  } catch (e) {
    debugPrint('❌ App Check token verification failed: $e');
  }
}

/// Verify Appwrite connection
Future<void> _verifyAppwriteConnection() async {
  try {
    final response = await AppwriteService.ping().timeout(
      const Duration(seconds: 10),
    );

    debugPrint('✅ Appwrite connected: $response');
  } on TimeoutException {
    debugPrint('⏱️ Appwrite connection timed out');
  } catch (e) {
    debugPrint('❌ Appwrite connection failed: $e');
  }
}

/// Main application
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthService(),
        ),
      ],
      child: MaterialApp(
        title: 'مدد',
        debugShowCheckedModeBanner: false,

        theme: ThemeData(
          primarySwatch: Colors.teal,
          fontFamily: 'Cairo',
          useMaterial3: true,

          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
          ),
        ),

        home: const AuthWrapper(),
      ),
    );
  }
}
