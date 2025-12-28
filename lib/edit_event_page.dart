import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditEventPage extends StatefulWidget {
  final String docId; // ID Dokumen yang mau diedit
  final Map<String, dynamic> eventData; // Data lama untuk ditampilkan

  const EditEventPage({super.key, required this.docId, required this.eventData});

  @override
  State<EditEventPage> createState() => _EditEventPageState();
}

class _EditEventPageState extends State<EditEventPage> {
  // Controller
  late TextEditingController _titleController;
  late TextEditingController _locationController;
  late TextEditingController _pricePerDayController;
  late TextEditingController _descriptionController;
  late TextEditingController _imageLinkController;
  late TextEditingController _dateDisplayController;

  DateTimeRange? _selectedDateRange;
  int _durationDays = 0;
  int _totalPrice = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 1. ISI DATA LAMA KE DALAM FORM (PRE-FILL)
    _titleController = TextEditingController(text: widget.eventData['title']);
    _locationController = TextEditingController(text: widget.eventData['location']);
    _descriptionController = TextEditingController(text: widget.eventData['description']);
    _imageLinkController = TextEditingController(text: widget.eventData['image_url']);
    _pricePerDayController = TextEditingController(text: widget.eventData['price_per_day'].toString());

    // Setup Tanggal & Harga Lama
    // Kita ambil dari timestamp yang tersimpan biar akurat
    Timestamp startTs = widget.eventData['start_date'];
    Timestamp endTs = widget.eventData['end_date'];
    _selectedDateRange = DateTimeRange(start: startTs.toDate(), end: endTs.toDate());

    _durationDays = widget.eventData['duration_days'];
    _totalPrice = int.parse(widget.eventData['price']);

    // Tampilan teks tanggal
    String start = "${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year}";
    String end = "${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}";
    _dateDisplayController = TextEditingController(text: "$start - $end ($_durationDays Days)");
  }

  // --- LOGIC SAMA SEPERTI ADD PAGE ---

  Future<void> _pickDateRange() async {
    DateTimeRange? pickedRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _selectedDateRange, // Mulai dari tanggal yang sudah ada
    );

    if (pickedRange != null) {
      setState(() {
        _selectedDateRange = pickedRange;
        _durationDays = pickedRange.end.difference(pickedRange.start).inDays + 1;

        String start = "${pickedRange.start.day}/${pickedRange.start.month}/${pickedRange.start.year}";
        String end = "${pickedRange.end.day}/${pickedRange.end.month}/${pickedRange.end.year}";
        _dateDisplayController.text = "$start - $end ($_durationDays Days)";

        _calculateTotal();
      });
    }
  }

  void _calculateTotal() {
    if (_pricePerDayController.text.isNotEmpty && _durationDays > 0) {
      int pricePerDay = int.tryParse(_pricePerDayController.text) ?? 0;
      setState(() {
        _totalPrice = pricePerDay * _durationDays;
      });
    }
  }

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

  // --- FUNGSI UPDATE DATA ---
  Future<void> _updateEvent() async {
    setState(() { _isLoading = true; });

    try {
      String rawLink = _imageLinkController.text.trim();
      String finalImageUrl = _convertDriveLinkToImage(rawLink);

      String start = "${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year}";
      String end = "${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}";
      String dateString = "$start - $end";

      // UPDATE ke Firestore (Pakai .update bukan .add)
      await FirebaseFirestore.instance.collection('events').doc(widget.docId).update({
        'title': _titleController.text.trim(),
        'location': _locationController.text.trim(),
        'description': _descriptionController.text.trim(),
        'image_url': finalImageUrl,
        'date': dateString,
        'start_date': _selectedDateRange!.start,
        'end_date': _selectedDateRange!.end,
        'duration_days': _durationDays,
        'price_per_day': int.parse(_pricePerDayController.text),
        'price': _totalPrice.toString(),
        'updated_at': FieldValue.serverTimestamp(), // Tanda kapan diedit
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event Updated Successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text("Edit Event"), backgroundColor: Colors.white, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInputLabel("Event Poster URL"),
            TextField(controller: _imageLinkController, decoration: _inputDecoration("Image Link", Icons.link)),
            const SizedBox(height: 20),
            _buildInputLabel("Event Name"),
            TextField(controller: _titleController, decoration: _inputDecoration("Event Name", Icons.event)),
            const SizedBox(height: 20),
            _buildInputLabel("Date"),
            TextField(controller: _dateDisplayController, readOnly: true, onTap: _pickDateRange, decoration: _inputDecoration("Date", Icons.date_range)),
            const SizedBox(height: 20),
            _buildInputLabel("Location"),
            TextField(controller: _locationController, decoration: _inputDecoration("Location", Icons.location_on)),
            const SizedBox(height: 20),
            _buildInputLabel("Price / Day"),
            TextField(controller: _pricePerDayController, keyboardType: TextInputType.number, onChanged: (v) => _calculateTotal(), decoration: _inputDecoration("Price", Icons.attach_money)),

            // Hasil Kalkulasi
            if (_durationDays > 0)
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 20),
                padding: const EdgeInsets.all(12),
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(10)),
                child: Text("Total Updated Price: IDR $_totalPrice", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
              ),

            _buildInputLabel("Description"),
            TextField(controller: _descriptionController, maxLines: 4, decoration: _inputDecoration("Desc", Icons.description)),
            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
                onPressed: _isLoading ? null : _updateEvent,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("SAVE CHANGES", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)));
  InputDecoration _inputDecoration(String hint, IconData icon) => InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: Colors.blueAccent), filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none));
}