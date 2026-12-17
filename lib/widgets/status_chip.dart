import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class StatusChip extends StatelessWidget {
  final String status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final IconData icon;
    late final Color textColor;
    late final Color backgroundColor;
    if (status == 'present') {
      label = 'Present';
      icon = Icons.check;
      textColor = AppColors.presentText;
      backgroundColor = AppColors.presentBg;
    } else if (status == 'rejected') {
      label = 'Rejected';
      icon = Icons.close;
      textColor = AppColors.rejectedText;
      backgroundColor = AppColors.rejectedBg;
    } else {
      label = 'Absent';
      icon = Icons.remove;
      textColor = AppColors.textSoft;
      backgroundColor = AppColors.neutralChip;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textColor),
          ),
        ],
      ),
    );
  }
}
