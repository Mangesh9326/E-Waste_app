import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';

class RedeemBankPage extends StatefulWidget {
  const RedeemBankPage({super.key});

  @override
  State<RedeemBankPage> createState() => _RedeemBankPageState();
}

class _RedeemBankPageState extends State<RedeemBankPage> {
  final _amountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final User? user = FirebaseAuth.instance.currentUser;

  // Data
  int _totalBalance = 0;
  final double _conversionRate = 0.1; // 10 Points = 1 Rupee
  double _calculatedValue = 0.0;

  bool _saveForFuture = true;
  bool _isLoadingBalance = true;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_updateCalculation);
    _fetchUserBalance();
  }

  Future<void> _fetchUserBalance() async {
    if (user == null) return;
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _totalBalance = doc.get('walletBalance') ?? 0;
          _isLoadingBalance = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching balance: $e");
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _updateCalculation() {
    setState(() {
      int points = int.tryParse(_amountController.text) ?? 0;
      _calculatedValue = points * _conversionRate;
    });
  }

  void _setAmount(int amount) {
    _amountController.text = amount.toString();
    _updateCalculation();
  }

  Future<void> _handleRedeem() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    int pointsToRedeem = int.tryParse(_amountController.text) ?? 0;
    if (pointsToRedeem > _totalBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Insufficient balance for this transaction"),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue)),
    );

    try {
      await Future.delayed(const Duration(seconds: 2));

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(user!.uid);
        DocumentSnapshot snapshot = await transaction.get(userRef);

        if (!snapshot.exists) throw Exception("User not found");

        int currentBalance = snapshot.get('walletBalance') ?? 0;

        if (currentBalance < pointsToRedeem) {
          throw Exception("Insufficient Balance");
        }

        transaction.update(userRef, {
          'walletBalance': FieldValue.increment(-pointsToRedeem)
        });

        DocumentReference txRef = userRef.collection('transactions').doc();
        transaction.set(txRef, {
          'title': 'Bank Transfer',
          'amount': pointsToRedeem,
          'type': 'debit',
          'status': 'Processing',
          'timestamp': FieldValue.serverTimestamp(),
          'bankName': 'HDFC Bank', // Mock bank name
          'accountLast4': '4589',
        });
      });

      if (!mounted) return;
      Navigator.pop(context);

      setState(() {
        _totalBalance -= pointsToRedeem;
        _amountController.clear();
        _calculatedValue = 0.0;
      });

      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) => _SuccessSheet(amount: pointsToRedeem * _conversionRate),
      );

    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Transaction Failed: ${e.toString().replaceAll("Exception: ", "")}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text("Redeem to Bank", style: TextStyle(color: AppTheme.textMain, fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: AppTheme.primaryBlue),
            onPressed: () => _showConversionRules(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: double.infinity,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PointsBalanceCard(balance: _totalBalance, rate: _conversionRate),
                      const SizedBox(height: 24),

                      Builder(
                        builder: (context) {
                          final isWide = MediaQuery.of(context).size.width > 600;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _RedemptionInputCard(
                                controller: _amountController,
                                totalBalance: _totalBalance,
                                calculatedValue: _calculatedValue,
                                onQuickSelect: _setAmount,
                                isWide: isWide,
                              ),
                              const SizedBox(height: 24),

                              _BankDetailsCard(
                                isWide: isWide,
                                toggleSave: (val) => setState(() => _saveForFuture = val!),
                                saveValue: _saveForFuture,
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 24),
                      const _ProcessingInfo(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _StickyBottomBar(
        onRedeem: _handleRedeem,
        isValid: _amountController.text.isNotEmpty && (int.tryParse(_amountController.text) ?? 0) >= 100,
        value: _calculatedValue,
      ),
    );
  }

  void _showConversionRules(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [Icon(Icons.info, color: AppTheme.primaryBlue), SizedBox(width: 10), Text("Redemption Rules")]),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RuleItem("10 Points = ₹1.00"),
            _RuleItem("Minimum redemption: 100 Points"),
            _RuleItem("Transfer time: 2-3 Working Days"),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Got it"))],
      ),
    );
  }
}

class _RuleItem extends StatelessWidget {
  final String text;
  const _RuleItem(this.text);
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [const Icon(Icons.circle, size: 6, color: Colors.grey), const SizedBox(width: 8), Text(text, style: const TextStyle(fontSize: 13))]));
}

// --- 1. POINTS BALANCE CARD ---
class _PointsBalanceCard extends StatelessWidget {
  final int balance;
  final double rate;
  const _PointsBalanceCard({required this.balance, required this.rate});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFF2E3192).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -30, child: CircleAvatar(radius: 60, backgroundColor: Colors.white.withOpacity(0.1))),
          Positioned(left: -20, bottom: -20, child: CircleAvatar(radius: 40, backgroundColor: Colors.white.withOpacity(0.1))),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                      child: const Row(children: [Icon(Icons.stars, color: Colors.amber, size: 16), SizedBox(width: 6), Text("Available Points", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))]),
                    ),
                    const Icon(Icons.account_balance_wallet, color: Colors.white, size: 28),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      NumberFormat('#,##0').format(balance),
                      style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1),
                    ),
                    Text(
                      "≈ ₹${(balance * rate).toStringAsFixed(2)} INR",
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w500, fontSize: 14),
                    ),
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

