import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Check current user status
    final User? user = FirebaseAuth.instance.currentUser;
    final bool isGuest = user == null || user.isAnonymous;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "My Profile",
          style: TextStyle(
            color: AppTheme.textMain,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          if (!isGuest) // Only show settings if logged in
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: AppTheme.textMain),
              onPressed: () {
                Navigator.pushNamed(context, '/personal-info');
              },
              tooltip: "Settings",
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isWide = constraints.maxWidth > 800;
          double horizontalPadding = isWide ? 40.0 : 20.0;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: isGuest
                    ? _buildGuestLayout(context)
                    : (isWide ? _buildTabletLayout(context, user) : _buildMobileLayout(context, user)),
              ),
            ),
          );
        },
      ),
    );
  }

  // --- Layouts ---

  // 1. Guest Layout
  Widget _buildGuestLayout(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 40),
        Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: AppTheme.cardWhite,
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
        const SizedBox(height: 24),
        const Text(
          "You are currently a Guest",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textMain),
        ),
        const SizedBox(height: 10),
        Text(
          "Login to view your profile, manage addresses,\nand track your impact.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: 200,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pushNamed(context, '/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text("Log In / Sign Up", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // 2. Mobile Layout (Logged In)
  Widget _buildMobileLayout(BuildContext context, User user) {
    return Column(
      children: [
        _ProfileHeader(user: user), // <--- This Widget handles the fetching
        const SizedBox(height: 24),
        const _ImpactCard(),
        const SizedBox(height: 24),
        const _StatsRow(),
        const SizedBox(height: 32),
        _buildSectionTitle("Account Settings"),
        _MenuGroup(items: [
          _MenuItem(
            icon: Icons.person_outline_rounded,
            title: "Personal Information",
            onTap: () => Navigator.pushNamed(context, '/personal-info'),
          ),
          _MenuItem(
            icon: Icons.location_on_outlined,
            title: "Saved Addresses",
            onTap: () => Navigator.pushNamed(context, '/addresses'),
          ),
          _MenuItem(
            icon: Icons.account_balance_wallet_outlined,
            title: "Wallet & Payment",
            onTap: () => Navigator.pushNamed(context, '/wallet'),
          ),
        ]),
        const SizedBox(height: 24),
        _buildSectionTitle("Support & Legal"),
        _MenuGroup(items: [
          _MenuItem(
            icon: Icons.help_outline_rounded,
            title: "Help Center",
            onTap: () => Navigator.pushNamed(context, '/help'),
          ),
          _MenuItem(
            icon: Icons.privacy_tip_outlined,
            title: "Privacy Policy",
            onTap: () => Navigator.pushNamed(context, '/privacy'),
          ),
        ]),
        const SizedBox(height: 32),
        const _LogoutButton(),
        const SizedBox(height: 40),
      ],
    );
  }

  // 3. Tablet Layout (Logged In)
  Widget _buildTabletLayout(BuildContext context, User user) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            children: [
              _ProfileHeader(user: user),
              const SizedBox(height: 24),
              const _ImpactCard(),
              const SizedBox(height: 24),
              const _StatsRow(),
            ],
          ),
        ),
        const SizedBox(width: 32),
        Expanded(
          flex: 5,
          child: Column(
            children: [
              _buildSectionTitle("Account Settings"),
              _MenuGroup(items: [
                _MenuItem(
                  icon: Icons.person_outline_rounded,
                  title: "Personal Information",
                  onTap: () => Navigator.pushNamed(context, '/personal-info'),
                ),
                _MenuItem(
                  icon: Icons.location_on_outlined,
                  title: "Saved Addresses",
                  onTap: () => Navigator.pushNamed(context, '/addresses'),
                ),
                _MenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  title: "Wallet & Payment",
                  onTap: () => Navigator.pushNamed(context, '/wallet'),
                ),
              ]),
              const SizedBox(height: 24),
              _buildSectionTitle("Support & Legal"),
              _MenuGroup(items: [
                _MenuItem(
                  icon: Icons.help_outline_rounded,
                  title: "Help Center",
                  onTap: () => Navigator.pushNamed(context, '/help'),
                ),
                _MenuItem(
                  icon: Icons.privacy_tip_outlined,
                  title: "Privacy Policy",
                  onTap: () => Navigator.pushNamed(context, '/privacy'),
                ),
              ]),
              const SizedBox(height: 32),
              const _LogoutButton(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

// --- COMPONENTS ---

// 🔴 UPDATED PROFILE HEADER TO FETCH FROM FIRESTORE
class _ProfileHeader extends StatelessWidget {
  final User user;
  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      // Listen to the user's document in real-time
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {

        // Default values from Auth (in case Firestore is empty/loading)
        String displayName = user.displayName ?? "Eco Warrior";
        String email = user.email ?? "No Email Linked";
        String? photoUrl = user.photoURL;

        // If Firestore has data, use it!
        if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;

          if (data.containsKey('name') && data['name'] != null && data['name'].toString().isNotEmpty) {
            displayName = data['name'];
          }
          if (data.containsKey('photoUrl') && data['photoUrl'] != null && data['photoUrl'].toString().isNotEmpty) {
            photoUrl = data['photoUrl'];
          }
        }

        return Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.primaryBlue, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.backgroundColor,
                      backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                      child: photoUrl == null
                          ? const Icon(Icons.person, size: 40, color: Colors.grey)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 20),
                  // Text Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textMain,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            "Verified Member",
                            style: TextStyle(
                              color: AppTheme.primaryBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ImpactCard extends StatelessWidget {
  const _ImpactCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.secondaryGreen, Color(0xFF6AB04C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.secondaryGreen.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Eco-Warrior Level 5",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Keep up the great work!",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("120 kg Recycled", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text("Goal: 150 kg", style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 0.8,
              minHeight: 8,
              backgroundColor: Colors.black.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Updated: Added navigation logic here
        _buildStatCard(
          "Pickups",
          "12",
          Icons.local_shipping_outlined,
          Colors.blue,
          onTap: () => Navigator.pushNamed(context, '/history'),
        ),
        const SizedBox(width: 12),
        _buildStatCard("Saved", "₹450", Icons.savings_outlined, Colors.orange),
        const SizedBox(width: 12),
        _buildStatCard("Impact", "High", Icons.public, Colors.green),
      ],
    );
  }

  // Updated: Added optional onTap parameter and GestureDetector
  Widget _buildStatCard(String label, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque, // Ensures the whole area is clickable
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  final List<_MenuItem> items;
  const _MenuGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ListView.separated(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: Colors.grey.shade100,
          indent: 56,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            onTap: item.onTap,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(item.icon, size: 20, color: Colors.grey.shade700),
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            ),
            trailing: Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey.shade400),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          );
        },
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton();

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () async {
        bool? confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Log Out"),
            content: const Text("Are you sure you want to log out?"),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Log Out", style: TextStyle(color: Colors.red))),
            ],
          ),
        );

        if (confirm == true) {
          await FirebaseAuth.instance.signOut();
          if (context.mounted) {
            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
          }
        }
      },
      style: TextButton.styleFrom(
        foregroundColor: Colors.red.shade400,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.red.withOpacity(0.05),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.logout_rounded, size: 20),
          SizedBox(width: 8),
          Text("Log Out", style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}