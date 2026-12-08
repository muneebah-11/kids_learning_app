import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class ChildProfile {
  final int id;
  final int parentId;
  final String name;
  final String age;
  final String classProgram;
  final String language;

  const ChildProfile({
    required this.id,
    this.parentId = 1,
    required this.name,
    this.age = '3',
    required this.classProgram,
    this.language = 'en',
  });

  String get ageGroup => classProgram;

  factory ChildProfile.fromMap(Map map) {
    return ChildProfile(
      id: (map['id'] as int?) ?? 0,
      parentId: (map['parent_id'] as int?) ?? 1,
      name: (map['name'] ?? 'Child').toString(),
      age: (map['age'] ?? '3').toString(),
      classProgram: (map['class_program'] ?? map['age_group'] ?? 'PG').toString(),
      language: (map['language'] ?? 'en').toString(),
    );
  }
}

class SubjectMasterySummary {
  final String subjectKey;
  final int totalStars;
  final int completedLessons;
  final int totalLessons;
  final int minutesSpent;

  const SubjectMasterySummary({
    required this.subjectKey,
    required this.totalStars,
    required this.completedLessons,
    required this.totalLessons,
    required this.minutesSpent,
  });

  double get completionFraction {
    if (totalLessons <= 0) return 0.0;
    return (completedLessons / totalLessons).clamp(0.0, 1.0);
  }

  int get completionPercent => (completionFraction * 100).round();
}

class ChildReportData {
  final String reportDate;
  final int totalStars;
  final int badgesWon;
  final int totalMinutes;
  final int modulesCleared;
  final int totalModules;
  final Map<String, SubjectMasterySummary> bySubject;

  const ChildReportData({
    this.reportDate = '',
    required this.totalStars,
    required this.badgesWon,
    required this.totalMinutes,
    required this.modulesCleared,
    required this.totalModules,
    required this.bySubject,
  });

  double get overallMilestoneFraction {
    if (totalModules <= 0) return 0.0;
    return (modulesCleared / totalModules).clamp(0.0, 1.0);
  }

  int get overallMilestonePercent => (overallMilestoneFraction * 100).round();
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static int? _activeChildId;

  DatabaseHelper._init();

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String todayDateKey() {
    return formatDateKey(DateTime.now());
  }

  static String normalizeSubjectKey(String rawKey) {
    final cleaned = rawKey.trim().toLowerCase();
    if (cleaned == 'shapes' ||
        cleaned == 'colors' ||
        cleaned == 'shapes_colors' ||
        cleaned == 'shapes_and_colors') {
      return 'shapes_and_colors';
    }
    return cleaned.isEmpty ? 'general' : cleaned;
  }

  static String? _normalizeGrade(String? rawValue) {
    final v = (rawValue ?? '').trim().toLowerCase();
    if (v.isEmpty) return null;
    if (v.contains('kg') ||
        v.contains('kinder') ||
        v.contains('4') ||
        v.contains('5')) {
      return 'kg';
    }
    if (v.contains('pg') || v.contains('play') || v.contains('3')) {
      return 'pg';
    }
    return null;
  }

  static String? _detectModuleGrade(String moduleName, {String? sectionGrade}) {
    final explicit = _normalizeGrade(sectionGrade);
    if (explicit != null) return explicit;

    final m = moduleName.trim().toLowerCase();
    if (m.contains('kindergarten') || m.contains('_kg') || m.startsWith('kg_')) {
      return 'kg';
    }
    if (m.contains('playgroup') || m.contains('_pg') || m.startsWith('pg_')) {
      return 'pg';
    }
    return null;
  }

