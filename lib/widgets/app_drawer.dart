import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onChanged;

  const AppBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });


  /// ---------- UPDATED FAB ----------
  static Widget fab(BuildContext context) {
    final String? currentRoute = ModalRoute.of(context)?.settings.name;
    final bool isRecycle = currentRoute == '/recycle';

    final Color labelColor =
    isRecycle ? AppTheme.primaryBlue : Colors.grey;

    return Padding(
      padding: const EdgeInsets.only(top: 30.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            onPressed: () {
              if (!isRecycle) {
                Navigator.pushNamed(context, '/recycle');
              }
            },
            backgroundColor: AppTheme.backgroundLight,
            shape: const CircleBorder(),
            elevation: 4,
            child: ClipOval(
              child: Image.asset(
                'assets/images/icon.png',
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.recycling,
                  color: AppTheme.secondaryGreen,
                  size: 30,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Recycle",
            style: TextStyle(
              fontSize: 12,
              color: labelColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// --------------------------------

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      color: Colors.white,
      child: SizedBox(
        height: 65,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(context, Icons.home_outlined, "Home", 0),
            _navItem(context, Icons.local_shipping_outlined, "Track", 1),
            const SizedBox(width: 50),
            _navItem(context, Icons.account_balance_wallet_outlined, "Wallet", 2),
            _navItem(context, Icons.person_outline_rounded, "Profile", 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem(BuildContext context, IconData icon, String label, int index) {
    final String? currentRoute = ModalRoute.of(context)?.settings.name;
    final bool isRecycle = currentRoute == '/recycle';

    bool isSelected = !isRecycle && selectedIndex == index;

    Color color = isSelected
        ? AppTheme.primaryBlue
        : Colors.grey.shade600;

    return InkWell(
      onTap: () => onChanged(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight:
              isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

}
