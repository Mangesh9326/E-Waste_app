import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class PickupHistoryPage extends StatefulWidget {
  const PickupHistoryPage({super.key});

  @override
  State<PickupHistoryPage> createState() => _PickupHistoryPageState();
}

class _PickupHistoryPageState extends State<PickupHistoryPage> {
  final User? user = FirebaseAuth.instance.currentUser;

  // --- State Variables ---
  String _searchQuery = "";
  String _selectedFilter = "All";
  final List<String> _filters = ["All", "Pending", "On The Way", "Picked", "Completed", "Cancelled"];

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
        title: const Text(
          "Pickup History",
          style: TextStyle(color: AppTheme.textMain, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded, color: AppTheme.primaryBlue),
            onPressed: () {
              // Optional: Open advanced filter modal
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: user == null
          ? _buildLoginState()
          : Column(
        children: [
          // --- Section 1 & 2: Search & Filter ---
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              children: [
                _buildSearchBar(),
                const SizedBox(height: 16),
                _buildFilterChips(),
              ],
            ),
          ),

          // --- Section 3: History List ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('pickups')
                  .where('userId', isEqualTo: user!.uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState();
                }

                // --- Client-Side Filtering ---
                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final status = data['status'] ?? 'Pending';
                  final id = doc.id.toLowerCase();
                  final address = (data['address'] ?? '').toString().toLowerCase();

                  // 1. Status Filter
                  if (_selectedFilter != "All" && status != _selectedFilter) {
                    if (_selectedFilter == "Completed" && status == "Reward") {
                      // Treat 'Reward' as 'Completed' for filtering purposes if needed
                    } else {
                      return false;
                    }
                  }

                  // 2. Search Query
                  if (_searchQuery.isNotEmpty) {
                    return id.contains(_searchQuery.toLowerCase()) ||
                        address.contains(_searchQuery.toLowerCase());
                  }

                  return true;
                }).toList();

                if (docs.isEmpty) {
                  return _buildEmptySearchState();
                }

                // --- Responsive Layout Builder ---
                return LayoutBuilder(
                  builder: (context, constraints) {
                    bool isWide = constraints.maxWidth > 700;

                    if (isWide) {
                      return GridView.builder(
                        padding: const EdgeInsets.all(20),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2.2, // Wide cards
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) => _HistoryCard(doc: docs[index]),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: docs.length,
                      separatorBuilder: (c, i) => const SizedBox(height: 16),
                      itemBuilder: (context, index) => _HistoryCard(doc: docs[index]),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- SUB-WIDGETS ---

  Widget _buildSearchBar() {
    return TextField(
      onChanged: (val) => setState(() => _searchQuery = val),
      decoration: InputDecoration(
        hintText: "Search by ID or Location...",
        prefixIcon: const Icon(Icons.search, color: Colors.grey),
        filled: true,
        fillColor: AppTheme.backgroundColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          bool isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (bool selected) {
                if (selected) setState(() => _selectedFilter = filter);
              },
              selectedColor: AppTheme.primaryBlue,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textGrey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Colors.transparent : Colors.grey.shade300,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text("No history yet", style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Your completed and pending pickups\nwill appear here.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/schedule'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("Schedule Pickup", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySearchState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off_rounded, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text("No results for '$_searchQuery'", style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildLoginState() {
    return const Center(child: Text("Please Login to view History"));
  }
}

// --- REUSABLE HISTORY CARD ---

class _HistoryCard extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _HistoryCard({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final String status = data['status'] ?? 'Pending';
    final Timestamp? ts = data['scheduledDate'];
    final String dateStr = ts != null ? DateFormat('MMM d, y • h:mm a').format(ts.toDate()) : 'Date TBD';
    final String address = data['address'] ?? 'No Address';
    final int points = data['totalCredits'] ?? 0;

    // Items Summary
    final List items = data['items'] ?? [];
    String itemsText = items.isEmpty
        ? "No items listed"
        : items.take(2).map((i) => "${i['brand']} ${i['model']}").join(", ");
    if (items.length > 2) itemsText += " +${items.length - 2} more";

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Navigate to detailed tracking/detail page
            // Navigator.pushNamed(context, '/track', arguments: {'docId': doc.id});
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: ID & Status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("#${doc.id.substring(0, 6).toUpperCase()}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 12),

                // Item & Date info
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: AppTheme.backgroundColor, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.inventory_2_outlined, color: AppTheme.primaryBlue, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(itemsText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Text(dateStr, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Footer: Address & Action
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(child: Text(address, style: const TextStyle(fontSize: 12, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                    ),
                    if (status == 'Completed' || status == 'Reward')
                      Text("+$points Pts", style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondaryGreen)),
                    if (status == 'Pending' || status == 'On The Way')
                      const Text("View Details", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryBlue, fontSize: 12)),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    Color bg;

    switch (status) {
      case 'Completed':
      case 'Reward':
        color = AppTheme.secondaryGreen;
        bg = AppTheme.secondaryGreen.withOpacity(0.1);
        break;
      case 'Pending':
        color = Colors.orange;
        bg = Colors.orange.withOpacity(0.1);
        break;
      case 'Cancelled':
        color = Colors.red;
        bg = Colors.red.withOpacity(0.1);
        break;
      case 'On The Way':
        color = AppTheme.primaryBlue;
        bg = AppTheme.primaryBlue.withOpacity(0.1);
        break;
      default:
        color = Colors.grey;
        bg = Colors.grey.shade100;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        status == 'Reward' ? 'Completed' : status, // Display 'Completed' for Reward state
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }
}