import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Buat baca database
import 'register_page.dart'; // Import halaman register agar bisa pindah
import 'tenant_dashboard.dart'; // Import Dashboard Tenant
import 'eo_dashboard.dart'; // Import Dashboard EO

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controller untuk menangkap input text
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Status loading
  bool _isLoading = false;

  // Fungsi Login ke Firebase dengan Pengecekan Role
  Future<void> _loginUser() async {
    // Validasi input kosong
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password')),
      );
      return;
    }

    setState(() { _isLoading = true; }); // Mulai loading

    try {
      // 1. Proses Login ke Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 2. Ambil Data Role dari Database Firestore
      String uid = userCredential.user!.uid;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (userDoc.exists) {
        // Ambil data 'role' dari dalam dokumen
        // Pastikan field di database tulisannya 'role' (kecil semua)
        String role = userDoc.get('role');

        if (mounted) {
          // 3. Logika Percabangan (Navigasi)
          if (role == 'tenant') {
            // Jika Tenant, masuk ke Dashboard Tenant
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const TenantDashboard())
            );
          } else if (role == 'eo') {
            // Jika EO, masuk ke Dashboard EO
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const EODashboard())
            );
          } else {
            // Jaga-jaga kalau role-nya aneh/typo (Error dalam Bahasa Inggris)
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: Role "$role" not recognized')),
            );
          }
        }
      } else {
        // Jika login auth sukses, tapi datanya tidak ada di collection 'users'
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error: User data not found in database')),
          );
        }
      }

    } on FirebaseAuthException catch (e) {
      // Handle jika password salah atau email tidak ditemukan
      String message = "Login Failed: ${e.message}";
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Login TenantLink"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      // Menggunakan Center & SingleChildScrollView agar layar bisa discroll
      // dan tidak error garis kuning saat keyboard muncul.
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo atau Judul Besar
                const Icon(Icons.storefront, size: 80, color: Colors.deepPurple),
                const SizedBox(height: 20),
                const Text(
                  "Welcome Back!",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),

                // --- INPUT EMAIL ---
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: "Email Address",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 20),

                // --- INPUT PASSWORD ---
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Password",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 30),

                // --- LOGIN BUTTON ---
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isLoading ? null : _loginUser,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("LOGIN", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),

                const SizedBox(height: 20),

                // --- LINK KE REGISTER ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account? "),
                    GestureDetector(
                      onTap: () {
                        // Pindah ke Halaman Register
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const RegisterPage()),
                        );
                      },
                      child: const Text(
                        "Sign Up",
                        style: TextStyle(
                          color: Colors.deepPurple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}