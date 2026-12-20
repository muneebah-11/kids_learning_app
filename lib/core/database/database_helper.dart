import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../services/admin_content_sync.dart';

class ChildProfile {
  final int id;
  final int parentId;
  final String parentEmail;
  final String name;
  final String age;
  final String classProgram;
  final String language;

  const ChildProfile({
    required this.id,
    this.parentId = 1,
    this.parentEmail = '',
    required this.name,
    this.age = '3',
    required this.classProgram,
    this.language = 'en',
  });

  String get ageGroup => classProgram;

  factory ChildProfile.fromMap(Map<String, dynamic> map) {
    return ChildProfile(
      id: (map['id'] as int?) ?? 0,
      parentId: (map['parent_id'] as int?) ?? 1,
      parentEmail: (map['parent_email'] ?? map['email'] ?? '').toString().trim(),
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
  static String? _activeParentEmail;

  DatabaseHelper._init();

  static const Map<String, dynamic> _defaultAppSettings = {
    'default_language': 'EN',
    'sound_enabled': true,
    'notifications_enabled': true,
    'large_text': false,
  };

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
    if (cleaned == 'math' || cleaned == 'maths' || cleaned.contains('counting')) {
      return 'math';
    }
    if (cleaned.contains('urdu') || cleaned.contains('haroof')) {
      return 'urdu';
    }
    if (cleaned.contains('islamic') ||
        cleaned.contains('dua') ||
        cleaned.contains('kalma') ||
        cleaned.contains('surah') ||
        cleaned.contains('namaz')) {
      return 'islamic';
    }
    return cleaned.isEmpty ? 'general' : cleaned;
  }

  static String normalizeSectionStage(String? rawStage, {String? fallbackAge}) {
    final combined = '${rawStage ?? ''} ${fallbackAge ?? ''}'.trim().toLowerCase();
    if (combined.contains('kg') ||
        combined.contains('kinder') ||
        combined.contains('4-5') ||
        combined.contains('4 to 5') ||
        RegExp(r'\b(4|5)\b').hasMatch(combined)) {
      return 'kg';
    }
    if (combined.contains('pg') ||
        combined.contains('play') ||
        combined.contains('3-4') ||
        combined.contains('3 to 4') ||
        RegExp(r'\b(2|3)\b').hasMatch(combined)) {
      return 'pg';
    }
    return 'pg';
  }

  Future<String> getChildSectionStage(int childId) async {
    final db = await database;
    final rows = await db.query(
      'children',
      columns: ['age', 'class_program'],
      where: 'id = ?',
      whereArgs: [childId],
      limit: 1,
    );
    if (rows.isEmpty) return 'pg';
    final row = rows.first;
    return normalizeSectionStage(
      row['class_program']?.toString(),
      fallbackAge: row['age']?.toString(),
    );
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
      version: 8,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await _ensureCoreTables(db);
        await _ensureChildrenEmailColumn(db);
        await _ensureAppSessionEmailColumn(db);
        await _ensureUserProgressColumns(db);
        await _createFeedbackAndSettingsTables(db);
      },
    );
  }

  Future<void> _ensureCoreTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS parents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS children (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER NOT NULL,
        parent_email TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        age TEXT NOT NULL,
        class_program TEXT NOT NULL,
        language TEXT NOT NULL,
        FOREIGN KEY (parent_id) REFERENCES parents (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_progress (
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
      CREATE TABLE IF NOT EXISTS app_session (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_child_id INTEGER,
        active_parent_email TEXT
      )
    ''');

    await db.insert(
      'app_session',
      {'id': 1, 'active_child_id': null, 'active_parent_email': null},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> _ensureChildrenEmailColumn(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(children)');
    final colNames = cols.map((c) => c['name']?.toString()).toSet();
    if (!colNames.contains('parent_email')) {
      await db.execute(
        "ALTER TABLE children ADD COLUMN parent_email TEXT NOT NULL DEFAULT ''",
      );
    }
    await db.rawUpdate('''
      UPDATE children
      SET parent_email = LOWER(TRIM((
        SELECT email FROM parents WHERE parents.id = children.parent_id LIMIT 1
      )))
      WHERE (parent_email IS NULL OR TRIM(parent_email) = '')
        AND parent_id IS NOT NULL
    ''');
  }

  Future<void> _ensureAppSessionEmailColumn(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(app_session)');
    final colNames = cols.map((c) => c['name']?.toString()).toSet();
    if (!colNames.contains('active_parent_email')) {
      await db.execute(
        'ALTER TABLE app_session ADD COLUMN active_parent_email TEXT',
      );
    }
  }

  Future<void> _ensureUserProgressColumns(Database db) async {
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
    if (!colNames.contains('progress_date')) {
      await db.execute(
        "ALTER TABLE user_progress ADD COLUMN progress_date TEXT NOT NULL DEFAULT ''",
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
    if (!colNames.contains('total_stars')) {
      await db.execute(
        'ALTER TABLE user_progress ADD COLUMN total_stars INTEGER',
      );
    }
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
    await _ensureCoreTables(db);
    await _createFeedbackAndSettingsTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _ensureCoreTables(db);
    if (oldVersion < 2) {
      await _ensureUserProgressColumns(db);
    }

    if (oldVersion < 3) {
      await db.insert(
        'app_session',
        {'id': 1, 'active_child_id': null, 'active_parent_email': null},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    if (oldVersion < 4) {
      await _ensureUserProgressColumns(db);
      final today = todayDateKey();
      await db.rawUpdate(
        "UPDATE user_progress SET progress_date = ? WHERE progress_date IS NULL OR progress_date = ''",
        [today],
      );
    }

    if (oldVersion < 5) {
      await _createFeedbackAndSettingsTables(db);
    }

    if (oldVersion < 6) {
      await _ensureUserProgressColumns(db);
      await _createFeedbackAndSettingsTables(db);
      final today = todayDateKey();
      await db.rawUpdate(
        "UPDATE user_progress SET progress_date = ? WHERE progress_date IS NULL OR progress_date = ''",
        [today],
      );
    }

    if (oldVersion < 7) {
      await _ensureCoreTables(db);
      await _ensureUserProgressColumns(db);
      await _createFeedbackAndSettingsTables(db);
    }

    if (oldVersion < 8) {
      await _ensureChildrenEmailColumn(db);
      await _ensureAppSessionEmailColumn(db);
    }
  }

  Future<void> setActiveParentEmail(String email) async {
    final cleaned = email.trim().toLowerCase();
    _activeParentEmail = cleaned.isEmpty ? null : cleaned;
    final db = await database;
    await _ensureAppSessionEmailColumn(db);
    final existing = await db.query('app_session', where: 'id = 1', limit: 1);
    if (existing.isEmpty) {
      await db.insert('app_session', {
        'id': 1,
        'active_child_id': _activeChildId,
        'active_parent_email': _activeParentEmail,
      });
    } else {
      await db.update(
        'app_session',
        {'active_parent_email': _activeParentEmail},
        where: 'id = 1',
      );
    }
  }

  Future<String?> getActiveParentEmail() async {
    if (_activeParentEmail != null && _activeParentEmail!.isNotEmpty) {
      return _activeParentEmail;
    }
    final db = await database;
    await _ensureAppSessionEmailColumn(db);

    final sessionRows = await db.query(
      'app_session',
      columns: ['active_parent_email'],
      where: 'id = 1',
      limit: 1,
    );
    if (sessionRows.isNotEmpty) {
      final saved = (sessionRows.first['active_parent_email'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (saved.isNotEmpty) {
        _activeParentEmail = saved;
        return saved;
      }
    }

    final rows = await db.rawQuery('''
      SELECT parents.email
      FROM children
      INNER JOIN parents ON children.parent_id = parents.id
      ORDER BY children.id DESC
      LIMIT 1
    ''');
    if (rows.isNotEmpty) {
      final email = (rows.first['email'] ?? '').toString().trim().toLowerCase();
      if (email.isNotEmpty) {
        _activeParentEmail = email;
        return email;
      }
    }
    return null;
  }

  Future getParentByEmail(String email) async {
    final db = await database;
    await _ensureCoreTables(db);
    final rows = await db.query(
      'parents',
      where: 'LOWER(TRIM(email)) = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(rows.first);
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
    await _createFeedbackAndSettingsTables(db);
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
    await _createFeedbackAndSettingsTables(db);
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
    try {
      final db = await database;
      await _createFeedbackAndSettingsTables(db);
      final rows = await db.query('app_settings', where: 'id = 1', limit: 1);
      if (rows.isEmpty) {
        return Map<String, dynamic>.from(_defaultAppSettings);
      }
      final r = rows.first;
      return {
        'default_language': (r['default_language'] ?? 'EN').toString(),
        'sound_enabled': ((r['sound_enabled'] as int?) ?? 1) == 1,
        'notifications_enabled': ((r['notifications_enabled'] as int?) ?? 1) == 1,
        'large_text': ((r['large_text'] as int?) ?? 0) == 1,
      };
    } catch (e) {
      debugPrint('DatabaseHelper getAppSettings fallback: $e');
      return Map<String, dynamic>.from(_defaultAppSettings);
    }
  }

  Future<void> saveAppSettings({
    String? defaultLanguage,
    bool? soundEnabled,
    bool? notificationsEnabled,
    bool? largeText,
  }) async {
    final current = await getAppSettings();
    try {
      final db = await database;
      await _createFeedbackAndSettingsTables(db);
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
    } catch (e) {
      debugPrint('DatabaseHelper saveAppSettings failed: $e');
    }
  }

  Future<void> setActiveChildId(int childId) async {
    _activeChildId = childId;
    final db = await database;
    await _ensureAppSessionEmailColumn(db);
    final existing = await db.query('app_session', where: 'id = 1', limit: 1);
    if (existing.isEmpty) {
      await db.insert('app_session', {
        'id': 1,
        'active_child_id': childId,
        'active_parent_email': _activeParentEmail,
      });
    } else {
      await db.update(
        'app_session',
        {'active_child_id': childId},
        where: 'id = 1',
      );
    }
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
    final rows = await db.rawQuery('''
      SELECT children.*, COALESCE(NULLIF(TRIM(children.parent_email), ''), parents.email) AS parent_email
      FROM children
      LEFT JOIN parents ON children.parent_id = parents.id
      WHERE children.id = ?
      LIMIT 1
    ''', [activeId]);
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
    await _ensureCoreTables(db);
    await _ensureChildrenEmailColumn(db);
    final normalizedEmail = email.trim().toLowerCase();

    final existingParents = await db.query(
      'parents',
      where: 'LOWER(TRIM(email)) = ?',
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
      'parent_email': normalizedEmail,
      'name': childName.trim(),
      'age': age.trim(),
      'class_program': classProgram.trim(),
      'language': language.trim(),
    });

    await setActiveParentEmail(normalizedEmail);
    await setActiveChildId(childId);
    return childId;
  }

  Future<List> getChildrenForParent(String email) async {
    final db = await database;
    await _ensureChildrenEmailColumn(db);
    final normalized = email.trim().toLowerCase();
    final rows = await db.rawQuery('''
      SELECT children.*, COALESCE(NULLIF(TRIM(children.parent_email), ''), parents.email) AS parent_email
      FROM children
      LEFT JOIN parents ON children.parent_id = parents.id
      WHERE LOWER(TRIM(COALESCE(NULLIF(children.parent_email, ''), parents.email))) = ?
      ORDER BY children.id ASC
    ''', [normalized]);
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<List> getAllChildren() async {
    final db = await database;
    await _ensureChildrenEmailColumn(db);
    final rows = await db.rawQuery('''
      SELECT children.*, COALESCE(NULLIF(TRIM(children.parent_email), ''), parents.email) AS parent_email
      FROM children
      LEFT JOIN parents ON children.parent_id = parents.id
      ORDER BY children.id ASC
    ''');
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<String?> getPasswordByEmail(String email) async {
    final db = await database;
    await _ensureCoreTables(db);
    final result = await db.query(
      'parents',
      columns: ['password'],
      where: 'LOWER(TRIM(email)) = ?',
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

  Future<int> deleteChildByName(String name, String email) async {
    final db = await database;
    await _ensureChildrenEmailColumn(db);
    final cleanName = name.trim().toLowerCase();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) return 0;

    List targets;
    if (cleanEmail.isNotEmpty) {
      targets = await db.rawQuery('''
        SELECT children.id
        FROM children
        LEFT JOIN parents ON children.parent_id = parents.id
        WHERE LOWER(TRIM(children.name)) = ?
          AND LOWER(TRIM(COALESCE(NULLIF(children.parent_email, ''), parents.email))) = ?
      ''', [cleanName, cleanEmail]);
    } else {
      targets = await db.query(
        'children',
        columns: ['id'],
        where: 'LOWER(TRIM(name)) = ?',
        whereArgs: [cleanName],
      );
    }

    int totalDeleted = 0;
    for (final row in targets) {
      final id = row['id'] as int?;
      if (id != null && id > 0) {
        totalDeleted += await deleteChild(id);
      }
    }
    return totalDeleted;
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
    await _ensureUserProgressColumns(db);
    final safeStars = stars < 0 ? 0 : stars;

    final existing = await db.query(
      'user_progress',
      where: 'child_id = ? AND module_name = ? AND progress_date = ?',
      whereArgs: [targetId, 'stars_sync', targetDate],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert('user_progress', {
        'child_id': targetId,
        'module_name': 'stars_sync',
        'subject_key': 'general',
        'progress_date': targetDate,
        'stars_earned': 0,
        'completed_lessons': 0,
        'total_lessons': 1,
        'minutes_spent': 0,
        'total_stars': safeStars,
      });
    } else {
      await db.update(
        'user_progress',
        {'stars_earned': 0, 'total_stars': safeStars},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
  }

  Future<List<ChildProfile>> getChildrenList({String? parentEmail}) async {
    final db = await database;
    await _ensureChildrenEmailColumn(db);
    if (parentEmail != null && parentEmail.trim().isNotEmpty) {
      final rows = await db.rawQuery('''
        SELECT children.*, COALESCE(NULLIF(TRIM(children.parent_email), ''), parents.email) AS parent_email
        FROM children
        LEFT JOIN parents ON children.parent_id = parents.id
        WHERE LOWER(TRIM(COALESCE(NULLIF(children.parent_email, ''), parents.email))) = ?
        ORDER BY children.id ASC
      ''', [parentEmail.trim().toLowerCase()]);
      return rows.map((r) => ChildProfile.fromMap(r)).toList();
    }
    final rows = await db.rawQuery('''
      SELECT children.*, COALESCE(NULLIF(TRIM(children.parent_email), ''), parents.email) AS parent_email
      FROM children
      LEFT JOIN parents ON children.parent_id = parents.id
      ORDER BY children.id ASC
    ''');
    return rows.map((r) => ChildProfile.fromMap(r)).toList();
  }

  Future<int> addChildProfile({
    int parentId = 1,
    String? parentEmail,
    required String name,
    String age = '3',
    String classProgram = 'PG',
    String language = 'en',
  }) async {
    final db = await database;
    await _ensureChildrenEmailColumn(db);
    String resolvedEmail = (parentEmail ?? '').trim().toLowerCase();
    if (resolvedEmail.isEmpty) {
      final pRows = await db.query(
        'parents',
        columns: ['email'],
        where: 'id = ?',
        whereArgs: [parentId],
        limit: 1,
      );
      if (pRows.isNotEmpty) {
        resolvedEmail = (pRows.first['email'] ?? '').toString().trim().toLowerCase();
      }
    }
    final newChildId = await db.insert('children', {
      'parent_id': parentId,
      'parent_email': resolvedEmail,
      'name': name.trim(),
      'age': age.trim(),
      'class_program': classProgram.trim(),
      'language': language.trim(),
    });
    await setActiveChildId(newChildId);
    return newChildId;
  }

  Future<void> _mirrorProgressSafely({
    required int childId,
    required String moduleName,
    required String normalizedSubject,
    required int starsDelta,
    required int lessonsDelta,
    required String progressDate,
    String? sectionGrade,
  }) async {
    if (starsDelta <= 0 && lessonsDelta <= 0) return;

    try {
      final db = await database;
      final childRows = await db.query(
        'children',
        where: 'id = ?',
        whereArgs: [childId],
        limit: 1,
      );

      final childName = childRows.isNotEmpty
          ? (childRows.first['name'] ?? 'Child #$childId').toString().trim()
          : 'Child #$childId';
      final rawProgram = childRows.isNotEmpty
          ? (childRows.first['class_program'] ??
                  childRows.first['age'] ??
                  sectionGrade ??
                  '3-4')
              .toString()
              .trim()
          : (sectionGrade ?? '3-4');
      final ageGroupLabel =
          normalizeSectionStage(rawProgram, fallbackAge: rawProgram) == 'kg'
              ? '4-5 Years'
              : '3-4 Years';

      await AdminContentScan.instance.recordProgressAndSync(
        childId: childId,
        childName: childName.isEmpty ? 'Child #$childId' : childName,
        ageGroup: ageGroupLabel,
        moduleId: moduleName,
        itemId: '${moduleName}_$normalizedSubject',
        stars: starsDelta > 0 ? starsDelta : 0,
        subjectKey: normalizedSubject,
        subModule: moduleName,
        itemType: 'lesson',
        completedLessonsDelta: lessonsDelta > 0 ? lessonsDelta : 0,
      );
    } catch (e) {
      debugPrint('DatabaseHelper Firestore mirror skipped/failed: $e');
    }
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
    await _ensureUserProgressColumns(db);

    final childStage = await getChildSectionStage(targetChildId);
    final activityStage = sectionGrade != null && sectionGrade.trim().isNotEmpty
        ? normalizeSectionStage(sectionGrade)
        : null;
    final isStageMismatch = activityStage != null && activityStage != childStage;

    final targetDate = (progressDate != null && progressDate.trim().isNotEmpty)
        ? progressDate.trim()
        : todayDateKey();
    final normalizedSubject = normalizeSubjectKey(subjectKey);
    final safeTotal = totalLessons > 0 ? totalLessons : 1;
    final safeDone = isStageMismatch
        ? 0
        : (completedLessons < 0 ? 0 : completedLessons);
    final safeStars = isStageMismatch
        ? 0
        : (starsEarned < 0 ? 0 : starsEarned);
    final safeMins = minutesSpent < 0 ? 0 : minutesSpent;

    final existing = await db.query(
      'user_progress',
      where: 'child_id = ? AND module_name = ? AND subject_key = ?',
      whereArgs: [targetChildId, moduleName, normalizedSubject],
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

      final addedStars = nextStars > prevStars ? (nextStars - prevStars) : 0;
      final addedLessons = nextDone > prevDone ? (nextDone - prevDone) : 0;

      await db.update(
        'user_progress',
        {
          'progress_date': targetDate,
          'stars_earned': nextStars,
          'completed_lessons': nextDone,
          'total_lessons': safeTotal,
          'minutes_spent': nextMins,
          'total_stars': nextStars,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      if (!isStageMismatch) {
        unawaited(_mirrorProgressSafely(
          childId: targetChildId,
          moduleName: moduleName,
          normalizedSubject: normalizedSubject,
          starsDelta: addedStars,
          lessonsDelta: addedLessons,
          progressDate: targetDate,
          sectionGrade: childStage,
        ));
      }

      return id;
    }

    final insertedId = await db.insert('user_progress', {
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

    if (!isStageMismatch) {
      unawaited(_mirrorProgressSafely(
        childId: targetChildId,
        moduleName: moduleName,
        normalizedSubject: normalizedSubject,
        starsDelta: safeStars,
        lessonsDelta: safeDone,
        progressDate: targetDate,
        sectionGrade: childStage,
      ));
    }

    return insertedId;
  }

  Future<List<String>> getAvailableProgressDates(int childId) async {
    final db = await database;
    await _ensureUserProgressColumns(db);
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
    await _ensureUserProgressColumns(db);
    final requestedDate = (date != null && date.trim().isNotEmpty)
        ? date.trim()
        : '';

    List rows;
    if (requestedDate.isNotEmpty) {
      rows = await db.rawQuery('''
        SELECT *
        FROM user_progress
        WHERE child_id = ? AND progress_date = ?
      ''', [childId, requestedDate]);
    } else {
      rows = await db.rawQuery('''
        SELECT *
        FROM user_progress
        WHERE child_id = ?
      ''', [childId]);
    }

    int totalStars = 0;
    int totalMinutes = 0;
    final clearedModules = <String>{};
    final grouped = <String, List>{};

    for (final row in rows) {
      final modName = (row['module_name'] ?? '').toString();
      if (modName == 'stars_sync') continue;

      final stars = (row['stars_earned'] as int?) ?? 0;
      final mins = (row['minutes_spent'] as int?) ?? 0;
      final done = (row['completed_lessons'] as int?) ?? 0;
      final subjKey =
          normalizeSubjectKey((row['subject_key'] ?? 'general').toString());

      totalStars += stars;
      totalMinutes += mins;
      if (done > 0 && modName.isNotEmpty) {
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
      reportDate: requestedDate.isNotEmpty ? requestedDate : todayDateKey(),
      totalStars: totalStars,
      badgesWon: badgesWon,
      totalMinutes: totalMinutes,
      modulesCleared: clearedModules.length,
      totalModules: totalCurriculumModules,
      bySubject: bySubject,
    );
  }
}