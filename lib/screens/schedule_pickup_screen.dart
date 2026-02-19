import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../theme/app_theme.dart';
import 'recycle_screen.dart';
import '../widgets/add_address_sheet.dart'; // 🔥 IMPORTED REUSABLE WIDGET

class SchedulePickupScreen extends StatefulWidget {
  const SchedulePickupScreen({super.key});

  @override
  State<SchedulePickupScreen> createState() => _SchedulePickupScreenState();
}

class _SchedulePickupScreenState extends State<SchedulePickupScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  // --- State Variables ---
  DateTime? _selectedDate;
  String? _selectedTimeSlot;
  String? _selectedAddressId;
  Map<String, dynamic>? _selectedAddressData;

  final _instructionsController = TextEditingController();
  // removed _newAddressController as it's no longer needed

  // Mode & Data
  bool _isFromRecycle = false;
  bool _isRescheduling = false;
  String? _existingDocId;
  List<RecycleItem> _cartItems = [];
  int _totalCredits = 0;
  bool _isDataInitialized = false;

  final List<String> _timeSlots = [
    "10:00 AM – 12:00 PM",
    "12:00 PM – 02:00 PM",
    "02:00 PM – 04:00 PM",
    "04:00 PM – 06:00 PM",
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isDataInitialized) return;

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args != null) {
      if (args.containsKey('isReschedule') && args['isReschedule'] == true) {
        // --- MODE: RESCHEDULE ---
        final data = args['existingData'] as Map<String, dynamic>;
        setState(() {
          _isRescheduling = true;
          _isFromRecycle = true;
          _existingDocId = args['docId'];
          _selectedDate = (data['scheduledDate'] as Timestamp).toDate();
          _selectedTimeSlot = data['timeSlot'];
          _instructionsController.text = data['additionalNote'] ?? "";
          _selectedAddressData = {
            'address': data['address'],
            'city': data['city']
          };
          _cartItems = (data['items'] as List).map((i) => RecycleItem(
            category: i['category'],
            brand: i['brand'],
            model: i['model'],
            condition: i['condition'],
            quantity: i['quantity'],
            estimatedValue: i['estimatedValue'],
            imagePaths: List<String>.from(i['imagePaths'] ?? []),
          )).toList();
          _totalCredits = data['totalCredits'] ?? 0;
        });
      } else if (args.containsKey('cart')) {
        // --- MODE: NEW PICKUP ---
        setState(() {
          _isFromRecycle = true;
          _cartItems = args['cart'] as List<RecycleItem>;
          _totalCredits = args['total'] as int;
        });
      }
      _isDataInitialized = true;
    }
  }

  // --- CLOUDINARY UPLOAD LOGIC ---
  Future<List<String>> _uploadToCloudinary(List<String> paths) async {
    List<String> uploadedUrls = [];
    final cloudName = dotenv.env['CLOUD_NAME'] ?? "";
    final uploadPreset = dotenv.env['UPLOAD_PRESET'] ?? "";

    for (String path in paths) {
      if (path.startsWith('http')) {
        uploadedUrls.add(path); // Already a URL
        continue;
      }
      try {
        var uri = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");
        var request = http.MultipartRequest("POST", uri)
          ..fields['upload_preset'] = uploadPreset
          ..files.add(await http.MultipartFile.fromPath('file', path));

        var response = await request.send();
        if (response.statusCode == 200) {
          var responseData = await response.stream.bytesToString();
          uploadedUrls.add(jsonDecode(responseData)['secure_url']);
        }
      } catch (e) {
        debugPrint("Image upload error: $e");
      }
    }
    return uploadedUrls;
  }

  // --- SAVE TO FIREBASE ---
  Future<void> _handleDatabaseAction() async {
    _showLoadingModal();

    try {
      // Upload Images if needed
      if (!_isRescheduling) {
        for (var item in _cartItems) {
          if (item.imagePaths.isNotEmpty && !item.imagePaths.first.startsWith('http')) {
            item.imagePaths = await _uploadToCloudinary(item.imagePaths);
          }
        }
      }

      final pickupData = {
        'scheduledDate': _selectedDate,
        'timeSlot': _selectedTimeSlot,
        'additionalNote': _instructionsController.text,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_isRescheduling) {
        await FirebaseFirestore.instance
            .collection('pickups')
            .doc(_existingDocId)
            .update(pickupData);
      } else {
        final fullData = {
          ...pickupData,
          'userId': user!.uid,
          'items': _cartItems.map((item) => {
            'category': item.category,
            'brand': item.brand,
            'model': item.model,
            'estimatedValue': item.estimatedValue,
            'quantity': item.quantity,
            'condition': item.condition,
            'imagePaths': item.imagePaths,
          }).toList(),
          'totalCredits': _totalCredits,
          'address': _selectedAddressData!['address'],
          'city': _selectedAddressData!['city'] ?? 'N/A',
          'status': 'Pending',
          'isImpactProcessed': false,
          'createdAt': FieldValue.serverTimestamp(),
        };

        await FirebaseFirestore.instance.collection('pickups').add(fullData);
      }

      if (mounted) {
        Navigator.pop(context);
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showError("Action failed: ${e.toString()}");
      }
    }
  }

  void _handleAction() {
    if (!_isFromRecycle) {
      Navigator.pushNamed(context, '/recycle');
      return;
    }
    if (_selectedDate == null || _selectedTimeSlot == null || (_selectedAddressData == null && !_isRescheduling)) {
      _showError("Please complete all selection details.");
      return;
    }
    _handleDatabaseAction();
  }

  // --- MODALS ---
  void _showLoadingModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(color: AppTheme.secondaryGreen),
              SizedBox(width: 20),
              Expanded(child: Text("Processing Request...", style: TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
        ),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Icon(Icons.check_circle, color: AppTheme.secondaryGreen, size: 60),
        content: Text(_isRescheduling ? "Pickup Rescheduled!" : "Pickup Scheduled Successfully!", textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false),
            child: const Text("Done", style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  void _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textMain, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isRescheduling ? "Reschedule" : "Schedule Pickup",
            style: const TextStyle(color: AppTheme.textMain, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!_isFromRecycle) _buildTopWarning(),
                      const SizedBox(height: 10),

                      _SectionHeader(title: "Pickup Location", icon: Icons.location_on),
                      _buildAddressSelector(),
                      const SizedBox(height: 30),

                      _SectionHeader(title: "Date & Time", icon: Icons.event),
                      DatePickerCard(selectedDate: _selectedDate, onTap: _pickDate),
                      const SizedBox(height: 12),
                      TimeSlotSelector(slots: _timeSlots, selectedSlot: _selectedTimeSlot, onSlotSelected: (s) => setState(() => _selectedTimeSlot = s)),
                      const SizedBox(height: 30),

                      if (_isFromRecycle) ...[
                        _SectionHeader(title: "Items List", icon: Icons.inventory_2),
                        _buildItemSummaryWithImages(),
                        const SizedBox(height: 20),
                        RewardCard(points: _totalCredits),
                      ],
                      const SizedBox(height: 30),

                      _SectionHeader(title: "Additional Note", icon: Icons.note_add),
                      InstructionCard(controller: _instructionsController),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _buildStickyBottomBar(),
        ],
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildTopWarning() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.orange.shade200)),
      child: Row(
        children: const [
          Icon(Icons.info_outline, color: Colors.orange),
          SizedBox(width: 12),
          Expanded(child: Text("No items selected. Click Add Items below.", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildAddressSelector() {
    if (_isRescheduling) {
      return Container(
        padding: const EdgeInsets.all(16),
        width: double.infinity,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
        child: Text("${_selectedAddressData?['address']}", style: const TextStyle(fontWeight: FontWeight.bold)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. List of Addresses
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).collection('addresses').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
            return Column(
              children: snapshot.data!.docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final bool isSelected = _selectedAddressId == doc.id;
                return GestureDetector(
                  onTap: () => setState(() { _selectedAddressId = doc.id; _selectedAddressData = data; }),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: isSelected ? AppTheme.primaryBlue : Colors.transparent, width: 2),
                    ),
                    child: Row(children: [
                      Icon(Icons.home_outlined, color: isSelected ? AppTheme.primaryBlue : Colors.grey),
                      const SizedBox(width: 12),
                      Expanded(child: Text("${data['address']}, ${data['city']}", style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))),
                      if (isSelected) const Icon(Icons.check_circle, color: AppTheme.primaryBlue),
                    ]),
                  ),
                );
              }).toList(),
            );
          },
        ),

        const SizedBox(height: 10),

        // 2. Add New Address Button (Opens reusable sheet)
        OutlinedButton.icon(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => const AddAddressSheet(),
            );
          },
          icon: const Icon(Icons.add_location_alt_outlined, color: AppTheme.primaryBlue),
          label: const Text("Add New Address"),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            side: const BorderSide(color: AppTheme.primaryBlue),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            foregroundColor: AppTheme.primaryBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildItemSummaryWithImages() {
    return Column(
      children: _cartItems.map((item) {
        String? displayImage = item.imagePaths.isNotEmpty ? item.imagePaths.first : null;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 70, height: 70,
                  color: Colors.grey.shade100,
                  child: displayImage != null
                      ? (displayImage.startsWith('http')
                      ? Image.network(displayImage, fit: BoxFit.cover)
                      : Image.file(File(displayImage), fit: BoxFit.cover))
                      : const Icon(Icons.image_not_supported, color: Colors.grey),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${item.brand} ${item.model}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text("${item.category} • ${item.condition}", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text("Qty: ${item.quantity}", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  ],
                ),
              ),
              Text("${item.estimatedValue}Pts", style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondaryGreen, fontSize: 16)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStickyBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -5))]),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _handleAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isFromRecycle ? AppTheme.primaryBlue : AppTheme.secondaryGreen,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: Text(_isRescheduling ? "Update Schedule" : "Confirm Pickup", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Common UI Components ---
class _SectionHeader extends StatelessWidget {
  final String title; final IconData icon;
  const _SectionHeader({required this.title, required this.icon});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [
    Icon(icon, size: 20, color: AppTheme.primaryBlue), const SizedBox(width: 8),
    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textGrey)),
  ]));
}

