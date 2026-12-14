import 'package:flutter/material.dart';

import '../models/game.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/score_bar.dart';

/// النتيجة النهائية.
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            // بتتحدث لو عدلت النقط بعد آخر سؤال.
            child: ListenableBuilder(
              listenable: game,
              builder: (context, _) {
                final winner = game.winner;
                return Column(
                  children: [
                    Icon(
                      winner == null ? Icons.handshake : Icons.emoji_events,
                      size: 110,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      winner == null ? 'تعادل!' : 'مبروك "${winner.name}"!',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 24),
                    ScoreBar(game: game, showTurn: false),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => Navigator.popUntil(
                          context, (route) => route.isFirst),
                      icon: const Icon(Icons.replay),
                      label: const Text('لعبة جديدة'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
