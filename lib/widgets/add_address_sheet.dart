import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart'; // Ensure this path is correct for your project structure

class AddAddressSheet extends StatefulWidget {
  const AddAddressSheet({super.key});

  @override
  State<AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<AddAddressSheet> {
  final _formKey = GlobalKey<FormState>();
  final User? user = FirebaseAuth.instance.currentUser;
  bool _isSaving = false;

  // Form Fields
  String title = "";
  String address = "";
  String city = "";
  String zip = "";

  // --- SAVE TO FIREBASE ---
  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isSaving = true);

      try {
        if (user != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .collection('addresses')
              .add({
            'title': title,
            'address': address,
            'city': city,
            'zip': zip,
            'createdAt': FieldValue.serverTimestamp(),
          });

          if (mounted) {
            Navigator.pop(context); // Close the sheet on success
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text("Address added successfully!"),
                    backgroundColor: AppTheme.secondaryGreen
                )
            );
          }
        }
      } catch (e) {
        debugPrint("Error saving address: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red)
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  // --- BUILD TEXT FIELD HELPER ---
  Widget _buildTextField(String label, IconData icon, Function(String?) onSaved, {bool isNumber = false, int maxLines = 1}) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey.shade500),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.primaryBlue, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        alignLabelWithHint: true,
      ),
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      textCapitalization: TextCapitalization.sentences,
      maxLines: maxLines,
      validator: (val) => val == null || val.isEmpty ? "Required" : null,
      onSaved: onSaved,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determine screen width to constrain form width on Tablet
    double width = MediaQuery.of(context).size.width;
    bool isTablet = width > 600;

    return Center(
      child: Container(
        width: isTablet ? 600 : double.infinity, // Responsive Width
        margin: isTablet ? const EdgeInsets.all(24) : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: isTablet ? BorderRadius.circular(24) : const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20, // Handle keyboard padding
            left: 24, right: 24, top: 24
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag Handle
                Center(
                  child: Container(
                    width: 40, height: 5,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 20),

                // Header
                const Text("Add New Address", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
                const SizedBox(height: 24),

                // Fields
                _buildTextField("Label (e.g. Home, Office)", Icons.label_outline, (val) => title = val!),
                const SizedBox(height: 16),
                _buildTextField("Full Address", Icons.location_on_outlined, (val) => address = val!, maxLines: 2),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(child: _buildTextField("City", Icons.location_city, (val) => city = val!)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildTextField("PIN Code", Icons.pin_drop_outlined, (val) => zip = val!, isNumber: true)),
                  ],
                ),

                const SizedBox(height: 32),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 4,
                      shadowColor: AppTheme.primaryBlue.withOpacity(0.4),
                    ),
                    onPressed: _isSaving ? null : _submitForm,
                    child: _isSaving
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text("Save Location", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}