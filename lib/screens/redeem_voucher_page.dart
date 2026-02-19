import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';

class RedeemVoucherPage extends StatefulWidget {
  const RedeemVoucherPage({super.key});

  @override
  State<RedeemVoucherPage> createState() => _RedeemVoucherPageState();
}

class _RedeemVoucherPageState extends State<RedeemVoucherPage> {
  final User? user = FirebaseAuth.instance.currentUser;

  String _selectedCategory = "All";
  int _totalBalance = 0;
  bool _isLoading = true;

  final List<String> _categories = ["All", "Shopping", "Food", "Travel", "Electronics", "Entertainment"];

  // Local Assets Data
  final List<Map<String, dynamic>> _allVouchers = [
    {
      "name": "Amazon Pay",
      "points": 1000,
      "value": 100,
      "category": "Shopping",
      "color": const Color(0xFF232F3E),
      "logo": "assets/images/Amazon_logo.svg"
    },
    {
      "name": "Flipkart",
      "points": 2500,
      "value": 250,
      "category": "Shopping",
      "color": const Color(0xFF2874F0),
      "logo": "assets/images/Flipkart-Logo.png"
    },
    {
      "name": "Zomato",
      "points": 500,
      "value": 50,
      "category": "Food",
      "color": const Color(0xFFCB202D),
      "logo": "assets/images/Zomato_logo.png"
    },
    {
      "name": "Swiggy",
      "points": 1000,
      "value": 100,
      "category": "Food",
      "color": const Color(0xFFFC8019),
      "logo": "assets/images/swiggy-logo.svg"
    },
    {
      "name": "Uber",
      "points": 750,
      "value": 75,
      "category": "Travel",
      "color": Colors.black,
      "logo": "assets/images/Uber_logo_2018.png"
    },
    {
      "name": "Croma",
      "points": 5000,
      "value": 500,
      "category": "Electronics",
      "color": const Color(0xFF00B5B5),
      "logo": "assets/images/croma-logo.png"
    },
    {
      "name": "Myntra",
      "points": 1500,
      "value": 150,
      "category": "Shopping",
      "color": const Color(0xFFE40046),
      "logo": "assets/images/Myntra_Logo.png"
    },
    {
      "name": "MakeMyTrip",
      "points": 10000,
      "value": 1000,
      "category": "Travel",
      "color": const Color(0xFFD32F2F),
      "logo": "assets/images/MMYT_logo.png"
    },
    {
      "name": "Nykaa",
      "points": 2000,
      "value": 200,
      "category": "Shopping",
      "color": const Color(0xFFFC2779),
      "logo": "assets/images/NYKAA.png"
    },
    {
      "name": "BookMyShow",
      "points": 1200,
      "value": 120,
      "category": "Entertainment",
      "color": const Color(0xFFC42126),
      "logo": "assets/images/BMS.webp"
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchBalance();
  }

  Future<void> _fetchBalance() async {
    if (user == null) return;
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _totalBalance = doc.get('walletBalance') ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> _handleRedemption(Map<String, dynamic> voucher) async {
    if (user == null) return;

    if (_totalBalance < (voucher['points'] as int)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Insufficient Points!"), backgroundColor: Colors.red),
      );
      return;
    }

    Navigator.pop(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue)),
    );

