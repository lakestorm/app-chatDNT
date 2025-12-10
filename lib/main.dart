// lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/login_screen.dart';

// Bỏ import 'firebase_service.dart' (không cần ở đây nữa)

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo Firebase với timeout để tránh block app
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    debugPrint('✅ Firebase initialized successfully');
  } on TimeoutException {
    debugPrint(
      '⚠️ Firebase initialization timeout - app will continue without Firebase',
    );
  } catch (e) {
    debugPrint('⚠️ Lỗi khởi tạo Firebase: $e');
    debugPrint('⚠️ Vui lòng kiểm tra cấu hình Firebase!');
    // Vẫn chạy app nhưng sẽ có lỗi khi dùng Firebase
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zelu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const SplashScreen(), // Bắt đầu với SplashScreen
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  // ĐÃ BỎ `_firebaseService`

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    await Future.delayed(const Duration(seconds: 2));

    // ĐÃ SỬA LỖI ASYNC GAP
    // Vì không còn "phiên đăng nhập", luôn đi đến LoginScreen
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Giữ nguyên UI của SplashScreen
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.admin_panel_settings, size: 100, color: Colors.blue),
            SizedBox(height: 24),
            Text(
              'Admin Flutter',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
