import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart'; // Wajib: Untuk buka link

class GroupChatPage extends StatefulWidget {
  final String eventId;
  final String eventTitle;

  const GroupChatPage({super.key, required this.eventId, required this.eventTitle});

  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String _userName = "User";

  @override
  void initState() {
    super.initState();
    _getUserName();
  }

  Future<void> _getUserName() async {
    if (currentUser != null) {
      var doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists) {
        setState(() {
          _userName = doc.data()?['name'] ?? "Unknown";
          if (doc.data()?['role'] == 'eo') {
            _userName = "$_userName (Organizer)";
          }
        });
      }
    }
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .collection('chats')
        .add({
      'text': _messageController.text.trim(),
      'senderId': currentUser?.uid,
      'senderName': _userName,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _messageController.clear();
  }

  // --- Cek Link Gambar Drive ---
  String? _getDriveImageLink(String text) {
    if (text.contains('drive.google.com') && !text.contains('export=view')) {
      RegExp regExp = RegExp(r'/d/([a-zA-Z0-9_-]+)');
      var match = regExp.firstMatch(text);
      if (match != null) {
        String? id = match.group(1);
        return "https://drive.google.com/uc?export=view&id=$id";
      }
    }
    return null;
  }

  // --- FUNGSI BUKA LINK (KLIK) ---
  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not launch link")));
    }
  }

  void _showAttachmentHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("How to send Image/File?"),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("1. Upload to Google Drive."),
            Text("2. Set access to 'Anyone with the link'."),
            Text("3. Copy & Paste the link here."),
            SizedBox(height: 10),
            Text("Tip: Images appear automatically. Other links become clickable!", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Got it")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Event Group Chat", style: TextStyle(fontSize: 16)),
            Text(widget.eventTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('events')
                  .doc(widget.eventId)
                  .collection('chats')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    var data = messages[index].data() as Map<String, dynamic>;
                    bool isMe = data['senderId'] == currentUser?.uid;
                    String messageText = data['text'] ?? '';
                    String? imageUrl = _getDriveImageLink(messageText);

                    // Cek apakah pesan ini adalah Link? (Dimulai dengan http)
                    bool isLink = messageText.startsWith('http');

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        // Batasi lebar bubble chat max 75% layar
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.deepPurple : Colors.grey[300],
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(12),
                            topRight: const Radius.circular(12),
                            bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(0),
                            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMe)
                              Text(
                                data['senderName'] ?? 'Unknown',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.deepPurple[800]),
                              ),
                            if (!isMe) const SizedBox(height: 4),

                            // --- TAMPILAN KONTEN ---
                            if (imageUrl != null)
                            // 1. TAMPILAN GAMBAR (Full Size / Tidak Kepotong)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      imageUrl,
                                      // HAPUS height: 150 supaya tinggi menyesuaikan gambar asli
                                      // GANTI BoxFit.cover jadi BoxFit.contain
                                      fit: BoxFit.contain,
                                      errorBuilder: (ctx, _, __) => const Column(
                                        children: [
                                          Icon(Icons.broken_image, color: Colors.white),
                                          Text("Error loading image", style: TextStyle(fontSize: 10)),
                                        ],
                                      ),
                                      loadingBuilder: (ctx, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator(color: Colors.white)),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  // Link di bawah gambar juga bisa diklik
                                  InkWell(
                                    onTap: () => _launchURL(messageText),
                                    child: Text(
                                      "Open Link",
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isMe ? Colors.white70 : Colors.blue,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else if (isLink)
                            // 2. TAMPILAN LINK BIASA (Bisa Diklik)
                              InkWell(
                                onTap: () => _launchURL(messageText),
                                child: Text(
                                  messageText,
                                  style: TextStyle(
                                    color: isMe ? Colors.white : Colors.blue[800], // Biru gelap kalau di bubble abu
                                    decoration: TextDecoration.underline, // Garis bawah biar jelas link
                                  ),
                                ),
                              )
                            else
                            // 3. TEKS BIASA
                              Text(
                                messageText,
                                style: TextStyle(color: isMe ? Colors.white : Colors.black),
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

          // INPUT FIELD (Tetap Sama)
          Container(
            padding: const EdgeInsets.all(10),
            color: Colors.white,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.attach_file, color: Colors.grey),
                  onPressed: _showAttachmentHelp,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: "Message / Paste Link...",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}