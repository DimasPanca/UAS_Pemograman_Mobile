import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logo aplikasi: dompet dengan lencana sinkronisasi.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: onDark ? Colors.white : null,
              gradient: onDark ? null : AppColors.heroGradient,
              borderRadius: BorderRadius.circular(size * 0.3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.30),
                  blurRadius: size * 0.3,
                  offset: Offset(0, size * 0.12),
                ),
              ],
            ),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: size * 0.52,
              color: onDark ? AppColors.primary : Colors.white,
            ),
          ),
          Positioned(
            right: -size * 0.08,
            bottom: -size * 0.08,
            child: Container(
              width: size * 0.42,
              height: size * 0.42,
              decoration: BoxDecoration(
                color: AppColors.income,
                shape: BoxShape.circle,
                border: Border.all(
                  color: onDark ? AppColors.primary : Colors.white,
                  width: size * 0.04,
                ),
              ),
              child: Icon(
                Icons.sync_rounded,
                size: size * 0.24,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