    try {
      await Future.delayed(const Duration(seconds: 1));

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(user!.uid);
        DocumentSnapshot snapshot = await transaction.get(userRef);

        if (!snapshot.exists) throw Exception("User not found");

        int currentBalance = snapshot.get('walletBalance') ?? 0;
        int cost = voucher['points'];

        if (currentBalance < cost) throw Exception("Insufficient Balance");

        transaction.update(userRef, {
          'walletBalance': FieldValue.increment(-cost)
        });

        DocumentReference txRef = userRef.collection('transactions').doc();
        transaction.set(txRef, {
          'title': '${voucher['name']} Voucher',
          'amount': cost,
          'type': 'debit',
          'timestamp': FieldValue.serverTimestamp(),
          'status': 'Completed',
          'description': 'Redeemed ₹${voucher['value']} Gift Card'
        });
      });

      if (!mounted) return;
      Navigator.pop(context);

      setState(() {
        _totalBalance -= (voucher['points'] as int);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Success! ${voucher['name']} voucher sent to email."), backgroundColor: Colors.green),
      );

    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayVouchers = _selectedCategory == "All"
        ? _allVouchers
        : _allVouchers.where((v) => v['category'] == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textMain, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Redeem Rewards",
          style: TextStyle(color: AppTheme.textMain, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: AppTheme.backgroundColor, borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                const Icon(Icons.stars_rounded, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                    _isLoading ? "..." : NumberFormat('#,##0').format(_totalBalance),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textMain)
                ),
              ],
            ),
          )
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              children: [
                _PointsBalanceCard(points: _totalBalance, isLoading: _isLoading),
                const SizedBox(height: 20),
                _CategoryFilterRow(
                  categories: _categories,
                  selected: _selectedCategory,
                  onSelect: (val) => setState(() => _selectedCategory = val),
                ),
              ],
            ),
          ),

          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                double width = constraints.maxWidth;
                int crossAxisCount = 2;
                double childRatio = 0.72;

                if (width > 600) {
                  crossAxisCount = 3;
                  childRatio = 0.78;
                }
                if (width > 900) {
                  crossAxisCount = 4;
                  childRatio = 0.82;
                }

                double horizontalPadding = width > 600 ? 32 : 20;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 24),
                  child: Column(
                    children: [
                      if (_selectedCategory == "All") ...[
                        const _FeaturedBanner(),
                        const SizedBox(height: 24),
                      ],

                      if (displayVouchers.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Column(
                            children: [
                              Icon(Icons.local_offer_outlined, size: 60, color: Colors.grey.shade300),
                              const SizedBox(height: 10),
                              const Text("No rewards available in this category", style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: childRatio,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: displayVouchers.length,
                          itemBuilder: (context, index) {
                            final voucher = displayVouchers[index];
                            return _VoucherCard(
                              name: voucher['name'],
                              points: voucher['points'],
                              value: voucher['value'],
                              color: voucher['color'],
                              logoUrl: voucher['logo'],
                              onRedeem: () => _confirmRedemption(context, voucher),
                            );
                          },
                        ),

                      const SizedBox(height: 30),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRedemption(BuildContext context, Map<String, dynamic> voucher) {
    bool isSvg = voucher['logo'].toString().toLowerCase().endsWith('.svg');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Logo Preview in Modal
            Container(
              width: 120, height: 80,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
              ),
              child: isSvg
                  ? SvgPicture.asset(voucher['logo'], fit: BoxFit.contain)
                  : Image.asset(voucher['logo'], fit: BoxFit.contain),
            ),
            const SizedBox(height: 16),
            Text("Redeem ${voucher['name']}?", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Cost: ${NumberFormat('#,##0').format(voucher['points'])} Points", style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)), child: const Text("Cancel"))),
                const SizedBox(width: 16),
                Expanded(child: ElevatedButton(
                  onPressed: () => _handleRedemption(voucher),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: const Text("Confirm"),
                )),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// --- VOUCHER GRID CARD (Full Width Logo) ---
class _VoucherCard extends StatelessWidget {
  final String name;
  final int points;
  final int value;
  final Color color;
  final String logoUrl;
  final VoidCallback onRedeem;

  const _VoucherCard({
    required this.name,
    required this.points,
    required this.value,
    required this.color,
    required this.logoUrl,
    required this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    bool isSvg = logoUrl.toLowerCase().endsWith('.svg');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Full Width Header (White BG for Logo visibility)
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24), // Breathing room for logo
                  decoration: BoxDecoration(
                    color: Colors.white, // Clean background
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    // Subtle bottom border to separate logo from content
                    border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
                  ),
                  child: isSvg
                      ? SvgPicture.asset(logoUrl, fit: BoxFit.contain)
                      : Image.asset(logoUrl, fit: BoxFit.contain),
                ),

                // Value Tag
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: color.withOpacity(0.2)),
                    ),
                    child: Text("₹$value", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
                  ),
                )
              ],
            ),
          ),

          // 2. Details Footer
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                    "${NumberFormat.compact().format(points)} Pts",
                    style: const TextStyle(color: AppTheme.secondaryGreen, fontWeight: FontWeight.w800, fontSize: 14)
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton(
                    onPressed: onRedeem,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.backgroundColor,
                      foregroundColor: AppTheme.primaryBlue,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: const BorderSide(color: AppTheme.primaryBlue, width: 1),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text("Redeem", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- 1. POINTS BALANCE CARD ---
class _PointsBalanceCard extends StatelessWidget {
  final int points;
  final bool isLoading;
  const _PointsBalanceCard({required this.points, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 140,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFF2E3192).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -20, top: -20, child: CircleAvatar(radius: 50, backgroundColor: Colors.white.withOpacity(0.1))),
          Positioned(left: -30, bottom: -30, child: CircleAvatar(radius: 60, backgroundColor: Colors.white.withOpacity(0.1))),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("TOTAL BALANCE", style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        isLoading
                            ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(
                          NumberFormat('#,##0').format(points),
                          style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                      child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 28),
                    )
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- 2. CATEGORY PILLS ---
class _CategoryFilterRow extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final Function(String) onSelect;

  const _CategoryFilterRow({required this.categories, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (c, i) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = cat == selected;
          return GestureDetector(
            onTap: () => onSelect(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.textMain : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade300),
                boxShadow: isSelected ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 5, offset: const Offset(0, 2))] : [],
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textMain,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// --- 4. FEATURED BANNER ---
class _FeaturedBanner extends StatelessWidget {
  const _FeaturedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color(0xFF6C5CE7).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Flash Sale!", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                SizedBox(height: 4),
                Text("Get 10% OFF on all Electronics vouchers for next 2 hours.", style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}