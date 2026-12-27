import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../../../../services/admin_content_sync.dart';

class CountingDatabaseHelper {
  static final CountingDatabaseHelper instance =
      CountingDatabaseHelper._init();
  static Database? _database;

  CountingDatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('wonderkids_numbers.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE user_progress (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            activity_name TEXT NOT NULL,
            stars_earned INTEGER NOT NULL,
            timestamp TEXT NOT NULL
          )
        ''');
        await _createModuleProgressTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createModuleProgressTable(db);
        }
      },
    );
  }

  Future<void> _createModuleProgressTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS module_learning_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        module_key TEXT NOT NULL,
        sub_module TEXT NOT NULL,
        level_name TEXT NOT NULL,
        current_item INTEGER NOT NULL,
        total_items INTEGER NOT NULL,
        progress_percent INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertProgress(String activityName, int stars) async {
    final db = await instance.database;
    return await db.insert('user_progress', {
      'activity_name': activityName,
      'stars_earned': stars,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Future<void> saveCountingProgress({
    required String levelName,
    required int currentItem,
    required int totalItems,
    required int progressPercent,
  }) async {
    final db = await instance.database;
    await _createModuleProgressTable(db);
    await db.insert('module_learning_progress', {
      'module_key': 'counting_objects',
      'sub_module': 'Counting with Objects',
      'level_name': levelName,
      'current_item': currentItem,
      'total_items': totalItems,
      'progress_percent': progressPercent.clamp(0, 100),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}

String _normalizeCountingAgeGroup(dynamic rawAgeGroup, {required String fallbackLevel}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackLevel == 'KG' ? '4-5' : '3-4';
}

String _resolveCountingEmoji(String name, {String fallback = '✨'}) {
  final n = name.trim().toLowerCase();
  if (n.isEmpty) return fallback;
  const Map<String, String> map = {
    'apple': '🍎', 'apples': '🍎',
    'star': '⭐', 'stars': '⭐',
    'balloon': '🎈', 'balloons': '🎈',
    'berry': '🍓', 'berries': '🍓',
    'cat': '🐱', 'cats': '🐱',
    'dog': '🐶', 'dogs': '🐶',
    'car': '🚗', 'cars': '🚗',
    'bus': '🚌', 'buses': '🚌',
    'bird': '🐦', 'birds': '🐦',
    'fish': '🐟', 'fishes': '🐟',
    'flower': '🌸', 'flowers': '🌸',
    'heart': '❤️', 'hearts': '❤️',
  };
  for (final entry in map.entries) {
    if (n.contains(entry.key)) return entry.value;
  }
  return fallback;
}

String _toUrduDigits(int number) {
  const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return number
      .toString()
      .split('')
      .map((ch) => digits[int.tryParse(ch) ?? 0])
      .join();
}

class CountingObjectsScreen extends StatefulWidget {
  final int childId;
  final String childName;

  const CountingObjectsScreen({
    Key? key,
    this.childId = 1,
    this.childName = 'Child',
  }) : super(key: key);

  @override
  State<CountingObjectsScreen> createState() => _CountingObjectsScreenState();
}

class _CountingObjectsScreenState extends State<CountingObjectsScreen> {
  final FlutterTts flutterTts = FlutterTts();
  String currentLevel = 'PG';
  int currentNumber = 1;
  String currentTheme = 'apples';
  String currentLanguage = 'en';
  int tappedCount = 0;
  bool isAutoCounting = false;
  String? toastMessage;
  bool showToastFlag = false;
  int? _adminMaxOverridePG;
  int? _adminMaxOverrideKG;

  final List<String> urduNumerals = [
    "۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹", "۱۰",
    "۱۱", "۱۲", "۱۳", "۱۴", "۱۵", "۱۶", "۱۷", "۱۸", "۱۹", "۲۰"
  ];

  final List<String> numberNamesEn = [
    "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten",
    "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen", "Twenty"
  ];

  final List<String> numberNamesUr = [
    "صفر", "ایک", "دو", "تین", "چار", "پانچ", "چھ", "سات", "آٹھ", "نو", "دس",
    "گیارہ", "بارہ", "تیرہ", "چودہ", "پندرہ", "سولہ", "سترہ", "اٹھارہ", "انیس", "بیس"
  ];

  String _formatNumeral(int n) {
    if (currentLanguage != 'ur') return '$n';
    if (n >= 0 && n < urduNumerals.length) return urduNumerals[n];
    return _toUrduDigits(n);
  }

  String _formatNumberWord(int n) {
    if (currentLanguage == 'ur') {
      if (n >= 0 && n < numberNamesUr.length) return numberNamesUr[n];
      return _toUrduDigits(n);
    } else {
      if (n >= 0 && n < numberNamesEn.length) return numberNamesEn[n];
      return '$n';
    }
  }

  final Map<String, Map<String, String>> _baseThemeData = {
    'apples': {
      'emoji': '🍎',
      'en': 'Apple',
      'enPlural': 'Apples',
      'ur': 'سیب',
      'urPlural': 'سیب'
    },
    'stars': {
      'emoji': '⭐',
      'en': 'Star',
      'enPlural': 'Stars',
      'ur': 'ستارہ',
      'urPlural': 'ستارے'
    },
    'balloons': {
      'emoji': '🎈',
      'en': 'Balloon',
      'enPlural': 'Balloons',
      'ur': 'غبارہ',
      'urPlural': 'غبارے'
    },
    'berries': {
      'emoji': '🍓',
      'en': 'Berry',
      'enPlural': 'Berries',
      'ur': 'سٹرابیری',
      'urPlural': 'سٹرابیری'
    },
  };

  late Map<String, Map<String, String>> themeData;

  int get maxNumber {
    final override = currentLevel == 'PG' ? _adminMaxOverridePG : _adminMaxOverrideKG;
    if (override != null && override > 0) return override;
    return currentLevel == 'PG' ? 10 : 20;
  }

  String _getNumberWithItemText() {
    final th = themeData[currentTheme] ?? _baseThemeData['apples']!;
    final numWord = _formatNumberWord(currentNumber);
    if (currentLanguage == 'ur') {
      final itemWord = currentNumber == 1 ? th['ur']! : th['urPlural']!;
      return '$numWord $itemWord';
    } else {
      final itemWord = currentNumber == 1 ? th['en']! : th['enPlural']!;
      return '$numWord $itemWord';
    }
  }

  @override
  void initState() {
    super.initState();
    themeData = {
      for (final e in _baseThemeData.entries) e.key: Map<String, String>.from(e.value),
    };
    AdminContentScan.instance.syncRevision.addListener(_onSyncRevisionChanged);
    _initTts();
    _syncAdminCountingContent();
  }

  void _onSyncRevisionChanged() {
    if (!mounted || isAutoCounting) return;
    _syncAdminCountingContent();
  }

  Future<void> _syncAdminCountingContent() async {
    final levelSnapshot = currentLevel;
    final expectedAgeGroup = levelSnapshot == 'PG' ? '3-4' : '4-5';
    try {
      final rawItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'math',
        ageGroup: expectedAgeGroup,
        subModule: 'counting_objects',
        itemType: 'lesson',
        strictSubModule: false,
        strictItemType: false,
      );
      if (!mounted) return;

      final filteredItems = rawItems.where((item) {
        if (item.isDeleted) return false;
        final itemAge = _normalizeCountingAgeGroup(
          item.ageGroup,
          fallbackLevel: levelSnapshot,
        );
        return itemAge == expectedAgeGroup;
      }).toList();

      final nextThemes = {
        for (final e in _baseThemeData.entries)
          e.key: Map<String, String>.from(e.value),
      };

      int? maxOverride;

      for (final adminItem in filteredItems) {
        final rawKey = adminItem.id.trim().toLowerCase().replaceAll("'", '');
        final cleanedKey = rawKey
            .replaceFirst(RegExp(r'^(?:counting_|math_|pg_|kg_)+'), '')
            .trim();

        if (rawKey.contains('max_count')) {
          final parsedMax = int.tryParse(adminItem.correctAnswer.trim());
          if (parsedMax != null && parsedMax > 0 && parsedMax <= 200) {
            if (maxOverride == null || parsedMax > maxOverride) {
              maxOverride = parsedMax;
            }
          }
          continue;
        }

        final targetKey = nextThemes.containsKey(rawKey)
            ? rawKey
            : (nextThemes.containsKey(cleanedKey)
                ? cleanedKey
                : (cleanedKey.isNotEmpty ? cleanedKey : rawKey));
        if (targetKey.isEmpty) continue;

        final existing = nextThemes[targetKey];
        final enLabel = adminItem.questionEn.trim().isNotEmpty
            ? adminItem.questionEn.trim()
            : (existing?['en'] ?? targetKey);
        final urLabel = adminItem.questionUr.trim().isNotEmpty
            ? adminItem.questionUr.trim()
            : (existing?['ur'] ?? enLabel);
        final emoji = _resolveCountingEmoji(
          '$targetKey $enLabel',
          fallback: existing?['emoji'] ?? '✨',
        );

        nextThemes[targetKey] = {
          'emoji': emoji,
          'en': enLabel,
          'enPlural': enLabel.endsWith('s') ? enLabel : '${enLabel}s',
          'ur': urLabel,
          'urPlural': urLabel,
        };
      }

      if (!mounted) return;
      setState(() {
        themeData = nextThemes;
        if (levelSnapshot == 'PG') {
          _adminMaxOverridePG = maxOverride;
        } else {
          _adminMaxOverrideKG = maxOverride;
        }
        if (!themeData.containsKey(currentTheme)) {
          currentTheme = themeData.keys.first;
        }
        if (currentNumber > maxNumber) {
          currentNumber = maxNumber;
          tappedCount = 0;
        }
      });
    } catch (e) {
      debugPrint('CountingObjects admin sync error: $e');
    }
  }

  void _initTts() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.1);
    await flutterTts.setSpeechRate(0.4);
    await flutterTts.awaitSpeakCompletion(true);
  }

  Future<void> _saveProgressToDB(String activity, int stars) async {
    try {
      await CountingDatabaseHelper.instance.insertProgress(activity, stars);
      unawaited(
        AdminContentScan.instance
            .recordProgressAndSync(
          childId: widget.childId,
          childName: widget.childName,
          ageGroup: currentLevel == 'PG' ? '3-4' : '4-5',
          moduleId: 'math',
          itemId: 'counting_${currentLevel.toLowerCase()}_$currentNumber',
          stars: stars,
          subjectKey: 'math',
          subModule: 'counting_objects',
          itemType: 'lesson',
          completedLessonsDelta: 1,
        )
            .catchError((_) {}),
      );
    } catch (e) {}
  }

  Future<void> _recordCountingPercent(int completedStep) async {
    try {
      final int percent = ((completedStep / maxNumber) * 100).round();
      await CountingDatabaseHelper.instance.saveCountingProgress(
        levelName: currentLevel,
        currentItem: completedStep,
        totalItems: maxNumber,
        progressPercent: percent,
      );
    } catch (e) {}
  }

  void _showToast(String message) async {
    await flutterTts.speak(message);
    if (!mounted) return;
    setState(() {
      toastMessage = message;
      showToastFlag = true;
    });
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => showToastFlag = false);
    });
  }

  void _handleObjectTap(int index) {
    if (index > tappedCount + 1 || isAutoCounting) return;
    setState(() {
      tappedCount = index;
    });

    String spokenText = _formatNumberWord(index);
    _showToast(spokenText);

    if (tappedCount == currentNumber) {
      _saveProgressToDB('Counting Objects Task Completed', 1);
      _recordCountingPercent(currentNumber);
      _showToast(currentLanguage == 'ur' ? '🎉 شاباش!' : '🎉 Great!');
    }
  }

  void _startAutoCount() async {
    if (isAutoCounting) return;
    setState(() {
      isAutoCounting = true;
      tappedCount = 0;
    });

    for (int i = 1; i <= currentNumber; i++) {
      if (!mounted || !isAutoCounting) break;

      setState(() {
        tappedCount = i;
      });

      String spokenText = _formatNumberWord(i);

      setState(() {
        toastMessage = spokenText;
        showToastFlag = true;
      });

      await flutterTts.speak(spokenText);

      if (mounted) setState(() => showToastFlag = false);
      await Future.delayed(const Duration(milliseconds: 350));
    }

    if (mounted && isAutoCounting) {
      setState(() {
        isAutoCounting = false;
      });
      _saveProgressToDB('Counting Objects Task Completed', 1);
      _recordCountingPercent(currentNumber);
    }
  }

  void _resetCount() {
    if (isAutoCounting) return;
    setState(() {
      tappedCount = 0;
    });
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onSyncRevisionChanged);
    isAutoCounting = false;
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isUrdu = currentLanguage == 'ur';
    var th = themeData[currentTheme] ?? _baseThemeData['apples']!;

    return Scaffold(
      backgroundColor: const Color(0xFFEFECE6),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFFBF9F3),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
            ),
            child: Scaffold(
              backgroundColor: const Color(0xFFFBF9F3),
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(80),
                child: AppBar(
                  backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.9),
                  elevation: 0,
                  automaticallyImplyLeading: false,
                  flexibleSpace: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () {
                              if (!isAutoCounting) Navigator.maybePop(context);
                            },
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF0EEE8),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xFFBDC8D0),
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.arrow_back,
                                size: 20,
                                color: Color(0xFF1B1C19),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isUrdu
                                      ? 'اشیاء کے ساتھ گنتی 🍎'
                                      : 'Counting with Objects 🍎',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1B1C19),
                                  ),
                                ),
                                Text(
                                  isUrdu
                                      ? 'چھوئیں، گنیں اور سیکھیں!'
                                      : 'Touch, Count & Learn!',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF006689),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () {
                              if (!isAutoCounting) {
                                setState(() {
                                  currentLanguage =
                                      currentLanguage == 'en' ? 'ur' : 'en';
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFFBDC8D0),
                                    offset: Offset(0, 2),
                                  ),
                                ],
                                border: Border.all(
                                  color: const Color(0xFFBDC8D0)
                                      .withOpacity(0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.language,
                                    size: 15,
                                    color: Color(0xFF006689),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    currentLanguage == 'en'
                                        ? 'English ⇄ اردو'
                                        : 'اردو ⇄ English',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF006689),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              body: Directionality(
                textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F3EE),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      if (!isAutoCounting) {
                                        setState(() {
                                          currentLevel = 'PG';
                                          if (currentNumber > maxNumber) {
                                            currentNumber = maxNumber;
                                          }
                                          tappedCount = 0;
                                        });
                                        _syncAdminCountingContent();
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      decoration: BoxDecoration(
                                        color: currentLevel == 'PG'
                                            ? const Color(0xFFFFAA1D)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        isUrdu
                                            ? '🧸 پلے گروپ (۳-۴)'
                                            : '🧸 Play Group (3-4)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: currentLevel == 'PG'
                                              ? const Color(0xFF2A1800)
                                              : const Color(0xFF3E484F),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      if (!isAutoCounting) {
                                        setState(() {
                                          currentLevel = 'KG';
                                          if (currentNumber > maxNumber) {
                                            currentNumber = maxNumber;
                                          }
                                          tappedCount = 0;
                                        });
                                        _syncAdminCountingContent();
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      decoration: BoxDecoration(
                                        color: currentLevel == 'KG'
                                            ? const Color(0xFFFFAA1D)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        isUrdu
                                            ? '🎒 کنڈرگارٹن (۴-۵)'
                                            : '🎒 Kinder (4-5)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: currentLevel == 'KG'
                                              ? const Color(0xFF2A1800)
                                              : const Color(0xFF3E484F),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1440352C),
                                  offset: Offset(0, 8),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFC2E8FF),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: Text(
                                            _formatNumeral(currentNumber),
                                            style: const TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 30,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF003F57),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _formatNumberWord(currentNumber),
                                              style: const TextStyle(
                                                fontFamily: 'Rubik',
                                                fontSize: 20,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF845400),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              isUrdu
                                                  ? 'نمبر ${_formatNumeral(currentNumber)} از ${_formatNumeral(maxNumber)}'
                                                  : 'Item $currentNumber of $maxNumber',
                                              style: const TextStyle(
                                                fontFamily: 'Rubik',
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFF006689),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFFFAA1D),
                                        foregroundColor: const Color(0xFF2A1800),
                                        elevation: 2,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      onPressed: () =>
                                          _showToast(_getNumberWithItemText()),
                                      icon: const Icon(
                                        Icons.record_voice_over,
                                        size: 18,
                                      ),
                                      label: Text(
                                        isUrdu ? 'سنیں' : 'Hear',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F3EE),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: themeData.entries.map((entry) {
                                        final key = entry.key;
                                        final val = entry.value;
                                        final enLabel = '${val['emoji'] ?? '✨'} ${val['enPlural'] ?? val['en'] ?? key}';
                                        final urLabel = '${val['emoji'] ?? '✨'} ${val['urPlural'] ?? val['ur'] ?? key}';
                                        return _buildThemeTab(key, enLabel, urLabel);
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1440352C),
                                  offset: Offset(0, 8),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      isUrdu
                                          ? 'ترتیب سے چھوئیں:'
                                          : 'Tap in order:',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF3E484F),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF73FDA3)
                                            .withOpacity(0.4),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        isUrdu
                                            ? '${_formatNumeral(tappedCount)} از ${_formatNumeral(currentNumber)} گن لیے'
                                            : '$tappedCount of $currentNumber tapped',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF00522A),
                                        ),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: _resetCount,
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: Text(
                                        isUrdu ? 'دوبارہ' : 'Restart',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  alignment: WrapAlignment.center,
                                  children: List.generate(currentNumber, (index) {
                                    int itemNum = index + 1;
                                    bool isTapped = itemNum <= tappedCount;
                                    return InkWell(
                                      onTap: () => _handleObjectTap(itemNum),
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          color: isTapped
                                              ? const Color(0xFF73FDA3)
                                                  .withOpacity(0.3)
                                              : const Color(0xFFF5F3EE),
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          border: Border.all(
                                            color: isTapped
                                                ? const Color(0xFF006D39)
                                                : Colors.transparent,
                                            width: 2,
                                          ),
                                        ),
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Text(
                                              th['emoji']!,
                                              style:
                                                  const TextStyle(fontSize: 32),
                                            ),
                                            Positioned(
                                              top: 4,
                                              right: 4,
                                              child: Container(
                                                width: 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  color: isTapped
                                                      ? const Color(0xFF006D39)
                                                      : const Color(0xFFFFAA1D),
                                                  shape: BoxShape.circle,
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  _formatNumeral(itemNum),
                                                  style: const TextStyle(
                                                    fontFamily: 'Rubik',
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1440352C),
                                  offset: Offset(0, 8),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFF0EEE8),
                                        foregroundColor: const Color(0xFF1B1C19),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      onPressed:
                                          (currentNumber > 1 && !isAutoCounting)
                                              ? () {
                                                  setState(() {
                                                    currentNumber--;
                                                    tappedCount = 0;
                                                  });
                                                }
                                              : null,
                                      icon: const Icon(Icons.arrow_back,
                                          size: 16),
                                      label: Text(
                                        isUrdu ? 'پچھلا' : 'Prev',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFFFAA1D),
                                        foregroundColor: const Color(0xFF2A1800),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      onPressed:
                                          isAutoCounting ? null : _startAutoCount,
                                      child: Text(
                                        isUrdu ? 'خودکار گنتی' : 'Auto Count',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF006689),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      onPressed: (currentNumber < maxNumber &&
                                              !isAutoCounting)
                                          ? () {
                                              setState(() {
                                                currentNumber++;
                                                tappedCount = 0;
                                              });
                                            }
                                          : null,
                                      label: Text(
                                        isUrdu ? 'اگلا' : 'Next',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      icon: const Icon(Icons.arrow_forward,
                                          size: 16),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 44,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: maxNumber,
                                    itemBuilder: (context, index) {
                                      int num = index + 1;
                                      bool isSelected = num == currentNumber;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4.0),
                                        child: InkWell(
                                          onTap: () {
                                            if (!isAutoCounting) {
                                              setState(() {
                                                currentNumber = num;
                                                tappedCount = 0;
                                              });
                                            }
                                          },
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? const Color(0xFFFFAA1D)
                                                  : const Color(0xFFF5F3EE),
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              _formatNumeral(num),
                                              style: TextStyle(
                                                fontFamily: 'Rubik',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? const Color(0xFF2A1800)
                                                    : const Color(0xFF1B1C19),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (showToastFlag)
                      Positioned(
                        top: 85,
                        left: 20,
                        right: 20,
                        child: Center(
                          child: Material(
                            color: Colors.transparent,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF30312D),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: Text(
                                toastMessage ?? '',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFF2F1EB),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeTab(String key, String enLabel, String urLabel) {
    bool isSelected = currentTheme == key;
    bool isUrdu = currentLanguage == 'ur';
    return InkWell(
      onTap: () {
        if (!isAutoCounting) {
          setState(() => currentTheme = key);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: Text(
          isUrdu ? urLabel : enLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Rubik',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? const Color(0xFF1B1C19)
                : const Color(0xFF3E484F),
          ),
        ),
      ),
    );
  }
}