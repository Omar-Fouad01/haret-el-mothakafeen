import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/game.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/dialogs.dart';
import 'board_screen.dart';
import 'categories_screen.dart';
import 'manage_categories_screen.dart';

/// شاشة البداية: اللعبة المحفوظة (لو فيه) وأسماء الفريقين.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  final _first = TextEditingController();
  final _second = TextEditingController();
  Game? _saved;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  /// بتتنادى لما ترجع للشاشة دي من أي شاشة تانية.
  @override
  void didPopNext() => _loadSaved();

  Future<void> _loadSaved() async {
    Game? game;
    try {
      game = await AppDatabase.instance.loadSavedGame();
    } catch (_) {
      game = null;
    }
    if (!mounted) return;
    setState(() => _saved = game);
  }

  Future<void> _startNew() async {
    if (_saved != null) {
      final ok = await confirmDialog(
        context,
        title: 'لعبة جديدة؟',
        message: 'عندك لعبة محفوظة. لو بدأت لعبة جديدة هتتستبدل بيها.',
        confirmLabel: 'ابدأ لعبة جديدة',
      );
      if (!ok || !mounted) return;
    }
    final first = _first.text.trim();
    final second = _second.text.trim();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoriesScreen(
          teamNames: [
            first.isEmpty ? 'الفريق الأول' : first,
            second.isEmpty ? 'الفريق التاني' : second,
          ],
        ),
      ),
    );
  }

  void _continue() {
    final game = _saved;
    if (game == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BoardScreen(game: game)),
    );
  }

  Future<void> _deleteSaved() async {
    final ok = await confirmDialog(
      context,
      title: 'حذف اللعبة المحفوظة؟',
      message: 'التقدم المحفوظ هيتمسح من الجهاز ومش هتقدر ترجعله.',
      confirmLabel: 'احذف',
    );
    if (!ok) return;
    try {
      await AppDatabase.instance.clearSavedGame();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('حصل خطأ: $e')));
      }
      return;
    }
    if (mounted) setState(() => _saved = null);
  }

  void _manage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ManageCategoriesScreen()),
    );
  }

  Widget _savedCard() {
    final game = _saved!;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accent, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'لعبة محفوظة',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          for (final team in game.teams)
            Row(
              children: [
                Expanded(child: Text(team.name)),
                Text('${team.score}', textDirection: TextDirection.ltr),
              ],
            ),
          const SizedBox(height: 4),
          Text(
            'باقي ${game.remainingQuestions} سؤال من ${game.totalQuestions}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _continue,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('كمّل'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _deleteSaved,
                icon: const Icon(Icons.delete_outline),
                label: const Text('احذف'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.card,
                      border: Border.all(color: AppColors.accent, width: 3),
                    ),
                    child: const Icon(Icons.psychology,
                        size: 80, color: AppColors.accent),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'حارة المثقفين',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('فريقين، 6 فئات، حتى 36 سؤال.. ومين أثقف؟'),
                  const SizedBox(height: 24),
                  if (_saved != null) _savedCard(),
                  TextField(
                    controller: _first,
                    maxLength: 15,
                    decoration: const InputDecoration(
                      labelText: 'اسم الفريق الأول',
                      filled: true,
                      fillColor: AppColors.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _second,
                    maxLength: 15,
                    decoration: const InputDecoration(
                      labelText: 'اسم الفريق التاني',
                      filled: true,
                      fillColor: AppColors.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _startNew,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('يلا بينا'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _manage,
                    icon: const Icon(Icons.edit_note),
                    label: const Text('إدارة الأسئلة'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
