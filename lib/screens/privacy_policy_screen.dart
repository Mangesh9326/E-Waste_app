import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. Get colors strictly from AppTheme
    // Assuming AppTheme.of(context) returns the theme data or we use the static colors directly.
    // Based on your previous snippet, I will use the static colors for reliability.

    final media = MediaQuery.of(context);
    final bool isWide = media.size.width > 700;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      // SafeArea ensures we don't block the notch or home indicator
      body: SafeArea(
        child: Column(
          children: [
            // --- 1. Fixed Header (Always Visible) ---
            _buildFixedHeader(context),

            // --- 2. Scrollable Content (Takes remaining space) ---
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 40 : 20,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Intro Text
                        const Text(
                          "Last Updated: February 17, 2026",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // --- Policy Sections ---
                        ..._sections.map((section) => _PolicySectionCard(
                          title: section.title,
                          content: section.content,
                          bullets: section.bullets,
                          icon: section.icon,
                        )),

                        const SizedBox(height: 30),

                        // --- Contact Card ---
                        const _ContactSupportCard(),

                        // Extra space at bottom so content doesn't feel cramped against the button
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // --- 3. Bottom Action Bar (Fixed at bottom, fully opaque) ---
            _buildBottomBar(context),
          ],
        ),
      ),
    );
  }

  // --- Header Widget ---
  Widget _buildFixedHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textMain),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              "Privacy Policy",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textMain,
              ),
            ),
          ),
          const Icon(Icons.security, color: AppTheme.primaryBlue),
        ],
      ),
    );
  }

  // --- Bottom Bar Widget ---
  Widget _buildBottomBar(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Text(
              "I Understand & Agree",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Policy Section Card (Reusable) ---
class _PolicySectionCard extends StatelessWidget {
  final String title;
  final String content;
  final List<String>? bullets;
  final IconData? icon;

  const _PolicySectionCard({
    required this.title,
    required this.content,
    this.bullets,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: AppTheme.primaryBlue),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMain,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0xFFEEEEEE)),
          ),
          Text(
            content,
            style: const TextStyle(
              fontSize: 15,
              height: 1.6,
              color: AppTheme.textGrey,
            ),
          ),
          if (bullets != null && bullets!.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...bullets!.map((b) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: Icon(Icons.circle, size: 6, color: AppTheme.secondaryGreen),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      b,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: AppTheme.textGrey,
                      ),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }
}

// --- Contact Support Card (Reusable) ---
class _ContactSupportCard extends StatelessWidget {
  const _ContactSupportCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF8FF), // Very light blue tint based on primary
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          const Icon(Icons.support_agent_rounded, size: 40, color: AppTheme.primaryBlue),
          const SizedBox(height: 12),
          const Text(
            "Questions about your data?",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMain,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Our data protection officer is available to help you.",
            style: TextStyle(color: AppTheme.textGrey, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.mail_outline, size: 18),
              label: const Text("Contact Data Support"),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryBlue,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppTheme.primaryBlue),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

// --- Data Model ---
class _PolicyData {
  final String title;
  final String content;
  final List<String>? bullets;
  final IconData? icon;

  _PolicyData(this.title, this.content, {this.bullets, this.icon});
}

final List<_PolicyData> _sections = [
  _PolicyData(
    "1. Introduction",
    "Welcome to the E-Waste Management App. We are committed to protecting your personal data and ensuring transparent processing of your information in compliance with global data protection regulations.",
    icon: Icons.info_outline,
  ),
  _PolicyData(
    "2. Information We Collect",
    "To facilitate e-waste pickups and rewards, we collect the following data:",
    bullets: [
      "Personal Identity: Name, Email, Phone Number.",
      "Location Data: Precise location for pickup scheduling.",
      "Device Info: Device model and serial numbers for recycling verification.",
      "Activity: Transaction history of recycled items and green points.",
    ],
    icon: Icons.assignment_ind_outlined,
  ),
  _PolicyData(
    "3. How We Use Your Data",
    "Your data is used strictly to improve our services:",
    bullets: [
      "Coordinating with logistics partners for pickups.",
      "Verifying the authenticity of recycled devices.",
      "Generating environmental impact reports.",
      "Managing your Green Reward Points wallet.",
    ],
    icon: Icons.settings_applications_outlined,
  ),
  _PolicyData(
    "4. Data Sharing",
    "We do not sell your personal data. We only share necessary info with:",
    bullets: [
      "Logistics Partners (for address verification).",
      "Certified Recycling Centers (for device auditing).",
      "Legal Authorities (if required by law).",
    ],
    icon: Icons.share_outlined,
  ),
  _PolicyData(
    "5. Your Rights",
    "You have full control over your personal information:",
    bullets: [
      "Right to Access: Request a copy of your stored data.",
      "Right to Erasure: Request deletion of your account.",
      "Right to Correction: Update your profile details.",
    ],
    icon: Icons.gavel_outlined,
  ),
];