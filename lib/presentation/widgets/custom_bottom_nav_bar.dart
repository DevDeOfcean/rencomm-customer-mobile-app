import 'package:flutter/material.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final bool isGuest;
  final bool isCustomer;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.isGuest = false,
    this.isCustomer = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: isGuest
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(context, Icons.home_work_rounded, 'Properties', 0),
                    _buildNavItem(context, Icons.person_rounded, 'Account', 1),
                  ],
                )
              : isCustomer
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNavItem(context, Icons.home_rounded, 'Home', 0),
                        _buildNavItem(context, Icons.search_rounded, 'Search', 1),
                        _buildNavItem(context, Icons.question_answer_rounded, 'Enquiries', 2),
                        _buildNavItem(context, Icons.person_rounded, 'Profile', 3),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildNavItem(context, Icons.home_rounded, 'Home', 0),
                        _buildNavItem(context, Icons.search_rounded, 'Search', 1),
                        _buildNavItem(context, Icons.description_rounded, 'Leases', 2),
                        _buildNavItem(context, Icons.home_repair_service_rounded, 'Services', 3),
                        _buildNavItem(context, Icons.person_rounded, 'Profile', 4),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String label, int index) {
    final isSelected = currentIndex == index;
    final color = isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.shade400;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
