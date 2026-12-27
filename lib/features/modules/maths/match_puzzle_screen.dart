import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';

void main() {
  runApp(const MatchPuzzleApp());
}

class MatchPuzzleApp extends StatelessWidget {
  const MatchPuzzleApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Match Puzzle - WonderKids',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const MatchPuzzleScreen(),
    );
  }
}

class PuzzleItem {
  final String id;
  final int value;
  final String type; // 'pg' or 'kg'
  final List<String>? items;
  final String? itemEmoji;
  final int? count;
  final String countBadge;
  final String leftLabelEn;
  final String leftLabelUr;
  final String rightDisplay;
  final String wordEn;
  final String wordUr;

  const PuzzleItem({
    required this.id,
    required this.value,
    required this.type,
    this.items,
    this.itemEmoji,
    this.count,
    required this.countBadge,
    required this.leftLabelEn,
    required this.leftLabelUr,
    required this.rightDisplay,
    required this.wordEn,
    required this.wordUr,
  });
}

String _resolvePuzzleGradeFromAge(dynamic childAge, dynamic childClass) {
  final String classStr = (childClass ?? '').toString().toLowerCase().trim();
  if (classStr.contains('kinder') ||
      classStr.contains('kg') ||
      classStr.contains('4-5') ||
      classStr.contains('کے جی')) {
    return 'kg';
  }
  if (classStr.contains('play') ||
      classStr.contains('pg') ||
      classStr.contains('3-4') ||
      classStr.contains('پلے گروپ')) {
    return 'pg';
  }

  final String ageStr = (childAge ?? '').toString().trim();
  final double? parsedAge = double.tryParse(ageStr);
  if (parsedAge != null) {
    return parsedAge > 4.0 ? 'kg' : 'pg';
  }
  if (ageStr.contains('4.5') || ageStr.contains('5')) {
    return 'kg';
  }
  return 'pg';
}

String _normalizePuzzleAgeGroup(dynamic rawAgeGroup, {required String fallbackMode}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackMode == 'kg' ? '4-5' : '3-4';
}

String _resolvePuzzleEmoji(String text, {required String mode}) {
  final t = text.toLowerCase();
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
  return mode == 'kg' ? '💎' : '🍎';
}

String _stripLeadingNumber(String text) {
  return text.replaceFirst(RegExp(r'^\s*\d+\s*'), '').trim();
}

class MatchPuzzleScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const MatchPuzzleScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<MatchPuzzleScreen> createState() => _MatchPuzzleScreenState();
}

