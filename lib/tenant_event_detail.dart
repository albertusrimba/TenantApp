import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TenantEventDetailPage extends StatefulWidget {
  final String docId; // ID Event
  final Map<String, dynamic> eventData; // Data Event lengkap

  const TenantEventDetailPage({super.key, required this.docId, required this.eventData});

  @override
  State<TenantEventDetailPage> createState() => _TenantEventDetailPageState();
}

class _TenantEventDetailPageState extends State<TenantEventDetailPage> {
  // Controller untuk pesan tambahan ke EO
  final _noteController = TextEditingController();
  bool _isLoading = false;

  // --- FUNGSI BOOKING / PENGAJUAN SEWA ---
  Future<void> _submitBooking() async {
    // 1. Cek apakah user sudah mengisi pesan (Opsional sih, tapi bagus ada validasi)
    if (_noteController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please describe what you sell (Note to EO)")));
      return;
    }

    setState(() { _isLoading = true; });

    try {
      // Ambil data user Tenant yang sedang login
      User? user = FirebaseAuth.instance.currentUser;
      String tenantId = user!.uid;

      // Ambil Nama/Email Tenant dari database users (Supaya EO tahu siapa yang booking)
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(tenantId).get();
      String tenantName = userDoc.get('name');
      String tenantEmail = userDoc.get('email');

      // 2. SIMPAN DATA KE COLLECTION 'bookings'
      await FirebaseFirestore.instance.collection('bookings').add({
        'event_id': widget.docId,
        'event_title': widget.eventData['title'],
        'eo_uid': widget.eventData['eo_uid'], // Penting! Biar EO bisa filter pesanan dia
        'tenant_uid': tenantId,
        'tenant_name': tenantName,
        'tenant_email': tenantEmail,
        'note': _noteController.text.trim(), // Apa yang dijual tenant
        'status': 'pending', // Status awal: Menunggu Persetujuan
        'price': widget.eventData['price'],
        'created_at': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        // Tampilkan Sukses
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Success!"),
            content: const Text("Your application has been sent to the Event Organizer. Please wait for approval."),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Tutup Dialog
                  Navigator.pop(context); // Kembali ke Dashboard
                },
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ambil data biar kodingan lebih pendek
    var data = widget.eventData;

    return Scaffold(
      backgroundColor: Colors.white,
      // Gambar Header Full Screen di atas
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250.0,
            floating: false,
            pinned: true,
            backgroundColor: Colors.deepPurple,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(data['title'],
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, shadows: [Shadow(color: Colors.black, blurRadius: 10)])
              ),
              background: Image.network(
                data['image_url'] ?? '',
                fit: BoxFit.cover,
                errorBuilder: (ctx, _, __) => Container(color: Colors.grey, child: const Icon(Icons.broken_image, size: 50, color: Colors.white)),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status & Harga
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.green[100], borderRadius: BorderRadius.circular(20)),
                        child: Text("Status: ${data['status']}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      ),
                      Text("IDR ${data['price']}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Info Icon (Tanggal & Lokasi)
                  Row(children: [const Icon(Icons.calendar_today, color: Colors.grey), const SizedBox(width: 10), Text(data['date'] ?? '-')]),
                  const SizedBox(height: 10),
                  Row(children: [const Icon(Icons.location_on, color: Colors.grey), const SizedBox(width: 10), Text(data['location'] ?? '-')]),

                  const Divider(height: 30),

                  // Deskripsi
                  const Text("Description", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(data['description'] ?? 'No description provided.', style: const TextStyle(color: Colors.grey, height: 1.5)),

                  const Divider(height: 30),

                  // Form Booking (Pesan ke EO)
                  const Text("Apply for Booth", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  const Text("Tell the EO what you are selling:", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Ex: I sell homemade burgers and ice tea...",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Tombol Booking
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isLoading ? null : _submitBooking,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("SUBMIT APPLICATION", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}