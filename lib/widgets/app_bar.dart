import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppMainAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget pointsBadge;

  const AppMainAppBar({super.key, required this.pointsBadge});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppTheme.backgroundLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 70.0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      titleSpacing: 20,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/icon.png',
            height: 32,
            width: 32,
            errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.eco, color: Colors.green),
          ),
          const SizedBox(width: 8),
          const Flexible(
            child: Text(
              "EcoRecycle",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_none_rounded, color: Colors.black),
          onPressed: () {},
          tooltip: 'Notifications',
        ),

        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 140),
          child: pointsBadge,
        ),

        const SizedBox(width: 16),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(70.0);
}