import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_page.dart';
import 'tenant_dashboard.dart';
import 'eo_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    // Tunggu sebentar biar logo tampil (estetika)
    await Future.delayed(const Duration(seconds: 2));

    User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // Belum Login -> Ke Login Page
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const LoginPage()));
      }
    } else {
      // Sudah Login -> Cek Role di Database
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          String role = userDoc.get('role');
          if (mounted) {
            if (role == 'tenant') {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const TenantDashboard()));
            } else if (role == 'eo') {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const EODashboard()));
            } else {
              // Role tidak jelas -> Logout paksa
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const LoginPage()));
            }
          }
        }
      } catch (e) {
        // Error koneksi -> Logout
        await FirebaseAuth.instance.signOut();
        if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const LoginPage()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.storefront, size: 100, color: Colors.white),
            SizedBox(height: 20),
            Text("TenantLink", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
            SizedBox(height: 20),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}