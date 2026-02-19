import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'main_navigation_page.dart';

// --- Data Model ---
class RecycleItem {
  final String category;
  final String brand;
  final String model;
  final String condition;
  final int quantity;
  final int estimatedValue;
  List<String> imagePaths;

  RecycleItem({
    required this.category,
    required this.brand,
    required this.model,
    required this.condition,
    required this.quantity,
    required this.estimatedValue,
    required this.imagePaths,
  });
}

class RecycleScreen extends StatefulWidget {
  const RecycleScreen({super.key});

  @override
  State<RecycleScreen> createState() => _RecycleScreenState();
}

class _RecycleScreenState extends State<RecycleScreen> {
  final int _selectedIndex = 0;

  void _onTabChanged(int index) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigationPage(initialIndex: index),
      ),
    );
  }
  // --- Controllers & State ---
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _descController = TextEditingController();

  int _selectedCategoryIndex = -1;
  int _quantity = 1;
  String _selectedCondition = 'Working';
  bool _isScanning = false;
  final List<String> _currentImages = [];
  final List<RecycleItem> _cartItems = [];

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Mobile', 'icon': Icons.smartphone_rounded},
    {'name': 'Laptop', 'icon': Icons.laptop_mac_rounded},
    {'name': 'Tablet', 'icon': Icons.tablet_mac_rounded},
    {'name': 'Battery', 'icon': Icons.battery_charging_full_rounded},
    {'name': 'Appliances', 'icon': Icons.kitchen_rounded},
    {'name': 'Accessories', 'icon': Icons.headphones_rounded},
    {'name': 'Other', 'icon': Icons.devices_other_rounded},
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args.containsKey('brand')) {
      _brandController.text = args['brand'] ?? "";
      _modelController.text = args['model'] ?? "";
      String cat = args['category'] ?? "Other";
      _selectedCategoryIndex = _categories.indexWhere((e) => e['name'].toString().toLowerCase() == cat.toLowerCase());
      if (_selectedCategoryIndex == -1) _selectedCategoryIndex = 6;
      _selectedCondition = args['condition'] ?? "Working";
      if (args['imagePath'] != null && !_currentImages.contains(args['imagePath'])) {
        _currentImages.add(args['imagePath']);
      }
    }
  }

  // --- AI Smart Scan ---
  Future<void> _aiSmartScan() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);

    if (image == null) return;

    setState(() => _isScanning = true);

    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'] ?? "";
      final model = GenerativeModel(model: 'gemini-3-flash-preview', apiKey: apiKey);
      final imageBytes = await image.readAsBytes();

      final prompt = TextPart("""
Analyze this e-waste image for recycling purposes. 
Estimate the scrap value based on raw material content (copper, gold, plastic, etc.) in INR, assuming the device is broken/dead.
JSON ONLY structure: 
{
  "brand": "Brand Name", 
  "model": "Model Name", 
  "category": "Mobile/Laptop/Tablet/Accessories/Appliances/Other", 
  "condition": "Working/Partially Working/Dead", 
  "estimated_value": 0
}
""");

      final imagePart = DataPart('image/jpeg', imageBytes);
      final response = await model.generateContent([Content.multi([prompt, imagePart])]);

      if (response.text != null) {
        String cleanJson = response.text!.replaceAll('```json', '').replaceAll('```', '').trim();
        Map<String, dynamic> data = jsonDecode(cleanJson);

        setState(() {
          _brandController.text = data['brand'] ?? "";
          _modelController.text = data['model'] ?? "";

          String aiCat = data['category'] ?? "Other";
          _selectedCategoryIndex = _categories.indexWhere((e) => e['name'].toString().toLowerCase().contains(aiCat.toLowerCase()));
          if (_selectedCategoryIndex == -1) _selectedCategoryIndex = 6;

          String rawCondition = data['condition'] ?? "Working";
          if (rawCondition.contains("Dead")) {
            _selectedCondition = "Dead/Scrap";
          } else if (rawCondition.contains("Partially")) {
            _selectedCondition = "Partially Working";
          } else {
            _selectedCondition = "Working";
          }

          _currentImages.add(image.path);
        });
        _showSnackBar("AI Scan Complete", AppTheme.secondaryGreen);
      }
    } catch (e) {
      _showSnackBar("Scan failed. Please enter details manually.", Colors.red);
    } finally {
      setState(() => _isScanning = false);
    }
  }

  // --- Calculations ---
  int get _totalCartValue => _cartItems.fold(0, (sum, item) => sum + item.estimatedValue);

  int get _estimatedValue {
    if (_selectedCategoryIndex == -1) return 0;
    int base = 0;
    String cat = _categories[_selectedCategoryIndex]['name'];
    if (cat == 'Mobile') {
      base = 1000;
    } else if (cat == 'Laptop') base = 4000;
    else if (cat == 'Appliances') base = 3500;
    else base = 400;

    double multiplier = _selectedCondition == 'Working' ? 1.0 : (_selectedCondition == 'Partially Working' ? 0.5 : 0.15);
    return (base * multiplier * _quantity).round();
  }

  // --- Add Item ---
  void _addItemToCart() {
    if (_brandController.text.isEmpty || _selectedCategoryIndex == -1) {
      _showSnackBar("Please select a category and brand", Colors.redAccent);
      return;
    }
    setState(() {
      _cartItems.add(RecycleItem(
        category: _categories[_selectedCategoryIndex]['name'],
        brand: _brandController.text,
        model: _modelController.text,
        condition: _selectedCondition,
        quantity: _quantity,
        estimatedValue: _estimatedValue,
        imagePaths: List.from(_currentImages),
      ));

      _brandController.clear();
      _modelController.clear();
      _descController.clear();
      _selectedCategoryIndex = -1;
      _quantity = 1;
      _currentImages.clear();
    });
    _showSnackBar("Item added to list", AppTheme.secondaryGreen);
  }

  // --- Proceed to Schedule ---
  void _handleCheckout() {
    if (_cartItems.isEmpty && _brandController.text.isNotEmpty) {
      if (_selectedCategoryIndex == -1) {
        _showSnackBar("Please select a category", Colors.orange);
        return;
      }
      _cartItems.add(RecycleItem(
        category: _categories[_selectedCategoryIndex]['name'],
        brand: _brandController.text,
        model: _modelController.text,
        condition: _selectedCondition,
        quantity: _quantity,
        estimatedValue: _estimatedValue,
        imagePaths: List.from(_currentImages),
      ));
    }

    if (_cartItems.isEmpty) {
      _showSnackBar("Add at least one item to schedule pickup", Colors.orange);
      return;
    }

    Navigator.pushNamed(
        context,
        '/schedule',
        arguments: {'cart': _cartItems, 'total': _totalCartValue}
    );
  }

  Future<void> _pickImage() async {
    final XFile? image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) setState(() => _currentImages.add(image.path));
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating));
  }

  void _showSummary() {
    if (_cartItems.isEmpty) {
      if (_brandController.text.isNotEmpty) {
        _handleCheckout();
        return;
      }
      _showSnackBar("List is empty", Colors.grey);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SummarySheet(
        items: _cartItems,
        total: _totalCartValue,
        onRemove: (i) => setState(() => _cartItems.removeAt(i)),
        onConfirm: () {
          Navigator.pop(context);
          _handleCheckout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final bool isGuest = user == null || user.isAnonymous;

    if (isGuest) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FD), // Light background to match AppTheme
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            "Recycle",
            style: TextStyle(color: AppTheme.textMain, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Guest Icon Circle with Shadow
                Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(Icons.person_off_rounded, size: 60, color: Colors.grey.shade400),
                ),
                const SizedBox(height: 32),

                // Title
                const Text(
                  "You are currently a Guest",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                Text(
                  "Login to recycle items, manage your addresses,\nand track your impact.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),

                // Main Login Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, '/login'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "Log In / Sign Up",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40), // Spacing before bottom bar area
              ],
            ),
          ),
        ),
        bottomNavigationBar: AppBottomNavBar(
          selectedIndex: _selectedIndex,
          onChanged: _onTabChanged,
        ),
        floatingActionButton: AppBottomNavBar.fab(context),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      );
    }

    // 🔥 LOGGED IN UI (Recycle Form)
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0, centerTitle: true,
        title: const Text("Recycle Items", style: TextStyle(color: AppTheme.textMain, fontWeight: FontWeight.bold)),
        actions: [
          _CartIcon(count: _cartItems.length, onTap: _showSummary),
          const SizedBox(width: 12),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isWide = constraints.maxWidth > 700;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: isWide ? 60 : 20, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ScanCard(isScanning: _isScanning, onScan: _aiSmartScan),
                    const SizedBox(height: 30),
                    const Text("Category", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _CategoryGrid(
                      isWide: isWide,
                      categories: _categories,
                      selectedIndex: _selectedCategoryIndex,
                      onSelect: (i) => setState(() => _selectedCategoryIndex = i),
                    ),
                    const SizedBox(height: 30),
                    const Text("Item Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _DetailsForm(
                      brand: _brandController,
                      model: _modelController,
                      desc: _descController,
                      condition: _selectedCondition,
                      qty: _quantity,
                      onCond: (v) => setState(() => _selectedCondition = v!),
                      onQty: (v) => setState(() => _quantity = v),
                    ),
                    const SizedBox(height: 30),
                    _PhotoSection(
                        paths: _currentImages,
                        onAdd: _pickImage,
                        onRem: (i) => setState(() => _currentImages.removeAt(i))
                    ),
                    const SizedBox(height: 30),
                    _PriceCard(low: _estimatedValue, high: (_estimatedValue * 1.2).round()),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: _BottomBar(
        onAdd: _addItemToCart,
        onCheckout: _handleCheckout,
        count: _cartItems.length,
        isFormFilled: _brandController.text.isNotEmpty,
      ),
    );
  }
}