  Future<String?> _getChildGrade(Database db, int childId) async {
    final rows = await db.query(
      'children',
      columns: ['age', 'class_program'],
      where: 'id = ?',
      whereArgs: [childId],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final fromProgram = _normalizeGrade(row['class_program']?.toString());
    if (fromProgram != null) return fromProgram;

    final ageText = (row['age'] ?? '').toString();
    final ageNum = int.tryParse(RegExp(r'\d+').firstMatch(ageText)?.group(0) ?? '');
    if (ageNum != null) {
      return ageNum <= 3 ? 'pg' : 'kg';
    }
    return null;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('wonder_kids.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    String path;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      final Directory documentsDirectory = await getApplicationDocumentsDirectory();
      path = join(documentsDirectory.path, filePath);
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, filePath);
    }

    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createFeedbackAndSettingsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_feedback (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT,
        rating INTEGER NOT NULL DEFAULT 5,
        category TEXT NOT NULL DEFAULT 'General',
        message TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        synced_to_server INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        default_language TEXT NOT NULL DEFAULT 'EN',
        sound_enabled INTEGER NOT NULL DEFAULT 1,
        notifications_enabled INTEGER NOT NULL DEFAULT 1,
        large_text INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.insert(
      'app_settings',
      {
        'id': 1,
        'default_language': 'EN',
        'sound_enabled': 1,
        'notifications_enabled': 1,
        'large_text': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE parents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE children (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        age TEXT NOT NULL,
        class_program TEXT NOT NULL,
        language TEXT NOT NULL,
        FOREIGN KEY (parent_id) REFERENCES parents (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE user_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL DEFAULT 1,
        module_name TEXT NOT NULL DEFAULT 'general',
        subject_key TEXT NOT NULL DEFAULT 'general',
        progress_date TEXT NOT NULL DEFAULT '',
        stars_earned INTEGER NOT NULL DEFAULT 0,
        completed_lessons INTEGER NOT NULL DEFAULT 0,
        total_lessons INTEGER NOT NULL DEFAULT 1,
        minutes_spent INTEGER NOT NULL DEFAULT 0,
        total_stars INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE app_session (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_child_id INTEGER
      )
    ''');

    await db.insert('app_session', {
      'id': 1,
      'active_child_id': null,
    });

    await _createFeedbackAndSettingsTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final cols = await db.rawQuery('PRAGMA table_info(user_progress)');
      final colNames = cols.map((c) => c['name']?.toString()).toSet();

      if (!colNames.contains('child_id')) {
        await db.execute(
          'ALTER TABLE user_progress ADD COLUMN child_id INTEGER NOT NULL DEFAULT 1',
        );
      }
      if (!colNames.contains('module_name')) {
        await db.execute(
          "ALTER TABLE user_progress ADD COLUMN module_name TEXT NOT NULL DEFAULT 'general'",
        );
      }
      if (!colNames.contains('subject_key')) {
        await db.execute(
          "ALTER TABLE user_progress ADD COLUMN subject_key TEXT NOT NULL DEFAULT 'general'",
        );
      }
      if (!colNames.contains('stars_earned')) {
        await db.execute(
          'ALTER TABLE user_progress ADD COLUMN stars_earned INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!colNames.contains('completed_lessons')) {
        await db.execute(
          'ALTER TABLE user_progress ADD COLUMN completed_lessons INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!colNames.contains('total_lessons')) {
        await db.execute(
          'ALTER TABLE user_progress ADD COLUMN total_lessons INTEGER NOT NULL DEFAULT 1',
        );
      }
      if (!colNames.contains('minutes_spent')) {
        await db.execute(
          'ALTER TABLE user_progress ADD COLUMN minutes_spent INTEGER NOT NULL DEFAULT 0',
        );
      }
    }

    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_session (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          active_child_id INTEGER
        )
      ''');
      await db.insert(
        'app_session',
        {'id': 1, 'active_child_id': null},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    if (oldVersion < 4) {
      final cols = await db.rawQuery('PRAGMA table_info(user_progress)');
      final colNames = cols.map((c) => c['name']?.toString()).toSet();
      if (!colNames.contains('progress_date')) {
        await db.execute(
          "ALTER TABLE user_progress ADD COLUMN progress_date TEXT NOT NULL DEFAULT ''",
        );
      }
      final today = todayDateKey();
      await db.rawUpdate(
        "UPDATE user_progress SET progress_date = ? WHERE progress_date IS NULL OR progress_date = ''",
        [today],
      );
    }

    if (oldVersion < 5) {
      await _createFeedbackAndSettingsTables(db);
    }
  }

  Future<bool> verifyParentCredentials(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) return false;
    final storedPassword = await getPasswordByEmail(normalizedEmail);
    if (storedPassword == null) return false;
    return storedPassword == password;
  }

  Future<int> saveFeedbackOffline({
    String? userEmail,
    required int rating,
    required String category,
    required String message,
    DateTime? createdAt,
    bool syncedToServer = false,
  }) async {
    final db = await database;
    return await db.insert('user_feedback', {
      'user_email': userEmail?.trim().toLowerCase(),
      'rating': rating.clamp(1, 5),
      'category': category.trim().isEmpty ? 'General' : category.trim(),
      'message': message.trim(),
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      'synced_to_server': syncedToServer ? 1 : 0,
    });
  }

  Future<List> getAllFeedbacks() async {
    final db = await database;
    return await db.query(
      'user_feedback',
      orderBy: 'id DESC',
    );
  }

  Future<int> markFeedbackSynced(int feedbackId) async {
    final db = await database;
    return await db.update(
      'user_feedback',
      {'synced_to_server': 1},
      where: 'id = ?',
      whereArgs: [feedbackId],
    );
  }

  Future getAppSettings() async {
    final db = await database;
    final rows = await db.query('app_settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      return {
        'default_language': 'EN',
        'sound_enabled': true,
        'notifications_enabled': true,
        'large_text': false,
      };
    }
    final r = rows.first;
    return {
      'default_language': (r['default_language'] ?? 'EN').toString(),
      'sound_enabled': ((r['sound_enabled'] as int?) ?? 1) == 1,
      'notifications_enabled': ((r['notifications_enabled'] as int?) ?? 1) == 1,
      'large_text': ((r['large_text'] as int?) ?? 0) == 1,
    };
  }

  Future<void> saveAppSettings({
    String? defaultLanguage,
    bool? soundEnabled,
    bool? notificationsEnabled,
    bool? largeText,
  }) async {
    final db = await database;
    final current = await getAppSettings();
    await db.insert(
      'app_settings',
      {
        'id': 1,
        'default_language':
            (defaultLanguage ?? current['default_language']).toString(),
        'sound_enabled':
            (soundEnabled ?? current['sound_enabled']) == true ? 1 : 0,
        'notifications_enabled':
            (notificationsEnabled ?? current['notifications_enabled']) == true
                ? 1
                : 0,
        'large_text': (largeText ?? current['large_text']) == true ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setActiveChildId(int childId) async {
    _activeChildId = childId;
    final db = await database;
    await db.insert(
      'app_session',
      {'id': 1, 'active_child_id': childId},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int?> getActiveChildId() async {
    if (_activeChildId != null) return _activeChildId;
    final db = await database;
    final rows = await db.query('app_session', where: 'id = 1');
    if (rows.isNotEmpty && rows.first['active_child_id'] != null) {
      _activeChildId = rows.first['active_child_id'] as int;
      return _activeChildId;
    }
    final children = await db.query('children', orderBy: 'id DESC', limit: 1);
    if (children.isNotEmpty) {
      _activeChildId = children.first['id'] as int;
      return _activeChildId;
    }
    return null;
  }

  Future<ChildProfile?> getActiveChildProfile() async {
    final activeId = await getActiveChildId();
    if (activeId == null) return null;
    final db = await database;
    final rows = await db.query('children', where: 'id = ?', whereArgs: [activeId]);
    if (rows.isNotEmpty) {
      return ChildProfile.fromMap(rows.first);
    }
    return null;
  }

  Future<int> resolveTargetChildId(int? providedChildId) async {
    if (providedChildId != null && providedChildId > 0) {
      await setActiveChildId(providedChildId);
      return providedChildId;
    }
    final activeId = await getActiveChildId();
    if (activeId != null && activeId > 0) {
      return activeId;
    }
    final children = await getChildrenList();
    if (children.isNotEmpty) {
      await setActiveChildId(children.last.id);
      return children.last.id;
    }
    return 1;
  }

  Future<int> registerParentAndChild({
    required String email,
    required String password,
    required String childName,
    required String age,
    required String classProgram,
    required String language,
  }) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();

    final existingParents = await db.query(
      'parents',
      where: 'LOWER(email) = ?',
      whereArgs: [normalizedEmail],
    );

    int parentId;

    if (existingParents.isNotEmpty) {
      parentId = existingParents.first['id'] as int;
    } else {
      parentId = await db.insert('parents', {
        'email': normalizedEmail,
        'password': password,
      });
    }

    final int childId = await db.insert('children', {
      'parent_id': parentId,
      'name': childName.trim(),
      'age': age.trim(),
      'class_program': classProgram.trim(),
      'language': language.trim(),
    });

    await setActiveChildId(childId);
    return childId;
  }

  Future<List> getChildrenForParent(String email) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT children.* FROM children
      INNER JOIN parents ON children.parent_id = parents.id
      WHERE LOWER(parents.email) = ?
      ORDER BY children.id ASC
    ''', [email.trim().toLowerCase()]);
  }

  Future<String?> getPasswordByEmail(String email) async {
    final db = await database;
    final result = await db.query(
      'parents',
      columns: ['password'],
      where: 'LOWER(email) = ?',
      whereArgs: [email.trim().toLowerCase()],
    );

    if (result.isNotEmpty) {
      return result.first['password'] as String;
    }
    return null;
  }

  Future<int> deleteChild(int childId) async {
    final db = await database;
    await db.delete(
      'user_progress',
      where: 'child_id = ?',
      whereArgs: [childId],
    );
    final deleted = await db.delete(
      'children',
      where: 'id = ?',
      whereArgs: [childId],
    );
    if (_activeChildId == childId) {
      _activeChildId = null;
      final remaining = await getChildrenList();
      if (remaining.isNotEmpty) {
        await setActiveChildId(remaining.last.id);
      } else {
        await db.update('app_session', {'active_child_id': null}, where: 'id = 1');
      }
    }
    return deleted;
  }

  Future<int> getStars({int? childId, String? date}) async {
    final targetId = await resolveTargetChildId(childId);
    final report = await getReportForChild(targetId, date: date);
    return report.totalStars;
  }

  Future<void> updateStars(int stars, {int? childId, String? date}) async {
    final targetId = await resolveTargetChildId(childId);
    final targetDate = (date != null && date.trim().isNotEmpty)
        ? date.trim()
        : todayDateKey();
    final db = await database;
    final existing = await db.query(
      'user_progress',
      where: 'child_id = ? AND module_name = ? AND progress_date = ?',
      whereArgs: [targetId, 'stars_sync', targetDate],
    );
    if (existing.isEmpty) {
      await db.insert('user_progress', {
        'child_id': targetId,
        'module_name': 'stars_sync',
        'subject_key': 'general',
        'progress_date': targetDate,
        'stars_earned': stars,
        'completed_lessons': 0,
        'total_lessons': 1,
        'minutes_spent': 0,
        'total_stars': stars,
      });
    } else {
      await db.update(
        'user_progress',
        {'stars_earned': stars, 'total_stars': stars},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
  }

  Future<List<ChildProfile>> getChildrenList({String? parentEmail}) async {
    final db = await database;
    if (parentEmail != null && parentEmail.trim().isNotEmpty) {
      final rows = await db.rawQuery('''
        SELECT children.* FROM children
        INNER JOIN parents ON children.parent_id = parents.id
        WHERE LOWER(parents.email) = ?
        ORDER BY children.id ASC
      ''', [parentEmail.trim().toLowerCase()]);
      return rows.map((r) => ChildProfile.fromMap(r)).toList();
    }
    final rows = await db.query('children', orderBy: 'id ASC');
    return rows.map((r) => ChildProfile.fromMap(r)).toList();
  }

  Future<int> addChildProfile({
    int parentId = 1,
    required String name,
    String age = '3',
    String classProgram = 'PG',
    String language = 'en',
  }) async {
    final db = await database;
    final newChildId = await db.insert('children', {
      'parent_id': parentId,
      'name': name.trim(),
      'age': age.trim(),
      'class_program': classProgram.trim(),
      'language': language.trim(),
    });
    await setActiveChildId(newChildId);
    return newChildId;
  }

  Future<int> saveChildProgress({
    int? childId,
    required String moduleName,
    required String subjectKey,
    required int starsEarned,
    int completedLessons = 1,
    int totalLessons = 1,
    int minutesSpent = 1,
    String? progressDate,
    String? sectionGrade,
  }) async {
    final targetChildId = await resolveTargetChildId(childId);
    final db = await database;

    final childGrade = await _getChildGrade(db, targetChildId);
    final moduleGrade =
        _detectModuleGrade(moduleName, sectionGrade: sectionGrade);

    if (childGrade != null &&
        moduleGrade != null &&
        childGrade != moduleGrade) {
      return 0;
    }

    final targetDate = (progressDate != null && progressDate.trim().isNotEmpty)
        ? progressDate.trim()
        : todayDateKey();
    final normalizedSubject = normalizeSubjectKey(subjectKey);
    final safeTotal = totalLessons > 0 ? totalLessons : 1;
    final safeDone = completedLessons < 0 ? 0 : completedLessons;
    final safeStars = starsEarned < 0 ? 0 : starsEarned;
    final safeMins = minutesSpent < 0 ? 0 : minutesSpent;

    final existing = await db.query(
      'user_progress',
      where:
          'child_id = ? AND module_name = ? AND subject_key = ? AND progress_date = ?',
      whereArgs: [targetChildId, moduleName, normalizedSubject, targetDate],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final row = existing.first;
      final id = row['id'] as int;
      final prevStars = (row['stars_earned'] as int?) ?? 0;
      final prevDone = (row['completed_lessons'] as int?) ?? 0;
      final prevMins = (row['minutes_spent'] as int?) ?? 0;

      final nextStars = safeStars > prevStars ? safeStars : prevStars;
      final nextDone = safeDone > prevDone ? safeDone : prevDone;
      final nextMins = safeMins > prevMins ? safeMins : prevMins;

      await db.update(
        'user_progress',
        {
          'stars_earned': nextStars,
          'completed_lessons': nextDone,
          'total_lessons': safeTotal,
          'minutes_spent': nextMins,
          'total_stars': nextStars,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }

    return await db.insert('user_progress', {
      'child_id': targetChildId,
      'module_name': moduleName,
      'subject_key': normalizedSubject,
      'progress_date': targetDate,
      'stars_earned': safeStars,
      'completed_lessons': safeDone,
      'total_lessons': safeTotal,
      'minutes_spent': safeMins,
      'total_stars': safeStars,
    });
  }

  Future<List<String>> getAvailableProgressDates(int childId) async {
    final db = await database;
    final today = todayDateKey();
    final rows = await db.rawQuery('''
      SELECT DISTINCT progress_date
      FROM user_progress
      WHERE child_id = ? AND progress_date IS NOT NULL AND progress_date != ''
      ORDER BY progress_date DESC
    ''', [childId]);

    final dates = <String>[today];
    for (final r in rows) {
      final d = (r['progress_date'] ?? '').toString().trim();
      if (d.isNotEmpty && !dates.contains(d)) {
        dates.add(d);
      }
    }
    return dates;
  }

  Future<ChildReportData> getReportForChild(
    int childId, {
    String? date,
    int totalCurriculumModules = 22,
  }) async {
    final db = await database;
    final targetDate = (date != null && date.trim().isNotEmpty)
        ? date.trim()
        : todayDateKey();

    final rows = await db.rawQuery('''
      SELECT *
      FROM user_progress
      WHERE child_id = ?
        AND (progress_date = ? OR (progress_date = '' AND ? = ?))
    ''', [childId, targetDate, targetDate, todayDateKey()]);

    int totalStars = 0;
    int totalMinutes = 0;
    final clearedModules = <String>{};
    final grouped = <String, List>{};

    for (final row in rows) {
      final stars = (row['stars_earned'] as int?) ?? 0;
      final mins = (row['minutes_spent'] as int?) ?? 0;
      final done = (row['completed_lessons'] as int?) ?? 0;
      final modName = (row['module_name'] ?? '').toString();
      final subjKey = normalizeSubjectKey((row['subject_key'] ?? 'general').toString());

      totalStars += stars;
      totalMinutes += mins;
      if (done > 0 && modName.isNotEmpty && modName != 'stars_sync') {
        clearedModules.add('$subjKey::$modName');
      }
      grouped.putIfAbsent(subjKey, () => []).add(row);
    }

    final int badgesWon = totalStars ~/ 10;
    final bySubject = <String, SubjectMasterySummary>{};

    grouped.forEach((subjKey, subjRows) {
      int sStars = 0;
      int sDone = 0;
      int maxDenominator = 1;
      int sMins = 0;

      for (final r in subjRows) {
        sStars += (r['stars_earned'] as int?) ?? 0;
        final doneVal = (r['completed_lessons'] as int?) ?? 0;
        final totalVal = (r['total_lessons'] as int?) ?? 1;

        sDone += doneVal;
        if (totalVal > maxDenominator) {
          maxDenominator = totalVal;
        }
        sMins += (r['minutes_spent'] as int?) ?? 0;
      }

      final effectiveTotal = sDone > maxDenominator ? sDone : maxDenominator;
      final effectiveDone = sDone.clamp(0, effectiveTotal);

      bySubject[subjKey] = SubjectMasterySummary(
        subjectKey: subjKey,
        totalStars: sStars,
        completedLessons: effectiveDone,
        totalLessons: effectiveTotal,
        minutesSpent: sMins,
      );
    });

    return ChildReportData(
      reportDate: targetDate,
      totalStars: totalStars,
      badgesWon: badgesWon,
      totalMinutes: totalMinutes,
      modulesCleared: clearedModules.length,
      totalModules: totalCurriculumModules,
      bySubject: bySubject,
    );
  }
}