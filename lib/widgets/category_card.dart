import 'package:flutter/material.dart';

import '../models/game.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'category_image.dart';

/// كارت الفئة: 3 أزرار نقط على كل جنب وصورة الفئة في النص.
/// لو الفئة أسئلتها أقل من 6 بتظهر الخانات الفاضية بشرطة.
class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.game,
    required this.category,
    required this.onSelect,
  });

  final Game game;
  final Category category;
  final ValueChanged<Question> onSelect;

  @override
  Widget build(BuildContext context) {
    // لكل مستوى: السؤال الأول على الجنب الأول والتاني على الجنب التاني.
    final byLevel = [
      for (final level in questionLevels)
        category.questions.where((q) => q.points == level).toList(),
    ];
    Question? at(int level, int index) =>
        byLevel[level].length > index ? byLevel[level][index] : null;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            category.name,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _column([for (var l = 0; l < 3; l++) at(l, 0)]),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: CategoryImage(category: category),
                  ),
                ),
                _column([for (var l = 0; l < 3; l++) at(l, 1)]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _column(List<Question?> slots) {
    return SizedBox(
      width: 72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final question in slots)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: question == null
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.tint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(child: Text('—')),
                      )
                    : FilledButton(
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor:
                              AppColors.levelColor(question.points),
                          foregroundColor:
                              AppColors.onLevelColor(question.points),
                          disabledBackgroundColor: AppColors.tint,
                          disabledForegroundColor: const Color(0xFFB5ADD6),
                        ),
                        onPressed: game.isAnswered(question)
                            ? null
                            : () => onSelect(question),
                        child: Text('${question.points}'),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
