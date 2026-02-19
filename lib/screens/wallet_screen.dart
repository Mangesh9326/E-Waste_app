import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "My Wallet",
          style: TextStyle(
            color: AppTheme.textMain,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu_rounded, color: AppTheme.textMain),
            onPressed: () {
              // Optional: You could navigate to a dedicated filter/search page here
            },
            tooltip: "Full History",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: user == null
          ? const Center(child: Text("Please Login to view Wallet"))
          : LayoutBuilder(
        builder: (context, constraints) {
          bool isWide = constraints.maxWidth > 700;
          double padding = isWide ? 40.0 : 20.0;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: padding, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Premium Balance Card
                    _WalletBalanceCard(userId: user.uid),
                    const SizedBox(height: 32),

                    // 2. Quick Actions
                    const _QuickActions(),
                    const SizedBox(height: 32),

                    // 3. Rewards Section
                    _SectionHeader(title: "Redeem Rewards", action: "View All", onTap: () => Navigator.pushNamed(context, '/redeem')),
                    const SizedBox(height: 16),
                    _VoucherGrid(isWide: isWide, userId: user.uid),
                    const SizedBox(height: 32),

                    // 4. Transactions (Shows ALL now)
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: _TransactionList(userId: user.uid)),
                          const SizedBox(width: 24),
                          const Expanded(flex: 2, child: _PromoBanner()),
                        ],
                      )
                    else ...[
                      _TransactionList(userId: user.uid),
                      const SizedBox(height: 24),
                      const _PromoBanner(),
                    ],

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// --- LOGIC: HANDLE REDEMPTION ---
Future<void> _handleRedemption(BuildContext context, String userId, String voucherName, int cost) async {
  // 1. Confirmation Dialog
  bool? confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text("Confirm Redemption"),
      content: Text("Redeem $voucherName for $cost points?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Redeem", style: TextStyle(fontWeight: FontWeight.bold))),
      ],
    ),
  );

  if (confirm != true || !context.mounted) return;

  // 2. Show Loading
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const Center(child: CircularProgressIndicator()),
  );

  try {
    // 3. FIRESTORE TRANSACTION
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(userId);
      DocumentSnapshot userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        throw Exception("User record not found!");
      }

      int currentBalance = userSnapshot.get('walletBalance') ?? 0;
      if (currentBalance < cost) {
        throw Exception("Insufficient Balance!");
      }

      // Deduct Points
      transaction.update(userRef, {'walletBalance': currentBalance - cost});

      // Add Transaction History (Debit)
      DocumentReference newTxRef = userRef.collection('transactions').doc();
      transaction.set(newTxRef, {
        'title': '$voucherName Voucher',
        'amount': cost,
        'type': 'debit',
        'timestamp': FieldValue.serverTimestamp(),
      });
    });

    if (context.mounted) {
      Navigator.pop(context); // Close Loading
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Success! Code for $voucherName sent to email."),
            backgroundColor: Colors.green,
          )
      );
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.pop(context); // Close Loading
      String msg = e.toString().replaceAll("Exception: ", "");
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed: $msg"), backgroundColor: Colors.red)
      );
    }
  }
}

// --- SUB-WIDGETS ---

class _WalletBalanceCard extends StatelessWidget {
  final String userId;
  const _WalletBalanceCard({required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
      builder: (context, snapshot) {
        int balance = 0;
        String tier = "BRONZE";

        if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          balance = data['walletBalance'] ?? 0;
          tier = data['tier'] ?? "BRONZE";
        }

        double moneyValue = balance / 10.0;

        return Container(
          width: double.infinity,
          height: 220,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2E3192).withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.nfc_rounded, color: Colors.white.withOpacity(0.8), size: 30),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text("$tier TIER", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Available Balance", style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        NumberFormat('#,##0').format(balance),
                        style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold, height: 1.0),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text("Pts", style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16)),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "≈ ₹${moneyValue.toStringAsFixed(2)} Value",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 4), // Added small spacing
                  GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, '/bank');
                    },
                    behavior: HitTestBehavior.opaque, // Ensures clicks are registered easily
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white.withOpacity(0.7),
                      size: 20,
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _actionButton(context, Icons.add_task_rounded, "Earn", AppTheme.secondaryGreen, () => Navigator.pushNamed(context, '/recycle')),
        _actionButton(context, Icons.redeem_rounded, "Redeem", AppTheme.primaryBlue, () => Navigator.pushNamed(context, '/redeem')),
        _actionButton(context, Icons.swap_horiz_rounded, "Transfer", Colors.orange, () => Navigator.pushNamed(context, '/bank')),
      ],
    );
  }

  Widget _actionButton(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textMain)),
        ],
      ),
    );
  }
}

