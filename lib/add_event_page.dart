import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddEventPage extends StatefulWidget {
  const AddEventPage({super.key});

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage> {
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _pricePerDayController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageLinkController = TextEditingController();
  final _dateDisplayController = TextEditingController();

  DateTimeRange? _selectedDateRange;
  int _durationDays = 0;
  int _totalPrice = 0;
  bool _isLoading = false;

  // --- TAMBAHAN BARU: KATEGORI TARGET ---
  String? _selectedCategory;
  final List<String> _categories = ['Food & Beverage', 'Fashion', 'Craft & Art', 'Service/Jasa', 'Electronics', 'Others'];

  Future<void> _pickDateRange() async {
    DateTimeRange? pickedRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(primaryColor: Colors.deepOrange, colorScheme: const ColorScheme.light(primary: Colors.deepOrange)),
          child: child!,
        );
      },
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

  // Helper Drive Link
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

  Future<void> _submitEvent() async {
    // Validasi Tambahan: Kategori Wajib Diisi
    if (_titleController.text.isEmpty || _selectedDateRange == null || _pricePerDayController.text.isEmpty || _imageLinkController.text.isEmpty || _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill in all fields including Category!')));
      return;
    }

    setState(() { _isLoading = true; });

    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      String rawLink = _imageLinkController.text.trim();
      String finalImageUrl = _convertDriveLinkToImage(rawLink);

      String start = "${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year}";
      String end = "${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}";
      String dateString = "$start - $end";

      await FirebaseFirestore.instance.collection('events').add({
        'eo_uid': uid,
        'title': _titleController.text.trim(),
        'location': _locationController.text.trim(),
        'description': _descriptionController.text.trim(),
        'image_url': finalImageUrl,
        'category_target': _selectedCategory, // <--- DISIMPAN DI DATABASE
        'status': 'Open',
        'created_at': FieldValue.serverTimestamp(),
        'date': dateString,
        'start_date': _selectedDateRange!.start,
        'end_date': _selectedDateRange!.end,
        'duration_days': _durationDays,
        'price_per_day': int.parse(_pricePerDayController.text),
        'price': _totalPrice.toString(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event Published Successfully!')));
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
      appBar: AppBar(title: const Text("Create New Event"), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Event Details", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            const Text("Target the right tenants for your event.", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 30),

            _buildInputLabel("Event Poster URL (Drive Link)"),
            TextField(controller: _imageLinkController, decoration: _inputDecoration("Paste Public Link", Icons.link)),
            const SizedBox(height: 20),

            _buildInputLabel("Event Name"),
            TextField(controller: _titleController, decoration: _inputDecoration("Ex: Music Festival", Icons.event)),
            const SizedBox(height: 20),

            // --- INPUT KATEGORI TARGET ---
            _buildInputLabel("Target Tenant Category"),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  hint: const Text("Select Category (e.g. F&B)"),
                  isExpanded: true,
                  items: _categories.map((String cat) {
                    return DropdownMenuItem<String>(value: cat, child: Text(cat));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val),
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildInputLabel("Event Date"),
            TextField(controller: _dateDisplayController, readOnly: true, onTap: _pickDateRange, decoration: _inputDecoration("Select dates...", Icons.date_range)),
            const SizedBox(height: 20),

            _buildInputLabel("Location"),
            TextField(controller: _locationController, decoration: _inputDecoration("Campus Center", Icons.location_on)),
            const SizedBox(height: 20),

            _buildInputLabel("Price / Day"),
            TextField(controller: _pricePerDayController, keyboardType: TextInputType.number, onChanged: (val) => _calculateTotal(), decoration: _inputDecoration("150000", Icons.attach_money)),

            if (_durationDays > 0)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(10)),
                child: Text("Total Price: IDR $_totalPrice", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
              ),
            const SizedBox(height: 20),

            _buildInputLabel("Description"),
            TextField(controller: _descriptionController, maxLines: 4, decoration: _inputDecoration("Rules & Details...", Icons.description)),
            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: _isLoading ? null : _submitEvent,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("PUBLISH EVENT NOW", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) => Padding(padding: const EdgeInsets.only(bottom: 8.0), child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)));
  InputDecoration _inputDecoration(String hint, IconData icon) => InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: Colors.deepOrange), filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none));
}