class _MatchPuzzleScreenState extends State<MatchPuzzleScreen>
    with TickerProviderStateMixin {
  late String currentMode; // 'pg' or 'kg'
  late String childAllowedMode; // 'pg' or 'kg' based on child's age/class
  String currentLang = 'en'; // 'en' or 'ur'
  int starCount = 0;

  String? selectedLeftId;
  String? selectedRightId;
  List<String> matchedPairs = [];

  List<PuzzleItem> activeLevelData = [];
  List<PuzzleItem> randomizedRight = [];
  bool useAlt = false;

  late FlutterTts flutterTts;

  bool get _canEarnStarsInCurrentMode => currentMode == childAllowedMode;

  final Map<String, List<PuzzleItem>> _baseDatasets = {
    'pg': [
      const PuzzleItem(
        id: 'pg_1',
        value: 3,
        type: 'pg',
        items: ['🍎', '🍎', '🍎'],
        countBadge: '3',
        leftLabelEn: '3 Red Apples',
        leftLabelUr: '۳ سرخ سیب',
        rightDisplay: '3',
        wordEn: 'Three',
        wordUr: 'تین',
      ),
      const PuzzleItem(
        id: 'pg_2',
        value: 5,
        type: 'pg',
        items: ['⭐', '⭐', '⭐', '⭐', '⭐'],
        countBadge: '5',
        leftLabelEn: '5 Golden Stars',
        leftLabelUr: '۵ چمکتے ستارے',
        rightDisplay: '5',
        wordEn: 'Five',
        wordUr: 'پانچ',
      ),
      const PuzzleItem(
        id: 'pg_3',
        value: 2,
        type: 'pg',
        items: ['🎈', '🎈'],
        countBadge: '2',
        leftLabelEn: '2 Cheerful Balloons',
        leftLabelUr: '۲ غبارے',
        rightDisplay: '2',
        wordEn: 'Two',
        wordUr: 'دو',
      ),
      const PuzzleItem(
        id: 'pg_4',
        value: 4,
        type: 'pg',
        items: ['🐥', '🐥', '🐥', '🐥'],
        countBadge: '4',
        leftLabelEn: '4 Cute Ducklings',
        leftLabelUr: '۴ ننھی بطخیں',
        rightDisplay: '4',
        wordEn: 'Four',
        wordUr: 'چار',
      ),
    ],
    'kg': [
      const PuzzleItem(
        id: 'kg_1',
        value: 12,
        type: 'kg',
        itemEmoji: '🍓',
        count: 12,
        countBadge: '12',
        leftLabelEn: '12 Sweet Berries',
        leftLabelUr: '۱۲ میٹھی بیریاں',
        rightDisplay: '12',
        wordEn: 'Twelve',
        wordUr: 'بارہ',
      ),
      const PuzzleItem(
        id: 'kg_2',
        value: 15,
        type: 'kg',
        itemEmoji: '⭐',
        count: 15,
        countBadge: '15',
        leftLabelEn: '15 Shiny Stars',
        leftLabelUr: '۱۵ چمکدار ستارے',
        rightDisplay: '15',
        wordEn: 'Fifteen',
        wordUr: 'پندرہ',
      ),
      const PuzzleItem(
        id: 'kg_3',
        value: 18,
        type: 'kg',
        itemEmoji: '🌸',
        count: 18,
        countBadge: '18',
        leftLabelEn: '18 Spring Flowers',
        leftLabelUr: '۱۸ بہار کے پھول',
        rightDisplay: '18',
        wordEn: 'Eighteen',
        wordUr: 'اٹھارہ',
      ),
      const PuzzleItem(
        id: 'kg_4',
        value: 20,
        type: 'kg',
        itemEmoji: '🚀',
        count: 20,
        countBadge: '20',
        leftLabelEn: '20 Speedy Rockets',
        leftLabelUr: '۲۰ تیز راکٹ',
        rightDisplay: '20',
        wordEn: 'Twenty',
        wordUr: 'بیس',
      ),
    ],
  };

  late Map<String, List<PuzzleItem>> datasets;

  @override
  void initState() {
    super.initState();
    datasets = {
      'pg': List<PuzzleItem>.from(_baseDatasets['pg']!),
      'kg': List<PuzzleItem>.from(_baseDatasets['kg']!),
    };
    childAllowedMode =
        _resolvePuzzleGradeFromAge(widget.childAge, widget.childClass);
    currentMode = childAllowedMode;
    AdminContentScan.instance.syncRevision.addListener(_onSyncRevisionChanged);
    _initTts();
    _loadInitialStars();
    _loadRound(currentMode, false);
    _syncAdminPuzzleItems(currentMode);
  }

  void _onSyncRevisionChanged() {
    if (!mounted) return;
    _loadInitialStars();
    _syncAdminPuzzleItems(currentMode);
  }

  Future<void> _syncAdminPuzzleItems(String mode) async {
    final expectedAgeGroup = mode == 'kg' ? '4-5' : '3-4';
    final baseList = _baseDatasets[mode]!;

    try {
      final rawItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'math',
        ageGroup: expectedAgeGroup,
        subModule: 'match_puzzle',
        strictSubModule: false,
        strictItemType: false,
      );
      if (!mounted) return;

      final filteredItems = rawItems.where((item) {
        if (item.isDeleted) return false;
        try {
          final itemAge = _normalizePuzzleAgeGroup(
            (item as dynamic).ageGroup,
            fallbackMode: mode,
          );
          return itemAge == expectedAgeGroup;
        } catch (_) {
          return true;
        }
      }).toList();

      final syncedItems = filteredItems.map((adminItem) {
        final parsedVal = int.tryParse(adminItem.correctAnswer.trim()) ??
            (mode == 'kg' ? 12 : 4);
        final safeVal = parsedVal.clamp(1, 30);
        final labelEn = adminItem.questionEn.isNotEmpty
            ? adminItem.questionEn
            : '$safeVal Items';
        final cleanWordEn = _stripLeadingNumber(labelEn);
        final emoji = _resolvePuzzleEmoji('$labelEn ${adminItem.id}', mode: mode);

        return PuzzleItem(
          id: 'admin_${mode}_${adminItem.id}',
          value: safeVal,
          type: mode,
          items: mode == 'pg' ? List.filled(safeVal.clamp(1, 10), emoji) : null,
          itemEmoji: mode == 'kg' ? emoji : null,
          count: mode == 'kg' ? safeVal : null,
          countBadge: '$safeVal',
          leftLabelEn: labelEn,
          leftLabelUr: adminItem.questionUr.isNotEmpty
              ? adminItem.questionUr
              : '$safeVal اشیاء',
          rightDisplay: '$safeVal',
          wordEn: cleanWordEn.isNotEmpty ? cleanWordEn : labelEn,
          wordUr: adminItem.questionUr.isNotEmpty
              ? _stripLeadingNumber(adminItem.questionUr)
              : '$safeVal',
        );
      }).toList();

      datasets[mode] = [...syncedItems, ...baseList];

      if (currentMode == mode) {
        _loadRound(mode, useAlt);
      }
    } catch (e) {
      debugPrint('MatchPuzzle admin sync error: $e');
    }
  }

  Future<void> _initTts() async {
    flutterTts = FlutterTts();
    await flutterTts.setLanguage(currentLang == 'ur' ? "ur-PK" : "en-US");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
  }

  Future<void> _speak(String text) async {
    await flutterTts.setLanguage(currentLang == 'ur' ? "ur-PK" : "en-US");
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
  }

  Future<void> _loadInitialStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        starCount = report.totalStars;
      });
    } catch (e) {
      debugPrint("Match puzzle stars load error: $e");
    }
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onSyncRevisionChanged);
    flutterTts.stop();
    super.dispose();
  }

  void _loadRound(String mode, bool alternate) {
    setState(() {
      currentMode = mode;
      selectedLeftId = null;
      selectedRightId = null;
      matchedPairs.clear();
      activeLevelData = List.from(datasets[mode]!);
      if (alternate) {
        activeLevelData.shuffle(Random());
      }
      randomizedRight = List.from(activeLevelData)..shuffle(Random());
    });
  }

  void _onLeftClick(PuzzleItem item) {
    if (matchedPairs.contains(item.id)) return;
    setState(() {
      selectedLeftId = item.id;
    });
    _speak(currentLang == 'ur' ? item.leftLabelUr : item.leftLabelEn);
    _checkMatch();
  }

  void _onRightClick(PuzzleItem item) {
    if (matchedPairs.contains(item.id)) return;
    setState(() {
      selectedRightId = item.id;
    });
    _speak(currentLang == 'ur' ? item.wordUr : item.wordEn);
    _checkMatch();
  }

  void _checkMatch() {
    if (selectedLeftId == null || selectedRightId == null) return;

    if (selectedLeftId == selectedRightId) {
      setState(() {
        matchedPairs.add(selectedLeftId!);
        selectedLeftId = null;
        selectedRightId = null;
      });
      _speak(currentLang == 'ur' ? 'بہت خوب!' : 'Correct!');

      if (matchedPairs.length == activeLevelData.length) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showCompleteModal();
          }
        });
      }
    } else {
      _speak(currentLang == 'ur' ? 'دوبارہ کوشش کریں' : 'Try again');
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) {
          setState(() {
            selectedLeftId = null;
            selectedRightId = null;
          });
        }
      });
    }
  }

  Future<void> _showCompleteModal() async {
    final bool earnedForOwnSection = _canEarnStarsInCurrentMode;

    if (earnedForOwnSection) {
      try {
        await DatabaseHelper.instance.database;
        final int childId =
            await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
        await DatabaseHelper.instance.setActiveChildId(childId);
        await DatabaseHelper.instance.saveChildProgress(
          childId: childId,
          moduleName: 'match_puzzle_$currentMode',
          subjectKey: 'counting',
          starsEarned: 1,
          completedLessons: activeLevelData.length,
          totalLessons: activeLevelData.length,
          minutesSpent: 1,
        );
        unawaited(
          AdminContentScan.instance
              .recordProgressAndSync(
            childId: childId,
            childName: 'Child',
            ageGroup: currentMode == 'kg' ? '4-5' : '3-4',
            moduleId: 'math',
            itemId: 'match_puzzle_${currentMode}_round',
            stars: 1,
            subjectKey: 'math',
            subModule: 'match_puzzle',
            itemType: 'puzzle',
            completedLessonsDelta: 1,
          )
              .catchError((_) {}),
        );
        final updatedReport =
            await DatabaseHelper.instance.getReportForChild(childId);
        if (mounted) {
          setState(() {
            starCount = updatedReport.totalStars;
          });
        }
      } catch (e) {
        debugPrint("Match puzzle progress save error: $e");
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFF73FDA3),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0xFF24BC6B), offset: Offset(0, 4)),
                ],
              ),
              alignment: Alignment.center,
              child: const Text('🌟', style: TextStyle(fontSize: 32)),
            ),
            const SizedBox(height: 12),
            Text(
              currentLang == 'ur' ? 'شاباش! شاندار نتیجہ!' : 'Super Genius!',
              style: const TextStyle(
                fontFamily: 'Rubik',
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              currentLang == 'ur'
                  ? 'آپ نے تمام نمبر صحیح ملائے!'
                  : 'You matched all pairs correctly!',
              style: const TextStyle(
                fontFamily: 'Nunito Sans',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3E484F),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: earnedForOwnSection
                    ? const Color(0xFFFFDDB6)
                    : const Color(0xFFEAE8E2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                earnedForOwnSection
                    ? (currentLang == 'ur'
                        ? '⭐ +1 سٹار آپ کی پروفائل میں شامل ہو گیا!'
                        : '⭐ +1 Shiny Star Added!')
                    : (currentLang == 'ur'
                        ? 'اس سیکشن کے سٹارز آپ کی پروفائل میں شامل نہیں ہوں گے'
                        : 'Stars apply only to your own age section'),
                style: TextStyle(
                  fontFamily: 'Rubik',
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: earnedForOwnSection
                      ? const Color(0xFF2A1800)
                      : const Color(0xFF3E484F),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFAA1D),
                  foregroundColor: const Color(0xFF2A1800),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  elevation: 2,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                  setState(() {
                    useAlt = !useAlt;
                    _loadRound(currentMode, useAlt);
                  });
                },
                child: Text(
                  currentLang == 'ur'
                      ? 'اگلا راؤنڈ کھیلیں! 🚀'
                      : 'Play Next Round! 🚀',
                  style: const TextStyle(
                    fontFamily: 'Rubik',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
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

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Scaffold(
            backgroundColor: const Color(0xFFFBF9F3),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(70),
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
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFFDBDAD4),
                                  offset: Offset(0, 3),
                                ),
                              ],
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
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Match Puzzle →',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  isUr
                                      ? 'گنتی اور جوڑیاں بنائیں!'
                                      : 'Group & Match Numbers!',
                                  style: const TextStyle(
                                    fontFamily: 'Nunito Sans',
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF3E484F),
                                  ),
                                ),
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
                            border: Border.all(
                              color: const Color(0xFFFFB958).withOpacity(0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 3),
                              Text(
                                '$starCount',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF845400),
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
                              isUr
                                  ? 'اردو زبان منتخب ہو گئی'
                                  : 'Switched to English',
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFEAE8E2),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFDBDAD4),
                                  offset: Offset(0, 2),
                                ),
                              ],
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
                                  isUr ? 'اردو ⇄ En' : 'En ⇄ اردو',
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
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0EEE8),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                _loadRound('pg', false);
                                _syncAdminPuzzleItems('pg');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: currentMode == 'pg'
                                      ? const Color(0xFF006689)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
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
                                          color: currentMode == 'pg'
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
                              onTap: () {
                                _loadRound('kg', false);
                                _syncAdminPuzzleItems('kg');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: currentMode == 'kg'
                                      ? const Color(0xFF006689)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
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
                                            ? 'کے جی (4-5)'
                                            : 'Kindergarten (4-5)',
                                        style: TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: currentMode == 'kg'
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF0EEE8)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0D40352C),
                            offset: Offset(0, 4),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFDDB6),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🐥',
                              style: TextStyle(fontSize: 24),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isUr ? 'پپ کا مشورہ' : "Pip's Clue",
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF845400),
                                  ),
                                ),
                                Text(
                                  isUr
                                      ? 'بائیں طرف سے تصویر چنیں اور صحیح نمبر سے ملائیں!'
                                      : 'Tap a picture group on the left, then tap its matching number!',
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
                            onTap: () => _speak(
                              isUr
                                  ? 'بائیں طرف سے تصویر چنیں اور صحیح نمبر سے ملائیں۔'
                                  : 'Tap a picture group on the left, then tap its matching number!',
                            ),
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
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: activeLevelData.map((item) {
                              final bool isMatched = matchedPairs.contains(item.id);
                              final bool isSelected = selectedLeftId == item.id;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10.0),
                                child: InkWell(
                                  onTap: () => _onLeftClick(item),
                                  child: Container(
                                    constraints: const BoxConstraints(minHeight: 96),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMatched
                                          ? const Color(0xFF73FDA3)
                                              .withOpacity(0.35)
                                          : isSelected
                                              ? const Color(0xFFC2E8FF)
                                                  .withOpacity(0.6)
                                              : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isMatched
                                            ? const Color(0xFF24BC6B)
                                            : isSelected
                                                ? const Color(0xFF2BB0E6)
                                                : const Color(0xFFEAE8E2),
                                        width: isSelected ? 2 : 1,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFFDBDAD4),
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (item.type == 'pg') ...[
                                              Wrap(
                                                alignment: WrapAlignment.center,
                                                spacing: 3,
                                                runSpacing: 2,
                                                children: (item.items ?? const [])
                                                    .map(
                                                      (em) => Text(
                                                        em,
                                                        style: const TextStyle(
                                                          fontSize: 18,
                                                        ),
                                                        textScaler:
                                                            TextScaler.noScaling,
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFFC2E8FF,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        10,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      item.countBadge,
                                                      style: const TextStyle(
                                                        fontFamily: 'Rubik',
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color: Color(
                                                          0xFF006689,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(
                                                      isUr
                                                          ? item.leftLabelUr
                                                          : item.leftLabelEn,
                                                      style: const TextStyle(
                                                        fontFamily:
                                                            'Nunito Sans',
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Color(
                                                          0xFF1B1C19,
                                                        ),
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ] else ...[
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(4),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFF0EEE8,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    10,
                                                  ),
                                                ),
                                                child: Text(
                                                  List.generate(
                                                    item.count ?? 1,
                                                    (_) => item.itemEmoji ?? '💎',
                                                  ).join(''),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                  textScaler:
                                                      TextScaler.noScaling,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                isUr
                                                    ? item.leftLabelUr
                                                    : item.leftLabelEn,
                                                style: const TextStyle(
                                                  fontFamily: 'Nunito Sans',
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF1B1C19),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ],
                                        ),
                                        if (isMatched)
                                          Positioned(
                                            top: 4,
                                            right: 4,
                                            child: Container(
                                              width: 22,
                                              height: 22,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF006D39),
                                                shape: BoxShape.circle,
                                              ),
                                              alignment: Alignment.center,
                                              child: const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 14,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: randomizedRight.map((item) {
                              final bool isMatched = matchedPairs.contains(item.id);
                              final bool isSelected = selectedRightId == item.id;
                              final String cleanWord =
                                  _stripLeadingNumber(item.wordEn);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10.0),
                                child: InkWell(
                                  onTap: () => _onRightClick(item),
                                  child: Container(
                                    constraints: const BoxConstraints(minHeight: 96),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMatched
                                          ? const Color(0xFF73FDA3)
                                              .withOpacity(0.35)
                                          : isSelected
                                              ? const Color(0xFFFFDDB6)
                                                  .withOpacity(0.7)
                                              : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isMatched
                                            ? const Color(0xFF24BC6B)
                                            : isSelected
                                                ? const Color(0xFFFFAA1D)
                                                : const Color(0xFFEAE8E2),
                                        width: isSelected ? 2 : 1,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFFDBDAD4),
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFFF0EEE8,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                item.rightDisplay,
                                                style: const TextStyle(
                                                  fontFamily: 'Rubik',
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF006689),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              isUr
                                                  ? '${item.rightDisplay} ${item.wordUr}'
                                                  : '${item.rightDisplay} $cleanWord',
                                              style: const TextStyle(
                                                fontFamily: 'Nunito Sans',
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF3E484F),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                        if (isMatched)
                                          Positioned(
                                            top: 4,
                                            right: 4,
                                            child: Container(
                                              width: 22,
                                              height: 22,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF006D39),
                                                shape: BoxShape.circle,
                                              ),
                                              alignment: Alignment.center,
                                              child: const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 14,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0D40352C),
                            offset: Offset(0, 4),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFDDB6),
                                foregroundColor: const Color(0xFF845400),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                final PuzzleItem unmatched =
                                    activeLevelData.firstWhere(
                                  (item) => !matchedPairs.contains(item.id),
                                  orElse: () => activeLevelData.first,
                                );
                                setState(() {
                                  selectedLeftId = unmatched.id;
                                  selectedRightId = unmatched.id;
                                });
                                _checkMatch();
                              },
                              icon: const Icon(Icons.lightbulb, size: 18),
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
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  randomizedRight.shuffle(Random());
                                  selectedLeftId = null;
                                  selectedRightId = null;
                                });
                              },
                              icon: const Icon(Icons.shuffle, size: 18),
                              label: Text(
                                isUr ? 'مکس' : 'Mix',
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
                                backgroundColor: const Color(0xFF2BB0E6),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  useAlt = !useAlt;
                                  _loadRound(currentMode, useAlt);
                                });
                              },
                              icon: const Icon(Icons.arrow_forward, size: 18),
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
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}