// --- Internal Widgets ---

class _CartIcon extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _CartIcon({required this.count, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: onTap, child: Stack(alignment: Alignment.center, children: [
      const Icon(Icons.shopping_basket_outlined, color: AppTheme.secondaryGreen, size: 28),
      if (count > 0) Positioned(right: 0, top: 10, child: CircleAvatar(radius: 8, backgroundColor: Colors.red, child: Text("$count", style: const TextStyle(color: Colors.white, fontSize: 10)))),
    ]));
  }
}

class _ScanCard extends StatelessWidget {
  final bool isScanning; final VoidCallback onScan;
  const _ScanCard({required this.isScanning, required this.onScan});
  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.secondaryGreen, Color(0xFF00B4D8)]), borderRadius: BorderRadius.circular(20)), child: Row(children: [
      const Icon(Icons.auto_awesome, color: Colors.white, size: 40), const SizedBox(width: 15),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("AI Smart Scan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)), Text("Auto-detect model & value", style: TextStyle(color: Colors.white70, fontSize: 12))])),
      SizedBox(width: 90, child: ElevatedButton(onPressed: isScanning ? null : onScan, style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.secondaryGreen), child: Text(isScanning ? "..." : "Scan")))
    ]));
  }
}

class _CategoryGrid extends StatelessWidget {
  final bool isWide; final List categories; final int selectedIndex; final Function(int) onSelect;
  const _CategoryGrid({required this.isWide, required this.categories, required this.selectedIndex, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: isWide ? 4 : 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.5), itemCount: categories.length, itemBuilder: (context, i) {
      bool sel = selectedIndex == i;
      return InkWell(onTap: () => onSelect(i), child: AnimatedContainer(duration: const Duration(milliseconds: 200), decoration: BoxDecoration(color: sel ? AppTheme.secondaryGreen : Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: sel ? AppTheme.secondaryGreen : Colors.grey.shade200)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(categories[i]['icon'], color: sel ? Colors.white : AppTheme.secondaryGreen), const SizedBox(height: 5), Text(categories[i]['name'], style: TextStyle(color: sel ? Colors.white : AppTheme.textMain, fontWeight: FontWeight.bold, fontSize: 12))])));
    });
  }
}

