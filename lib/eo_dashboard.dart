import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_event_page.dart';
import 'edit_event_page.dart';
import 'eo_bookings_page.dart';
import 'profile_page.dart'; // Import Profile
import 'group_chat_page.dart'; // <--- PENTING: Import Halaman Chat

class EODashboard extends StatefulWidget {
  const EODashboard({super.key});

  @override
  State<EODashboard> createState() => _EODashboardState();
}

class _EODashboardState extends State<EODashboard> {
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // --- LOGIKA HAPUS BERSIH (Event + Booking) ---
  void _deleteEvent(String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Event?"),
        content: const Text("This will delete the event AND all associated bookings. This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                // 1. Hapus Eventnya
                await FirebaseFirestore.instance.collection('events').doc(docId).delete();

                // 2. Hapus Booking yang berhubungan dengan event ini
                // (Query: cari booking dengan event_id == docId)
                var bookings = await FirebaseFirestore.instance.collection('bookings').where('event_id', isEqualTo: docId).get();
                for (var doc in bookings.docs) {
                  await doc.reference.delete();
                }

                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Event & Bookings deleted!")));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
              }
            },
            child: const Text("Delete All", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.orange, Colors.deepOrange]),
          ),
        ),
        title: const Text("Organizer Dashboard", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        actions: [
          IconButton(
            tooltip: "Incoming Orders",
            icon: const Icon(Icons.assignment_ind, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const EOBookingsPage())),
          ),
          // Tombol Profil (Pengganti Logout Langsung)
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage())),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("My Events", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('events')
                    .where('eo_uid', isEqualTo: currentUser?.uid)
                    .orderBy('created_at', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text("No events yet. Create one!", style: TextStyle(color: Colors.grey)));
                  }

                  final events = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      var eventData = events[index].data() as Map<String, dynamic>;
                      String docId = events[index].id;

                      return BouncingCard(
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 8,
                          child: Column(
                            children: [
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    child: Image.network(
                                      eventData['image_url'] ?? '',
                                      height: 180, width: double.infinity, fit: BoxFit.cover,
                                      errorBuilder: (ctx, _, __) => Container(height: 180, color: Colors.grey[300], child: const Icon(Icons.broken_image)),
                                    ),
                                  ),
                                  // --- TOMBOL-TOMBOL AKSI (CHAT, EDIT, DELETE) ---
                                  Positioned(
                                    top: 10, right: 10,
                                    child: Container(
                                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(20)),
                                      child: Row(
                                        children: [
                                          // 1. Tombol Chat Group (Teal)
                                          IconButton(
                                            icon: const Icon(Icons.chat_bubble, color: Colors.teal),
                                            tooltip: "Group Chat",
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => GroupChatPage(
                                                    eventId: docId,
                                                    eventTitle: eventData['title'],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          Container(width: 1, height: 20, color: Colors.grey), // Garis

                                          // 2. Tombol Edit (Biru)
                                          IconButton(
                                            icon: const Icon(Icons.edit, color: Colors.blue),
                                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => EditEventPage(docId: docId, eventData: eventData))),
                                          ),
                                          Container(width: 1, height: 20, color: Colors.grey), // Garis

                                          // 3. Tombol Hapus (Merah)
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            onPressed: () => _deleteEvent(docId),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(eventData['title'] ?? 'No Title', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 5),
                                    Text("IDR ${eventData['price']}", style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AddEventPage())),
        backgroundColor: Colors.deepOrange,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Create Event"),
      ),
    );
  }
}

// --- WIDGET CUSTOM ANIMASI ---
class BouncingCard extends StatefulWidget {
  final Widget child;
  const BouncingCard({super.key, required this.child});
  @override
  State<BouncingCard> createState() => _BouncingCardState();
}

class _BouncingCardState extends State<BouncingCard> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _s;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _s = Tween<double>(begin: 1.0, end: 0.95).animate(_c);
  }
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _c.forward(),
      onTapUp: (_) => _c.reverse(),
      onTapCancel: () => _c.reverse(),
      child: ScaleTransition(scale: _s, child: widget.child),
    );
  }
}