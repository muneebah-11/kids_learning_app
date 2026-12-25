import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import 'package:kids_learning_app/services/admin_content_sync.dart';

void main() {
  runApp(const WonderKidsApp());
}

class WonderKidsApp extends StatelessWidget {
  const WonderKidsApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WonderKids',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const LearnAlphabetsScreen(),
    );
  }
}

class LetterModel {
  final String capital;
  final String small;
  final String word;
  final String emoji;
  final String ipa;
  final Color cardColor;
  final Color textColor;

  LetterModel({
    required this.capital,
    required this.small,
    required this.word,
    required this.emoji,
    required this.ipa,
    required this.cardColor,
    required this.textColor,
  });
}

class QuizQuestion {
  final String id;
  final String questionText;
  final String emoji;
  final String correctAnswer;
  final List options;
  final bool isAdminItem;

  QuizQuestion({
    required this.id,
    required this.questionText,
    required this.emoji,
    required this.correctAnswer,
    required this.options,
    this.isAdminItem = false,
  });
}

String _emojiForWord(String word, {String fallback = '⭐'}) {
  final w = word.trim().toLowerCase();
  const map = <String, String>{
    'apple': '🍎',
    'ant': '🐜',
    'ball': '⚽',
    'bat': '🦇',
    'bag': '🎒',
    'banana': '🍌',
    'bear': '🐻',
    'bee': '🐝',
    'bird': '🐦',
    'book': '📖',
    'bus': '🚌',
    'cake': '🎂',
    'car': '🚗',
    'cat': '🐱',
    'cow': '🐄',
    'cup': '🥤',
    'dog': '🐶',
    'doll': '🪆',
    'duck': '🦆',
    'egg': '🥚',
    'elephant': '🐘',
    'fan': '🪭',
    'fish': '🐟',
    'fox': '🦊',
    'frog': '🐸',
    'goat': '🐐',
    'grapes': '🍇',
    'hat': '🎩',
    'hen': '🐔',
    'horse': '🐴',
    'house': '🏠',
    'ice cream': '🍦',
    'igloo': '🏔️',
    'jam': '🫙',
    'juice': '🧃',
    'kangaroo': '🦘',
    'key': '🔑',
    'kite': '🪁',
    'lamp': '💡',
    'leaf': '🍃',
    'lion': '🦁',
    'mango': '🥭',
    'monkey': '🐒',
    'moon': '🌙',
    'nest': '🪹',
    'orange': '🍊',
    'owl': '🦉',
    'panda': '🐼',
    'pen': '✒️',
    'penguin': '🐧',
    'queen': '👑',
    'rabbit': '🐰',
    'rain': '🌧️',
    'ring': '💍',
    'rose': '🌹',
    'ship': '🚢',
    'shoe': '👞',
    'snake': '🐍',
    'star': '⭐',
    'sun': '☀️',
    'tiger': '🐯',
    'train': '🚂',
    'tree': '🌳',
    'umbrella': '☂️',
    'van': '🚐',
    'violin': '🎻',
    'watch': '⌚',
    'whale': '🐳',
    'xylophone': '🪗',
    'yak': '🐂',
    'zebra': '🦓',
  };
  if (map.containsKey(w)) return map[w]!;
  for (final entry in map.entries) {
    if (w.contains(entry.key)) return entry.value;
  }
  return fallback;
}

String _normalizeAgeGroup(dynamic rawAgeGroup, {required bool fallbackIsPlayGroup}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackIsPlayGroup ? '3-4' : '4-5';
}

bool _matchesExactAgeGroup(AdminSyncedItem item, String expectedAgeGroup) {
  final normalized = _normalizeAgeGroup(
    item.ageGroup,
    fallbackIsPlayGroup: expectedAgeGroup == '3-4',
  );
  if (normalized != expectedAgeGroup) return false;

  final idLower = item.id.trim().toLowerCase();
  if (expectedAgeGroup == '4-5' &&
      (idLower.contains('_pg_') || idLower.endsWith('_pg'))) {
    return false;
  }
  if (expectedAgeGroup == '3-4' &&
      (idLower.contains('_kg_') || idLower.endsWith('_kg'))) {
    return false;
  }
  return true;
}

bool _resolveIsPlayGroupFromAge(dynamic childAge, dynamic childClass) {
  final String classStr = (childClass ?? '').toString().toLowerCase();
  if (classStr.contains('kinder') ||
      classStr.contains('kg') ||
      classStr.contains('4-5')) {
    return false;
  }
  if (classStr.contains('play') ||
      classStr.contains('pg') ||
      classStr.contains('3-4')) {
    return true;
  }

  final String ageStr = (childAge ?? '').toString();
  final int? parsedAge = int.tryParse(ageStr.trim());
  if (parsedAge != null) {
    return parsedAge < 4;
  }
  if (ageStr.contains('4') || ageStr.contains('5')) {
    return false;
  }
  return true;
}