class _DetailsForm extends StatelessWidget {
  final TextEditingController brand, model, desc;
  final String condition;
  final int qty;
  final Function(String?) onCond;
  final Function(int) onQty;

  const _DetailsForm({
    required this.brand,
    required this.model,
    required this.desc,
    required this.condition,
    required this.qty,
    required this.onCond,
    required this.onQty,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          TextField(controller: brand, decoration: _input("Brand")),
          const SizedBox(height: 15),
          TextField(controller: model, decoration: _input("Model")),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: condition,
                  isExpanded: true,
                  items: ["Working", "Partially Working", "Dead/Scrap"]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis, maxLines: 1)))
                      .toList(),
                  onChanged: onCond,
                  decoration: _input("Condition"),
                ),
              ),
              const SizedBox(width: 8),
              _QtyBtn(qty: qty, onQty: onQty),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _input(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: AppTheme.backgroundColor,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}

class _QtyBtn extends StatelessWidget {
  final int qty; final Function(int) onQty;
  const _QtyBtn({required this.qty, required this.onQty});
  @override
  Widget build(BuildContext context) => Container(height: 48, padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: AppTheme.backgroundColor, borderRadius: BorderRadius.circular(12)), child: Row(children: [IconButton(icon: const Icon(Icons.remove, size: 18), onPressed: qty > 1 ? () => onQty(qty - 1) : null), Text("$qty", style: const TextStyle(fontWeight: FontWeight.bold)), IconButton(icon: const Icon(Icons.add, size: 18), onPressed: () => onQty(qty + 1))]));
}