class DatePickerCard extends StatelessWidget {
  final DateTime? selectedDate; final VoidCallback onTap;
  const DatePickerCard({super.key, this.selectedDate, required this.onTap});
  @override
  Widget build(BuildContext context) {
    String dateText = selectedDate == null ? "Select Date" : DateFormat('EEE, d MMMM y').format(selectedDate!);
    return InkWell(onTap: onTap, child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)), child: Row(children: [
      const Icon(Icons.calendar_month, color: AppTheme.primaryBlue), const SizedBox(width: 12),
      Text(dateText, style: const TextStyle(fontWeight: FontWeight.bold)),
    ])));
  }
}

class TimeSlotSelector extends StatelessWidget {
  final List<String> slots; final String? selectedSlot; final Function(String) onSlotSelected;
  const TimeSlotSelector({super.key, required this.slots, this.selectedSlot, required this.onSlotSelected});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)), child: DropdownButtonHideUnderline(child: DropdownButton<String>(
    isExpanded: true, hint: const Text("Select Slot"), value: selectedSlot,
    items: slots.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: (v) => onSlotSelected(v!),
  )));
}

class RewardCard extends StatelessWidget {
  final int points;
  const RewardCard({super.key, required this.points});
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.all(24), decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.secondaryGreen, Color(0xFF6EC048)]), borderRadius: BorderRadius.circular(20)), child: Column(children: [
    const Text("ESTIMATED REWARD", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8), Text("$points PTS", style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
  ]));
}

class InstructionCard extends StatelessWidget {
  final TextEditingController controller;
  const InstructionCard({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => TextField(controller: controller, maxLines: 3, decoration: InputDecoration(hintText: "Add notes for the pickup agent...", fillColor: Colors.white, filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)));
}