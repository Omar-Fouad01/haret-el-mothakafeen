import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haret_el_mothakafeen/data/questions.dart';
import 'package:haret_el_mothakafeen/main.dart';
import 'package:haret_el_mothakafeen/models/game.dart';
import 'package:haret_el_mothakafeen/models/models.dart';
import 'package:haret_el_mothakafeen/screens/board_screen.dart';
import 'package:haret_el_mothakafeen/theme/app_theme.dart';

Game newGame() => Game(
      teams: [Team('أ'), Team('ب')],
      categories: allCategories.take(6).map((c) => c.pickRound()).toList(),
    );

void main() {
  test('كل فئة فيها سؤالين لكل مستوى', () {
    for (final category in allCategories) {
      for (final points in [200, 400, 600]) {
        expect(category.questions.where((q) => q.points == points).length,
            greaterThanOrEqualTo(2));
      }
      expect(category.pickRound().questions.map((q) => q.points).toList(),
          [200, 200, 400, 400, 600, 600]);
    }
  });

  test('الإجابة الصح بتزود النقط وتنقل الدور', () {
    final game = newGame();
    game.resolve(game.categories[0].questions[0], 0);
    expect(game.teams[0].score, 200);
    expect(game.turn, 1);
    expect(game.remainingQuestions, 35);
  });

  test('الدوبل بيضاعف النقط ويتستخدم مرة واحدة', () {
    final game = newGame();
    game.toggleHelper(Helper.doublePoints);
    game.resolve(game.categories[0].questions[2], 0);
    expect(game.teams[0].score, 800);
    expect(game.teams[0].canUse(Helper.doublePoints), isFalse);
  });

  test('المطب بيخصم من الفريق التاني', () {
    final game = newGame();
    game.toggleHelper(Helper.trap);
    game.resolve(game.categories[0].questions[4], 0);
    expect(game.teams[0].score, 600);
    expect(game.teams[1].score, -600);
  });

  test('نفس السؤال ما يتحسبش مرتين', () {
    final game = newGame();
    final question = game.categories[0].questions[0];
    game.resolve(question, 0);
    game.resolve(question, 0);
    expect(game.teams[0].score, 200);
  });

  test('اللعبة بتخلص بعد 36 سؤال', () {
    final game = newGame();
    for (final category in game.categories) {
      for (final question in category.questions) {
        game.resolve(question, null);
      }
    }
    expect(game.isOver, isTrue);
    expect(game.winner, isNull);
  });

  test('التصحيح اليدوي بيزود وينقص من غير ما يغير الدور', () {
    final game = newGame();
    game.adjustScore(0, 100);
    game.adjustScore(1, -100);
    expect(game.teams[0].score, 100);
    expect(game.teams[1].score, -100);
    expect(game.turn, 0);
  });

  Category bank(int id, List<int> levels) => Category(
        id: id,
        name: 'ف$id',
        questions: [
          for (var j = 0; j < levels.length; j++)
            Question(levels[j], 'س', 'ج', id: id * 10 + j),
        ],
      );

  test('الحفظ والاسترجاع بيرجعوا نفس الحالة', () {
    final categories = [
      for (var i = 1; i <= 6; i++) bank(i, [200, 200, 400, 400, 600, 600]),
    ];
    final game = Game(teams: [Team('أ'), Team('ب')], categories: categories);
    game.toggleHelper(Helper.doublePoints);
    game.resolve(categories[0].questions[0], 0); // أ جاوب بدوبل: 400
    game.useCallFriend(); // الدور على ب
    game.adjustScore(1, -100);

    final json = jsonDecode(jsonEncode(game.toJson())) as Map<String, dynamic>;
    final restored = Game.fromJson(json)!;

    expect(restored.teams[0].score, 400);
    expect(restored.teams[1].score, -100);
    expect(restored.turn, 1);
    expect(restored.remainingQuestions, 35);
    expect(restored.teams[0].canUse(Helper.doublePoints), isFalse);
    expect(restored.teams[1].canUse(Helper.callFriend), isFalse);
    expect(restored.isAnswered(restored.categories[0].questions[0]), isTrue);
    expect(restored.categories[0].questions[0].text, 'س');
  });

  test('السؤال المستخدم بيتبلّغ عنه مرة واحدة', () {
    final used = <Question>[];
    final game = newGame()..onQuestionUsed = used.add;
    final question = game.categories[0].questions[0];
    game.resolve(question, null); // محدش جاوب: برضه اتستخدم
    game.resolve(question, 0);
    expect(used, [question]);
  });

  test('الفئة اللي أقل من 6 أسئلة (سؤالين في كل مستوى) مش بتنفع', () {
    final partial = bank(1, [200, 400, 400]);
    expect(partial.isPlayable, isFalse);
    expect(partial.missingCount, 3);
    expect(bank(2, []).missingCount, 6);
    expect(bank(3, [200, 200, 200, 200, 400, 600]).isPlayable, isFalse);
    expect(bank(4, [200, 200, 400, 400, 600, 600]).isPlayable, isTrue);
    expect(bank(5, [200, 200, 400, 400, 600, 600, 600]).isPlayable, isTrue);
    expect(Game.fromJson({'categories': [], 'teams': []}), isNull);
  });

  testWidgets('اللوحة بتشتغل مع فئة أسئلتها قليلة', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = Game(
      teams: [Team('أ'), Team('ب')],
      categories: [bank(1, [200, 400])],
    );
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: BoardScreen(game: game),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('200'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
  });

  test('صورة السؤال بتتحفظ مع اللعبة', () {
    final category = Category(
      id: 1,
      name: 'جغرافيا',
      questions: [Question(200, '', 'مصر', id: 1, image: 'map.png')],
    );
    final game = Game(teams: [Team('أ'), Team('ب')], categories: [category]);
    final json = jsonDecode(jsonEncode(game.toJson())) as Map<String, dynamic>;
    final question = Game.fromJson(json)!.categories[0].questions[0];
    expect(question.image, 'map.png');
    expect(question.text, '');
  });

  testWidgets('لوحة الأسئلة مناسبة لشاشة الموبايل', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = newGame();
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: BoardScreen(game: game),
    ));
    await tester.tap(find.text('+100').first);
    await tester.pump();
    expect(game.teams[0].score, 100);
    expect(tester.takeException(), isNull);
  });

  testWidgets('شاشة البداية بتظهر', (tester) async {
    await tester.pumpWidget(const HaraApp());
    expect(find.text('حارة المثقفين'), findsOneWidget);
    expect(find.text('يلا بينا'), findsOneWidget);
  });
}
