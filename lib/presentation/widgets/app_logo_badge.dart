import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../theme/app_theme.dart';

class AppLogoBadge extends StatelessWidget {
  const AppLogoBadge({
    super.key,
    this.size = 40,
    this.borderRadius = 6,
    this.showShadow = false,
  });

  final double size;
  final double borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: AppColors.navyDark,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: AppColors.emerald.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        AppConstants.logoAssetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: AppColors.navyDark,
          alignment: Alignment.center,
          child: Icon(
            Icons.navigation_rounded,
            color: AppColors.emerald,
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}
