import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class TrackRequestPage extends StatefulWidget {
  const TrackRequestPage({super.key});

  @override
  State<TrackRequestPage> createState() => _TrackRequestPageState();
}

class _TrackRequestPageState extends State<TrackRequestPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundLight,
        elevation: 0,
        centerTitle: true,
        title: const Text("Track Pickup", style: TextStyle(color: AppTheme.textMain, fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.support_agent_rounded, color: AppTheme.primaryBlue),
            onPressed: () {Navigator.pushNamed(context, '/help');},
            tooltip: "Contact Support",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: user == null
          ? const Center(child: Text("Please Login to track requests"))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('pickups')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Filter out 'Reward' status (Completed history shouldn't clutter tracking)
          final activeDocs = snapshot.data?.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['status'] != 'Reward';
          }).toList() ?? [];

          if (activeDocs.isEmpty) {
            return _buildEmptyState(context);
          }

          // Reset index if out of bounds
          if (_selectedIndex >= activeDocs.length) {
            _selectedIndex = 0;
          }

          return Column(
            children: [
              // --- 1. Top Carousel (Only if multiple requests) ---
              if (activeDocs.length > 1)
                Container(
                  height: 130,
                  width: double.infinity,
                  color: AppTheme.backgroundColor,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    scrollDirection: Axis.horizontal,
                    itemCount: activeDocs.length,
                    separatorBuilder: (ctx, i) => const SizedBox(width: 12),
                    itemBuilder: (ctx, index) {
                      final data = activeDocs[index].data() as Map<String, dynamic>;
                      final bool isSelected = index == _selectedIndex;
                      return _RequestSelectorCard(
                        data: data,
                        docId: activeDocs[index].id,
                        isSelected: isSelected,
                        onTap: () => setState(() => _selectedIndex = index),
                      );
                    },
                  ),
                ),

              // --- 2. Detailed View of Selected Request ---
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    bool isWideScreen = constraints.maxWidth > 700;
                    final selectedDoc = activeDocs[_selectedIndex];
                    final selectedData = selectedDoc.data() as Map<String, dynamic>;

                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: isWideScreen
                              ? _buildTabletLayout(context, selectedData, selectedDoc.id)
                              : _buildMobileLayout(context, selectedData, selectedDoc.id),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- EMPTY STATE ---
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.local_shipping_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text("No active pickups found", style: TextStyle(color: Colors.grey, fontSize: 16)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/recycle'),
            child: const Text("Schedule a Pickup"),
          ),
        ],
      ),
    );
  }

  // --- LAYOUTS ---
  Widget _buildMobileLayout(BuildContext context, Map<String, dynamic> data, String docId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RequestHeaderCard(docId: docId, status: data['status']),
        const SizedBox(height: 20),
        _LiveMapSection(status: data['status']),
        const SizedBox(height: 20),
        _StatusStepper(status: data['status']),
        const SizedBox(height: 20),
        _OrderDetailsCard(data: data),
        const SizedBox(height: 30),
        _ActionButtons(isWide: false, docId: docId, pickupData: data),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildTabletLayout(BuildContext context, Map<String, dynamic> data, String docId) {
    return Column(
      children: [
        _RequestHeaderCard(docId: docId, status: data['status']),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  _LiveMapSection(height: 400, status: data['status']),
                  const SizedBox(height: 24),
                  _StatusStepper(status: data['status']),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _OrderDetailsCard(data: data),
                  const SizedBox(height: 24),
                  _ActionButtons(isWide: true, docId: docId, pickupData: data),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// --- TOP SELECTOR CARD ---
class _RequestSelectorCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  final bool isSelected;
  final VoidCallback onTap;

  const _RequestSelectorCard({
    required this.data,
    required this.docId,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Timestamp? ts = data['scheduledDate'];
    String dateStr = ts != null ? DateFormat('MMM d').format(ts.toDate()) : 'N/A';
    String status = data['status'] ?? 'Pending';

    Color statusColor = Colors.orange;
    if (status == 'On The Way') statusColor = AppTheme.primaryBlue;
    if (status == 'Picked') statusColor = AppTheme.secondaryGreen;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 140,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : Colors.grey.shade300,
            width: 2,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: AppTheme.primaryBlue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "#${docId.substring(0, 5).toUpperCase()}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isSelected ? Colors.white : AppTheme.textMain,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              dateStr,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white.withOpacity(0.9) : Colors.grey,
              ),
              maxLines: 1,
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withOpacity(0.2) : statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : statusColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- MAIN COMPONENTS ---

class _RequestHeaderCard extends StatelessWidget {
  final String docId;
  final String? status;
  const _RequestHeaderCard({required this.docId, required this.status});

  @override
  Widget build(BuildContext context) {
    String currentStatus = status ?? 'Pending';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Request ID", style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              const SizedBox(height: 4),
              Text("#${docId.substring(0, 8).toUpperCase()}",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textMain)),
            ],
          ),
          _buildStatusChip(currentStatus),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = status == 'Pending' ? Colors.orange : AppTheme.secondaryGreen;
    if (status == 'On The Way') color = AppTheme.primaryBlue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}

class _LiveMapSection extends StatelessWidget {
  final double height;
  final String? status;
  const _LiveMapSection({this.height = 340, required this.status});

  @override
  Widget build(BuildContext context) {
    bool isPending = status == 'Pending';

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isPending ? Colors.white : const Color(0xFFF5F9FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: isPending ? _buildSearchingState() : _buildTrackingState(),
      ),
    );
  }

  Widget _buildSearchingState() {
    return Stack(
      alignment: Alignment.center,
      children: [
        _buildRipple(200, 0.05),
        _buildRipple(140, 0.1),
        _buildRipple(80, 0.2),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const CircularProgressIndicator(color: AppTheme.primaryBlue),
        ),
        const Positioned(
          bottom: 40,
          child: Column(
            children: [
              Text(
                "Assigning Agent...",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain),
              ),
              SizedBox(height: 8),
              Text(
                "Matching you with the nearest eco-warrior",
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildRipple(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.primaryBlue.withOpacity(opacity), width: 1.5),
      ),
    );
  }

  Widget _buildTrackingState() {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _RoutePathPainter(),
          ),
        ),
        Positioned(
          top: 40,
          left: 40,
          child: _MapMarker(
            icon: Icons.local_shipping_rounded,
            color: AppTheme.primaryBlue,
            label: "On the way",
          ),
        ),
        const Positioned(
          bottom: 120,
          right: 40,
          child: _MapMarker(
            icon: Icons.home_rounded,
            color: AppTheme.secondaryGreen,
            label: "Home",
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5))],
            ),
            child: Row(
              children: [
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                  child: const Icon(Icons.person, color: AppTheme.textMain),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Rajesh Kumar", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text("Vehicle MH-02 • 4.8 ★", style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFFE0F2F1)),
                  icon: const Icon(Icons.phone, color: AppTheme.secondaryGreen),
                )
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapMarker extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _MapMarker({required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(12)),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
        )
      ],
    );
  }
}

