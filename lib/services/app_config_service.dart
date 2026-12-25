import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppConfigService {
  AppConfigService._();
  static final AppConfigService instance = AppConfigService._();

  static const String _sectionsCollection = 'learning_sections';
  static const String _quizCollection = 'quiz_items';
  static const String _sectionsTable = 'learning_sections';
  static const String _quizTable = 'quiz_items';
  static const String _progressTable = 'user_progress';
  static const String _dbFileName = 'wonder_kids.db';

  Map<String, dynamic> _config = _deepCopyMap(_fallbackConfig);
  Database? _db;

  static const Map<String, dynamic> _fallbackConfig = {
    'version': '1.0.0',
    'rewards': {
      'lessonCompleteStars': 10,
      'quizCorrectStars': 5,
      'dailyGoalMinutes': 45,
    },
    'modules': [],
    'quizItems': [],
  };

  static Map<String, dynamic> _deepCopyMap(Map<String, dynamic> source) {
    return jsonDecode(jsonEncode(source)) as Map<String, dynamic>;
  }

  Future<void> createSectionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_sectionsTable (
        id TEXT PRIMARY KEY,
        title_en TEXT,
        title_ur TEXT,
        prompt_en TEXT,
        prompt_ur TEXT,
        display_order INTEGER,
        enabled INTEGER,
        updated_at TEXT
      )
    ''');
  }

  Future<void> _createQuizItemsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_quizTable (
        id TEXT PRIMARY KEY,
        module_id TEXT,
        age_group TEXT,
        sub_module TEXT,
        item_type TEXT,
        stars_reward INTEGER,
        display_order INTEGER,
        question_en TEXT,
        question_ur TEXT,
        correct_answer TEXT,
        options_json TEXT,
        updated_at TEXT
      )
    ''');
  }

  Future<void> _createProgressTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_progressTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER,
        child_name TEXT,
        module_name TEXT,
        subject_key TEXT,
        item_id TEXT,
        stars_earned INTEGER DEFAULT 0,
        completed_lessons INTEGER DEFAULT 0,
        updated_at TEXT
      )
    ''');
  }

  Future<void> _ensureQuizColumns(Database db) async {
    try {
      final cols = await db.rawQuery('PRAGMA table_info($_quizTable)');
      final names = cols
          .map((c) => (c['name'] ?? '').toString().toLowerCase())
          .toSet();
      if (!names.contains('age_group')) {
        await db.execute('ALTER TABLE $_quizTable ADD COLUMN age_group TEXT');
      }
      if (!names.contains('sub_module')) {
        await db.execute('ALTER TABLE $_quizTable ADD COLUMN sub_module TEXT');
      }
      if (!names.contains('stars_reward')) {
        await db.execute(
          'ALTER TABLE $_quizTable ADD COLUMN stars_reward INTEGER',
        );
      }
    } catch (_) {}
  }

  Future<Database> _getDatabase() async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbFileName);
    _db = await openDatabase(
      fullPath,
      version: 4,
      onCreate: (db, version) async {
        await createSectionsTable(db);
        await _createQuizItemsTable(db);
        await _createProgressTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await createSectionsTable(db);
        await _createQuizItemsTable(db);
        await _ensureQuizColumns(db);
        await _createProgressTable(db);
      },
      onOpen: (db) async {
        await createSectionsTable(db);
        await _createQuizItemsTable(db);
        await _ensureQuizColumns(db);
        await _createProgressTable(db);
      },
    );
    return _db!;
  }

  Future<List> readSectionsFromSqlite() async {
    try {
      final db = await _getDatabase();
      final rows = await db.query(
        _sectionsTable,
        orderBy: 'display_order ASC',
      );
      return rows.map((r) {
        final id = (r['id'] ?? '').toString();
        return <String, dynamic>{
          'id': id,
          'titleEn': (r['title_en'] ?? id).toString(),
          'titleUr': (r['title_ur'] ?? '').toString(),
          'promptEn': (r['prompt_en'] ?? '').toString(),
          'promptUr': (r['prompt_ur'] ?? '').toString(),
          'order': (r['display_order'] is int) ? r['display_order'] as int : 0,
          'enabled': ((r['enabled'] as int?) ?? 1) != 0,
        };
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSectionsToSqlite(
    List sections, {
    bool pruneMissing = false,
  }) async {
    final db = await _getDatabase();
    final batch = db.batch();
    final syncedIds = <String>[];

    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      if (s is! Map) continue;
      final id = (s['id'] ?? '').toString().trim();
      if (id.isEmpty) continue;
      syncedIds.add(id);

      final orderVal = (s['order'] is int)
          ? s['order'] as int
          : int.tryParse('${s['order'] ?? (i + 1)}') ?? (i + 1);
      final enabledInt = (s['enabled'] == false || s['enabled'] == 0) ? 0 : 1;

      batch.insert(
        _sectionsTable,
        {
          'id': id,
          'title_en': (s['titleEn'] ?? id).toString(),
          'title_ur': (s['titleUr'] ?? '').toString(),
          'prompt_en': (s['promptEn'] ?? '').toString(),
          'prompt_ur': (s['promptUr'] ?? '').toString(),
          'display_order': orderVal,
          'enabled': enabledInt,
          'updated_at': (s['updatedAt'] ?? DateTime.now().toIso8601String())
              .toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    if (pruneMissing) {
      if (syncedIds.isEmpty) {
        batch.delete(_sectionsTable);
      } else {
        final placeholders = List.filled(syncedIds.length, '?').join(',');
        batch.delete(
          _sectionsTable,
          where: 'id NOT IN ($placeholders)',
          whereArgs: syncedIds,
        );
      }
    }

    await batch.commit(noResult: true);
  }

  Future<List> syncLearningSectionsToSqlite() async {
    final snap = await FirebaseFirestore.instance
        .collection(_sectionsCollection)
        .get();

    final fetched = [];
    for (var i = 0; i < snap.docs.length; i++) {
      final doc = snap.docs[i];
      final data = doc.data();
      if (data['deleted'] == true || data['isDeleted'] == true) continue;
      final id = (data['id'] ?? doc.id).toString().trim();
      if (id.isEmpty) continue;

      final orderVal = (data['order'] is num)
          ? (data['order'] as num).toInt()
          : (i + 1);
      final enabledBool = data['enabled'] == false ? false : true;

      fetched.add({
        'id': id,
        'titleEn': (data['titleEn'] ?? id).toString(),
        'titleUr': (data['titleUr'] ?? '').toString(),
        'promptEn': (data['promptEn'] ?? '').toString(),
        'promptUr': (data['promptUr'] ?? '').toString(),
        'order': orderVal,
        'enabled': enabledBool,
        'updatedAt': (data['updatedAt'] ?? DateTime.now().toIso8601String())
            .toString(),
      });
    }

    await saveSectionsToSqlite(fetched, pruneMissing: true);
    return await readSectionsFromSqlite();
  }

  List<String> _parseOptions(dynamic rawOptions) {
    if (rawOptions is List) {
      return rawOptions
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (rawOptions is String && rawOptions.trim().isNotEmpty) {
      final trimmed = rawOptions.trim();
      if (trimmed.startsWith('[')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) {
            return decoded
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        } catch (_) {}
      }
      return trimmed
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return <String>[];
  }

  String _normalizeAge(dynamic rawAge) {
    final val = (rawAge ?? '3-4').toString().trim();
    if (val.contains('4-5') || val.toLowerCase().contains('kg')) return '4-5';
    return '3-4';
  }

  int _defaultStarsForType(String itemType) {
    return itemType == 'lesson' ? lessonCompleteStars : quizCorrectStars;
  }

  Future<List> readQuizItemsFromSqlite() async {
    try {
      final db = await _getDatabase();
      final rows = await db.query(
        _quizTable,
        orderBy: 'display_order ASC',
      );
      return rows.map((r) {
        final id = (r['id'] ?? '').toString();
        final modId = (r['module_id'] ?? 'english_abc')
            .toString()
            .trim()
            .toLowerCase();
        final itemType = (r['item_type'] ?? 'quiz')
            .toString()
            .trim()
            .toLowerCase();
        final fallbackStars = _defaultStarsForType(itemType);
        return <String, dynamic>{
          'id': id,
          'moduleId': modId,
          'ageGroup': _normalizeAge(r['age_group']),
          'subModule': (r['sub_module'] ?? '').toString().trim(),
          'itemType': itemType.isEmpty ? 'quiz' : itemType,
          'starsReward': (r['stars_reward'] is int)
              ? r['stars_reward'] as int
              : int.tryParse('${r['stars_reward'] ?? fallbackStars}') ??
                    fallbackStars,
          'order': (r['display_order'] is int) ? r['display_order'] as int : 1,
          'questionEn': (r['question_en'] ?? '').toString(),
          'questionUr': (r['question_ur'] ?? '').toString(),
          'correctAnswer': (r['correct_answer'] ?? '').toString(),
          'options': _parseOptions(r['options_json']),
        };
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveQuizItemsToSqlite(
    List items, {
    bool pruneMissing = false,
  }) async {
    final db = await _getDatabase();
    final batch = db.batch();
    final syncedIds = <String>[];

    for (var i = 0; i < items.length; i++) {
      final q = items[i];
      if (q is! Map) continue;
      final id = (q['id'] ?? '').toString().trim();
      if (id.isEmpty) continue;
      syncedIds.add(id);

      final modId = (q['moduleId'] ?? q['module_id'] ?? 'english_abc')
          .toString()
          .trim()
          .toLowerCase();
      final ageGroup = _normalizeAge(q['ageGroup'] ?? q['age_group']);
      final subModule = (q['subModule'] ?? q['sub_module'] ?? '')
          .toString()
          .trim();
      final itemType = (q['itemType'] ?? q['item_type'] ?? 'quiz')
          .toString()
          .trim()
          .toLowerCase();
      final safeType = itemType.isEmpty ? 'quiz' : itemType;
      final fallbackStars = _defaultStarsForType(safeType);
      final starsVal = (q['starsReward'] is int)
          ? q['starsReward'] as int
          : int.tryParse(
                  '${q['starsReward'] ?? q['stars_reward'] ?? fallbackStars}',
                ) ??
                fallbackStars;
      final orderVal = (q['order'] is int)
          ? q['order'] as int
          : int.tryParse('${q['order'] ?? (i + 1)}') ?? (i + 1);
      final opts = _parseOptions(q['options']);

      batch.insert(
        _quizTable,
        {
          'id': id,
          'module_id': modId,
          'age_group': ageGroup,
          'sub_module': subModule,
          'item_type': safeType,
          'stars_reward': starsVal,
          'display_order': orderVal,
          'question_en': (q['questionEn'] ?? q['contentEn'] ?? '').toString(),
          'question_ur': (q['questionUr'] ?? q['contentUr'] ?? '').toString(),
          'correct_answer':
              (q['correctAnswer'] ?? q['correct_answer'] ?? '').toString(),
          'options_json': jsonEncode(opts),
          'updated_at': (q['updatedAt'] ?? DateTime.now().toIso8601String())
              .toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    if (pruneMissing) {
      if (syncedIds.isEmpty) {
        batch.delete(_quizTable);
      } else {
        final placeholders = List.filled(syncedIds.length, '?').join(',');
        batch.delete(
          _quizTable,
          where: 'id NOT IN ($placeholders)',
          whereArgs: syncedIds,
        );
      }
    }

    await batch.commit(noResult: true);
  }

  Future<List> syncQuizItemsToSqlite() async {
    final snap = await FirebaseFirestore.instance
        .collection(_quizCollection)
        .get();

    final fetched = [];
    for (var i = 0; i < snap.docs.length; i++) {
      final doc = snap.docs[i];
      final data = doc.data();
      if (data['deleted'] == true || data['isDeleted'] == true) continue;
      final id = (data['id'] ?? doc.id).toString().trim();
      if (id.isEmpty) continue;

      final modId = (data['moduleId'] ?? data['module_id'] ?? 'english_abc')
          .toString()
          .trim()
          .toLowerCase();
      final ageGroup = _normalizeAge(data['ageGroup'] ?? data['age_group']);
      final subModule = (data['subModule'] ?? data['sub_module'] ?? '')
          .toString()
          .trim();
      final itemType = (data['itemType'] ?? data['item_type'] ?? 'quiz')
          .toString()
          .trim()
          .toLowerCase();
      final safeType = itemType.isEmpty ? 'quiz' : itemType;
      final fallbackStars = _defaultStarsForType(safeType);
      final starsVal = (data['starsReward'] is num)
          ? (data['starsReward'] as num).toInt()
          : int.tryParse(
                  '${data['starsReward'] ?? data['stars_reward'] ?? fallbackStars}',
                ) ??
                fallbackStars;
      final orderVal = (data['order'] is num)
          ? (data['order'] as num).toInt()
          : (i + 1);

      fetched.add({
        'id': id,
        'moduleId': modId,
        'ageGroup': ageGroup,
        'subModule': subModule,
        'itemType': safeType,
        'starsReward': starsVal,
        'order': orderVal,
        'questionEn': (data['questionEn'] ?? data['contentEn'] ?? '').toString(),
        'questionUr': (data['questionUr'] ?? data['contentUr'] ?? '').toString(),
        'correctAnswer':
            (data['correctAnswer'] ?? data['correct_answer'] ?? '').toString(),
        'options': _parseOptions(data['options']),
        'updatedAt': (data['updatedAt'] ?? DateTime.now().toIso8601String())
            .toString(),
      });
    }

    await saveQuizItemsToSqlite(fetched, pruneMissing: true);
    return await readQuizItemsFromSqlite();
  }

  Future<int> rewardStarsForItem({
    required String itemId,
    required String moduleId,
    String? ageGroup,
    String? subModule,
    String itemType = 'quiz',
    int? childId,
    String? childName,
  }) async {
    int starsToAdd = itemType.toLowerCase() == 'lesson'
        ? lessonCompleteStars
        : quizCorrectStars;

    final rawQuiz = _config['quizItems'];
    if (rawQuiz is List) {
      for (final q in rawQuiz) {
        if (q is Map && (q['id'] ?? '').toString().trim() == itemId.trim()) {
          final rewardVal = q['starsReward'] ?? q['stars_reward'];
          if (rewardVal is num) {
            starsToAdd = rewardVal.toInt();
          } else if (rewardVal != null) {
            starsToAdd = int.tryParse('$rewardVal') ?? starsToAdd;
          }
          break;
        }
      }
    }

    try {
      final db = await _getDatabase();
      await db.insert(
        _progressTable,
        {
          'child_id': childId,
          'child_name': (childName ?? 'Learner').toString(),
          'module_name': moduleId.trim().toLowerCase(),
          'subject_key': (ageGroup ?? '').toString(),
          'item_id': itemId.trim(),
          'stars_earned': starsToAdd,
          'completed_lessons': itemType.toLowerCase() == 'lesson' ? 1 : 0,
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {}

    return starsToAdd;
  }

  Future<String> loadConfig() async {
    try {
      final raw = await rootBundle.loadString('assets/config/app_config.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _config = _deepCopyMap(decoded);
      } else if (decoded is Map) {
        _config = _deepCopyMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      _config = _deepCopyMap(_fallbackConfig);
    }

    final sqliteSections = await readSectionsFromSqlite();
    if (sqliteSections.isNotEmpty) {
      _config['modules'] = sqliteSections;
    }

    final sqliteQuizItems = await readQuizItemsFromSqlite();
    if (sqliteQuizItems.isNotEmpty) {
      _config['quizItems'] = sqliteQuizItems;
    }

    try {
      final syncedSections = await syncLearningSectionsToSqlite();
      if (syncedSections.isNotEmpty) {
        _config['modules'] = syncedSections;
      }
      final syncedQuizItems = await syncQuizItemsToSqlite();
      _config['quizItems'] = syncedQuizItems;
      return 'Synced v${_config['version'] ?? '1.0.0'} • Firestore + SQLite ready';
    } catch (_) {
      if (sqliteSections.isNotEmpty || sqliteQuizItems.isNotEmpty) {
        return 'Synced v${_config['version'] ?? '1.0.0'} • Offline SQLite ready';
      }
      return 'Using built-in offline defaults';
    }
  }

  int get lessonCompleteStars {
    final rewards = _config['rewards'];
    if (rewards is Map && rewards['lessonCompleteStars'] is int) {
      return rewards['lessonCompleteStars'] as int;
    }
    return 10;
  }

  int get quizCorrectStars {
    final rewards = _config['rewards'];
    if (rewards is Map && rewards['quizCorrectStars'] is int) {
      return rewards['quizCorrectStars'] as int;
    }
    return 5;
  }

  int get dailyGoalMinutes {
    final rewards = _config['rewards'];
    if (rewards is Map && rewards['dailyGoalMinutes'] is int) {
      return rewards['dailyGoalMinutes'] as int;
    }
    return 45;
  }

  List get activeModules {
    final rawModules = _config['modules'];
    final list = [];
    if (rawModules is List) {
      for (final item in rawModules) {
        if (item is Map && item['enabled'] != false) {
          list.add(Map<String, dynamic>.from(item));
        }
      }
    }
    list.sort((a, b) {
      final orderA = (a['order'] is int) ? a['order'] as int : 0;
      final orderB = (b['order'] is int) ? b['order'] as int : 0;
      return orderA.compareTo(orderB);
    });
    return list;
  }

  List quizForModule(
    String moduleId, {
    String? ageGroup,
    String? subModule,
  }) {
    final targetId = moduleId.trim().toLowerCase();
    final targetAge = ageGroup?.trim();
    final targetSub = subModule?.trim().toLowerCase();
    final rawQuiz = _config['quizItems'];
    final result = [];
    if (rawQuiz is List) {
      for (final q in rawQuiz) {
        if (q is Map) {
          final qMod = (q['moduleId'] ?? q['module_id'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          if (qMod != targetId) continue;

          if (targetAge != null && targetAge.isNotEmpty && targetAge != 'ALL') {
            final qAge = _normalizeAge(q['ageGroup'] ?? q['age_group']);
            if (qAge != _normalizeAge(targetAge)) continue;
          }

          if (targetSub != null && targetSub.isNotEmpty) {
            final qSub = (q['subModule'] ?? q['sub_module'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            if (qSub.isNotEmpty && qSub != targetSub) continue;
          }

          result.add(Map<String, dynamic>.from(q));
        }
      }
    }
    result.sort((a, b) {
      final orderA = (a['order'] is int) ? a['order'] as int : 0;
      final orderB = (b['order'] is int) ? b['order'] as int : 0;
      return orderA.compareTo(orderB);
    });
    return result;
  }

  List contentItemsForModule(
    String moduleId, {
    String? itemType,
    String? ageGroup,
    String? subModule,
  }) {
    final targetType = itemType?.trim().toLowerCase();
    final items = quizForModule(
      moduleId,
      ageGroup: ageGroup,
      subModule: subModule,
    );
    if (targetType == null || targetType.isEmpty) {
      return items;
    }
    return items.where((item) {
      final t = (item['itemType'] ?? 'quiz').toString().trim().toLowerCase();
      return t == targetType;
    }).toList();
  }
}