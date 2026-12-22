import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 22,
  });

  final String name;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.heroGradient,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: Colors.white,
        foregroundImage: hasImage ? NetworkImage(imageUrl!) : null,
        child: Text(
          Fmt.initials(name),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.7,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