bool _canEarnStarsInSection({
  required dynamic childAge,
  required String? childClass,
  required bool activeIsPlayGroup,
}) {
  final bool homeIsPlayGroup = _resolveIsPlayGroupFromAge(childAge, childClass);
  return homeIsPlayGroup == activeIsPlayGroup;
}

Future<int> _resolveTargetChildId(int? providedChildId) async {
  final int targetId = await db_helper.DatabaseHelper.instance
      .resolveTargetChildId(providedChildId);
  await db_helper.DatabaseHelper.instance.setActiveChildId(targetId);
  return targetId;
}

Future<int> _saveEnglishProgress({
  required int? childId,
  required dynamic childAge,
  required String? childClass,
  required String baseModuleName,
  required bool isPlayGroup,
  required int starsEarned,
  int completedLessons = 1,
  int totalLessons = 1,
  int minutesSpent = 1,
}) async {
  final bool allowedToEarnStars = _canEarnStarsInSection(
    childAge: childAge,
    childClass: childClass,
    activeIsPlayGroup: isPlayGroup,
  );

  final int effectiveStars = allowedToEarnStars ? starsEarned : 0;
  final int effectiveCompletedLessons =
      allowedToEarnStars ? completedLessons : 0;

  if (effectiveStars <= 0 && effectiveCompletedLessons <= 0) {
    return 0;
  }

  try {
    final int targetChildId = await _resolveTargetChildId(childId);
    final String ageSuffix = isPlayGroup ? 'pg' : 'kg';

    await db_helper.DatabaseHelper.instance.saveChildProgress(
      childId: targetChildId,
      moduleName: '${baseModuleName}_$ageSuffix',
      subjectKey: 'english',
      starsEarned: effectiveStars,
      completedLessons: effectiveCompletedLessons,
      totalLessons: totalLessons,
      minutesSpent: minutesSpent,
    );

    unawaited(
      AdminContentScan.instance.recordProgressAndSync(
        childId: targetChildId,
        childName: 'Child',
        ageGroup: isPlayGroup ? '3-4' : '4-5',
        moduleId: 'english_abc',
        itemId: '${baseModuleName}_$ageSuffix',
        stars: effectiveStars,
        subjectKey: 'english',
        subModule: 'learn_alphabets',
        itemType: baseModuleName.contains('quiz') ? 'quiz' : 'lesson',
        completedLessonsDelta: effectiveCompletedLessons,
      ),
    );

    return effectiveStars;
  } catch (e) {
    debugPrint('_saveEnglishProgress error: $e');
    return 0;
  }
}

class LearnAlphabetsScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const LearnAlphabetsScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<LearnAlphabetsScreen> createState() => _LearnAlphabetsScreenState();
}

