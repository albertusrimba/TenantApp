import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EOBookingsPage extends StatefulWidget {
  const EOBookingsPage({super.key});

  @override
  State<EOBookingsPage> createState() => _EOBookingsPageState();
}

class _EOBookingsPageState extends State<EOBookingsPage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // Helper convert drive link
  String _convertDriveLinkToImage(String originalLink) {
    if (originalLink.contains('drive.google.com') && !originalLink.contains('export=view')) {
      RegExp regExp = RegExp(r'/d/([a-zA-Z0-9_-]+)');
      var match = regExp.firstMatch(originalLink);
      if (match != null) {
        String? id = match.group(1);
        return "https://drive.google.com/uc?export=view&id=$id";
      }
    }
    return originalLink;
  }

  // --- FUNGSI APPROVE DENGAN INFO PEMBAYARAN ---
  void _approveWithPaymentInfo(String docId) {
    TextEditingController paymentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Approve & Send Invoice"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Please provide payment details for the Tenant:"),
            const SizedBox(height: 10),
            TextField(
              controller: paymentController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: "Ex: Transfer to BCA 1234567890 (EO Name) or GoPay 0812...",
                border: OutlineInputBorder(),
                labelText: "Payment Instructions",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (paymentController.text.isNotEmpty) {
                Navigator.pop(context); // Tutup Dialog
                try {
                  // Update status jadi approved DAN simpan instruksi pembayaran
                  await FirebaseFirestore.instance.collection('bookings').doc(docId).update({
                    'status': 'approved',
                    'payment_instruction': paymentController.text.trim(),
                  });
                  if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Order Approved! Invoice sent to Tenant.")));
                } catch (e) {
                  // Error handling
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill in payment details!")));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text("Send Approval"),
          ),
        ],
      ),
    );
  }

  // --- FUNGSI UPDATE STATUS LAINNYA (REJECT/COMPLETE) ---
  Future<void> _updateStatus(String docId, String newStatus) async {
    await FirebaseFirestore.instance.collection('bookings').doc(docId).update({'status': newStatus});
  }

  // --- FUNGSI LIHAT BUKTI BAYAR ---
  void _checkPaymentProof(String docId, String proofLink) {
    String imageUrl = _convertDriveLinkToImage(proofLink);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Verify Payment"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Check if the amount matches."),
            const SizedBox(height: 10),
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (ctx, _, __) => const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
                loadingBuilder: (ctx, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator()),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _updateStatus(docId, 'completed');
              if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Payment Confirmed! Order Completed.")));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text("Confirm & Complete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(title: const Text("Incoming Orders"), backgroundColor: Colors.white, elevation: 1),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('eo_uid', isEqualTo: currentUser?.uid)
            .orderBy('created_at', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Waiting for index..."));
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No orders yet.", style: TextStyle(color: Colors.grey)));
          }

          final orders = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              var data = orders[index].data() as Map<String, dynamic>;
              String docId = orders[index].id;
              String status = data['status'] ?? 'pending';
              String paymentProof = data['payment_proof'] ?? '';

              Color statusColor = Colors.orange;
              if (status == 'approved') statusColor = Colors.blue;
              if (status == 'reviewing') statusColor = Colors.purple;
              if (status == 'completed') statusColor = Colors.green;
              if (status == 'rejected') statusColor = Colors.red;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(data['event_title'] ?? 'Event', style: const TextStyle(fontWeight: FontWeight.bold))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                            child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(children: [const Icon(Icons.person, size: 14), const SizedBox(width: 5), Text(data['tenant_name'] ?? 'Unknown')]),
                      const SizedBox(height: 5),
                      Text("Note: ${data['note']}", style: const TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic)),

                      const SizedBox(height: 15),

                      if (status == 'pending')
                        Row(
                          children: [
                            Expanded(child: OutlinedButton(onPressed: () => _updateStatus(docId, 'rejected'), child: const Text("Reject", style: TextStyle(color: Colors.red)))),
                            const SizedBox(width: 10),
                            Expanded(child: ElevatedButton(onPressed: () => _approveWithPaymentInfo(docId), child: const Text("Approve"))), // Panggil Dialog Baru
                          ],
                        ),

                      if (status == 'approved')
                        const Text("Waiting for tenant payment...", style: TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.bold)),

                      if (status == 'reviewing')
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _checkPaymentProof(docId, paymentProof),
                            icon: const Icon(Icons.image),
                            label: const Text("Check Payment Proof"),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                          ),
                        ),

                      if (status == 'completed')
                        const Center(child: Text("ORDER COMPLETED ✅", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}