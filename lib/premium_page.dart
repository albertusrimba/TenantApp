import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  bool _isLoading = false;

  // LOGIKA PEMBAYARAN SIMULASI (VIP)
  Future<void> _buyPremium(int months, int price) async {
    setState(() => _isLoading = true);

    // Simulasi loading bayar...
    await Future.delayed(const Duration(seconds: 2));

    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Hitung Tanggal Expired (Sekarang + Durasi Paket)
        DateTime newExpire = DateTime.now().add(Duration(days: months * 30));

        // Update Database User
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'vip_status': true,
          'vip_expire': Timestamp.fromDate(newExpire),
        });

        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text("Payment Successful!"),
              content: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, size: 50, color: Colors.amber),
                  SizedBox(height: 10),
                  Text("You are now a Verified Tenant! Your profile will be prioritized."),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context); // Tutup Dialog
                    Navigator.pop(context); // Kembali ke Dashboard
                  },
                  child: const Text("Great!"),
                )
              ],
            ),
          );
        }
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
      appBar: AppBar(
        title: const Text("Upgrade to Premium", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.workspace_premium, size: 80, color: Colors.amber),
            const SizedBox(height: 10),
            const Text("Boost Your Business!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text("Get verified badge, priority listing, and auto-recommendation.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 30),

            // Paket 1 Bulan
            _buildPackageCard("Starter", "1 Month Access", "IDR 10.000", 1, 10000),
            const SizedBox(height: 15),

            // Paket 3 Bulan (Best Value)
            _buildPackageCard("Pro Saver", "3 Months Access", "IDR 25.000", 3, 25000, isBest: true),
            const SizedBox(height: 15),

            // Paket 6 Bulan
            _buildPackageCard("Business Elite", "6 Months Access", "IDR 40.000", 6, 40000),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageCard(String title, String duration, String price, int months, int priceInt, {bool isBest = false}) {
    return GestureDetector(
      onTap: _isLoading ? null : () => _buyPremium(months, priceInt),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isBest ? Colors.deepPurple.withOpacity(0.05) : Colors.white,
          border: Border.all(color: isBest ? Colors.deepPurple : Colors.grey[300]!, width: isBest ? 2 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isBest)
                  Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.deepPurple, borderRadius: BorderRadius.circular(4)),
                    child: const Text("BEST VALUE", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(duration, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(price, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isBest ? Colors.deepPurple : Colors.black)),
                const Text("Select Plan", style: TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            )
          ],
        ),
      ),
    );
  }
}