class _LearnAlphabetsScreenState extends State<LearnAlphabetsScreen> {
  late bool isPlayGroup;
  int selectedIndex = 0;
  int totalStars = 0;
  int? _resolvedChildId;
  List<AdminSyncedItem> _adminLessons = const [];
  List<AdminSyncedItem> _adminQuizzes = const [];

  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    isPlayGroup = _resolveIsPlayGroupFromAge(widget.childAge, widget.childClass);
    AdminContentScan.instance.syncRevision.addListener(_onAdminSyncChanged);
    _initTts();
    _loadChildStars();
    _syncAdminContent();
  }

  void _onAdminSyncChanged() {
    if (!mounted) return;
    _syncAdminContent();
    _loadChildStars();
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onAdminSyncChanged);
    flutterTts.stop();
    super.dispose();
  }

  Future<void> _loadChildStars() async {
    final int targetId = await _resolveTargetChildId(widget.childId);
    final report =
        await db_helper.DatabaseHelper.instance.getReportForChild(targetId);
    if (!mounted) return;
    setState(() {
      _resolvedChildId = targetId;
      totalStars = report.totalStars;
    });
  }

  List<AdminSyncedItem> _strictFilterAdminItems(
    List<AdminSyncedItem> items, {
    required String expectedAgeGroup,
    required String expectedType,
  }) {
    return items.where((item) {
      if (!_matchesExactAgeGroup(item, expectedAgeGroup)) return false;
      final rawType = item.itemType.trim().toLowerCase();
      return expectedType == 'quiz'
          ? (rawType.contains('quiz') || rawType.contains('question'))
          : (rawType.isEmpty ||
              rawType.contains('lesson') ||
              rawType.contains('content'));
    }).toList();
  }

  Future<void> _syncAdminContent() async {
    final ageFilter = isPlayGroup ? '3-4' : '4-5';
    final rawLessons = await AdminContentScan.instance.fetchFilteredQuizItems(
      moduleId: 'english_abc',
      ageGroup: ageFilter,
      subModule: 'learn_alphabets',
      itemType: 'lesson',
    );
    final rawQuizzes = await AdminContentScan.instance.fetchFilteredQuizItems(
      moduleId: 'english_abc',
      ageGroup: ageFilter,
      subModule: 'learn_alphabets',
      itemType: 'quiz',
    );

    final lessons = _strictFilterAdminItems(
      rawLessons,
      expectedAgeGroup: ageFilter,
      expectedType: 'lesson',
    );
    final quizzes = _strictFilterAdminItems(
      rawQuizzes,
      expectedAgeGroup: ageFilter,
      expectedType: 'quiz',
    );

    debugPrint(
      'EN ABC sync ($ageFilter): lessons=${lessons.length}, quizzes=${quizzes.length}',
    );

    if (!mounted) return;
    setState(() {
      _adminLessons = lessons;
      _adminQuizzes = quizzes;
      final totalLen = _mergedAlphabetList().length;
      if (selectedIndex >= totalLen && totalLen > 0) {
        selectedIndex = totalLen - 1;
      }
    });
  }

  void _initTts() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.5);
  }

  Future<void> _speakText(String text) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🔊 Playing Audio: "$text"',
          style: const TextStyle(
              fontFamily: 'Rubik', fontWeight: FontWeight.bold),
        ),
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFF006689),
      ),
    );

    await flutterTts.stop();
    await flutterTts.speak(text);
  }

  final List<LetterModel> alphabetList = [
    LetterModel(capital: 'A', small: 'a', word: 'Apple', emoji: '🍎', ipa: 'A is for Apple', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'B', small: 'b', word: 'Ball', emoji: '⚽', ipa: 'B is for Ball', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'C', small: 'c', word: 'Cat', emoji: '🐱', ipa: 'C is for Cat', cardColor: const Color(0xFF73FDA3), textColor: const Color(0xFF006D39)),
    LetterModel(capital: 'D', small: 'd', word: 'Duck', emoji: '🦆', ipa: 'D is for Duck', cardColor: const Color(0xFFEAE8E2), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'E', small: 'e', word: 'Elephant', emoji: '🐘', ipa: 'E is for Elephant', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'F', small: 'f', word: 'Fish', emoji: '🐟', ipa: 'F is for Fish', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'G', small: 'g', word: 'Grapes', emoji: '🍇', ipa: 'G is for Grapes', cardColor: const Color(0xFFEAE8E2), textColor: const Color(0xFF006D39)),
    LetterModel(capital: 'H', small: 'h', word: 'House', emoji: '🏠', ipa: 'H is for House', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'I', small: 'i', word: 'Ice Cream', emoji: '🍦', ipa: 'I is for Ice Cream', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'J', small: 'j', word: 'Juice', emoji: '🧃', ipa: 'J is for Juice', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'K', small: 'k', word: 'Kite', emoji: '🪁', ipa: 'K is for Kite', cardColor: const Color(0xFF73FDA3), textColor: const Color(0xFF006D39)),
    LetterModel(capital: 'L', small: 'l', word: 'Lion', emoji: '🦁', ipa: 'L is for Lion', cardColor: const Color(0xFFEAE8E2), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'M', small: 'm', word: 'Monkey', emoji: '🐒', ipa: 'M is for Monkey', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'N', small: 'n', word: 'Nest', emoji: '🪹', ipa: 'N is for Nest', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'O', small: 'o', word: 'Owl', emoji: '🦉', ipa: 'O is for Owl', cardColor: const Color(0xFF73FDA3), textColor: const Color(0xFF006D39)),
    LetterModel(capital: 'P', small: 'p', word: 'Penguin', emoji: '🐧', ipa: 'P is for Penguin', cardColor: const Color(0xFFEAE8E2), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'Q', small: 'q', word: 'Queen', emoji: '👑', ipa: 'Q is for Queen', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'R', small: 'r', word: 'Rabbit', emoji: '🐰', ipa: 'R is for Rabbit', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'S', small: 's', word: 'Sun', emoji: '☀️', ipa: 'S is for Sun', cardColor: const Color(0xFF73FDA3), textColor: const Color(0xFF006D39)),
    LetterModel(capital: 'T', small: 't', word: 'Tree', emoji: '🌳', ipa: 'T is for Tree', cardColor: const Color(0xFFEAE8E2), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'U', small: 'u', word: 'Umbrella', emoji: '☂️', ipa: 'U is for Umbrella', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'V', small: 'v', word: 'Violin', emoji: '🎻', ipa: 'V is for Violin', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'W', small: 'w', word: 'Watch', emoji: '⌚', ipa: 'W is for Watch', cardColor: const Color(0xFF73FDA3), textColor: const Color(0xFF006D39)),
    LetterModel(capital: 'X', small: 'x', word: 'Xylophone', emoji: '🪗', ipa: 'X is for Xylophone', cardColor: const Color(0xFFEAE8E2), textColor: const Color(0xFF006689)),
    LetterModel(capital: 'Y', small: 'y', word: 'Yak', emoji: '🐂', ipa: 'Y is for Yak', cardColor: const Color(0xFFFFDDB6), textColor: const Color(0xFF845400)),
    LetterModel(capital: 'Z', small: 'z', word: 'Zebra', emoji: '🦓', ipa: 'Z is for Zebra', cardColor: const Color(0xFFC2E8FF), textColor: const Color(0xFF006689)),
  ];

  List<LetterModel> _mergedAlphabetList() {
    if (_adminLessons.isEmpty) return alphabetList;
    return AdminContentScan.instance.mergeWithBaseList<LetterModel>(
      baseItems: alphabetList,
      adminItems: _adminLessons,
      getId: (item) => item.capital.toLowerCase(),
      convertItem: (adminItem, existing) {
        final rawWord = adminItem.questionEn.isNotEmpty
            ? adminItem.questionEn.trim()
            : (existing?.word ?? adminItem.id);
        final keyLetter = adminItem.correctAnswer.trim().isNotEmpty
            ? adminItem.correctAnswer.trim().substring(0, 1).toUpperCase()
            : (existing?.capital ?? rawWord.substring(0, 1).toUpperCase());
        final capital = keyLetter;
        final small = capital.toLowerCase();
        final emoji = _emojiForWord(
          rawWord,
          fallback: existing?.emoji ?? '⭐',
        );
        return LetterModel(
          capital: capital,
          small: small,
          word: rawWord,
          emoji: emoji,
          ipa: '$capital is for $rawWord',
          cardColor: existing?.cardColor ?? const Color(0xFFC2E8FF),
          textColor: existing?.textColor ?? const Color(0xFF006689),
        );
      },
    );
  }

  void _showMoreAlphabetsSheet() {
    final fullList = _mergedAlphabetList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFBF9F3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext sheetContext) {
        final List<LetterModel> iToZList =
            fullList.length > 8 ? fullList.sublist(8) : const [];

        return Container(
          height: MediaQuery.of(sheetContext).size.height * 0.8,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAE8E2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'All Alphabets (I - Z)',
                style: TextStyle(fontFamily: 'Rubik', fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: iToZList.length,
                  itemBuilder: (ctx, index) {
                    final item = iToZList[index];
                    final int originalIndex = index + 8;
                    final isSelected = selectedIndex == originalIndex;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedIndex = originalIndex;
                        });
                        Navigator.pop(sheetContext);
                        _speakText(item.ipa);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: item.cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: isSelected ? Border.all(color: const Color(0xFF006689), width: 2.5) : null,
                          boxShadow: const [BoxShadow(color: Colors.black12, offset: Offset(0, 3), blurRadius: 2)],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(item.emoji, style: const TextStyle(fontSize: 24)),
                                const Icon(Icons.volume_up, size: 14, color: Color(0xFF006689)),
                              ],
                            ),
                            Text('${item.capital}${item.small}', style: TextStyle(fontFamily: 'Rubik', fontSize: 18, fontWeight: FontWeight.w900, color: item.textColor)),
                            if (!isPlayGroup)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  '${item.word} (${item.capital})',
                                  style: TextStyle(fontFamily: 'Rubik', fontSize: 9, fontWeight: FontWeight.bold, color: item.textColor),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullList = _mergedAlphabetList();
    final safeIndex = selectedIndex.clamp(0, fullList.length - 1);
    final currentLetter = fullList[safeIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0EEE8),
                                borderRadius: BorderRadius.circular(21),
                                boxShadow: const [BoxShadow(color: Color(0xFFDBDAD4), offset: Offset(0, 3), blurRadius: 0)],
                              ),
                              child: const Icon(Icons.arrow_back, color: Color(0xFF006689), size: 22),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text('WONDERKIDS', style: TextStyle(fontFamily: 'Rubik', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF006689))),
                              Text('Learn Alphabets (A-Z)', style: TextStyle(fontFamily: 'Rubik', fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19))),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFDDB6),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [BoxShadow(color: Color(0xFFFFB958), offset: Offset(0, 3), blurRadius: 0)],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Color(0xFF845400), size: 16),
                            const SizedBox(width: 4),
                            Text('$totalStars', style: const TextStyle(fontFamily: 'Rubik', fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EEE8),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() => isPlayGroup = true);
                                    _syncAdminContent();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isPlayGroup ? const Color(0xFF2BB0E6) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '🧸 Play Group (3-4)',
                                      style: TextStyle(fontFamily: 'Rubik', fontSize: 12, fontWeight: FontWeight.bold, color: isPlayGroup ? Colors.white : const Color(0xFF3E484F)),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() => isPlayGroup = false);
                                    _syncAdminContent();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: !isPlayGroup ? const Color(0xFF2BB0E6) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '🎒 Kinder (4-5)',
                                      style: TextStyle(fontFamily: 'Rubik', fontSize: 12, fontWeight: FontWeight.bold, color: !isPlayGroup ? Colors.white : const Color(0xFF3E484F)),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [BoxShadow(color: Color(0xFFEAE8E2), offset: Offset(0, 6), blurRadius: 0)],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: const Color(0xFF73FDA3), borderRadius: BorderRadius.circular(20)),
                                    child: Text('Letter ${safeIndex + 1} of ${fullList.length}', style: const TextStyle(fontFamily: 'Rubik', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF00210D))),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: const Color(0xFFF0EEE8), borderRadius: BorderRadius.circular(20)),
                                    child: Text(isPlayGroup ? 'PG Mode' : 'KG Mode', style: const TextStyle(fontFamily: 'Rubik', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF006689))),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () => _speakText(currentLetter.word),
                                child: Container(
                                  height: 160,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFC2E8FF).withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(currentLetter.emoji, style: const TextStyle(fontSize: 80)),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('${currentLetter.capital}${currentLetter.small}', style: TextStyle(fontFamily: 'Rubik', fontSize: 32, fontWeight: FontWeight.w900, color: currentLetter.textColor)),
                                  const SizedBox(width: 8),
                                  Text(currentLetter.emoji, style: const TextStyle(fontSize: 28)),
                                ],
                              ),
                              Text(currentLetter.ipa, style: const TextStyle(fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19))),
                              const SizedBox(height: 14),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFEAE8E2),
                                  foregroundColor: const Color(0xFF1B1C19),
                                  minimumSize: const Size(double.infinity, 46),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
                                ),
                                onPressed: () => _speakText(currentLetter.ipa),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.volume_up, color: Color(0xFF006689), size: 18),
                                    const SizedBox(width: 6),
                                    Text('Tap to Hear "${currentLetter.ipa}"', style: const TextStyle(fontFamily: 'Rubik', fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF006689))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Explore Letters', style: TextStyle(fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: const Color(0xFFEAE8E2), borderRadius: BorderRadius.circular(12)),
                              child: Text('${fullList.length} Total', style: const TextStyle(fontFamily: 'Rubik', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF3E484F))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 0.9,
                          ),
                          itemCount: 9,
                          itemBuilder: (context, index) {
                            if (index == 8) {
                              return GestureDetector(
                                onTap: _showMoreAlphabetsSheet,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE4E2DD),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: const [BoxShadow(color: Colors.black12, offset: Offset(0, 3), blurRadius: 2)],
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.grid_view_rounded, color: Color(0xFF006689), size: 26),
                                      SizedBox(height: 4),
                                      Text('More', style: TextStyle(fontFamily: 'Rubik', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF006689))),
                                      Text('I to Z ➔', style: TextStyle(fontFamily: 'Nunito Sans', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6E7980))),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final item = fullList[index];
                            final isSelected = safeIndex == index;

                            return GestureDetector(
                              onTap: () {
                                setState(() => selectedIndex = index);
                                _speakText(item.ipa);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: item.cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: isSelected ? Border.all(color: const Color(0xFF006689), width: 2.5) : null,
                                  boxShadow: const [BoxShadow(color: Colors.black12, offset: Offset(0, 3), blurRadius: 2)],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(item.emoji, style: const TextStyle(fontSize: 24)),
                                        GestureDetector(
                                          onTap: () => _speakText(item.word),
                                          child: Icon(Icons.volume_up, size: 14, color: item.textColor),
                                        ),
                                      ],
                                    ),
                                    Text('${item.capital}${item.small}', style: TextStyle(fontFamily: 'Rubik', fontSize: 18, fontWeight: FontWeight.w900, color: item.textColor)),
                                    if (!isPlayGroup)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(10)),
                                        child: Text(
                                          '${item.word} (${item.capital})',
                                          style: TextStyle(fontFamily: 'Rubik', fontSize: 9, fontWeight: FontWeight.bold, color: item.textColor),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () async {
                            final earnedStars = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LetterQuizScreen(
                                  isPlayGroup: isPlayGroup,
                                  alphabetList: fullList,
                                  extraAdminQuizzes: _adminQuizzes,
                                  childId: _resolvedChildId ?? widget.childId,
                                  childAge: widget.childAge,
                                  childClass: widget.childClass,
                                ),
                              ),
                            );
                            if (earnedStars != null && earnedStars is int && mounted) {
                              await _loadChildStars();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFAA1D),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [BoxShadow(color: Color(0xFF845400), offset: Offset(0, 5), blurRadius: 0)],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(21)),
                                      alignment: Alignment.center,
                                      child: const Icon(Icons.sports_esports, color: Color(0xFF845400), size: 22),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text("Letter Quiz! 🎯", style: TextStyle(fontFamily: 'Rubik', fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF2A1800))),
                                        Text('Match sounds & earn 3 stars!', style: TextStyle(fontFamily: 'Nunito Sans', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6A4300))),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: const Icon(Icons.arrow_forward, color: Color(0xFF845400), size: 18),
                                ),
                              ],
                            ),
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
    );
  }
}