class _RoutePathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(65, 70);
    path.cubicTo(
        size.width * 0.5, 70,
        size.width * 0.5, size.height - 150,
        size.width - 65, size.height - 150
    );

    final dashPath = Path();
    double dashWidth = 10.0;
    double dashSpace = 5.0;
    double distance = 0.0;

    for (ui.PathMetric pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StatusStepper extends StatelessWidget {
  final String? status;
  const _StatusStepper({required this.status});

  @override
  Widget build(BuildContext context) {
    int currentStep = 0;
    String s = status ?? 'Pending';
    if (s == 'Pending') currentStep = 0;
    if (s == 'On The Way') currentStep = 1;
    if (s == 'Picked') currentStep = 2;
    if (s == 'Completed') currentStep = 3;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(color: AppTheme.cardWhite, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildStep(Icons.check_circle, "Confirmed", currentStep >= 0),
          _buildLine(currentStep >= 1),
          _buildStep(Icons.local_shipping, "On Way", currentStep >= 1),
          _buildLine(currentStep >= 2),
          _buildStep(Icons.inventory, "Picked", currentStep >= 2),
          _buildLine(currentStep >= 3),
          _buildStep(Icons.stars, "Reward", currentStep >= 3),
        ],
      ),
    );
  }

  Widget _buildStep(IconData icon, String label, bool isActive) {
    Color color = isActive ? AppTheme.primaryBlue : Colors.grey.shade300;
    return Column(children: [
      Icon(icon, color: color, size: 24),
      const SizedBox(height: 6),
      Text(label, style: TextStyle(fontSize: 10, color: isActive ? AppTheme.textMain : Colors.grey)),
    ]);
  }

  Widget _buildLine(bool isActive) {
    return Expanded(child: Container(height: 2, color: isActive ? AppTheme.primaryBlue : Colors.grey.shade300, margin: const EdgeInsets.only(bottom: 20)));
  }
}

