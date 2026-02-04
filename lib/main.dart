import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (kIsWeb) {
      // Configuration for Web (extracted from google-services.json where possible)
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyBgZOixIKqanjG4d8vhvPwlaTQ3Y2BuYBs",
          appId:
              "1:406304507784:web:ead9fd0960f7b395581c3d", // Common pattern, user might need to verify
          messagingSenderId: "406304507784",
          projectId: "vocal-draft-ai",
          storageBucket: "vocal-draft-ai.firebasestorage.app",
        ),
      );
    } else {
      // Automatic detection for Android/iOS via config files
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint("Firebase initialization failed: $e");
  }

  bool loggedIn = await AuthService.isLoggedIn();

  runApp(MyApp(isLoggedIn: loggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VocalDraft AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: isLoggedIn ? const DashboardScreen() : const LoginScreen(),
    );
  }
}
