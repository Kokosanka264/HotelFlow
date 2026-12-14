import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';

class HotelFlowSplashScreen extends StatelessWidget {
  const HotelFlowSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: const Icon(
                    Icons.hotel_rounded,
                    color: AppColors.onPrimary,
                    size: 48,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Text(
                  'HotelFlow',
                  style: AppTypography.brand(
                    Theme.of(context).textTheme.displaySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const SizedBox(
              width: 220,
              child: ClipRRect(
                borderRadius: AppRadius.smAll,
                child: LinearProgressIndicator(minHeight: 6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
