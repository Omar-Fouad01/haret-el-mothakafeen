import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/game.dart';
import '../models/models.dart';
import '../widgets/score_bar.dart';
import 'question_screen.dart';
import 'result_screen.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/category_card.dart';

/// لوحة الأسئلة الرئيسية.
class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key, required this.game});

  final Game game;

  Future<void> _open(
    BuildContext context,
    Category category,
    Question question,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          game: game,
          category: category,
          question: question,
        ),
      ),
    );
    if (game.isOver && context.mounted) _showResult(context);
  }

  void _showResult(BuildContext context) {
    // اللعبة خلصت: نوقف الحفظ التلقائي ونمسح اللعبة المحفوظة.
    game.onChanged = null;
    AppDatabase.instance.clearSavedGame().catchError((Object _) {});
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ResultScreen(game: game)),
    );
  }

  Future<void> _confirmEnd(BuildContext context) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('عايز تعمل إيه؟'),
        content: const Text(
          'التقدم بيتحفظ تلقائي، وتقدر ترجع تكمل من الشاشة الرئيسية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'continue'),
            child: const Text('نكمل'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'end'),
            child: const Text('إنهاء وعرض النتيجة'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'save'),
            child: const Text('حفظ والخروج'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (choice == 'save') {
      game.save();
      Navigator.popUntil(context, (route) => route.isFirst);
    } else if (choice == 'end') {
      _showResult(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // زرار الرجوع بيسأل الأول عشان اللعبة ما تضيعش بالغلط.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmEnd(context);
      },
      child: AppScaffold(
        appBar: AppBar(
          title: const Text('حارة المثقفين'),
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              tooltip: 'حفظ أو إنهاء',
              onPressed: () => _confirmEnd(context),
              icon: const Icon(Icons.flag),
            ),
          ],
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: game,
            builder: (context, _) => Column(
              children: [
                ScoreBar(game: game),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final helper in [Helper.doublePoints, Helper.trap])
                        Tooltip(
                          message: helper.description,
                          child: FilterChip(
                            avatar: Icon(helper.icon, size: 18),
                            label: Text(helper.label),
                            showCheckmark: false,
                            selected: game.armedHelper == helper,
                            onSelected: game.currentTeam.canUse(helper)
                                ? (_) => game.toggleHelper(helper)
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
                if (game.armedHelper != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      game.armedHelper!.description,
                      textAlign: TextAlign.center,
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // موبايل: عمود واحد. الشاشات العريضة: عمودين أو تلاتة.
                      final width = constraints.maxWidth;
                      final columns = width >= 1000
                          ? 3
                          : width >= 650
                              ? 2
                              : 1;
                      return GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisExtent: 210,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: game.categories.length,
                        itemBuilder: (_, index) => CategoryCard(
                          game: game,
                          category: game.categories[index],
                          onSelect: (question) => _open(
                            context,
                            game.categories[index],
                            question,
                          ),
                        ),
                      );
                    },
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
