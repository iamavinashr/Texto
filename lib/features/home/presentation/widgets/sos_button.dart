import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';

/// A prominent SOS button for the home screen.
class SosButton extends StatelessWidget {
  final VoidCallback onTap;

  const SosButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'SOS Emergency button. Tap to configure and send emergency message.',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.sosButtonSize / 2),
          child: Container(
            width: AppDimensions.sosButtonSize,
            height: AppDimensions.sosButtonSize,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.sos, AppColors.sosDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.sos.withValues(alpha: 0.4),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.sos, size: 40, color: Colors.white),
                const SizedBox(height: 4),
                Text(
                  AppStrings.sos,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
