import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import '../models/game.dart';
import '../models/models.dart';
import 'questions.dart';

/// الداتا بيز المحلية (SQLite) على جهازك.
///
/// الجداول:
///  - categories:  الفئات
///  - questions:   الأسئلة والإجابات (مربوطة بالفئة)
///  - saved_game:  اللعبة المحفوظة (صف واحد بس)
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const _fileName = 'haret_el_mothakafeen.db';

  Future<Database>? _opening;

  Future<Database> get _database {
    return _opening ??= _open().catchError((Object error) {
      _opening = null; // نحاول تاني المرة الجاية
      throw error;
    });
  }

  String? _imagesDir;

  /// ملف صورة سؤال (بعد ما الداتا بيز تتفتح).
  File? imageFile(String name) =>
      _imagesDir == null ? null : File(p.join(_imagesDir!, name));

  Future<Database> _open() async {
    final DatabaseFactory factory;
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    } else {
      factory = databaseFactory; // أندرويد و iOS
    }

    final dir = await getApplicationSupportDirectory();
    await Directory(dir.path).create(recursive: true);
    _imagesDir = p.join(dir.path, 'question_images');
    await Directory(_imagesDir!).create(recursive: true);

    return factory.openDatabase(
      p.join(dir.path, _fileName),
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE questions ADD COLUMN image TEXT');
          }
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE categories (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              icon_key TEXT NOT NULL,
              image_key TEXT
            )''');
          await db.execute('''
            CREATE TABLE questions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              category_id INTEGER NOT NULL
                REFERENCES categories(id) ON DELETE CASCADE,
              points INTEGER NOT NULL,
              text TEXT NOT NULL,
              answer TEXT NOT NULL,
              image TEXT
            )''');
          await db.execute('''
            CREATE TABLE saved_game (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              data TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )''');
          await _seed(db);
        },
      ),
    );
  }

  /// نقل الأسئلة الأصلية (من questions.dart) للداتا بيز.
  Future<void> _seed(DatabaseExecutor db) async {
    for (final category in allCategories) {
      final categoryId = await db.insert('categories', {
        'name': category.name,
        'icon_key': category.iconKey,
        'image_key': category.imageKey,
      });
      for (final q in category.questions) {
        await db.insert('questions', {
          'category_id': categoryId,
          'points': q.points,
          'text': q.text,
          'answer': q.answer,
        });
      }
    }
  }

  // ---------------------------------------------------------------- الفئات

  Future<List<Category>> loadCategories() async {
    final db = await _database;
    final categoryRows = await db.query('categories', orderBy: 'id');
    final questionRows = await db.query('questions', orderBy: 'points, id');

    final grouped = <int, List<Question>>{};
    for (final row in questionRows) {
      grouped.putIfAbsent(row['category_id'] as int, () => []).add(
            Question(
              row['points'] as int,
              row['text'] as String,
              row['answer'] as String,
              id: row['id'] as int,
              image: row['image'] as String?,
            ),
          );
    }

    return [
      for (final row in categoryRows)
        Category(
          id: row['id'] as int,
          name: row['name'] as String,
          iconKey: row['icon_key'] as String,
          imageKey: row['image_key'] as String?,
          questions: grouped[row['id'] as int] ?? [],
        ),
    ];
  }

  Future<Category?> loadCategory(int id) async {
    final all = await loadCategories();
    for (final category in all) {
      if (category.id == id) return category;
    }
    return null;
  }

  Future<void> addCategory(String name, String iconKey) async {
    final db = await _database;
    await db.insert('categories', {'name': name, 'icon_key': iconKey});
  }

  Future<void> updateCategory(int id, String name, String iconKey) async {
    final db = await _database;
    await db.update(
      'categories',
      {'name': name, 'icon_key': iconKey},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// بيحذف الفئة وكل أسئلتها (وصورها).
  Future<void> deleteCategory(int id) async {
    final db = await _database;
    final rows = await db.query(
      'questions',
      columns: ['image'],
      where: 'category_id = ?',
      whereArgs: [id],
    );
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    for (final row in rows) {
      await _deleteImageFile(row['image'] as String?);
    }
  }

  // --------------------------------------------------------------- الأسئلة

  /// بينسخ الصورة لفولدر التطبيق ويرجّع اسم الملف.
  Future<String> saveImage(String sourcePath) async {
    await _database; // يتأكد إن فولدر الصور اتعمل
    final name =
        '${DateTime.now().microsecondsSinceEpoch}${p.extension(sourcePath).toLowerCase()}';
    await File(sourcePath).copy(p.join(_imagesDir!, name));
    return name;
  }

  Future<void> _deleteImageFile(String? name) async {
    if (name == null || _imagesDir == null) return;
    try {
      final file = File(p.join(_imagesDir!, name));
      if (await file.exists()) await file.delete();
    } catch (_) {
      // مش مشكلة لو الملف مش موجود
    }
  }

  Future<void> addQuestion(
    int categoryId,
    int points,
    String text,
    String answer, {
    String? image,
  }) async {
    final db = await _database;
    await db.insert('questions', {
      'category_id': categoryId,
      'points': points,
      'text': text,
      'answer': answer,
      'image': image,
    });
  }

  /// لو [replaceImage] صح، الصورة بتتغير لـ [image] (null معناها تتشال)
  /// والصورة القديمة بتتحذف من الجهاز.
  Future<void> updateQuestion(
    int id,
    int points,
    String text,
    String answer, {
    String? image,
    bool replaceImage = false,
  }) async {
    final db = await _database;
    String? oldImage;
    if (replaceImage) {
      final rows = await db.query(
        'questions',
        columns: ['image'],
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isNotEmpty) oldImage = rows.first['image'] as String?;
    }
    await db.update(
      'questions',
      {
        'points': points,
        'text': text,
        'answer': answer,
        if (replaceImage) 'image': image,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (replaceImage && oldImage != image) await _deleteImageFile(oldImage);
  }

  Future<void> deleteQuestion(int id) async {
    final db = await _database;
    final rows = await db.query(
      'questions',
      columns: ['image'],
      where: 'id = ?',
      whereArgs: [id],
    );
    await db.delete('questions', where: 'id = ?', whereArgs: [id]);
    for (final row in rows) {
      await _deleteImageFile(row['image'] as String?);
    }
  }

  /// بيمسح كل الفئات والأسئلة (وكمان اللعبة المحفوظة) ويرجّع الأصلية.
  Future<void> resetToDefaults() async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('saved_game');
      await txn.delete('categories');
      await _seed(txn);
    });
    // مسح كل صور الأسئلة.
    try {
      await for (final entity in Directory(_imagesDir!).list()) {
        if (entity is File) await entity.delete();
      }
    } catch (_) {
      // نكمل
    }
  }

  // ------------------------------------------------------- اللعبة المحفوظة

  Future<void> saveGame(Map<String, dynamic> json) async {
    final db = await _database;
    await db.insert(
      'saved_game',
      {
        'id': 1,
        'data': jsonEncode(json),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearSavedGame() async {
    final db = await _database;
    await db.delete('saved_game');
  }

  /// بيحفظ اللعبة تلقائي بعد كل حركة، وبيحذف كل سؤال من البنك بعد استخدامه.
  void enableAutosave(Game game) {
    game.onChanged = (g) {
      saveGame(g.toJson()).catchError((Object _) {});
    };
    game.onQuestionUsed = (question) {
      final id = question.id;
      if (id != null) deleteQuestion(id).catchError((Object _) {});
    };
  }

  /// بيرجّع اللعبة المحفوظة (والحفظ التلقائي شغال عليها) أو null.
  Future<Game?> loadSavedGame() async {
    final db = await _database;
    final rows = await db.query('saved_game', limit: 1);
    if (rows.isEmpty) return null;
    Game? game;
    try {
      final json =
          jsonDecode(rows.first['data'] as String) as Map<String, dynamic>;
      game = Game.fromJson(json);
    } catch (_) {
      game = null; // بيانات تالفة أو من نسخة قديمة
    }
    if (game == null || game.isOver) {
      await clearSavedGame();
      return null;
    }
    enableAutosave(game);
    return game;
  }
}