class _OrderDetailsCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _OrderDetailsCard({required this.data});

  @override
  Widget build(BuildContext context) {
    Timestamp? ts = data['scheduledDate'];
    String dateStr = ts != null ? DateFormat('EEE, d MMM y').format(ts.toDate()) : 'Not Set';

    List items = data['items'] ?? [];
    String itemsSummary = items.map((i) => "${i['brand']} ${i['model']}").join(", ");

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.cardWhite, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Pickup Details", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const Divider(height: 24),
          _row(Icons.inventory_2_outlined, "Items", itemsSummary),
          const SizedBox(height: 12),
          _row(Icons.calendar_today_outlined, "Date", dateStr),
          const SizedBox(height: 12),
          _row(Icons.access_time, "Time Slot", data['timeSlot'] ?? 'Not set'),
          const SizedBox(height: 12),
          _row(Icons.location_on_outlined, "Location", data['address'] ?? 'Address Error'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.secondaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Est. Reward Points"),
                Text("+${data['totalCredits'] ?? 0}", style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondaryGreen, fontSize: 16)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Row(children: [
      Icon(icon, size: 18, color: Colors.grey),
      const SizedBox(width: 12),
      SizedBox(width: 70, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13))),
      Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
    ]);
  }
}

class _ActionButtons extends StatelessWidget {
  final bool isWide;
  final String docId;
  final Map<String, dynamic> pickupData;

  const _ActionButtons({
    required this.isWide,
    required this.docId,
    required this.pickupData,
  });

  @override
  Widget build(BuildContext context) {
    // 🔥 REMOVED THE SIMULATION BUTTON AS REQUESTED
    return Column(
      children: [
        ElevatedButton(
          onPressed: () => _confirmReschedule(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryBlue,
            minimumSize: const Size.fromHeight(50),
          ),
          child: const Text("Reschedule Pickup", style: TextStyle(color: Colors.white)),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => _confirmCancel(context),
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          child: const Text("Cancel Request"),
        ),
      ],
    );
  }

  void _confirmReschedule(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Reschedule?"),
        content: const Text("Would you like to change the date, time, or notes for this pickup?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("No")),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(
                  context,
                  '/schedule',
                  arguments: {
                    'isReschedule': true,
                    'docId': docId,
                    'existingData': pickupData,
                  }
              );
            },
            child: const Text("Yes, Change", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmCancel(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Cancel Pickup?"),
        content: const Text("Are you sure you want to cancel this request?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("No")),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(ctx);
              await FirebaseFirestore.instance.collection('pickups').doc(docId).delete();
              navigator.pop();
            },
            child: const Text("Yes, Cancel", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}