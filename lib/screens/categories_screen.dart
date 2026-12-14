import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/game.dart';
import '../models/models.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/category_image.dart';
import 'board_screen.dart';
import 'manage_categories_screen.dart';

/// كل فريق يختار 3 فئات بالدور (من الفئات اللي في الداتا بيز).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, required this.teamNames});

  final List<String> teamNames;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  static const _perTeam = 3;

  List<Category>? _all;
  Object? _error;
  final List<Category> _selected = [];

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
        _all = categories;
        _error = null;
        _selected.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  bool get _done => _selected.length == _perTeam * 2;

  int get _playableCount => _all!.where((c) => c.isPlayable).length;

  String _levelCounts(Category category) => questionLevels
      .map((points) => '$points: ${category.countAt(points)}')
      .join('   ');

  void _toggle(Category category) {
    if (!category.isPlayable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'الفئة دي محتاجة 6 أسئلة على الأقل (سؤالين في كل مستوى). '
            'ضيف أسئلة من إدارة الأسئلة.',
          ),
        ),
      );
      return;
    }
    setState(() {
      if (_selected.contains(category)) {
        _selected.remove(category);
      } else if (!_done) {
        _selected.add(category);
      }
    });
  }

  Future<void> _openManage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ManageCategoriesScreen()),
    );
    if (mounted) _load();
  }

  void _start() {
    final game = Game(
      teams: widget.teamNames.map(Team.new).toList(),
      categories: _selected.map((c) => c.pickRound()).toList(),
    );
    AppDatabase.instance.enableAutosave(game);
    game.save();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => BoardScreen(game: game)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: const Text('اختاروا الفئات'),
        actions: [
          IconButton(
            tooltip: 'إدارة الأسئلة',
            onPressed: _openManage,
            icon: const Icon(Icons.edit_note),
          ),
        ],
      ),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_error != null) {
      return Center(child: Text('مشكلة في الداتا بيز: $_error'));
    }
    final all = _all;
    if (all == null) return const Center(child: CircularProgressIndicator());

    final enough = _playableCount >= _perTeam * 2;
    final colors = Theme.of(context).colorScheme;
    final chooser = widget.teamNames[_selected.length < _perTeam ? 0 : 1];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: enough
              ? Text(
                  _done ? 'جاهزين!' : 'الدور على "$chooser" يختار',
                  style: Theme.of(context).textTheme.titleLarge,
                )
              : Column(
                  children: [
                    Text(
                      'محتاجين 6 فئات صالحة على الأقل (عندك $_playableCount).',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _openManage,
                      child: const Text('زوّد أسئلة من إدارة الأسئلة'),
                    ),
                  ],
                ),
        ),
        Expanded(
          child: GridView.extent(
            maxCrossAxisExtent: 240,
            childAspectRatio: 0.95,
            padding: const EdgeInsets.all(12),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final category in all)
                Opacity(
                  opacity: category.isPlayable ? 1 : 0.55,
                  child: Card(
                    color: _selected.contains(category)
                        ? colors.primaryContainer
                        : null,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _toggle(category),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: CategoryImage(category: category),
                            ),
                          ),
                          Text(category.name, textAlign: TextAlign.center),
                          Text(
                            category.isPlayable
                                ? '${category.questions.length} سؤال'
                                : 'ناقصة ${category.missingCount} سؤال',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: category.isPlayable
                                      ? null
                                      : Theme.of(context).colorScheme.error,
                                ),
                          ),
                          Text(
                            _levelCounts(category),
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          if (_selected.contains(category))
                            Text(
                              widget.teamNames[
                                  _selected.indexOf(category) < _perTeam
                                      ? 0
                                      : 1],
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _done ? _start : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text('ابدأ اللعب (${_selected.length}/6)'),
          ),
        ),
      ],
    );
  }
}
