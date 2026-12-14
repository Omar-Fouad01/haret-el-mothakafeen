import 'package:flutter/material.dart';

/// مستويات النقط. كل فئة محتاجة سؤالين على الأقل في كل مستوى.
const questionLevels = [200, 400, 600];

/// أقل عدد أسئلة في كل مستوى عشان الفئة تنفع في اللعبة (يعني 6 أسئلة).
const minPerLevel = 2;

/// الأيقونات المتاحة للفئات. المفتاح هو اللي بيتخزن في الداتا بيز.
const categoryIcons = <String, IconData>{
  'history': Icons.history_edu,
  'public': Icons.public,
  'science': Icons.science,
  'sports_soccer': Icons.sports_soccer,
  'computer': Icons.computer,
  'account_balance': Icons.account_balance,
  'calculate': Icons.calculate,
  'theater_comedy': Icons.theater_comedy,
  'quiz': Icons.quiz,
  'music_note': Icons.music_note,
  'movie': Icons.movie,
  'restaurant': Icons.restaurant,
  'pets': Icons.pets,
  'menu_book': Icons.menu_book,
  'lightbulb': Icons.lightbulb,
  'directions_car': Icons.directions_car,
  'palette': Icons.palette,
  'nature': Icons.nature,
  'school': Icons.school,
  'language': Icons.language,
};

/// سؤال واحد بإجابته وعدد نقاطه. [id] بيجي من الداتا بيز.
class Question {
  const Question(this.points, this.text, this.answer, {this.id, this.image});

  final int? id;

  /// اسم ملف صورة السؤال (لو السؤال بصورة، زي الخرايط الصماء).
  final String? image;
  final int points;
  final String text;
  final String answer;
}

/// فئة أسئلة (تاريخ، علوم، ...).
class Category {
  const Category({
    this.id,
    required this.name,
    this.iconKey = 'quiz',
    this.imageKey,
    required this.questions,
  });

  final int? id;
  final String name;
  final String iconKey;

  /// اسم صورة جوه assets/categories. لو null بتظهر الأيقونة.
  final String? imageKey;
  final List<Question> questions;

  IconData get icon => categoryIcons[iconKey] ?? Icons.quiz;

  String? get imagePath =>
      imageKey == null ? null : 'assets/categories/$imageKey.png';

  int countAt(int points) => questions.where((q) => q.points == points).length;

  /// عدد الأسئلة الناقصة عشان الفئة تنفع (سؤالين على الأقل في كل مستوى).
  int get missingCount => questionLevels.fold(
        0,
        (sum, p) => sum + (minPerLevel - countAt(p)).clamp(0, minPerLevel).toInt(),
      );

  /// الفئة تنفع في اللعبة لو فيها 6 أسئلة على الأقل (سؤالين في كل مستوى).
  bool get isPlayable => missingCount == 0;

  Category copyWith({List<Question>? questions}) => Category(
        id: id,
        name: name,
        iconKey: iconKey,
        imageKey: imageKey,
        questions: questions ?? this.questions,
      );

  /// نسخة من الفئة لجولة واحدة: سؤالين عشوائيين من كل مستوى.
  Category pickRound() {
    final picked = <Question>[];
    for (final points in questionLevels) {
      final pool = questions.where((q) => q.points == points).toList()
        ..shuffle();
      picked.addAll(pool.take(2));
    }
    return copyWith(questions: picked);
  }
}

/// وسائل المساعدة. كل فريق يستخدم كل واحدة مرة واحدة.
enum Helper {
  doublePoints(
    'دوبل',
    'لو فريقك جاوب صح ياخد ضعف النقط',
    Icons.looks_two,
  ),
  trap(
    'المطب',
    'لو فريقك جاوب صح، النقط تتخصم كمان من الفريق التاني',
    Icons.warning_amber,
  ),
  callFriend(
    'كلّم صاحبك',
    '30 ثانية زيادة تتصل فيها بصاحبك',
    Icons.phone_in_talk,
  );

  const Helper(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;
}

class Team {
  Team(this.name);

  final String name;
  int score = 0;
  final Set<Helper> usedHelpers = {};

  bool canUse(Helper helper) => !usedHelpers.contains(helper);
}
