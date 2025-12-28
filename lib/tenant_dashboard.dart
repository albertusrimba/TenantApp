import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'tenant_event_detail.dart';
import 'tenant_bookings_page.dart';
import 'profile_page.dart';
import 'premium_page.dart';

class TenantDashboard extends StatefulWidget {
  const TenantDashboard({super.key});

  @override
  State<TenantDashboard> createState() => _TenantDashboardState();
}

class _TenantDashboardState extends State<TenantDashboard> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  bool _isVip = false;
  String _userName = "Tenant";
  String? _myCategory;

  @override
  void initState() {
    super.initState();
    _checkUserStatus();
  }

  Future<void> _checkUserStatus() async {
    if (currentUser != null) {
      var doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists) {
        var data = doc.data() as Map<String, dynamic>;
        setState(() {
          _userName = data['name'] ?? "Tenant";
          _isVip = data['vip_status'] ?? false;
          _myCategory = data['category'];

          if (_isVip && data['vip_expire'] != null) {
            Timestamp expire = data['vip_expire'];
            if (DateTime.now().isAfter(expire.toDate())) {
              _isVip = false;
              FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).update({'vip_status': false});
            }
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.deepPurple, Colors.purpleAccent]),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text("Hi, $_userName", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                const SizedBox(width: 5),
                if (_isVip) const Icon(Icons.verified, color: Colors.amber, size: 18),
              ],
            ),
            Text(_isVip ? "Premium Tenant" : "Basic Tenant", style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        actions: [
          if (!_isVip)
            TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const PremiumPage())).then((_) => _checkUserStatus()),
              icon: const Icon(Icons.star, color: Colors.amber),
              label: const Text("Go Pro", style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
            ),
          IconButton(
            tooltip: "My Applications",
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const TenantBookingsPage())),
          ),
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage())),
          ),
        ],
      ),
      body: Column(
        children: [
          // HEADER & SEARCH
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchText = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search event name...",
                prefixIcon: const Icon(Icons.search, color: Colors.deepPurple),
                filled: true, fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),

          // --- LOGIKA GANDA: AMBIL BOOKING SAYA DULU, BARU AMBIL EVENT ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // 1. Ambil Bookingan Saya (Untuk cek Gray-Out)
              stream: FirebaseFirestore.instance.collection('bookings').where('tenant_uid', isEqualTo: currentUser?.uid).snapshots(),
              builder: (context, bookingSnapshot) {
                if (bookingSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                Set<String> myBookedEventIds = {};
                if (bookingSnapshot.hasData) {
                  for (var doc in bookingSnapshot.data!.docs) {
                    myBookedEventIds.add(doc['event_id']);
                  }
                }

                // 2. Ambil Semua Event
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('events').orderBy('created_at', descending: true).snapshots(),
                  builder: (context, eventSnapshot) {
                    if (!eventSnapshot.hasData) return const Center(child: CircularProgressIndicator());

                    var allEvents = eventSnapshot.data!.docs;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          // --- SECTION 1: RECOMMENDATIONS (Horizontal Scroll) ---
                          if (_myCategory != null && _searchText.isEmpty) ...[
                            Row(
                              children: [
                                const Icon(Icons.recommend, color: Colors.orange),
                                const SizedBox(width: 5),
                                Text("Recommended for $_myCategory", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 240, // Tinggi area horizontal
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: allEvents.length,
                                itemBuilder: (context, index) {
                                  var eventData = allEvents[index].data() as Map<String, dynamic>;

                                  // Filter hanya kategori yang sesuai
                                  if (eventData['category_target'] != _myCategory) return const SizedBox.shrink();

                                  return Container(
                                    width: 260,
                                    margin: const EdgeInsets.only(right: 15, bottom: 10),
                                    child: InkWell(
                                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => TenantEventDetailPage(docId: allEvents[index].id, eventData: eventData))),
                                      child: Card(
                                        elevation: 4,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                              child: Image.network(eventData['image_url'] ?? '', height: 130, width: double.infinity, fit: BoxFit.cover, errorBuilder: (c,e,s)=>Container(height: 130, color: Colors.grey)),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.all(10),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(eventData['title'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                                  const SizedBox(height: 5),
                                                  Text(eventData['location'] ?? '-', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                                  const SizedBox(height: 5),
                                                  Text("IDR ${eventData['price']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                                                ],
                                              ),
                                            )
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 25),
                          ],

                          // --- SECTION 2: ALL EVENTS (Vertical List + Gray Out Logic) ---
                          const Text("All Events", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 10),

                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: allEvents.length,
                            itemBuilder: (context, index) {
                              var eventData = allEvents[index].data() as Map<String, dynamic>;
                              String eventId = allEvents[index].id;

                              // Filter Pencarian
                              if (_searchText.isNotEmpty && !eventData['title'].toString().toLowerCase().contains(_searchText)) {
                                return const SizedBox.shrink();
                              }

                              // LOGIKA GRAY OUT (Cek Booking)
                              bool isApplied = myBookedEventIds.contains(eventId);

                              return BouncingCard(
                                child: Card(
                                  margin: const EdgeInsets.only(bottom: 20),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  elevation: isApplied ? 0 : 6,
                                  color: isApplied ? Colors.grey[200] : Colors.white,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                            child: ColorFiltered(
                                              colorFilter: isApplied
                                                  ? const ColorFilter.mode(Colors.grey, BlendMode.saturation)
                                                  : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                                              child: Image.network(
                                                eventData['image_url'] ?? '',
                                                height: 180, width: double.infinity, fit: BoxFit.cover,
                                                errorBuilder: (ctx, _, __) => Container(height: 180, color: Colors.grey[300]),
                                              ),
                                            ),
                                          ),
                                          if (isApplied)
                                            Positioned(
                                              top: 0, bottom: 0, left: 0, right: 0,
                                              child: Container(
                                                color: Colors.black.withOpacity(0.3),
                                                child: const Center(
                                                  child: Chip(label: Text("ALREADY APPLIED", style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.white),
                                                ),
                                              ),
                                            ),
                                          if (!isApplied)
                                            Positioned(
                                              top: 10, left: 10,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(20)),
                                                child: Text(eventData['status'] ?? 'Open', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                              ),
                                            ),
                                        ],
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(16.0),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(eventData['title'] ?? 'Untitled', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isApplied ? Colors.grey : Colors.black87)),
                                            const SizedBox(height: 8),
                                            Row(children: [Icon(Icons.location_on, size: 16, color: isApplied ? Colors.grey : Colors.deepPurple), const SizedBox(width: 4), Expanded(child: Text(eventData['location'] ?? '-', style: const TextStyle(color: Colors.grey), overflow: TextOverflow.ellipsis))]),
                                            const Divider(height: 20),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text("IDR ${eventData['price']}", style: TextStyle(color: isApplied ? Colors.grey : Colors.deepPurple, fontWeight: FontWeight.bold, fontSize: 16)),
                                                ElevatedButton(
                                                  onPressed: isApplied ? null : () => Navigator.push(context, MaterialPageRoute(builder: (context) => TenantEventDetailPage(docId: eventId, eventData: eventData))),
                                                  style: ElevatedButton.styleFrom(backgroundColor: isApplied ? Colors.grey : Colors.deepPurple, foregroundColor: Colors.white),
                                                  child: Text(isApplied ? "Applied" : "View Details"),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// BouncingCard
class BouncingCard extends StatefulWidget { final Widget child; const BouncingCard({super.key, required this.child}); @override State<BouncingCard> createState() => _BouncingCardState(); }
class _BouncingCardState extends State<BouncingCard> with SingleTickerProviderStateMixin { late AnimationController _c; late Animation<double> _s; @override void initState() { super.initState(); _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 100)); _s = Tween<double>(begin: 1.0, end: 0.95).animate(_c); } @override void dispose() { _c.dispose(); super.dispose(); } @override Widget build(BuildContext context) { return GestureDetector(onTapDown: (_) => _c.forward(), onTapUp: (_) => _c.reverse(), onTapCancel: () => _c.reverse(), child: ScaleTransition(scale: _s, child: widget.child)); } }