class _VoucherGrid extends StatelessWidget {
  final bool isWide;
  final String userId;
  const _VoucherGrid({required this.isWide, required this.userId});

  @override
  Widget build(BuildContext context) {
    final vouchers = [
      {"name": "Amazon", "pts": "500", "bg": const Color(0xFF232F3E), "logo": "assets/images/Amazon_logo.svg"},
      {"name": "Flipkart", "pts": "1000", "bg": const Color(0xFF2874F0), "logo": "assets/images/Flipkart-Logo.png"},
      {"name": "Zomato", "pts": "250", "bg": const Color(0xFFCB202D), "logo": "assets/images/Zomato_logo.png"},
      {"name": "Uber", "pts": "750", "bg": Colors.black, "logo": "assets/images/Uber_logo_2018.png"},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 4 : 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.4,
      ),
      itemCount: vouchers.length,
      itemBuilder: (context, index) {
        final v = vouchers[index];
        return _GiftCard(
          name: v['name'] as String,
          points: v['pts'] as String,
          color: v['bg'] as Color,
          logoUrl: v['logo'] as String,
          onRedeem: () => _handleRedemption(context, userId, v['name'] as String, int.parse(v['pts'] as String)),
        );
      },
    );
  }
}

class _GiftCard extends StatelessWidget {
  final String name;
  final String points;
  final Color color;
  final String logoUrl;
  final VoidCallback onRedeem;

  const _GiftCard({
    required this.name,
    required this.points,
    required this.color,
    required this.logoUrl,
    required this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    // Check if the logo is an SVG file
    bool isSvg = logoUrl.toLowerCase().endsWith('.svg');

    return GestureDetector(
      onTap: onRedeem,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4)
            ),
          ],
        ),
        child: Column(
          children: [
            // Top Section: Logo
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Center(
                  child: isSvg
                      ? SvgPicture.asset(
                    logoUrl,
                    fit: BoxFit.contain,
                    width: 60, // Limit width to prevent overflow
                  )
                      : Image.asset(
                    logoUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Text(
                        name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 16
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Bottom Section: Points & Redeem Text
            Expanded(
              flex: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        "$points Pts",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppTheme.textMain
                        )
                    ),
                    const Text(
                        "Redeem",
                        style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12
                        )
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🔥 UPDATED: Shows ALL transactions (removed limit)
class _TransactionList extends StatelessWidget {
  final String userId;
  const _TransactionList({required this.userId});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("All Transactions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .collection('transactions')
                .orderBy('timestamp', descending: true)
            // .limit(5)  <-- REMOVED TO SHOW ALL
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Padding(padding: EdgeInsets.all(30), child: Center(child: Text("No transactions yet.", style: TextStyle(color: Colors.grey))));

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: snapshot.data!.docs.length,
                separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                itemBuilder: (context, index) {
                  var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                  bool isCredit = data['type'] == 'credit';
                  Timestamp? ts = data['timestamp'];
                  String dateStr = ts != null ? DateFormat('MMM d, h:mm a').format(ts.toDate()) : 'Unknown Date';

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCredit ? AppTheme.secondaryGreen.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                      child: Icon(isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, color: isCredit ? AppTheme.secondaryGreen : Colors.red, size: 18),
                    ),
                    title: Text(data['title'] ?? 'Transaction', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(dateStr, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    trailing: Text(
                      "${isCredit ? '+' : '-'}${data['amount']}",
                      style: TextStyle(fontWeight: FontWeight.bold, color: isCredit ? AppTheme.secondaryGreen : Colors.red, fontSize: 15),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, '/recycle');
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFECB3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.star_rounded, color: Colors.amber, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Earn 2x Points!",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF5D4037),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Recycle heavy appliances this weekend.",
                    style: TextStyle(
                      fontSize: 12,
                      color: const Color(0xFF5D4037).withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF5D4037)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;
  const _SectionHeader({required this.title, required this.action, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
      GestureDetector(onTap: onTap, child: Text(action, style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.w600))),
    ]);
  }
}