class TracingScreen extends StatefulWidget {
  final LetterModel letter;
  final bool isPlayGroup;
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const TracingScreen({
    Key? key,
    required this.letter,
    required this.isPlayGroup,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  final List<Offset?> points = [];
  final GlobalKey _traceKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final bool canEarnStars = _canEarnStarsInSection(
      childAge: widget.childAge,
      childClass: widget.childClass,
      activeIsPlayGroup: widget.isPlayGroup,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Color(0xFF1B1C19)),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text("Practice Tracing '${widget.letter.capital}'", style: const TextStyle(fontFamily: 'Rubik', color: Color(0xFF1B1C19), fontWeight: FontWeight.bold, fontSize: 16)),
                      TextButton(
                        onPressed: () => setState(() => points.clear()),
                        child: const Text('Clear', style: TextStyle(fontFamily: 'Rubik', color: Colors.red, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text('Trace with your finger below ✍️', style: TextStyle(fontFamily: 'Nunito Sans', fontSize: 13, color: Color(0xFF6E7980))),
                        const SizedBox(height: 12),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) {
                                final box = _traceKey.currentContext?.findRenderObject() as RenderBox?;
                                if (box == null) return;
                                setState(() => points.add(box.globalToLocal(details.globalPosition)));
                              },
                              onPanUpdate: (details) {
                                final box = _traceKey.currentContext?.findRenderObject() as RenderBox?;
                                if (box == null) return;
                                setState(() => points.add(box.globalToLocal(details.globalPosition)));
                              },
                              onPanEnd: (_) => setState(() => points.add(null)),
                              child: Container(
                                key: _traceKey,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(color: const Color(0xFF2BB0E6), width: 3),
                                  boxShadow: const [BoxShadow(color: Color(0xFFEAE8E2), offset: Offset(0, 6), blurRadius: 0)],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Text(
                                      '${widget.letter.capital}   ${widget.letter.small}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 90,
                                        fontWeight: FontWeight.w900,
                                        color: widget.isPlayGroup
                                            ? const Color(0xFF2BB0E6).withOpacity(0.3)
                                            : const Color(0xFFEAE8E2).withOpacity(0.6),
                                      ),
                                    ),
                                    CustomPaint(
                                      painter: TracingPainter(points: points),
                                      size: Size.infinite,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF24BC6B),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                            onPressed: () async {
                              final int savedStars = await _saveEnglishProgress(
                                childId: widget.childId,
                                childAge: widget.childAge,
                                childClass: widget.childClass,
                                baseModuleName: 'english_tracing_${widget.letter.capital.toLowerCase()}',
                                isPlayGroup: widget.isPlayGroup,
                                starsEarned: 1,
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    savedStars > 0
                                        ? '🎉 Great Job! +$savedStars Star Saved!'
                                        : '✨ Practice Complete! Stars apply to your own age group.',
                                  ),
                                ),
                              );
                              Navigator.pop(context, savedStars);
                            },
                            child: Text(
                              canEarnStars ? 'Complete & Earn Star ⭐' : 'Complete Practice ✓',
                              style: const TextStyle(fontFamily: 'Rubik', fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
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
    );
  }
}

class TracingPainter extends CustomPainter {
  final List<Offset?> points;
  TracingPainter({required this.points});

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;

  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = const Color(0xFF006689)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      } else if (points[i] != null && points[i + 1] == null) {
        canvas.drawCircle(points[i]!, 4.0, paint);
      }
    }
  }
}

