import 'package:flutter/material.dart';

import '../models/game.dart';
import '../theme/app_theme.dart';

/// نقط الفريقين مع أزرار التصحيح وتمييز الفريق اللي عليه الدور.
class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.game, this.showTurn = true});

  static const _step = 100;

  final Game game;
  final bool showTurn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Row(
          children: [
            for (var i = 0; i < game.teams.length; i++)
              Expanded(child: _teamCard(context, i)),
          ],
        ),
      ),
    );
  }

  Widget _teamCard(BuildContext context, int index) {
    final theme = Theme.of(context);
    final team = game.teams[index];
    final active = showTurn && game.turn == index;
    return Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: active ? theme.colorScheme.primaryContainer : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: active ? AppColors.accent : AppColors.cardBorder,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(team.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            '${team.score}',
            textDirection: TextDirection.ltr,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _adjustButton(index, -_step),
              _adjustButton(index, _step),
            ],
          ),
        ],
      ),
    );
  }

  Widget _adjustButton(int index, int delta) {
    return Flexible(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(56, 34),
        ),
        onPressed: () => game.adjustScore(index, delta),
        child: Text(
          delta > 0 ? '+$delta' : '$delta',
          textDirection: TextDirection.ltr,
        ),
      ),
    );
  }
}
