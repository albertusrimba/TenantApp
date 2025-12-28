import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // File konfigurasi otomatis dari Firebase
import 'splash_screen.dart'; // <--- PENTING: Import halaman Splash Screen yang baru dibuat

void main() async {
  // Memastikan binding Flutter siap sebelum menjalankan kode async (seperti Firebase)
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi koneksi ke Firebase berdasarkan platform (Android/iOS/Web)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Menghilangkan banner 'Debug' di pojok kanan atas
      title: 'TenantLink', // Nama Aplikasi
      theme: ThemeData(
        // Mengatur tema warna utama aplikasi (Ungu)
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      // Mengatur halaman pertama yang muncul saat aplikasi dibuka
      // Kita ganti dari LoginPage ke SplashScreen agar ada pengecekan login otomatis
      home: const SplashScreen(),
    );
  }
}