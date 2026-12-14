import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/dialogs.dart';
import 'questions_screen.dart';

/// إدارة الفئات: إضافة وتعديل وحذف، والدخول على أسئلة كل فئة.
class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  List<Category>? _categories;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final categories = await AppDatabase.instance.loadCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  /// بينفذ العملية ويحدّث القايمة، ولو حصل خطأ بيظهره.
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

  Future<void> _add() async {
    final result = await showCategoryDialog(context);
    if (result == null) return;
    await _guard(
      () => AppDatabase.instance.addCategory(result.name, result.iconKey),
    );
  }

  Future<void> _edit(Category category) async {
    final result = await showCategoryDialog(context, existing: category);
    if (result == null) return;
    await _guard(
      () => AppDatabase.instance
          .updateCategory(category.id!, result.name, result.iconKey),
    );
  }

  Future<void> _delete(Category category) async {
    final ok = await confirmDialog(
      context,
      title: 'حذف "${category.name}"؟',
      message: 'هتتحذف الفئة و ${category.questions.length} سؤال فيها.',
      confirmLabel: 'احذف',
    );
    if (!ok) return;
    await _guard(() => AppDatabase.instance.deleteCategory(category.id!));
  }

  Future<void> _reset() async {
    final ok = await confirmDialog(
      context,
      title: 'استرجاع الأسئلة الأصلية؟',
      message: 'كل الفئات والأسئلة اللي ضفتها أو عدلتها هتتمسح، '
          'واللعبة المحفوظة كمان.',
      confirmLabel: 'استرجع',
    );
    if (!ok) return;
    await _guard(() => AppDatabase.instance.resetToDefaults());
  }

  Future<void> _open(Category category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionsScreen(
          categoryId: category.id!,
          categoryName: category.name,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: const Text('إدارة الأسئلة'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'reset') _reset();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'reset',
                child: Text('استرجاع الأسئلة الأصلية'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('فئة جديدة'),
      ),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_error != null) {
      return Center(child: Text('مشكلة في الداتا بيز: $_error'));
    }
    final categories = _categories;
    if (categories == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (categories.isEmpty) {
      return const Center(child: Text('مفيش فئات. دوس "فئة جديدة".'));
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          children: [for (final c in categories) _tile(c)],
        ),
      ),
    );
  }

  Widget _tile(Category category) {
    final counts = questionLevels
        .map((p) => '$p: ${category.countAt(p)}')
        .join('  ·  ');
    return Card(
      child: ListTile(
        onTap: () => _open(category),
        leading: Icon(category.icon, color: AppColors.accent, size: 32),
        title: Text(category.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${category.questions.length} سؤال'),
            Text(counts, textDirection: TextDirection.ltr),
            if (!category.isPlayable)
              Text(
                'ناقصة ${category.missingCount} سؤال - مش هتظهر في اللعبة '
                'لحد ما يبقى فيها سؤالين على الأقل في كل مستوى',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') _edit(category);
            if (value == 'delete') _delete(category);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('تعديل')),
            PopupMenuItem(value: 'delete', child: Text('حذف')),
          ],
        ),
      ),
    );
  }
}
