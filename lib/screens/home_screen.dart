import 'dart:io';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../theme/app_theme.dart';
import '../widgets/app_bar.dart';
import '../services/reward_service.dart';
import '../services/notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final User? user = FirebaseAuth.instance.currentUser;

  // Location & Centers State
  Position? _currentPosition;
  List<Map<String, dynamic>> _nearbyCenters = [];
  bool _loadingCenters = true;

  // Listener for Rewards
  StreamSubscription? _rewardSubscription;

  @override
  void initState() {
    super.initState();
    _fetchLocationAndCenters();
    _listenForPendingRewards(); // 🔥 Start listening for rewards
  }

  @override
  void dispose() {
    _rewardSubscription?.cancel(); // Clean up listener when leaving page
    super.dispose();
  }

  // --- 🔥 AUTO-REWARD LISTENER ---
  void _listenForPendingRewards() {
    if (user == null) return;

    _rewardSubscription = FirebaseFirestore.instance
        .collection('pickups')
        .where('userId', isEqualTo: user!.uid)
        .where('status', isEqualTo: 'Reward')
        .where('isImpactProcessed', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {

      for (var doc in snapshot.docs) {
        // 1. Process the reward logic (Database update)
        RewardService.processReward(user!.uid, doc);

        // 2. 🔥 SHOW NOTIFICATION
        // Get amount from doc if available, or generic message
        int points = doc.data().containsKey('totalCredits')
            ? doc['totalCredits']
            : 100; // Fallback

        NotificationService.showRewardNotification(
          title: "🎉 Points Credited!",
          body: "Your pickup is complete. You've earned $points points!",
        );
      }
    });
  }

  // --- 1. FETCH DATA ---
  Future<void> _fetchLocationAndCenters() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      Position position = await Geolocator.getCurrentPosition();

      if (!mounted) return;
      setState(() => _currentPosition = position);

      QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('centers').get();

      List<Map<String, dynamic>> loadedCenters = snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        double distMeters = Geolocator.distanceBetween(
            position.latitude, position.longitude,
            (data['lat'] ?? 0.0).toDouble(), (data['lng'] ?? 0.0).toDouble()
        );
        return {
          ...data,
          'id': doc.id,
          'distance': distMeters / 1000,
        };
      }).toList();

      loadedCenters.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

      if (!mounted) return;
      setState(() {
        _nearbyCenters = loadedCenters.take(5).toList();
        _loadingCenters = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadingCenters = false);
      }
    }
  }

  // --- 2. OPEN MAPS ---
  Future<void> _openMap(double lat, double lng) async {
    final Uri googleUrl = Uri.parse("google.navigation:q=$lat,$lng&mode=d");
    try {
      if (await canLaunchUrl(googleUrl)) {
        await launchUrl(googleUrl);
      } else {
        // Fallback to web browser if app not found
        final Uri webUrl = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("Could not open map: $e");
    }
  }

  // --- 3. AI SCANNING ---
  Future<void> _showImageSourceOptions() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        height: 200,
        child: Column(
          children: [
            const Text("Identify E-Waste", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _sourceOption(Icons.camera_alt_rounded, "Camera", ImageSource.camera),
                _sourceOption(Icons.photo_library_rounded, "Gallery", ImageSource.gallery),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sourceOption(IconData icon, String label, ImageSource source) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        _processImage(source);
      },
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
            child: Icon(icon, color: AppTheme.primaryBlue, size: 30),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  Future<void> _processImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source);
    if (image == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator(color: Colors.white)),
    );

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

      if (mounted) Navigator.pop(context); // Close loading dialog

      if (response.text != null) {
        String cleanJson = response.text!.replaceAll('```json', '').replaceAll('```', '').trim();
        Map<String, dynamic> data = jsonDecode(cleanJson);

        // 🔥 FIX: Map AI response to your exact Dropdown values
        String rawCondition = data['condition'] ?? "Working";

        if (rawCondition.contains("Dead") || rawCondition.contains("Scrap")) {
          data['condition'] = "Dead/Scrap";
        } else if (rawCondition.contains("Partially")) {
          data['condition'] = "Partially Working";
        } else {
          data['condition'] = "Working";
        }

        _showAnalysisResult(context, data, File(image.path));
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showError("AI Scan failed. Please try again.");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  void _showAnalysisResult(BuildContext context, Map<String, dynamic> data, File imageFile) {
    Navigator.pushNamed(context, '/recycle', arguments: {
      'brand': data['brand'], 'model': data['model'], 'category': data['category'],
      'condition': data['condition'], 'price': data['estimated_value'], 'imagePath': imageFile.path
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isGuest = user?.isAnonymous ?? true;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppMainAppBar(pointsBadge: _buildPointsBadge(context, isGuest)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isWide = constraints.maxWidth > 700;
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: isWide ? 40 : 20, vertical: 20),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(isGuest),
                    const SizedBox(height: 25),
                    _buildQuickActionGrid(isWide),
                    const SizedBox(height: 30),
                    _buildPremiumScanBanner(),
                    const SizedBox(height: 30),
                    _buildSectionTitle("Active Pickup Status"),
                    _buildRealtimePickupStatus(context),
                    const SizedBox(height: 30),
                    _buildSectionTitle("Impact Overview"),
                    _buildImpactSummary(context, isWide, isGuest),
                    const SizedBox(height: 30),
                    _buildSectionTitle("Nearby Centers"),
                    _buildNearbyCentersList(),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // --- HEADER & BADGE ---
  Widget _buildHeader(bool isGuest) {
    String name = isGuest ? "Guest" : (user?.displayName?.split(' ')[0] ?? "User");
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Hello, $name!", style: const TextStyle(fontSize: 16, color: AppTheme.textGrey, fontWeight: FontWeight.w500)),
        const Text("Let's save the planet", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppTheme.textMain, letterSpacing: -0.5)),
      ],
    );
  }

  Widget _buildPointsBadge(BuildContext context, bool isGuest) {
    // 1. GUEST MODE: Show Login Button
    if (isGuest) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        child: ElevatedButton(
          onPressed: () {
            // Clear navigation stack and go to login
            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            minimumSize: const Size(0, 32), // Compact height
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 0,
          ),
          child: const Text(
            "Login",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
    // 2. USER MODE: Show Points Stream
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots(),
      builder: (context, snapshot) {
        int points = 0;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          points = data['walletBalance'] ?? 0;
        }

        // Compact Number Format (e.g. 1.2k) helps prevent overflow on small screens
        String formattedPoints = NumberFormat.compact().format(points);

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min, // Important for Flex
            children: [
              const Icon(Icons.stars_rounded, color: AppTheme.primaryBlue, size: 16),
              const SizedBox(width: 4),
              Flexible( // Ensures text truncates if it gets crazy long
                child: Text(
                  formattedPoints,
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- UPDATED: PICKUP STATUS SECTION (Multiple & Filtered) ---
  Widget _buildRealtimePickupStatus(BuildContext context) {
    if (user == null) return const SizedBox();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('pickups')
          .where('userId', isEqualTo: user!.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        // 1. Loading State
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        // 2. Filter Active Pickups
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildStatusPlaceholder();
        }

        // Filter: Exclude 'Reward', Take Top 3
        var activePickups = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['status'] != 'Reward'; // Exclude completed rewards
        }).take(3).toList();

        if (activePickups.isEmpty) {
          return _buildStatusPlaceholder();
        }

        // 3. Display Logic
        // If Single Pickup -> Show Card
        if (activePickups.length == 1) {
          final data = activePickups.first.data() as Map<String, dynamic>;
          return _buildSingleStatusCard(context, data, activePickups.first.id);
        }

        // If Multiple -> Show Horizontal Carousel
        return SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: activePickups.length,
            separatorBuilder: (c, i) => const SizedBox(width: 15),
            itemBuilder: (context, index) {
              final data = activePickups[index].data() as Map<String, dynamic>;
              return SizedBox(
                width: 300, // Fixed width for carousel items
                child: _buildSingleStatusCard(context, data, activePickups[index].id),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSingleStatusCard(BuildContext context, Map<String, dynamic> data, String docId) {
    String status = data['status'] ?? 'Pending';

    // Status Logic
    int activeIndex = 0;
    if (status == 'On The Way') activeIndex = 1;
    if (status == 'Picked') activeIndex = 2;
    if (status == 'Completed') activeIndex = 3;

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/track'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.orange.withOpacity(0.1),
                  child: Icon(_getStatusIcon(status), color: Colors.orange, size: 22),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(status, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
                      Text("#${docId.substring(0, 6).toUpperCase()}", style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 20),
            // Progress Steps
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMiniStep("Confirm", activeIndex >= 0),
                _buildMiniLine(activeIndex >= 1),
                _buildMiniStep("On Way", activeIndex >= 1),
                _buildMiniLine(activeIndex >= 2),
                _buildMiniStep("Picked", activeIndex >= 2),
                _buildMiniLine(activeIndex >= 3),
                _buildMiniStep("Reward", activeIndex >= 3),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getStatusIcon(String status) {
    if (status == 'On The Way') return Icons.local_shipping_outlined;
    if (status == 'Picked') return Icons.inventory_2_outlined;
    return Icons.assignment_turned_in_outlined;
  }

  Widget _buildMiniStep(String label, bool isActive) {
    return Column(children: [
      Icon(Icons.circle, size: 8, color: isActive ? Colors.orange : Colors.grey.shade200),
      const SizedBox(height: 6),
      Text(label, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? Colors.black87 : Colors.grey)),
    ]);
  }

  Widget _buildMiniLine(bool isActive) {
    return Expanded(child: Container(height: 2, color: isActive ? Colors.orange : Colors.grey.shade200, margin: const EdgeInsets.only(bottom: 16)));
  }

  Widget _buildStatusPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_outlined, color: Colors.grey),
          const SizedBox(width: 15),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("No Active Pickups", style: TextStyle(fontWeight: FontWeight.bold)), Text("Recycle to earn rewards", style: TextStyle(color: Colors.grey, fontSize: 12))])),
          TextButton(onPressed: () => Navigator.pushNamed(context, '/schedule'), child: const Text("Schedule"))
        ],
      ),
    );
  }

  // --- IMPACT OVERVIEW (DYNAMIC) ---
  Widget _buildImpactSummary(BuildContext context, bool isWide, bool isGuest) {
    // If Guest, show static 0.00
    if (isGuest || user == null) {
      return _buildImpactGrid(isWide, {});
    }

    // If User, Stream data from Firestore
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots(),
      builder: (context, snapshot) {
        Map<String, dynamic> impactData = {};

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          // Look for 'impact' map, otherwise empty (defaults to 0.00)
          impactData = data['impact'] as Map<String, dynamic>? ?? {};
        }

        return _buildImpactGrid(isWide, impactData);
      },
    );
  }

  Widget _buildImpactGrid(bool isWide, Map<String, dynamic> data) {
    // Helper to safely extract value or default to 0.00
    String getVal(String key, {String suffix = ""}) {
      double val = (data[key] ?? 0).toDouble();
      return "${val.toStringAsFixed(2)}$suffix";
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isWide ? 4 : 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 0.8,
      children: [
        _impactCard(getVal('trees'), "Trees", Icons.park_outlined, "Saved"),
        _impactCard(getVal('oil', suffix: " L"), "of Oil", Icons.oil_barrel_outlined, "Saved"),
        _impactCard(getVal('electricity', suffix: " kWh"), "of Electricity", Icons.bolt_outlined, "Saved"),
        _impactCard(getVal('co2', suffix: " kg"), "of CO₂ Emissions", Icons.cloud_outlined, "Reduced"),
        _impactCard(getVal('landfill', suffix: " ft³"), "of Landfill Space", Icons.landscape_outlined, "Saved"),
        _impactCard(getVal('water', suffix: " L"), "of Water", Icons.water_drop_outlined, "Saved"),
        _impactCard(getVal('biodiesel', suffix: " L"), "of Biodiesel", Icons.local_gas_station_outlined, "Produced"),
        _impactCard(getVal('compost', suffix: " kg"), "of Compost", Icons.eco_outlined, "Created"),
      ],
    );
  }

  Widget _impactCard(String val, String label, IconData icon, String prefix) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppTheme.secondaryGreen, size: 32),
          const SizedBox(height: 12),
          Text(prefix, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          const SizedBox(height: 4),
          Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.grey[800])),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
        ],
      ),
    );
  }

  // --- NEARBY CENTERS ---
  Widget _buildNearbyCentersList() {
    if (_loadingCenters) return const Center(child: CircularProgressIndicator());

    return SizedBox(
      height: 180, // Slightly increased height for better touch area
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _nearbyCenters.length,
        padding: const EdgeInsets.symmetric(horizontal: 0), // Added padding to list start
        itemBuilder: (context, index) {
          final center = _nearbyCenters[index];

          // WRAP CONTAINER IN GESTURE DETECTOR
          return GestureDetector(
            onTap: () {
              // Ensure your center data object has 'lat' and 'lng'
              double lat = center['lat'] ?? 0.0;
              double lng = center['lng'] ?? 0.0;
              _openMap(lat, lng);
            },
            child: Container(
              width: 200,
              margin: const EdgeInsets.only(right: 16, bottom: 14, top: 4),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.09), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.pink.withOpacity(0.1),
                        child: const Icon(Icons.location_on, color: Colors.pinkAccent, size: 21),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          "${center['distance'].toStringAsFixed(1)} km",
                          style: const TextStyle(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    center['name'] ?? "Recycling Center",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    center['hours'] ?? "Open • Closes 8 PM",
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      const Text("4.6", style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                      const Spacer(),

                      // Added a visual cue for clicking
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                        child: const Icon(Icons.chevron_right, color: Colors.blue, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- QUICK ACTIONS ---
  Widget _buildQuickActionGrid(bool isWide) {
    return GridView.count(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isWide ? 3 : 1, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: isWide ? 2.5 : 4,
      children: [
        _actionTile("Recycle Item", Icons.add_circle_outline, AppTheme.primaryBlue, () => Navigator.pushNamed(context, '/recycle')),
        _actionTile("Schedule Pickup", Icons.calendar_month, const Color(0xFF6C5CE7), () => Navigator.pushNamed(context, '/schedule')),
        _actionTile("Find Drop-off", Icons.map_outlined, AppTheme.secondaryGreen, () => Navigator.pushNamed(context, '/drop-off')),
      ],
    );
  }

  Widget _actionTile(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
        child: Row(children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: 16),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const Spacer(),
          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
        ]),
      ),
    );
  }

  Widget _buildPremiumScanBanner() {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.primaryBlue, AppTheme.secondaryGreen]), borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: AppTheme.primaryBlue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("AI Device Scanner", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const Text("Instant scrap value estimation", style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 20),
        ElevatedButton.icon(onPressed: _showImageSourceOptions, icon: const Icon(Icons.camera_alt), label: const Text("Start Scanning"), style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.primaryBlue, shape: const StadiumBorder())),
      ]),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(padding: const EdgeInsets.only(bottom: 12.0, top: 10), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)));
  }
}