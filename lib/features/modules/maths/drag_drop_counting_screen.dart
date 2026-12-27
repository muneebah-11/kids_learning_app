import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as app_db;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../../../services/admin_content_sync.dart';

void main() {
  runApp(const DragDropCountingApp());
}

class DragDropCountingApp extends StatelessWidget {
  const DragDropCountingApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Math Adventure - WonderKids',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const DragDropCountingScreen(),
    );
  }
}

class LocalDragDropDatabase {
  static final LocalDragDropDatabase instance = LocalDragDropDatabase._init();
  static Database? _database;

  LocalDragDropDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('wonderkids_math.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        module_name TEXT,
        stars_earned INTEGER,
        completed_rounds INTEGER
      )
    ''');
  }

  Future<int> saveProgress(String module, int stars, int rounds) async {
    final db = await instance.database;
    return await db.insert('user_progress', {
      'module_name': module,
      'stars_earned': stars,
      'completed_rounds': rounds,
    });
  }
}

String _resolveDragDropModeFromAge(dynamic childAge, dynamic childClass) {
  final String classStr = (childClass ?? '').toString().toLowerCase().trim();
  if (classStr.contains('kinder') ||
      classStr.contains('kg') ||
      classStr.contains('4-5') ||
      classStr.contains('کے جی')) {
    return 'KG';
  }
  if (classStr.contains('play') ||
      classStr.contains('pg') ||
      classStr.contains('3-4') ||
      classStr.contains('پلے گروپ')) {
    return 'PG';
  }

  final String ageStr = (childAge ?? '').toString().trim();
  final double? parsedAge = double.tryParse(ageStr);
  if (parsedAge != null) {
    return parsedAge > 4.0 ? 'KG' : 'PG';
  }
  if (ageStr.contains('4.5') || ageStr.contains('5')) {
    return 'KG';
  }
  return 'PG';
}

String _normalizeDragDropAgeGroup(dynamic rawAgeGroup, {required String fallbackMode}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackMode == 'KG' ? '4-5' : '3-4';
}

String _resolveDragDropEmoji(String text, {required String mode}) {
  final t = text.toLowerCase();
  if (t.contains('penguin')) return '🐧';
  if (t.contains('rocket')) return '🚀';
  if (t.contains('flower') || t.contains('spring')) return '🌸';
  if (t.contains('apple')) return '🍎';
  if (t.contains('star')) return '⭐';
  if (t.contains('balloon')) return '🎈';
  if (t.contains('duck')) return '🐥';
  if (t.contains('berr') || t.contains('straw')) return '🍓';
  if (t.contains('car')) return '🚗';
  if (t.contains('cat')) return '🐱';
  if (t.contains('dog')) return '🐶';
  if (t.contains('ball')) return '⚽';
  if (t.contains('fish')) return '🐠';
  if (t.contains('bird')) return '🐦';
  if (t.contains('heart')) return '💛';
  if (t.contains('tree')) return '🌳';
  if (t.contains('book')) return '📚';
  if (t.contains('gem') || t.contains('diamond')) return '💎';
  return mode == 'KG' ? '⭐' : '🍎';
}

class ChallengeData {
  final int target;
  final int poolSize;
  final String emoji;
  final String key;

  const ChallengeData({
    required this.target,
    required this.poolSize,
    required this.emoji,
    required this.key,
  });
}

class DragDropCountingScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const DragDropCountingScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<DragDropCountingScreen> createState() => _DragDropCountingScreenState();
}

class _DragDropCountingScreenState extends State<DragDropCountingScreen> {
  String currentLang = 'en'; // 'en' or 'ur'
  late String currentMode; // 'PG' or 'KG'
  late String childAllowedMode; // 'PG' or 'KG' based on child's age/class
  int starsCount = 0;

  Map<String, int> challengeIndex = {'PG': 0, 'KG': 0};
  int currentCollected = 0;
  List<bool> itemStates = []; // Tracks which field items are collected

  late FlutterTts flutterTts;

  bool get _canEarnStarsInCurrentMode => currentMode == childAllowedMode;

  final Map<String, List<ChallengeData>> _baseChallenges = {
    'PG': [
      const ChallengeData(target: 4, poolSize: 8, emoji: '🍎', key: 'apple'),
      const ChallengeData(target: 3, poolSize: 7, emoji: '🎈', key: 'balloon'),
      const ChallengeData(target: 6, poolSize: 9, emoji: '🌸', key: 'flower'),
      const ChallengeData(target: 5, poolSize: 8, emoji: '🍓', key: 'strawberry'),
    ],
    'KG': [
      const ChallengeData(target: 14, poolSize: 18, emoji: '⭐', key: 'star'),
      const ChallengeData(target: 12, poolSize: 16, emoji: '💎', key: 'gem'),
      const ChallengeData(target: 15, poolSize: 19, emoji: '🍓', key: 'strawberry'),
      const ChallengeData(target: 11, poolSize: 15, emoji: '🍎', key: 'apple'),
    ],
  };

  late Map<String, List<ChallengeData>> challenges;

  final Map<String, Map<String, String>> itemNames = {
    'en': {
      'apple': 'Apples',
      'star': 'Golden Stars',
      'strawberry': 'Strawberries',
      'balloon': 'Balloons',
      'gem': 'Gems',
      'flower': 'Flowers',
    },
    'ur': {
      'apple': 'سیب',
      'star': 'سنہری ستارے',
      'strawberry': 'سٹرابیری',
      'balloon': 'غبارے',
      'gem': 'ہیرے',
      'flower': 'پھول',
    },
  };

  @override
  void initState() {
    super.initState();
    challenges = {
      'PG': List<ChallengeData>.from(_baseChallenges['PG']!),
      'KG': List<ChallengeData>.from(_baseChallenges['KG']!),
    };
    childAllowedMode =
        _resolveDragDropModeFromAge(widget.childAge, widget.childClass);
    currentMode = childAllowedMode;
    AdminContentScan.instance.syncRevision.addListener(_onSyncRevisionChanged);
    _initTts();
    _loadInitialStars();
    _loadChallenge();
    _syncAdminChallenges();
  }

  void _onSyncRevisionChanged() {
    if (!mounted) return;
    _loadInitialStars();
    _syncAdminChallenges();
  }

  Future<void> _syncAdminChallenges() async {
    final modeSnapshot = currentMode;
    final expectedAgeGroup = modeSnapshot == 'PG' ? '3-4' : '4-5';
    final baseList = _baseChallenges[modeSnapshot]!;

    try {
      final rawItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'math',
        ageGroup: expectedAgeGroup,
        subModule: 'drag_drop_counting',
        strictSubModule: false,
        strictItemType: false,
      );
      if (!mounted) return;

      final filteredItems = rawItems.where((item) {
        if (item.isDeleted) return false;
        try {
          final itemAge = _normalizeDragDropAgeGroup(
            (item as dynamic).ageGroup,
            fallbackMode: modeSnapshot,
          );
          return itemAge == expectedAgeGroup;
        } catch (_) {
          return true;
        }
      }).toList();

      if (filteredItems.isEmpty) {
        setState(() {
          challenges[modeSnapshot] = List<ChallengeData>.from(baseList);
          challengeIndex[modeSnapshot] = 0;
          _loadChallenge();
        });
        return;
      }

      final extraChallenges = filteredItems.map((adminItem) {
        final parsedTarget = int.tryParse(adminItem.correctAnswer.trim()) ??
            (modeSnapshot == 'KG' ? 12 : 5);
        final maxAllowed = modeSnapshot == 'PG' ? 10 : 20;
        final safeTarget = parsedTarget.clamp(1, maxAllowed);
        final combinedText = '${adminItem.questionEn} ${adminItem.id}';
        final emoji = _resolveDragDropEmoji(combinedText, mode: modeSnapshot);
        final resolvedKey = 'admin_${adminItem.id.trim().toLowerCase()}';

        final labelEn = adminItem.questionEn.trim().isNotEmpty
            ? adminItem.questionEn.trim()
            : '$safeTarget Items';
        final labelUr = adminItem.questionUr.trim().isNotEmpty
            ? adminItem.questionUr.trim()
            : '$safeTarget اشیاء';

        itemNames['en']![resolvedKey] = labelEn;
        itemNames['ur']![resolvedKey] = labelUr;

        return ChallengeData(
          target: safeTarget,
          poolSize: (safeTarget + 4).clamp(safeTarget + 1, 24),
          emoji: emoji,
          key: resolvedKey,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        challenges[modeSnapshot] = [...extraChallenges, ...baseList];
        challengeIndex[modeSnapshot] = 0;
        _loadChallenge();
      });
    } catch (e) {
      debugPrint('DragDrop admin sync error: $e');
    }
  }

  Future<void> _initTts() async {
    flutterTts = FlutterTts();
    await flutterTts.setLanguage(currentLang == 'ur' ? 'ur-PK' : 'en-US');
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
  }

  Future<void> _speak(String text) async {
    await flutterTts.setLanguage(currentLang == 'ur' ? 'ur-PK' : 'en-US');
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
  }

  Future<void> _loadInitialStars() async {
    try {
      await app_db.DatabaseHelper.instance.database;
      final int childId = await app_db.DatabaseHelper.instance
          .resolveTargetChildId(widget.childId);
      await app_db.DatabaseHelper.instance.setActiveChildId(childId);
      final report =
          await app_db.DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        starsCount = report.totalStars;
      });
    } catch (e) {
      debugPrint("Drag & drop stars load error: $e");
    }
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onSyncRevisionChanged);
    flutterTts.stop();
    super.dispose();
  }

  void _loadChallenge() {
    final list = challenges[currentMode]!;
    final index = challengeIndex[currentMode]! % list.length;
    final challenge = list[index];

    setState(() {
      currentCollected = 0;
      itemStates = List.filled(challenge.poolSize, false);
    });
  }

  ChallengeData get activeChallenge {
    final list = challenges[currentMode]!;
    final index = challengeIndex[currentMode]! % list.length;
    return list[index];
  }

  Future<void> _collectItem(int index) async {
    if (index < 0 ||
        index >= itemStates.length ||
        itemStates[index] ||
        currentCollected >= activeChallenge.target) {
      return;
    }

    setState(() {
      itemStates[index] = true;
      currentCollected++;
    });
    await _speak('$currentCollected');

    if (currentCollected == activeChallenge.target) {
      final bool earnedForOwnSection = _canEarnStarsInCurrentMode;

      if (earnedForOwnSection) {
        final int previousStars = starsCount;
        try {
          await app_db.DatabaseHelper.instance.database;
          final int childId = await app_db.DatabaseHelper.instance
              .resolveTargetChildId(widget.childId);
          await app_db.DatabaseHelper.instance.setActiveChildId(childId);
          await app_db.DatabaseHelper.instance.saveChildProgress(
            childId: childId,
            moduleName: 'drag_drop_${currentMode.toLowerCase()}',
            subjectKey: 'counting',
            starsEarned: 1,
            completedLessons: activeChallenge.target,
            totalLessons: activeChallenge.target,
            minutesSpent: 1,
          );
          await LocalDragDropDatabase.instance.saveProgress(
            'Drag & Drop $currentMode',
            1,
            activeChallenge.target,
          );
          unawaited(
            AdminContentScan.instance
                .recordProgressAndSync(
              childId: childId,
              childName: 'Child',
              ageGroup: currentMode == 'PG' ? '3-4' : '4-5',
              moduleId: 'math',
              itemId: 'drag_drop_${currentMode.toLowerCase()}_${activeChallenge.key}',
              stars: 1,
              subjectKey: 'math',
              subModule: 'drag_drop_counting',
              itemType: 'puzzle',
              completedLessonsDelta: 1,
            )
                .catchError((_) {}),
          );
          final updatedReport =
              await app_db.DatabaseHelper.instance.getReportForChild(childId);
          final int nextStars = updatedReport.totalStars > previousStars
              ? updatedReport.totalStars
              : previousStars + 1;
          if (mounted) {
            setState(() {
              starsCount = nextStars;
            });
          }
        } catch (e) {
          debugPrint("Drag & drop progress save error: $e");
          if (mounted) {
            setState(() {
              starsCount = previousStars + 1;
            });
          }
        }
      }

      if (!mounted) return;
      await _speak(
        currentLang == 'ur' ? 'شاباش! آپ جیت گئے!' : 'Super Job! You Did It!',
      );
      if (!mounted) return;
      _showCelebrationDialog(earnedForOwnSection: earnedForOwnSection);
    }
  }

  void _resetGame() {
    _loadChallenge();
    _speak(currentLang == 'ur' ? 'دوبارہ شروع کریں' : 'Reset challenge');
  }

  void _nextChallenge() {
    setState(() {
      challengeIndex[currentMode] = challengeIndex[currentMode]! + 1;
      _loadChallenge();
    });
  }

  void _switchMode(String mode) {
    if (currentMode == mode) return;
    setState(() {
      currentMode = mode;
      _loadChallenge();
    });
    _syncAdminChallenges();
  }

  void _showCelebrationDialog({required bool earnedForOwnSection}) {
    final bool isUr = currentLang == 'ur';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉 🌟 🍎', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            Text(
              isUr ? 'شاباش! آپ جیت گئے!' : 'Super Job! You Did It!',
              style: const TextStyle(
                fontFamily: 'Rubik',
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isUr ? 'آپ نے سب گن لیا!' : 'Pip collected all items!',
              style: const TextStyle(
                fontFamily: 'Nunito Sans',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3E484F),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: earnedForOwnSection
                    ? const Color(0xFFFFDDB6)
                    : const Color(0xFFEAE8E2),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                earnedForOwnSection
                    ? (isUr
                        ? '⭐ +1 سٹار پروفائل میں شامل ہو گیا'
                        : '⭐ +1 Star Added to Profile')
                    : (isUr
                        ? 'اس سیکشن کے سٹارز پروفائل میں شامل نہیں ہوں گے'
                        : 'Stars apply only to your own age section'),
                style: TextStyle(
                  fontFamily: 'Rubik',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: earnedForOwnSection
                      ? const Color(0xFF2A1800)
                      : const Color(0xFF3E484F),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFAA1D),
                  foregroundColor: const Color(0xFF2A1800),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  elevation: 2,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  _nextChallenge();
                },
                child: Text(
                  isUr ? 'اگلا چیلنج' : 'Next Challenge',
                  style: const TextStyle(
                    fontFamily: 'Rubik',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isUr = currentLang == 'ur';
    final challenge = activeChallenge;
    final itemName = itemNames[currentLang]?[challenge.key] ?? challenge.key;
    final instruction = isUr
        ? (currentMode == 'PG'
            ? 'ٹوکری میں ${challenge.target} $itemName ڈالیں!'
            : 'جادوئی صندوق میں ${challenge.target} $itemName جمع کریں!')
        : (currentMode == 'PG'
            ? 'Put ${challenge.target} $itemName in the Basket!'
            : 'Collect ${challenge.target} $itemName in the Magic Chest!');

    final double progress = challenge.target > 0
        ? (currentCollected / challenge.target).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: AppBar(
          backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.95),
          elevation: 0,
          automaticallyImplyLeading: false,
          flexibleSpace: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.maybePop(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF0EEE8),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.black,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isUr
                                    ? 'ڈریگ اینڈ ڈراپ کاؤنٹنگ'
                                    : 'Drag & Drop Counting',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text('🍎📥', style: TextStyle(fontSize: 14)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          height: 2,
                          width: 110,
                          color: Colors.black,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFDDB6).withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('⭐', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 3),
                        Text(
                          '$starsCount',
                          style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2A1800),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () {
                      setState(() => currentLang = isUr ? 'en' : 'ur');
                      _speak(
                        isUr ? 'اردو زبان منتخب ہو گئی' : 'Switched to English',
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAE8E2),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.language,
                            color: Colors.black,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            isUr ? 'اردو ⇄ EN' : 'EN ⇄ اردو',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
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
        textDirection: isUr ? TextDirection.rtl : TextDirection.ltr,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0EEE8),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _switchMode('PG'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                color: currentMode == 'PG'
                                    ? const Color(0xFF006689)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      '👶',
                                      style: TextStyle(fontSize: 15),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      isUr
                                          ? 'پلے گروپ (3-4)'
                                          : 'Play Group (3-4)',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: currentMode == 'PG'
                                            ? Colors.white
                                            : const Color(0xFF3E484F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _switchMode('KG'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                color: currentMode == 'KG'
                                    ? const Color(0xFF845400)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      '🎒',
                                      style: TextStyle(fontSize: 15),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      isUr
                                          ? 'کنڈرگارٹن (4-5)'
                                          : 'Kindergarten (4-5)',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: currentMode == 'KG'
                                            ? Colors.white
                                            : const Color(0xFF3E484F),
                                      ),
                                    ),
                                  ],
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3EE),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDDB6),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          alignment: Alignment.center,
                          child: const Text('🐤', style: TextStyle(fontSize: 22)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isUr ? 'پِپ کا مشن 🐤' : "Pip's Mission 🐤",
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF845400),
                                ),
                              ),
                              Text(
                                instruction,
                                style: const TextStyle(
                                  fontFamily: 'Nunito Sans',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1B1C19),
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => _speak(instruction),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFAA1D),
                              borderRadius: BorderRadius.circular(19),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.volume_up,
                              color: Color(0xFF2A1800),
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DragTarget<int>(
                    onWillAcceptWithDetails: (details) =>
                        !itemStates[details.data] &&
                        currentCollected < challenge.target,
                    onAcceptWithDetails: (details) {
                      _collectItem(details.data);
                    },
                    builder: (context, candidateData, rejectedData) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: candidateData.isNotEmpty
                              ? const Color(0xFFE2F6EA)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: candidateData.isNotEmpty
                                ? const Color(0xFF24BC6B)
                                : Colors.transparent,
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0D40352C),
                              offset: Offset(0, 4),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: currentMode == 'PG'
                                        ? const Color(0xFFC2E8FF)
                                        : const Color(0xFFFFDDB6),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    currentMode == 'PG'
                                        ? '👶 PG Mode'
                                        : '🎒 KG Mode',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF003F57),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAE8E2),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    '${isUr ? 'تعداد:' : 'Items:'} $currentCollected / ${challenge.target}',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF006689),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 10,
                                backgroundColor: const Color(0xFFF0EEE8),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF24BC6B),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              constraints: const BoxConstraints(minHeight: 130),
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F3EE),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: currentCollected == 0
                                  ? Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.shopping_basket,
                                          size: 36,
                                          color: Color(0xFF6E7980),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          isUr
                                              ? 'یہاں چیزیں ڈالیں!'
                                              : 'Drop items here!',
                                          style: const TextStyle(
                                            fontFamily: 'Nunito Sans',
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF3E484F),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: List.generate(
                                        currentCollected,
                                        (index) => Container(
                                          width: 38,
                                          height: 38,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Color(0x1A000000),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            challenge.emoji,
                                            style: const TextStyle(fontSize: 20),
                                            textScaler: TextScaler.noScaling,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D40352C),
                          offset: Offset(0, 4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.eco,
                                  color: Color(0xFF006D39),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isUr ? 'میدان سے چنیں' : 'Pick from the Field',
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B1C19),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              isUr ? 'چیز کو ڈریگ کریں!' : 'Drag items!',
                              style: const TextStyle(
                                fontFamily: 'Nunito Sans',
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6E7980),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          constraints: const BoxConstraints(minHeight: 130),
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF73FDA3).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children:
                                List.generate(challenge.poolSize, (index) {
                              final bool isCollected = itemStates[index];
                              final Widget itemWidget = Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0xFFBDC8D0),
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  challenge.emoji,
                                  style: const TextStyle(fontSize: 22),
                                  textScaler: TextScaler.noScaling,
                                ),
                              );

                              if (isCollected) {
                                return Opacity(
                                  opacity: 0.2,
                                  child: itemWidget,
                                );
                              }

                              return Draggable<int>(
                                data: index,
                                dragAnchorStrategy: pointerDragAnchorStrategy,
                                feedback: Material(
                                  color: Colors.transparent,
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      challenge.emoji,
                                      style: const TextStyle(fontSize: 26),
                                      textScaler: TextScaler.noScaling,
                                    ),
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.2,
                                  child: itemWidget,
                                ),
                                child: GestureDetector(
                                  onTap: () => _collectItem(index),
                                  child: itemWidget,
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAE8E2),
                            foregroundColor: const Color(0xFF1B1C19),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: () {
                            for (int i = 0; i < itemStates.length; i++) {
                              if (!itemStates[i]) {
                                _collectItem(i);
                                break;
                              }
                            }
                          },
                          icon: const Icon(
                            Icons.lightbulb,
                            size: 18,
                            color: Color(0xFF845400),
                          ),
                          label: Text(
                            isUr ? 'اشارہ' : 'Hint',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAE8E2),
                            foregroundColor: const Color(0xFF1B1C19),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: _resetGame,
                          icon: const Icon(
                            Icons.restart_alt,
                            size: 18,
                            color: Color(0xFFBA1A1A),
                          ),
                          label: Text(
                            isUr ? 'دوبارہ' : 'Reset',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF006689),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: _nextChallenge,
                          icon: const Icon(Icons.skip_next, size: 18),
                          label: Text(
                            isUr ? 'اگلا' : 'Next',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}