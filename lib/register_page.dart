import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'splash_screen.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Pilihan Role
  String _selectedRole = 'tenant';

  // Pilihan Kategori (Hanya untuk Tenant)
  String? _selectedCategory;
  final List<String> _categories = ['Food & Beverage', 'Fashion', 'Craft & Art', 'Service/Jasa', 'Electronics', 'Others'];

  bool _isLoading = false;

  Future<void> _register() async {
    // Validasi Input
    if (_nameController.text.isEmpty || _emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    if (_selectedRole == 'tenant' && _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select your business category")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Buat Akun Auth
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 2. Simpan Data Lengkap ke Firestore
      await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'role': _selectedRole,
        'category': _selectedRole == 'tenant' ? _selectedCategory : null, // Simpan kategori
        'vip_status': false, // Default belum VIP
        'vip_expire': null,
        'created_at': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const SplashScreen()));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.storefront, size: 80, color: Colors.deepPurple),
              const SizedBox(height: 20),
              const Text("Create Account", textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),
              const Text("Join TenantLink community", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 30),

              // Form Input
              TextField(controller: _nameController, decoration: _inputDecor("Full Name", Icons.person)),
              const SizedBox(height: 15),
              TextField(controller: _emailController, decoration: _inputDecor("Email Address", Icons.email)),
              const SizedBox(height: 15),
              TextField(controller: _passwordController, obscureText: true, decoration: _inputDecor("Password", Icons.lock)),
              const SizedBox(height: 15),

              // Pilihan Role (Desain Elegan)
              Row(
                children: [
                  Expanded(child: _buildRoleCard("Tenant", "I want to sell", 'tenant')),
                  const SizedBox(width: 10),
                  Expanded(child: _buildRoleCard("Organizer", "I host events", 'eo')),
                ],
              ),
              const SizedBox(height: 15),

              // Dropdown Kategori (Hanya muncul jika Tenant)
              if (_selectedRole == 'tenant')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategory,
                      hint: const Text("Select Business Category"),
                      isExpanded: true,
                      items: _categories.map((String cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedCategory = val),
                    ),
                  ),
                ),
              if (_selectedRole == 'tenant') const SizedBox(height: 20),

              // Tombol Register
              ElevatedButton(
                onPressed: _isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0, // Flat design (Elegant)
                ),
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("REGISTER NOW", style: TextStyle(fontWeight: FontWeight.bold)),
              ),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Already have an account? "),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text("Login", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget Helper untuk Pilihan Role yang Elegan
  Widget _buildRoleCard(String title, String subtitle, String value) {
    bool isSelected = _selectedRole == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.deepPurple.withOpacity(0.1) : Colors.grey[50],
          border: Border.all(color: isSelected ? Colors.deepPurple : Colors.grey[300]!),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.deepPurple : Colors.black87)),
            Text(subtitle, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecor(String hint, IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.grey),
      hintText: hint,
      filled: true,
      fillColor: Colors.grey[50],
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}