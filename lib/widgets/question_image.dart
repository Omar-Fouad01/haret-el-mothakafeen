import 'dart:io';

import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// صورة السؤال (خريطة صماء مثلاً). دوس عليها لتكبيرها.
class QuestionImage extends StatelessWidget {
  const QuestionImage({super.key, required this.question});

  final Question question;

  void _zoom(BuildContext context, File file) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 6,
                child: Center(child: Image.file(file, fit: BoxFit.contain)),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton.filled(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = question.image;
    final file = name == null ? null : AppDatabase.instance.imageFile(name);
    if (file == null) return const SizedBox.shrink();

    final maxHeight = MediaQuery.sizeOf(context).height * 0.45;
    return GestureDetector(
      onTap: () => _zoom(context, file),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(
            file,
            fit: BoxFit.contain,
            cacheWidth: 2000,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 120,
              alignment: Alignment.center,
              color: AppColors.tint,
              child: const Text('الصورة مش موجودة'),
            ),
          ),
        ),
      ),
    );
  }
}

/// صورة صغيرة بتظهر جنب السؤال في إدارة الأسئلة.
class QuestionThumbnail extends StatelessWidget {
  const QuestionThumbnail({super.key, required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final name = question.image;
    final file = name == null ? null : AppDatabase.instance.imageFile(name);
    return SizedBox(
      width: 56,
      height: 56,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: file == null
            ? const Icon(Icons.image_not_supported_outlined)
            : Image.file(
                file,
                fit: BoxFit.cover,
                cacheWidth: 160,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.broken_image_outlined),
              ),
      ),
    );
  }
}
