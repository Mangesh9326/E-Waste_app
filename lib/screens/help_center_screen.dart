import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  // --- State Variables ---
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _ticketDescController = TextEditingController();
  String? _selectedIssueCategory;

  // --- Data: Categories ---
  final List<Map<String, dynamic>> _helpCategories = [
    {'title': 'Pickup Issues', 'icon': Icons.local_shipping_outlined},
    {'title': 'Payments', 'icon': Icons.account_balance_wallet_outlined},
    {'title': 'Drop-Offs', 'icon': Icons.map_outlined},
    {'title': 'My Account', 'icon': Icons.person_outline},
    {'title': 'Report Bug', 'icon': Icons.bug_report_outlined},
    {'title': 'Safety Info', 'icon': Icons.health_and_safety_outlined},
  ];

  // --- Data: FAQs ---
  final List<Map<String, String>> _faqs = [
    {
      'q': 'How do I schedule a pickup?',
      'a': 'Go to the Home screen, tap "Schedule Pickup", select your items, choose a date/time slot, and confirm your address.'
    },
    {
      'q': 'How are reward points calculated?',
      'a': 'Points are based on the type and condition of the e-waste. Working items yield higher points than dead/scrap items.'
    },
    {
      'q': 'How do I redeem vouchers?',
      'a': 'Navigate to the "Rewards" tab. Once you have enough points, click "Redeem" on any available voucher to generate a code.'
    },
    {
      'q': 'How long does pickup take?',
      'a': 'Pickup agents usually arrive within the 2-hour slot you selected. The actual handover process takes about 5-10 minutes.'
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _ticketDescController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isWide = constraints.maxWidth > 800;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // 1. Hero Search Header
                _buildHeroHeader(isWide),

                // 2. Main Content Body
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          isWide ? 40 : 20,
                          40, // Top padding accounts for floating search bar overlap
                          isWide ? 40 : 20,
                          30
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Categories
                          _SectionTitle(title: "Browse by Topic"),
                          _buildCategoriesGrid(isWide),
                          const SizedBox(height: 40),

                          // Responsive Layout: Side-by-side on wide screens
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: _buildFAQSection()),
                                const SizedBox(width: 30),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    children: [
                                      _buildContactCard(),
                                      const SizedBox(height: 20),
                                      _buildTicketCard(),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            // Stacked Layout on Mobile
                            _SectionTitle(title: "Frequently Asked Questions"),
                            _buildFAQSection(),
                            const SizedBox(height: 40),

                            _SectionTitle(title: "Still need help?"),
                            _buildContactCard(),
                            const SizedBox(height: 24),
                            _buildTicketCard(),
                          ],

                          const SizedBox(height: 40),
                          _buildTrackRequestBanner(),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 1. HERO HEADER WITH SEARCH ---
  Widget _buildHeroHeader(bool isWide) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: double.infinity,
          // Removed fixed height. Using padding to define size prevents overflow.
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 20, // Safe Area + Padding
            bottom: 80, // Space for the floating search bar
            left: 20,
            right: 20,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.primaryBlue, Color(0xFF4A90E2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Hug content
            children: [
              // Top Nav Row
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  const Text(
                    "Help Center",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48), // Balance for back button
                ],
              ),
              const SizedBox(height: 30),
              // Header Text
              const Text(
                "How can we help you?",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                "Search for answers or browse topics below",
                style: TextStyle(fontSize: 14, color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        // Floating Search Bar
        Positioned(
          bottom: -25,
          left: 20,
          right: 20,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Search help articles (e.g. 'Pickup')",
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    prefixIcon: const Icon(Icons.search, color: AppTheme.primaryBlue),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- 2. CATEGORIES GRID ---
  Widget _buildCategoriesGrid(bool isWide) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _helpCategories.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 4 : 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: isWide ? 1.5 : 1.3, // Adjusted ratio for mobile
      ),
      itemBuilder: (context, index) {
        final cat = _helpCategories[index];
        return InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
              ],
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(cat['icon'], color: AppTheme.primaryBlue, size: 28),
                ),
                const SizedBox(height: 12),
                Text(
                  cat['title'],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textMain),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- 3. FAQ SECTION ---
  Widget _buildFAQSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: _faqs.asMap().entries.map((entry) {
          int idx = entry.key;
          var faq = entry.value;
          return Column(
            children: [
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  title: Text(
                    faq['q']!,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textMain),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Text(
                        faq['a']!,
                        style: const TextStyle(color: AppTheme.textGrey, fontSize: 13, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              if (idx != _faqs.length - 1)
                Divider(height: 1, indent: 20, endIndent: 20, color: Colors.grey.shade100),
            ],
          );
        }).toList(),
      ),
    );
  }

  // --- 4. CONTACT OPTIONS ---
  Widget _buildContactCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFF8FAFC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Contact Support", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
          const SizedBox(height: 6),
          const Text("Available 24/7 for emergency pickups.", style: TextStyle(fontSize: 13, color: AppTheme.textGrey)),
          const SizedBox(height: 20),
          // Use Wrap to prevent overflow on very small screens
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _contactBtn(Icons.chat_bubble_outline, "Chat", true),
              _contactBtn(Icons.phone_outlined, "Call", false),
              _contactBtn(Icons.email_outlined, "Email", false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _contactBtn(IconData icon, String label, bool isPrimary) {
    // Constraints allow buttons to grow but share space
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 80),
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isPrimary ? AppTheme.primaryBlue : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: isPrimary ? null : Border.all(color: Colors.grey.shade300),
            boxShadow: isPrimary
                ? [BoxShadow(color: AppTheme.primaryBlue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isPrimary ? Colors.white : AppTheme.textMain, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: isPrimary ? Colors.white : AppTheme.textMain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- 5. TICKET FORM ---
  Widget _buildTicketCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Raise a Ticket", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: _selectedIssueCategory,
            hint: const Text("Select Issue Type"),
            items: ["Pickup Delay", "App Issue", "Reward Missing", "Other"]
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (val) => setState(() => _selectedIssueCategory = val),
            decoration: _inputDecoration(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ticketDescController,
            maxLines: 4,
            decoration: _inputDecoration().copyWith(hintText: "Describe your issue..."),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Submit Request", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  // --- 6. TRACK REQUESTS BANNER ---
  Widget _buildTrackRequestBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.confirmation_number_outlined, color: AppTheme.primaryBlue),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text("Track Active Tickets", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
                Text("Check status of your reported issues", style: TextStyle(fontSize: 12, color: AppTheme.textGrey)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 16, color: AppTheme.primaryBlue),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: AppTheme.backgroundColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16, left: 4),
    child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
  );
}