// --- 2. INPUT CARD ---
class _RedemptionInputCard extends StatelessWidget {
  final TextEditingController controller;
  final int totalBalance;
  final double calculatedValue;
  final Function(int) onQuickSelect;
  final bool isWide;

  const _RedemptionInputCard({
    required this.controller,
    required this.totalBalance,
    required this.calculatedValue,
    required this.onQuickSelect,
    required this.isWide,
  });

  @override
  Widget build(BuildContext context) {
    Widget inputField = SizedBox(
      width: double.infinity,
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          hintText: "0",
          suffixText: "Pts",
          filled: true,
          fillColor: const Color(0xFFF5F7FA),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        ),
        validator: (val) {
          if (val == null || val.isEmpty) return "Required";
          int p = int.parse(val);
          if (p < 100) return "Min 100";
          return null;
        },
      ),
    );

    Widget outputDisplay = Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.secondaryGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.secondaryGreen.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("You Get", style: TextStyle(color: AppTheme.secondaryGreen, fontSize: 10, fontWeight: FontWeight.bold)),
          Text("₹${calculatedValue.toStringAsFixed(0)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.secondaryGreen)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Enter Points to Redeem", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
          const SizedBox(height: 20),

          isWide
              ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: inputField),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: outputDisplay),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              inputField,
              const SizedBox(height: 16),
              outputDisplay,
            ],
          ),

          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...[100, 500, 1000, 2000].map((e) => Padding(padding: const EdgeInsets.only(right: 10), child: _QuickChip(label: "$e", onTap: () => onQuickSelect(e)))),
                _QuickChip(label: "Max", isPrimary: true, onTap: () => onQuickSelect(totalBalance)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
  const _QuickChip({required this.label, required this.onTap, this.isPrimary = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isPrimary ? AppTheme.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isPrimary ? AppTheme.primaryBlue : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isPrimary ? Colors.white : AppTheme.textMain,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// --- 3. BANK DETAILS CARD ---
class _BankDetailsCard extends StatelessWidget {
  final bool isWide;
  final Function(bool?) toggleSave;
  final bool saveValue;

  const _BankDetailsCard({
    required this.isWide,
    required this.toggleSave,
    required this.saveValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Transfer To", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 20),

          // Directly show the form
          _buildNewAccountForm(),
        ],
      ),
    );
  }

  Widget _buildNewAccountForm() {
    Widget nameInput = _input("Account Holder Name", Icons.person_outline);
    Widget bankInput = _input("Bank Name", Icons.account_balance_outlined);
    Widget numInput = _input("Account Number", Icons.numbers, isNumber: true);
    Widget ifscInput = _input("IFSC Code", Icons.qr_code);

    return Column(
      children: [
        isWide
            ? Row(children: [Expanded(child: nameInput), const SizedBox(width: 16), Expanded(child: bankInput)])
            : Column(children: [nameInput, const SizedBox(height: 16), bankInput]),

        const SizedBox(height: 16),

        isWide
            ? Row(children: [Expanded(child: numInput), const SizedBox(width: 16), Expanded(child: ifscInput)])
            : Column(children: [numInput, const SizedBox(height: 16), ifscInput]),

        const SizedBox(height: 16),
        Row(
          children: [
            SizedBox(
              height: 24, width: 24,
              child: Checkbox(value: saveValue, activeColor: AppTheme.primaryBlue, onChanged: toggleSave),
            ),
            const SizedBox(width: 8),
            const Text("Save for future withdrawals", style: TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        )
      ],
    );
  }

  Widget _input(String label, IconData icon, {bool isNumber = false}) {
    return SizedBox(
      width: double.infinity,
      child: TextFormField(
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20, color: Colors.grey),
          filled: true,
          fillColor: const Color(0xFFF5F7FA),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.transparent),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.primaryBlue),
          ),
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

// --- 4. PROCESSING INFO ---
class _ProcessingInfo extends StatelessWidget {
  const _ProcessingInfo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.security, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Text(
            "Secure 256-bit encrypted transaction",
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

// --- 5. STICKY BOTTOM BAR ---
class _StickyBottomBar extends StatelessWidget {
  final VoidCallback onRedeem;
  final bool isValid;
  final double value;

  const _StickyBottomBar({
    required this.onRedeem,
    required this.isValid,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -5),
          )
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Total Payable",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                Text(
                  "₹${value.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMain,
                  ),
                ),
              ],
            ),

            const SizedBox(width: 16),

            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: isValid ? onRedeem : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    disabledBackgroundColor: Colors.grey.shade200,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    "Confirm Transfer",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- SUCCESS SHEET ---
class _SuccessSheet extends StatelessWidget {
  final double amount;
  const _SuccessSheet({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(radius: 35, backgroundColor: AppTheme.secondaryGreen, child: Icon(Icons.check, color: Colors.white, size: 40)),
          const SizedBox(height: 20),
          const Text("Request Submitted!", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text("₹${amount.toStringAsFixed(2)} will be credited to your account.", textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 16)),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.backgroundColor,
                foregroundColor: AppTheme.textMain,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
              ),
              child: const Text("Back to Wallet"),
            ),
          )
        ],
      ),
    );
  }
}