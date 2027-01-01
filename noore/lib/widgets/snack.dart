import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

void showRishtaSnack(BuildContext context, String message,
    {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.burgundy : AppColors.charcoal,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Row(
          children: [
            Icon(error ? Icons.error_outline_rounded : Icons.auto_awesome,
                color: AppColors.gold, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message,
                  style: AppText.body(14,
                      color: AppColors.ivory, weight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
}