class _PhotoSection extends StatelessWidget {
  final List<String> paths; final VoidCallback onAdd; final Function(int) onRem;
  const _PhotoSection({required this.paths, required this.onAdd, required this.onRem});
  @override
  Widget build(BuildContext context) => SizedBox(height: 100, child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: paths.length + 1, itemBuilder: (context, i) {
    if (i == 0) return GestureDetector(onTap: onAdd, child: Container(width: 100, margin: const EdgeInsets.only(right: 10), decoration: BoxDecoration(border: Border.all(color: AppTheme.secondaryGreen), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.add_a_photo, color: AppTheme.secondaryGreen)));
    return Stack(children: [Container(width: 100, margin: const EdgeInsets.only(right: 10), decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), image: DecorationImage(image: FileImage(File(paths[i-1])), fit: BoxFit.cover))), Positioned(right: 10, top: 5, child: GestureDetector(onTap: () => onRem(i-1), child: const CircleAvatar(radius: 10, backgroundColor: Colors.red, child: Icon(Icons.close, size: 12, color: Colors.white))))]);
  }));
}

class _PriceCard extends StatelessWidget {
  final int low, high;
  const _PriceCard({required this.low, required this.high});
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: AppTheme.secondaryGreen.withOpacity(0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.secondaryGreen.withOpacity(0.2))), child: Column(children: [const Text("AI Estimated Cash Value", style: TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 5), Text("$low - $high Pts", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.secondaryGreen))]));
}

class _SummarySheet extends StatelessWidget {
  final List<RecycleItem> items; final int total; final Function(int) onRemove; final VoidCallback onConfirm;
  const _SummarySheet({required this.items, required this.total, required this.onRemove, required this.onConfirm});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.fromLTRB(25, 10, 25, 25), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))), const SizedBox(height: 20), const Text("Recycle Summary", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const Divider(height: 30), ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4), child: ListView.separated(shrinkWrap: true, itemCount: items.length, separatorBuilder: (context, index) => const Divider(), itemBuilder: (context, i) => ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(backgroundColor: AppTheme.secondaryGreen.withOpacity(0.1), child: const Icon(Icons.recycling, color: AppTheme.secondaryGreen)), title: Text("${items[i].brand} ${items[i].model}", style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text("${items[i].category} • ${items[i].condition}"), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text("${items[i].estimatedValue} Pts", style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondaryGreen)), IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => onRemove(i))])))), const Divider(height: 30), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Total Estimate", style: TextStyle(fontSize: 18)), Text("$total Pts", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.secondaryGreen))]), const SizedBox(height: 20), ElevatedButton(onPressed: onConfirm, style: ElevatedButton.styleFrom(backgroundColor: AppTheme.secondaryGreen, minimumSize: const Size.fromHeight(60)), child: const Text("Confirm & Schedule Pickup", style: TextStyle(color: Colors.white)))]));
}

class _BottomBar extends StatelessWidget {
  final VoidCallback onAdd, onCheckout; final int count; final bool isFormFilled;
  const _BottomBar({required this.onAdd, required this.onCheckout, required this.count, required this.isFormFilled});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(20), decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))]), child: SafeArea(child: Row(children: [Expanded(child: OutlinedButton(onPressed: onAdd, style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18), side: const BorderSide(color: AppTheme.secondaryGreen), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), child: const Text("Add Another", style: TextStyle(fontWeight: FontWeight.bold)))), const SizedBox(width: 15), Expanded(flex: 2, child: ElevatedButton(onPressed: onCheckout, style: ElevatedButton.styleFrom(backgroundColor: AppTheme.secondaryGreen, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), child: Text((count == 0 && isFormFilled) ? "Direct Schedule" : "Checkout (${count + (isFormFilled ? 1 : 0)})", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))])));
}