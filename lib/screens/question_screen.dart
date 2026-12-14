import 'dart:async';

import 'package:flutter/material.dart';

import '../models/game.dart';
import '../models/models.dart';
import '../widgets/question_image.dart';
import '../widgets/app_scaffold.dart';

/// عرض السؤال مع التايمر وتحديد مين جاوب صح.
class QuestionScreen extends StatefulWidget {
  const QuestionScreen({
    super.key,
    required this.game,
    required this.category,
    required this.question,
  });

  final Game game;
  final Category category;
  final Question question;

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  static const _questionSeconds = 60;
  static const _friendSeconds = 30;

  int _secondsLeft = _questionSeconds;
  bool _showAnswer = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _callFriend() {
    if (!widget.game.useCallFriend()) return;
    setState(() => _secondsLeft += _friendSeconds);
    _startTimer();
  }

  void _reveal() {
    _timer?.cancel();
    setState(() => _showAnswer = true);
  }

  void _resolve(int? team) {
    widget.game.resolve(widget.question, team);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final game = widget.game;
    final helper = game.armedHelper;

    // ممنوع الرجوع بعد ما السؤال يتفتح.
    return PopScope(
      canPop: false,
      child: AppScaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('${widget.category.name} - ${widget.question.points}'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                children: [
                  Text('سؤال "${game.currentTeam.name}"'),
                  if (helper != null)
                    Chip(
                      avatar: Icon(helper.icon, size: 18),
                      label: Text(helper.label),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    '$_secondsLeft',
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: _secondsLeft <= 10 ? theme.colorScheme.error : null,
                    ),
                  ),
                  if (_secondsLeft <= 0)
                    Text('الوقت خلص! الفرصة لـ "${game.otherTeam.name}"'),
                  const SizedBox(height: 24),
                  if (widget.question.text.isNotEmpty)
                    Text(
                      widget.question.text,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                  if (widget.question.image != null) ...[
                    const SizedBox(height: 16),
                    QuestionImage(question: widget.question),
                  ],
                  const SizedBox(height: 32),
                  if (!_showAnswer) ..._beforeAnswer() else ..._afterAnswer(),
                ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _beforeAnswer() => [
        if (widget.game.currentTeam.canUse(Helper.callFriend))
          OutlinedButton.icon(
            onPressed: _callFriend,
            icon: Icon(Helper.callFriend.icon),
            label: Text('${Helper.callFriend.label} (+$_friendSeconds ثانية)'),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _reveal,
          child: const Text('اظهر الإجابة'),
        ),
      ];

  List<Widget> _afterAnswer() => [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              widget.question.answer,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('مين جاوب صح؟'),
        const SizedBox(height: 8),
        for (var i = 0; i < widget.game.teams.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton(
              onPressed: () => _resolve(i),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(widget.game.teams[i].name),
            ),
          ),
        TextButton(
          onPressed: () => _resolve(null),
          child: const Text('محدش جاوب'),
        ),
      ];
}
