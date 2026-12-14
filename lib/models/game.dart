import 'package:flutter/foundation.dart' hide Category;

import 'models.dart';

/// حالة اللعبة ومنطقها، منفصلة عن الواجهة عشان يسهل اختبارها.
class Game extends ChangeNotifier {
  Game({required this.teams, required this.categories})
      : assert(teams.length == 2);

  final List<Team> teams;
  final List<Category> categories;

  int _turn = 0;
  final Set<Question> _answered = {};
  Helper? _armedHelper;

  /// بتتنادى بعد كل تغيير في اللعبة (بنستخدمها للحفظ التلقائي).
  void Function(Game game)? onChanged;

  /// بتتنادى لما سؤال يتستخدم (اتجاوب أو محدش جاوبه).
  void Function(Question question)? onQuestionUsed;

  void _notify() {
    notifyListeners();
    onChanged?.call(this);
  }

  /// حفظ الحالة الحالية فوراً.
  void save() => onChanged?.call(this);

  /// حالة اللعبة كـ JSON عشان تتحفظ في الداتا بيز.
  /// بنحفظ نسخة كاملة من أسئلة الجولة، فحذف الأسئلة من البنك مش بيأثر عليها.
  Map<String, dynamic> toJson() => {
        'teams': [
          for (final t in teams)
            {
              'name': t.name,
              'score': t.score,
              'helpers': [for (final h in t.usedHelpers) h.name],
            },
        ],
        'turn': _turn,
        'armed': _armedHelper?.name,
        'categories': [
          for (final c in categories)
            {
              'id': c.id,
              'name': c.name,
              'iconKey': c.iconKey,
              'imageKey': c.imageKey,
              'questions': [
                for (final q in c.questions)
                  {
                    'id': q.id,
                    'points': q.points,
                    'text': q.text,
                    'answer': q.answer,
                    'image': q.image,
                    'done': _answered.contains(q),
                  },
              ],
            },
        ],
      };

  /// بيرجّع لعبة محفوظة (أو null لو مفيش فئات).
  static Game? fromJson(Map<String, dynamic> json) {
    final categories = <Category>[];
    final done = <Question>{};
    for (final item in json['categories'] as List) {
      final map = item as Map<String, dynamic>;
      final questions = <Question>[];
      for (final raw in map['questions'] as List) {
        final q = raw as Map<String, dynamic>;
        final question = Question(
          q['points'] as int,
          q['text'] as String,
          q['answer'] as String,
          id: q['id'] as int?,
          image: q['image'] as String?,
        );
        questions.add(question);
        if (q['done'] == true) done.add(question);
      }
      categories.add(
        Category(
          id: map['id'] as int?,
          name: map['name'] as String,
          iconKey: map['iconKey'] as String,
          imageKey: map['imageKey'] as String?,
          questions: questions,
        ),
      );
    }
    if (categories.isEmpty) return null;

    final teams = <Team>[];
    for (final item in json['teams'] as List) {
      final map = item as Map<String, dynamic>;
      final team = Team(map['name'] as String)..score = map['score'] as int;
      for (final name in map['helpers'] as List) {
        team.usedHelpers.add(Helper.values.byName(name as String));
      }
      teams.add(team);
    }

    final game = Game(teams: teams, categories: categories);
    game._turn = json['turn'] as int;
    final armed = json['armed'] as String?;
    game._armedHelper = armed == null ? null : Helper.values.byName(armed);
    game._answered.addAll(done);
    return game;
  }

  /// رقم الفريق اللي عليه الدور (0 أو 1).
  int get turn => _turn;
  Team get currentTeam => teams[_turn];
  Team get otherTeam => teams[1 - _turn];

  /// وسيلة المساعدة المختارة للسؤال الجاي (دوبل أو المطب).
  Helper? get armedHelper => _armedHelper;

  bool isAnswered(Question question) => _answered.contains(question);

  int get totalQuestions =>
      categories.fold(0, (sum, c) => sum + c.questions.length);

  int get remainingQuestions => totalQuestions - _answered.length;

  bool get isOver => remainingQuestions == 0;

  /// الفريق الفايز، أو null لو تعادل.
  Team? get winner {
    if (teams[0].score == teams[1].score) return null;
    return teams[0].score > teams[1].score ? teams[0] : teams[1];
  }

  /// تصحيح يدوي للنقط لو حصل غلط في الحساب (+100 أو -100).
  /// مش بيغير الدور ولا وسائل المساعدة.
  void adjustScore(int teamIndex, int delta) {
    teams[teamIndex].score += delta;
    _notify();
  }

  /// تفعيل أو إلغاء "دوبل" أو "المطب" قبل فتح السؤال.
  void toggleHelper(Helper helper) {
    if (helper == Helper.callFriend || !currentTeam.canUse(helper)) return;
    _armedHelper = _armedHelper == helper ? null : helper;
    _notify();
  }

  /// "كلّم صاحبك" بتتستخدم أثناء السؤال. بترجع true لو اتفعلت.
  bool useCallFriend() {
    if (!currentTeam.canUse(Helper.callFriend)) return false;
    currentTeam.usedHelpers.add(Helper.callFriend);
    _notify();
    return true;
  }

  /// إنهاء السؤال. [correctTeam] هو 0 أو 1، أو null لو محدش جاوب.
  void resolve(Question question, int? correctTeam) {
    if (_answered.contains(question)) return;

    final helper = _armedHelper;
    if (correctTeam != null) {
      var gained = question.points;
      if (correctTeam == _turn) {
        if (helper == Helper.doublePoints) gained *= 2;
        if (helper == Helper.trap) otherTeam.score -= question.points;
      }
      teams[correctTeam].score += gained;
    }

    // الوسيلة بتتحرق حتى لو الفريق جاوب غلط.
    if (helper != null) currentTeam.usedHelpers.add(helper);

    _armedHelper = null;
    _answered.add(question);
    _turn = 1 - _turn;
    onQuestionUsed?.call(question);
    _notify();
  }
}
