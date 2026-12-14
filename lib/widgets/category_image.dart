import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

/// صورة الفئة. لو الفئة مالهاش صورة (فئة من عندك) بتظهر الأيقونة.
class CategoryImage extends StatelessWidget {
  const CategoryImage({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final path = category.imagePath;
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Icon(category.icon, size: 48, color: AppColors.accent),
      ),
    );
    if (path == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.asset(
        path,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}
