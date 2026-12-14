import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/models.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/dialogs.dart';
import '../widgets/question_image.dart';

/// أسئلة فئة واحدة: إضافة وتعديل وحذف.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  final int categoryId;
  final String categoryName;

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  Category? _category;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final category =
          await AppDatabase.instance.loadCategory(widget.categoryId);
      if (!mounted) return;
      setState(() {
        _category = category;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('حصل خطأ: $e')));
    }
  }

  Future<void> _add([int? points]) async {
    final result = await showQuestionDialog(context, initialPoints: points);
    if (result == null) return;
    await _guard(() async {
      final db = AppDatabase.instance;
      final image = result.imagePath == null
          ? null
          : await db.saveImage(result.imagePath!);
      await db.addQuestion(
        widget.categoryId,
        result.points,
        result.text,
        result.answer,
        image: image,
      );
    });
  }

  Future<void> _edit(Question question) async {
    final result = await showQuestionDialog(context, existing: question);
    if (result == null) return;
    await _guard(() async {
      final db = AppDatabase.instance;
      String? image;
      if (result.imageChanged && result.imagePath != null) {
        image = await db.saveImage(result.imagePath!);
      }
      await db.updateQuestion(
        question.id!,
        result.points,
        result.text,
        result.answer,
        image: image,
        replaceImage: result.imageChanged,
      );
    });
  }

  Future<void> _delete(Question question) async {
    final ok = await confirmDialog(
      context,
      title: 'حذف السؤال؟',
      message: question.text.isEmpty ? 'سؤال بصورة' : question.text,
      confirmLabel: 'احذف',
    );
    if (!ok) return;
    await _guard(() => AppDatabase.instance.deleteQuestion(question.id!));
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: Text(widget.categoryName)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(),
        icon: const Icon(Icons.add),
        label: const Text('سؤال جديد'),
      ),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_error != null) {
      return Center(child: Text('مشكلة في الداتا بيز: $_error'));
    }
    final category = _category;
    if (category == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final children = <Widget>[];
    for (final points in questionLevels) {
      final items = category.questions.where((q) => q.points == points);
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  items.length < minPerLevel
                      ? '$points نقطة (${items.length}) - '
                          'ناقص ${minPerLevel - items.length}'
                      : '$points نقطة (${items.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: items.length < minPerLevel
                        ? theme.colorScheme.error
                        : null,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'سؤال جديد بـ $points',
                onPressed: () => _add(points),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
      );
      for (final question in items) {
        children.add(
          Card(
            child: ListTile(
              leading: question.image == null
                  ? null
                  : QuestionThumbnail(question: question),
              title: Text(question.text.isEmpty ? 'سؤال بصورة' : question.text),
              subtitle: Text('الإجابة: ${question.answer}'),
              onTap: () => _edit(question),
              trailing: IconButton(
                tooltip: 'حذف',
                onPressed: () => _delete(question),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ),
        );
      }
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
          children: children,
        ),
      ),
    );
  }
}