class LetterQuizScreen extends StatefulWidget {
  final bool isPlayGroup;
  final List<LetterModel> alphabetList;
  final List<AdminSyncedItem> extraAdminQuizzes;
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const LetterQuizScreen({
    Key? key,
    required this.isPlayGroup,
    required this.alphabetList,
    this.extraAdminQuizzes = const [],
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<LetterQuizScreen> createState() => _LetterQuizScreenState();
}

class _LetterQuizScreenState extends State<LetterQuizScreen> {
  int currentQuestionIndex = 0;
  int userScore = 0;
  int earnedStarsTotal = 0;
  String? selectedOption;
  bool isAnswered = false;
  late List<QuizQuestion> activeQuestions;
  late List<AdminSyncedItem> _liveAdminQuizzes;

  @override
  void initState() {
    super.initState();
    _liveAdminQuizzes = List<AdminSyncedItem>.from(widget.extraAdminQuizzes);
    AdminContentScan.instance.syncRevision.addListener(_onQuizSyncChanged);
    _initializeQuiz();
    unawaited(_refreshAdminQuizzesFromSync());
  }

  void _onQuizSyncChanged() {
    if (!mounted) return;
    unawaited(_refreshAdminQuizzesFromSync());
  }

  Future<void> _refreshAdminQuizzesFromSync() async {
    try {
      final ageFilter = widget.isPlayGroup ? '3-4' : '4-5';
      final fetched = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'english_abc',
        ageGroup: ageFilter,
        subModule: 'learn_alphabets',
        itemType: 'quiz',
      );
      final filtered = fetched.where((item) {
        if (!_matchesExactAgeGroup(item, ageFilter)) return false;
        final rawType = item.itemType.trim().toLowerCase();
        return rawType.isEmpty ||
            rawType.contains('quiz') ||
            rawType.contains('question');
      }).toList();

      if (!mounted) return;
      setState(() {
        _liveAdminQuizzes = filtered;
        _initializeQuiz();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onQuizSyncChanged);
    super.dispose();
  }

  void _initializeQuiz() {
    final String expectedAgeGroup = widget.isPlayGroup ? '3-4' : '4-5';
    final List<QuizQuestion> adminQuestions = [];

    for (final adminQ in _liveAdminQuizzes) {
      if (!_matchesExactAgeGroup(adminQ, expectedAgeGroup)) continue;

      final itemType = adminQ.itemType.trim().toLowerCase();
      if (itemType.isNotEmpty &&
          !itemType.contains('quiz') &&
          !itemType.contains('question')) {
        continue;
      }

      final opts = adminQ.options
          .map((o) => o.trim())
          .where((o) => o.isNotEmpty)
          .toList();
      final fallbackOpts = <String>[
        if (adminQ.correctAnswer.trim().isNotEmpty)
          adminQ.correctAnswer.trim(),
        'Apple',
        'Ball',
      ];
      final effectiveOpts = opts.isNotEmpty ? opts : fallbackOpts;

      final mappedOpts = effectiveOpts.map((word) {
        final ch = word.isNotEmpty ? word.substring(0, 1).toUpperCase() : 'A';
        return <String, String>{
          'word': word,
          'label': widget.isPlayGroup
              ? '$ch${ch.toLowerCase()} ($word)'
              : word.split('').join(' - '),
        };
      }).toList();

      final correct = adminQ.correctAnswer.trim().isNotEmpty
          ? adminQ.correctAnswer.trim()
          : mappedOpts.first['word']!;

      adminQuestions.add(
        QuizQuestion(
          id: adminQ.id,
          questionText: adminQ.questionEn.isNotEmpty
              ? adminQ.questionEn
              : (widget.isPlayGroup
                  ? 'Which word starts with this emoji?'
                  : 'Select the correct spelling:'),
          emoji: _emojiForWord(correct, fallback: '⭐'),
          correctAnswer: correct,
          options: mappedOpts,
          isAdminItem: true,
        ),
      );
    }

    // Always build the 10-question default pool first
    final List<QuizQuestion> basePool = [];
    for (var item in widget.alphabetList) {
      List<LetterModel> otherLetters =
          widget.alphabetList.where((l) => l.word != item.word).toList()
            ..shuffle(Random());
      if (otherLetters.length < 2) continue;
      List currentOptions = [
        {
          'word': item.word,
          'label': widget.isPlayGroup
              ? '${item.capital}${item.small} (${item.word})'
              : item.word.split('').join(' - ')
        },
        {
          'word': otherLetters[0].word,
          'label': widget.isPlayGroup
              ? '${otherLetters[0].capital}${otherLetters[0].small} (${otherLetters[0].word})'
              : otherLetters[0].word.split('').join(' - ')
        },
        {
          'word': otherLetters[1].word,
          'label': widget.isPlayGroup
              ? '${otherLetters[1].capital}${otherLetters[1].small} (${otherLetters[1].word})'
              : otherLetters[1].word.split('').join(' - ')
        },
      ];
      currentOptions.shuffle(Random());

      basePool.add(
        QuizQuestion(
          id: 'base_${item.capital.toLowerCase()}',
          questionText: widget.isPlayGroup
              ? 'Which word starts with this emoji?'
              : 'Select the correct spelling:',
          emoji: item.emoji,
          correctAnswer: item.word,
          options: currentOptions,
        ),
      );
    }

    basePool.shuffle(Random());
    final baseCount = basePool.length >= 10 ? 10 : basePool.length;
    final baseTen = basePool.sublist(0, baseCount);

    // Deduplicate admin items by ID first, never dropping them just because baseTen has a similar word
    final seenIds = baseTen.map((q) => q.id.toLowerCase()).toSet();
    final uniqueAdmin = <QuizQuestion>[];
    for (final q in adminQuestions) {
      final key = q.id.trim().toLowerCase();
      if (key.isNotEmpty && seenIds.contains(key)) continue;
      if (key.isNotEmpty) seenIds.add(key);
      uniqueAdmin.add(q);
    }

    activeQuestions = [...baseTen, ...uniqueAdmin];
    currentQuestionIndex = 0;
    userScore = 0;
    earnedStarsTotal = 0;
    isAnswered = false;
    selectedOption = null;
  }

  void _handleOptionTap(String optionWord) {
    if (isAnswered) return;

    final bool canEarnStars = _canEarnStarsInSection(
      childAge: widget.childAge,
      childClass: widget.childClass,
      activeIsPlayGroup: widget.isPlayGroup,
    );

    setState(() {
      selectedOption = optionWord;
      isAnswered = true;
      if (optionWord == activeQuestions[currentQuestionIndex].correctAnswer) {
        userScore++;
        if (canEarnStars) {
          earnedStarsTotal += 3;
        }
      }
    });
  }

  void _nextQuestion() {
    if (currentQuestionIndex < activeQuestions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        isAnswered = false;
        selectedOption = null;
      });
    } else {
      _showResultDialog();
    }
  }

  void _showResultDialog() {
    final bool canEarnStars = _canEarnStarsInSection(
      childAge: widget.childAge,
      childClass: widget.childClass,
      activeIsPlayGroup: widget.isPlayGroup,
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: const Color(0xFFFBF9F3),
        title: Column(
          children: const [
            Text('🥳', style: TextStyle(fontSize: 48)),
            SizedBox(height: 6),
            Text('Quiz Completed!', style: TextStyle(fontFamily: 'Rubik', fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF006689))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('You scored $userScore out of ${activeQuestions.length}!', style: const TextStyle(fontFamily: 'Rubik', fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19))),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFFFDDB6), borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.star, color: Color(0xFF845400), size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      canEarnStars
                          ? 'Earned Stars: +$earnedStarsTotal ⭐'
                          : 'Practice Mode: 0 Stars (Other Age Group)',
                      style: const TextStyle(fontFamily: 'Rubik', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF845400)),
                      textAlign: TextAlign.center,
                      softWrap: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFB958),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
              ),
              onPressed: () async {
                final int savedStars = await _saveEnglishProgress(
                  childId: widget.childId,
                  childAge: widget.childAge,
                  childClass: widget.childClass,
                  baseModuleName: 'english_letter_quiz',
                  isPlayGroup: widget.isPlayGroup,
                  starsEarned: earnedStarsTotal,
                  completedLessons: userScore > 0 ? 1 : 0,
                  totalLessons: 1,
                );
                if (!mounted) return;
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop(savedStars);
              },
              child: const Text('Save & Back to Dashboard ➔', style: TextStyle(fontFamily: 'Rubik', fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2A1800))),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentQ = activeQuestions[currentQuestionIndex];
    final progress = (currentQuestionIndex + 1) / activeQuestions.length;
    final bool canEarnStars = _canEarnStarsInSection(
      childAge: widget.childAge,
      childClass: widget.childClass,
      activeIsPlayGroup: widget.isPlayGroup,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                AppBar(
                  backgroundColor: const Color(0xFFFBF9F3),
                  elevation: 0,
                  leading: InkWell(
                    onTap: () => Navigator.pop(context, 0),
                    child: Container(
                      margin: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: Color(0xFFF0EEE8), shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_back, color: Color(0xFF1B1C19), size: 20),
                    ),
                  ),
                  title: Text(widget.isPlayGroup ? 'Play Group Quiz 🧸' : 'Kindergarten Quiz 🎒', style: const TextStyle(fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19))),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(color: const Color(0xFFC2E8FF), borderRadius: BorderRadius.circular(20)),
                              child: Text('Question ${currentQuestionIndex + 1} of ${activeQuestions.length} 🌟', style: const TextStyle(fontFamily: 'Rubik', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF006689))),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(color: const Color(0xFF73FDA3), borderRadius: BorderRadius.circular(20)),
                              child: Text(
                                canEarnStars ? '+3 Stars / Correct' : 'Practice Only',
                                style: const TextStyle(fontFamily: 'Rubik', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF00210D)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFEAE8E2),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFB958)),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: const [BoxShadow(color: Color(0xFFEAE8E2), offset: Offset(0, 6), blurRadius: 0)],
                          ),
                          child: Column(
                            children: [
                              Container(
                                height: 95,
                                width: 95,
                                decoration: BoxDecoration(color: const Color(0xFFC2E8FF).withOpacity(0.3), shape: BoxShape.circle),
                                alignment: Alignment.center,
                                child: Text(currentQ.emoji, style: const TextStyle(fontSize: 50)),
                              ),
                              const SizedBox(height: 12),
                              Text(currentQ.questionText, style: const TextStyle(fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1B1C19)), textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Column(
                          children: currentQ.options.map((option) {
                            final String optWord = option['word']!;
                            final bool isSelected = selectedOption == optWord;
                            final bool isCorrect = optWord == currentQ.correctAnswer;

                            Color cardBg = Colors.white;
                            Color borderColor = const Color(0xFFEAE8E2);

                            if (isAnswered) {
                              if (isCorrect) {
                                cardBg = const Color(0xFF73FDA3).withOpacity(0.3);
                                borderColor = const Color(0xFF006D39);
                              } else if (isSelected) {
                                cardBg = const Color(0xFFFFDAD6);
                                borderColor = Colors.red;
                              }
                            }

                            return GestureDetector(
                              onTap: () => _handleOptionTap(optWord),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: borderColor, width: isAnswered && (isCorrect || isSelected) ? 2.5 : 1),
                                  boxShadow: const [BoxShadow(color: Color(0xFFEAE8E2), offset: Offset(0, 4), blurRadius: 0)],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(option['label']!, style: const TextStyle(fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19))),
                                    if (isAnswered && isCorrect)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(color: const Color(0xFF006D39), borderRadius: BorderRadius.circular(12)),
                                        child: const Text('Correct! ✅', style: TextStyle(fontFamily: 'Rubik', fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (isAnswered) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFB958),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                elevation: 0,
                              ),
                              onPressed: _nextQuestion,
                              child: Text(currentQuestionIndex < activeQuestions.length - 1 ? 'Next Question ➔' : 'See Final Results 🎉', style: const TextStyle(fontFamily: 'Rubik', fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF2A1800))),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}