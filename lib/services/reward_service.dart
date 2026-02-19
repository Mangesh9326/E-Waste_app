import 'package:cloud_firestore/cloud_firestore.dart';
import 'impact_calculator.dart';
import '../screens/recycle_screen.dart';

class RewardService {

  /// This function takes a pickup document, calculates rewards, and updates the user.
  static Future<void> processReward(String userId, DocumentSnapshot pickupDoc) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);
    final pickupRef = pickupDoc.reference;
    final data = pickupDoc.data() as Map<String, dynamic>;

    // 1. Double Check: If already processed, stop immediately to prevent double counting.
    if (data['isImpactProcessed'] == true) return;

    try {
      // 2. Reconstruct items to calculate specific impact
      List<dynamic> rawItems = data['items'] ?? [];
      List<RecycleItem> items = rawItems.map((i) => RecycleItem(
        category: i['category'] ?? 'Other',
        brand: i['brand'] ?? '',
        model: i['model'] ?? '',
        condition: i['condition'] ?? '',
        quantity: i['quantity'] ?? 1,
        estimatedValue: i['estimatedValue'] ?? 0,
        imagePaths: [],
      )).toList();

      // 3. Calculate Totals
      Map<String, double> impact = ImpactCalculator.calculateTotalImpact(items);
      int points = data['totalCredits'] ?? 0;

      // 4. Run Atomic Transaction (Updates User & Pickup together)
      await firestore.runTransaction((transaction) async {
        // A. Update User Stats (Wallet + Impact)
        transaction.update(userRef, {
          'walletBalance': FieldValue.increment(points),
          'impact.trees': FieldValue.increment(impact['trees']!),
          'impact.oil': FieldValue.increment(impact['oil']!),
          'impact.electricity': FieldValue.increment(impact['electricity']!),
          'impact.co2': FieldValue.increment(impact['co2']!),
          'impact.landfill': FieldValue.increment(impact['landfill']!),
          'impact.water': FieldValue.increment(impact['water']!),
          'impact.biodiesel': FieldValue.increment(impact['biodiesel']!),
          'impact.compost': FieldValue.increment(impact['compost']!),
        });

        // B. Create Transaction Record (For Wallet History)
        // 🔥 NEW: This ensures it shows up in "Recent Activity" as a green credit
        DocumentReference newTxRef = userRef.collection('transactions').doc();
        transaction.set(newTxRef, {
          'title': 'Recycle Reward',
          'amount': points,
          'type': 'credit', // 'credit' triggers the green styling in your Wallet UI
          'timestamp': FieldValue.serverTimestamp(),
          'pickupId': pickupDoc.id,
        });

        // C. Mark Pickup as Processed (Safety Lock)
        transaction.update(pickupRef, {
          'isImpactProcessed': true, // This stops it from running again
          'processedAt': FieldValue.serverTimestamp(),
        });
      });

      print("✅ Reward Processed Successfully for Pickup: ${pickupDoc.id}");

    } catch (e) {
      print("❌ Error processing reward: $e");
    }
  }
}