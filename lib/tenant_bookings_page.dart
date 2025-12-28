import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart'; // Buat copy text
import 'group_chat_page.dart'; // <--- PENTING: Import halaman chat

class TenantBookingsPage extends StatefulWidget {
  const TenantBookingsPage({super.key});

  @override
  State<TenantBookingsPage> createState() => _TenantBookingsPageState();
}

class _TenantBookingsPageState extends State<TenantBookingsPage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;

  void _uploadPayment(String docId) {
    TextEditingController linkController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Upload Payment Proof"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Upload receipt to Google Drive (Public), and paste the link here."),
            const SizedBox(height: 10),
            TextField(
              controller: linkController,
              decoration: const InputDecoration(labelText: "Google Drive Link", border: OutlineInputBorder(), prefixIcon: Icon(Icons.link)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (linkController.text.isNotEmpty) {
                Navigator.pop(context);
                try {
                  await FirebaseFirestore.instance.collection('bookings').doc(docId).update({
                    'status': 'reviewing',
                    'payment_proof': linkController.text.trim(),
                  });
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Payment uploaded!")));
                } catch (e) {
                  // Error
                }
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(title: const Text("My Applications"), backgroundColor: Colors.white, elevation: 1),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('tenant_uid', isEqualTo: currentUser?.uid)
            .orderBy('created_at', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Waiting for index..."));
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No bookings yet.", style: TextStyle(color: Colors.grey)));
          }

          final myBookings = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: myBookings.length,
            itemBuilder: (context, index) {
              var data = myBookings[index].data() as Map<String, dynamic>;
              String docId = myBookings[index].id;
              String status = data['status'] ?? 'pending';
              String paymentInfo = data['payment_instruction'] ?? ''; // Info Rekening dari EO

              Color statusColor = Colors.orange;
              String statusText = "PENDING";

              if (status == 'approved') { statusColor = Colors.blue; statusText = "APPROVED - PAY NOW"; }
              else if (status == 'reviewing') { statusColor = Colors.purple; statusText = "VERIFYING PAYMENT"; }
              else if (status == 'completed') { statusColor = Colors.green; statusText = "COMPLETED"; }
              else if (status == 'rejected') { statusColor = Colors.red; statusText = "REJECTED"; }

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
                          Expanded(child: Text(data['event_title'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                            child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text("Price: IDR ${data['price']}", style: const TextStyle(color: Colors.grey)),

                      const SizedBox(height: 15),

                      // --- AREA INFO PEMBAYARAN (Hanya muncul jika Approved) ---
                      if (status == 'approved' && paymentInfo.isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 15),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Payment Instructions (From EO):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue)),
                              const SizedBox(height: 5),
                              SelectableText(
                                paymentInfo,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 5),
                              const Text("(Copy the details above)", style: TextStyle(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        ),

                      if (status == 'approved')
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _uploadPayment(docId),
                            icon: const Icon(Icons.upload_file),
                            label: const Text("Upload Payment Proof"),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                          ),
                        ),

                      if (status == 'reviewing')
                        const Text("Please wait, EO is checking your payment...", style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.purple)),

                      // --- AREA COMPLETED (ADA TOMBOL CHAT) ---
                      if (status == 'completed')
                        Column(
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center, // Biar rapi di tengah
                              children: [
                                Icon(Icons.check_circle, color: Colors.green, size: 16),
                                SizedBox(width: 5),
                                Text("Booth Secured!", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // --- TOMBOL JOIN GROUP CHAT ---
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => GroupChatPage(
                                        eventId: data['event_id'], // ID Event untuk room chat
                                        eventTitle: data['event_title'],
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat),
                                label: const Text("Open Group Chat"),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                              ),
                            ),
                          ],
                        ),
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