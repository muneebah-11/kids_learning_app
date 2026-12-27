import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';

void main() {
  runApp(const FindNumbersQuizApp());
}

class FindNumbersQuizApp extends StatelessWidget {
  const FindNumbersQuizApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Find Numbers Quiz - WonderKids',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const FindNumbersQuizScreen(),
    );
  }
}

String _resolveCountingModeFromAge(dynamic childAge, dynamic childClass) {
  final String classStr = (childClass ?? '').toString().toLowerCase();
  if (classStr.contains('kinder') ||
      classStr.contains('kg') ||
      classStr.contains('4-5')) {
    return 'KG';
  }
  if (classStr.contains('play') ||
      classStr.contains('pg') ||
      classStr.contains('3-4')) {
    return 'PG';
  }

  final String ageStr = (childAge ?? '').toString();
  final int? parsedAge = int.tryParse(ageStr.trim());
  if (parsedAge != null) {
    return parsedAge >= 4 ? 'KG' : 'PG';
  }
  if (ageStr.contains('4') || ageStr.contains('5')) {
    return 'KG';
  }
  return 'PG';
}

String _normalizeQuizAgeGroup(dynamic rawAgeGroup, {required String fallbackMode}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackMode == 'KG' ? '4-5' : '3-4';
}

Future<int> _resolveCountingChildId(int? providedChildId) async {
  return DatabaseHelper.instance.resolveTargetChildId(providedChildId);
}

class QuestionPG {
  final int target;
  final String targetUrdu;
  final List<int> options;
  final List<String> optionsUrdu;

  QuestionPG({
    required this.target,
    required this.targetUrdu,
    required this.options,
    required this.optionsUrdu,
  });
}

class QuestionKG {
  final List<String> sequence;
  final int missingIndex;
  final int answer;
  final String answerUrdu;
  final List<int> options;
  final List<String> optionsUrdu;

  QuestionKG({
    required this.sequence,
    required this.missingIndex,
    required this.answer,
    required this.answerUrdu,
    required this.options,
    required this.optionsUrdu,
  });
}

class FindNumbersQuizScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const FindNumbersQuizScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<FindNumbersQuizScreen> createState() => _FindNumbersQuizScreenState();
}

class _FindNumbersQuizScreenState extends State<FindNumbersQuizScreen>
    with TickerProviderStateMixin {
  late String currentMode;
  late String childProfileMode;
  bool isUrdu = false;
  int currentQuestionIndex = 0;
  int round = 1;
  int maxRounds = 5;
  int starCount = 0;
  int progressPercent = 20;
  bool isProcessing = false;
  bool hintUsed = false;
  int? disabledOptionIndex;
  int? filledSequenceAnswer;

  late FlutterTts flutterTts;

  late AnimationController _pipPulseController;
  late AnimationController _cardShakeController;

  String? toastMessage;
  Color toastBgColor = const Color(0xFF30312D);
  Color toastTextColor = const Color(0xFFF2F1EB);
  bool showToastFlag = false;

  List<Widget> sparkleParticles = [];

  final List<QuestionPG> _basePgQuestions = [
    QuestionPG(
      target: 3,
      targetUrdu: '۳',
      options: [3, 7, 2, 9],
      optionsUrdu: ['۳', '۷', '۲', '۹'],
    ),
    QuestionPG(
      target: 5,
      targetUrdu: '۵',
      options: [4, 5, 8, 1],
      optionsUrdu: ['۴', '۵', '۸', '۱'],
    ),
    QuestionPG(
      target: 8,
      targetUrdu: '۸',
      options: [6, 8, 10, 3],
      optionsUrdu: ['۶', '۸', '۱۰', '۳'],
    ),
    QuestionPG(
      target: 2,
      targetUrdu: '۲',
      options: [2, 6, 9, 4],
      optionsUrdu: ['۲', '۶', '۹', '۴'],
    ),
    QuestionPG(
      target: 6,
      targetUrdu: '۶',
      options: [9, 1, 6, 7],
      optionsUrdu: ['۹', '۱', '۶', '۷'],
    ),
  ];

  final List<QuestionKG> _baseKgQuestions = [
    QuestionKG(
      sequence: ['5', '6', '?', '8'],
      missingIndex: 2,
      answer: 7,
      answerUrdu: '۷',
      options: [7, 9, 10, 4],
      optionsUrdu: ['۷', '۹', '۱۰', '۴'],
    ),
    QuestionKG(
      sequence: ['14', '15', '?', '17'],
      missingIndex: 2,
      answer: 16,
      answerUrdu: '۱۶',
      options: [13, 16, 18, 12],
      optionsUrdu: ['۱۳', '۱۶', '۱۸', '۱۲'],
    ),
    QuestionKG(
      sequence: ['9', '?', '11', '12'],
      missingIndex: 1,
      answer: 10,
      answerUrdu: '۱۰',
      options: [8, 10, 14, 7],
      optionsUrdu: ['۸', '۱۰', '۱۴', '۷'],
    ),
    QuestionKG(
      sequence: ['?', '2', '3', '4'],
      missingIndex: 0,
      answer: 1,
      answerUrdu: '۱',
      options: [5, 0, 1, 6],
      optionsUrdu: ['۵', '۰', '۱', '۶'],
    ),
    QuestionKG(
      sequence: ['17', '18', '19', '?'],
      missingIndex: 3,
      answer: 20,
      answerUrdu: '۲۰',
      options: [16, 21, 20, 15],
      optionsUrdu: ['۱۶', '۲۱', '۲۰', '۱۵'],
    ),
  ];

  late List<QuestionPG> pgQuestions;
  late List<QuestionKG> kgQuestions;

  final List cardBadgeAccents = [
    {
      'bg': const Color(0xFFC2E8FF),
      'text': const Color(0xFF001E2C),
      'badge': '1'
    },
    {
      'bg': const Color(0xFFFFDDB6),
      'text': const Color(0xFF2A1800),
      'badge': '2'
    },
    {
      'bg': const Color(0xFF73FDA3),
      'text': const Color(0xFF00210D),
      'badge': '3'
    },
    {
      'bg': const Color(0xFFE4E2DD),
      'text': const Color(0xFF006689),
      'badge': '4'
    },
  ];

  final List<Color> sequenceBoxColors = [
    const Color(0xFFE3F2FD),
    const Color(0xFFE8F5E9),
    const Color(0xFFFFF3E0),
    const Color(0xFFF3E5F5),
  ];

  bool get _isMatchingSection => currentMode == childProfileMode;

  @override
  void initState() {
    super.initState();
    pgQuestions = List<QuestionPG>.from(_basePgQuestions);
    kgQuestions = List<QuestionKG>.from(_baseKgQuestions);
    childProfileMode =
        _resolveCountingModeFromAge(widget.childAge, widget.childClass);
    currentMode = childProfileMode;
    maxRounds = currentMode == 'KG' ? kgQuestions.length : pgQuestions.length;
    progressPercent = ((1 / maxRounds) * 100).round().clamp(0, 100);

    AdminContentScan.instance.syncRevision.addListener(_onSyncRevisionChanged);
    _loadInitialStars();
    _initTts();
    _syncAdminQuizItems();

    _pipPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _cardShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  void _onSyncRevisionChanged() {
    if (!mounted || isProcessing) return;
    _syncAdminQuizItems();
    _loadInitialStars();
  }

  String _toUrduDigits(int n) {
    const map = {
      '0': '۰',
      '1': '۱',
      '2': '۲',
      '3': '۳',
      '4': '۴',
      '5': '۵',
      '6': '۶',
      '7': '۷',
      '8': '۸',
      '9': '۹',
    };
    return n.toString().split('').map((c) => map[c] ?? c).join();
  }

  Future<void> _syncAdminQuizItems() async {
    final modeSnapshot = currentMode;
    final expectedAgeGroup = modeSnapshot == 'KG' ? '4-5' : '3-4';
    try {
      final rawItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'math',
        ageGroup: expectedAgeGroup,
        subModule: 'find_numbers_quiz',
        itemType: 'quiz',
        strictSubModule: false,
        strictItemType: false,
      );
      if (!mounted) return;

      final filteredItems = rawItems.where((item) {
        if (item.isDeleted) return false;
        final itemType =
            (item as dynamic).itemType?.toString().toLowerCase() ?? 'quiz';
        if (itemType.isNotEmpty && itemType != 'quiz') return false;
        try {
          final itemAge = _normalizeQuizAgeGroup(
            (item as dynamic).ageGroup,
            fallbackMode: modeSnapshot,
          );
          return itemAge == expectedAgeGroup;
        } catch (_) {
          return true;
        }
      }).toList();

      if (modeSnapshot == 'PG') {
        if (filteredItems.isEmpty) {
          setState(() {
            pgQuestions = List<QuestionPG>.from(_basePgQuestions);
            maxRounds = pgQuestions.length;
            currentQuestionIndex = 0;
            round = 1;
            filledSequenceAnswer = null;
            disabledOptionIndex = null;
            hintUsed = false;
            progressPercent = ((1 / maxRounds) * 100).round().clamp(0, 100);
          });
          return;
        }

        final syncedPg = filteredItems.map((adminItem) {
          final target = int.tryParse(adminItem.correctAnswer.trim()) ?? 3;
          final opts = adminItem.options
              .map((o) => int.tryParse(o.trim()))
              .whereType<int>()
              .toList();
          if (!opts.contains(target)) {
            opts.insert(0, target);
          }
          final fallbackPool = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
          for (final candidate in fallbackPool) {
            if (opts.length >= 4) break;
            if (!opts.contains(candidate)) opts.add(candidate);
          }
          final finalOpts = opts.take(4).toList();
          return QuestionPG(
            target: target,
            targetUrdu: _toUrduDigits(target),
            options: finalOpts,
            optionsUrdu: finalOpts.map(_toUrduDigits).toList(),
          );
        }).toList();

        setState(() {
          pgQuestions = [...syncedPg, ..._basePgQuestions];
          maxRounds = pgQuestions.length;
          currentQuestionIndex = 0;
          round = 1;
          filledSequenceAnswer = null;
          disabledOptionIndex = null;
          hintUsed = false;
          progressPercent = ((1 / maxRounds) * 100).round().clamp(0, 100);
        });
      } else {
        if (filteredItems.isEmpty) {
          setState(() {
            kgQuestions = List<QuestionKG>.from(_baseKgQuestions);
            maxRounds = kgQuestions.length;
            currentQuestionIndex = 0;
            round = 1;
            filledSequenceAnswer = null;
            disabledOptionIndex = null;
            hintUsed = false;
            progressPercent = ((1 / maxRounds) * 100).round().clamp(0, 100);
          });
          return;
        }

        final syncedKg = filteredItems.map((adminItem) {
          final answer = int.tryParse(adminItem.correctAnswer.trim()) ?? 10;
          final opts = adminItem.options
              .map((o) => int.tryParse(o.trim()))
              .whereType<int>()
              .toList();
          if (!opts.contains(answer)) {
            opts.insert(0, answer);
          }
          final fallbackPool = [
            answer + 1,
            answer - 1,
            answer + 2,
            answer - 2,
            answer + 3,
          ];
          for (final candidate in fallbackPool) {
            if (opts.length >= 4) break;
            if (candidate >= 0 && !opts.contains(candidate)) {
              opts.add(candidate);
            }
          }
          final finalOpts = opts.take(4).toList();

          final rawSeq = adminItem.questionEn
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
          final hasValidSeq = rawSeq.length == 4 && rawSeq.contains('?');
          final seq = hasValidSeq
              ? rawSeq
              : [
                  '${max(0, answer - 2)}',
                  '${max(0, answer - 1)}',
                  '?',
                  '${answer + 1}',
                ];
          final missingIdx = hasValidSeq ? rawSeq.indexOf('?') : 2;

          return QuestionKG(
            sequence: seq,
            missingIndex: missingIdx,
            answer: answer,
            answerUrdu: _toUrduDigits(answer),
            options: finalOpts,
            optionsUrdu: finalOpts.map(_toUrduDigits).toList(),
          );
        }).toList();

        setState(() {
          kgQuestions = [...syncedKg, ..._baseKgQuestions];
          maxRounds = kgQuestions.length;
          currentQuestionIndex = 0;
          round = 1;
          filledSequenceAnswer = null;
          disabledOptionIndex = null;
          hintUsed = false;
          progressPercent = ((1 / maxRounds) * 100).round().clamp(0, 100);
        });
      }
    } catch (e) {
      debugPrint('FindNumbersQuiz admin sync error: $e');
    }
  }

  Future<void> _initTts() async {
    flutterTts = FlutterTts();
    await flutterTts.setLanguage(isUrdu ? "ur-PK" : "en-US");
    await flutterTts.setSpeechRate(0.5);
  }

  Future<void> _speak(String text) async {
    await flutterTts.setLanguage(isUrdu ? "ur-PK" : "en-US");
    await flutterTts.speak(text);
  }

  Future<void> _loadInitialStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId = await _resolveCountingChildId(widget.childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        starCount = report.totalStars;
        progressPercent = ((round / maxRounds) * 100).round().clamp(0, 100);
      });
    } catch (e) {
      debugPrint("Counting stars load error: $e");
    }
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onSyncRevisionChanged);
    flutterTts.stop();
    _pipPulseController.dispose();
    _cardShakeController.dispose();
    super.dispose();
  }

  void _showToast(String message, {Color? bg, Color? text}) {
    setState(() {
      toastMessage = message;
      if (bg != null) toastBgColor = bg;
      if (text != null) toastTextColor = text;
      showToastFlag = true;
    });

    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) {
        setState(() {
          showToastFlag = false;
        });
      }
    });
  }

  void _triggerSparkleBurst() {
    final List<String> emojis = ['⭐', '✨', '🌟', '🎉', '💛'];
    final Random rand = Random();

    List<Widget> tempSparkles = List.generate(12, (index) {
      double left = 40 + rand.nextDouble() * 250;
      double top = 150 + rand.nextDouble() * 250;
      return Positioned(
        left: left,
        top: top,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 700),
          opacity: 1.0,
          child: Text(
            emojis[rand.nextInt(emojis.length)],
            style: const TextStyle(fontSize: 26),
          ),
        ),
      );
    });

    setState(() {
      sparkleParticles = tempSparkles;
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          sparkleParticles = [];
        });
      }
    });
  }

  void _speakCurrentQuestion() {
    if (currentMode == 'PG') {
      final q = pgQuestions[currentQuestionIndex % pgQuestions.length];
      final String msg = isUrdu
          ? 'سنیں: نمبر ${q.targetUrdu}'
          : 'Listen and tap number ${q.target}!';
      _speak(msg);
      _showToast('🔊 $msg',
          bg: const Color(0xFFFFDDB6), text: const Color(0xFF2A1800));
    } else {
      final String msg = isUrdu ? 'معمہ حل کریں!' : 'Which number comes next?';
      _speak(msg);
      _showToast('🔊 $msg',
          bg: const Color(0xFFFFDDB6), text: const Color(0xFF2A1800));
    }
  }

  Future<void> _handleAnswerSelection(
      bool isCorrect, int optionIdx, dynamic displayValue) async {
    if (isProcessing) return;

    if (isCorrect) {
      final bool awardStars = _isMatchingSection;
      final int updatedPercent =
          ((round / maxRounds) * 100).round().clamp(0, 100);

      setState(() {
        isProcessing = true;
        if (awardStars) {
          starCount += 1;
        }
        progressPercent = updatedPercent;
        if (currentMode == 'KG') {
          filledSequenceAnswer = optionIdx;
        }
      });

      if (awardStars) {
        try {
          await DatabaseHelper.instance.database;
          final int childId = await _resolveCountingChildId(widget.childId);
          final String ageSuffix = currentMode == 'KG' ? 'kg' : 'pg';
          await DatabaseHelper.instance.saveChildProgress(
            childId: childId,
            moduleName: 'counting_quiz_${ageSuffix}_r$round',
            subjectKey: 'counting',
            starsEarned: 1,
            completedLessons: round,
            totalLessons: maxRounds,
            minutesSpent: 1,
          );
          unawaited(
            AdminContentScan.instance
                .recordProgressAndSync(
              childId: childId,
              childName: 'Child',
              ageGroup: currentMode == 'KG' ? '4-5' : '3-4',
              moduleId: 'math',
              itemId: 'quiz_${ageSuffix}_r$round',
              stars: 1,
              subjectKey: 'math',
              subModule: 'find_numbers_quiz',
              itemType: 'quiz',
              completedLessonsDelta: 1,
            )
                .catchError((_) {}),
          );
        } catch (e) {
          debugPrint("Counting progress save error: $e");
        }
      }

      if (!mounted) return;
      _triggerSparkleBurst();

      final String praise = awardStars
          ? (isUrdu ? 'شاباش! بہت خوب!' : 'Awesome job! +1 Star!')
          : (isUrdu
              ? 'درست! (صرف اپنے سیکشن میں ستارے ملتے ہیں)'
              : 'Correct! (Stars are earned in your own age section)');
      _speak(praise);
      _showToast(
        awardStars ? '⭐ $praise' : '✅ $praise',
        bg: awardStars ? const Color(0xFF006D39) : const Color(0xFF006689),
        text: Colors.white,
      );

      Future.delayed(const Duration(milliseconds: 1300), () {
        if (mounted) {
          _nextQuestion();
          setState(() {
            isProcessing = false;
            filledSequenceAnswer = null;
          });
        }
      });
    } else {
      _cardShakeController.forward(from: 0.0);
      final String retryMsg =
          isUrdu ? 'دوبارہ کوشش کریں!' : 'Try again, little explorer!';
      _speak(retryMsg);
      _showToast('💛 $retryMsg',
          bg: const Color(0xFFFFDDB6), text: const Color(0xFF2A1800));
    }
  }

  void _nextQuestion() {
    setState(() {
      currentQuestionIndex++;
      round = (round % maxRounds) + 1;
      progressPercent = ((round / maxRounds) * 100).round().clamp(0, 100);
      disabledOptionIndex = null;
      hintUsed = false;
    });
  }

  void _giveHint() {
    if (hintUsed || isProcessing) return;

    setState(() {
      hintUsed = true;
    });

    if (currentMode == 'PG') {
      final q = pgQuestions[currentQuestionIndex % pgQuestions.length];
      for (int i = 0; i < q.options.length; i++) {
        if (q.options[i] != q.target) {
          setState(() {
            disabledOptionIndex = i;
          });
          break;
        }
      }
    } else {
      final q = kgQuestions[currentQuestionIndex % kgQuestions.length];
      for (int i = 0; i < q.options.length; i++) {
        if (q.options[i] != q.answer) {
          setState(() {
            disabledOptionIndex = i;
          });
          break;
        }
      }
    }

    final String hintMsg =
        isUrdu ? 'ایک غلط آپشن ہٹا دیا گیا!' : 'Look closely, one choice removed!';
    _speak(hintMsg);
    _showToast('💡 $hintMsg',
        bg: const Color(0xFFFFAA1D), text: const Color(0xFF6A4300));
  }

  void _skipQuestion() {
    if (isProcessing) return;
    final String msg = isUrdu ? 'اگلا سوال پیش ہے!' : 'Moving to next round!';
    _speak(msg);
    _showToast('⏭ $msg',
        bg: const Color(0xFFE4E2DD), text: const Color(0xFF1B1C19));
    _nextQuestion();
  }

  @override
  Widget build(BuildContext context) {
    final double progressPct = (round / maxRounds).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: const Color(0xFFEAE8E2)),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0xFFDBDAD4),
                                    offset: Offset(0, 3))
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.arrow_back,
                                color: Color(0xFF006689), size: 24),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isUrdu ? 'نمبر تلاش کوئز' : 'Find Numbers Quiz',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1B1C19),
                                ),
                              ),
                              Text(
                                isUrdu
                                    ? 'پہچانیں، ملائیں اور کھیلیں!'
                                    : 'Identify, Match & Play!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF3E484F),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDDB6).withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: const Color(0xFFFFB958)
                                    .withOpacity(0.4)),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0xFFFFB958),
                                  offset: Offset(0, 2))
                            ],
                          ),
                          child: Row(
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 4),
                              Text(
                                '$starCount',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF2A1800),
                                ),
                              ),
                            ],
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
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border:
                                    Border.all(color: const Color(0xFFF0EEE8)),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0xFFDBDAD4),
                                      offset: Offset(0, 2))
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.verified,
                                      size: 18, color: Color(0xFF006689)),
                                  const SizedBox(width: 6),
                                  Text(
                                    isUrdu
                                        ? 'راؤنڈ $round از $maxRounds ($progressPercent%)'
                                        : 'Round $round of $maxRounds ($progressPercent%)',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1B1C19),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                setState(() {
                                  isUrdu = !isUrdu;
                                });
                                _speak(isUrdu
                                    ? 'اردو زبان منتخب ہو گئی'
                                    : 'Switched to English');
                                _showToast(isUrdu
                                    ? 'اردو زبان منتخب ہو گئی 🌐'
                                    : 'Switched to English 🌐');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: const Color(0xFFF0EEE8)),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Color(0xFFDBDAD4),
                                        offset: Offset(0, 2))
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    const Text('🌐',
                                        style: TextStyle(fontSize: 14)),
                                    const SizedBox(width: 6),
                                    Text(
                                      isUrdu
                                          ? 'اردو ⇄ English'
                                          : 'English ⇄ اردو',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF1B1C19),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EEE8),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFEAE8E2)),
                          ),
                          padding: const EdgeInsets.all(2),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progressPct,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF24BC6B),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F3EE),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFF0EEE8)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      currentMode = 'PG';
                                      currentQuestionIndex = 0;
                                      round = 1;
                                      progressPercent =
                                          ((1 / maxRounds) * 100)
                                              .round()
                                              .clamp(0, 100);
                                      disabledOptionIndex = null;
                                      hintUsed = false;
                                      filledSequenceAnswer = null;
                                    });
                                    _syncAdminQuizItems();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: currentMode == 'PG'
                                          ? const Color(0xFFFFAA1D)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: currentMode == 'PG'
                                          ? const [
                                              BoxShadow(
                                                  color: Color(0xFFD4880E),
                                                  offset: Offset(0, 2))
                                            ]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Text('👶',
                                            style: TextStyle(fontSize: 14)),
                                        const SizedBox(width: 6),
                                        Text(
                                          isUrdu
                                              ? 'پلے گروپ (۳-۴)'
                                              : 'Play Group (3-4)',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: currentMode == 'PG'
                                                ? const Color(0xFF2A1800)
                                                : const Color(0xFF3E484F),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      currentMode = 'KG';
                                      currentQuestionIndex = 0;
                                      round = 1;
                                      progressPercent =
                                          ((1 / maxRounds) * 100)
                                              .round()
                                              .clamp(0, 100);
                                      disabledOptionIndex = null;
                                      hintUsed = false;
                                      filledSequenceAnswer = null;
                                    });
                                    _syncAdminQuizItems();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: currentMode == 'KG'
                                          ? const Color(0xFFFFAA1D)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: currentMode == 'KG'
                                          ? const [
                                              BoxShadow(
                                                  color: Color(0xFFD4880E),
                                                  offset: Offset(0, 2))
                                            ]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Text('🎒',
                                            style: TextStyle(fontSize: 14)),
                                        const SizedBox(width: 6),
                                        Text(
                                          isUrdu
                                              ? 'کنڈرگارٹن (۴-۵)'
                                              : 'Kinder (4-5)',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: currentMode == 'KG'
                                                ? const Color(0xFF2A1800)
                                                : const Color(0xFF3E484F),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFF0EEE8)),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x0D40352C),
                                  offset: Offset(0, 4),
                                  blurRadius: 16)
                            ],
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: _speakCurrentQuestion,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFDDB6),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                            color: const Color(0xFFFFB958)
                                                .withOpacity(0.3)),
                                        boxShadow: const [
                                          BoxShadow(
                                              color: Color(0xFFFFB958),
                                              offset: Offset(0, 3))
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: const Text('🐥',
                                          style: TextStyle(fontSize: 30)),
                                    ),
                                    Positioned(
                                      bottom: -4,
                                      right: -4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF73FDA3),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                              color: const Color(0xFF24BC6B)),
                                        ),
                                        child: const Text('Pip',
                                            style: TextStyle(
                                                fontFamily: 'Rubik',
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF00210D))),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: _speakCurrentQuestion,
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F3EE),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: const Color(0xFFF0EEE8)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          currentMode == 'PG'
                                              ? (isUrdu
                                                  ? 'غور سے سنیں اور نمبر ${pgQuestions[currentQuestionIndex % pgQuestions.length].targetUrdu} کو دبائیں! 🎯'
                                                  : 'Listen and tap number ${pgQuestions[currentQuestionIndex % pgQuestions.length].target}! 🎯')
                                              : (isUrdu
                                                  ? 'کون سا نمبر خالی خانے میں آئے گا؟ 🧩'
                                                  : 'Which number fills the blank? 🧩'),
                                          style: const TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF1B1C19)),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isUrdu
                                              ? 'دوبارہ سننے کے لیے سپیکر دبائیں 🔊'
                                              : 'Tap speaker to hear aloud 🔊',
                                          style: const TextStyle(
                                              fontFamily: 'Nunito Sans',
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF3E484F)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ScaleTransition(
                                scale: Tween(begin: 1.0, end: 1.08)
                                    .animate(_pipPulseController),
                                child: InkWell(
                                  onTap: _speakCurrentQuestion,
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFAA1D),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                          color: Colors.amber.shade300),
                                      boxShadow: const [
                                        BoxShadow(
                                            color: Color(0xFF6A4300),
                                            offset: Offset(0, 4))
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(Icons.volume_up,
                                        color: Color(0xFF6A4300), size: 28),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildDynamicQuizStage(),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF1B1C19),
                                  elevation: 2,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                  side: const BorderSide(
                                      color: Color(0xFFF0EEE8)),
                                  shadowColor: const Color(0xFFDBDAD4),
                                ),
                                onPressed: _giveHint,
                                icon: const Icon(Icons.lightbulb,
                                    color: Color(0xFFFFAA1D), size: 20),
                                label: Text(
                                    isUrdu ? 'اشارہ' : 'Hint',
                                    style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF1B1C19),
                                  elevation: 2,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                  side: const BorderSide(
                                      color: Color(0xFFF0EEE8)),
                                  shadowColor: const Color(0xFFDBDAD4),
                                ),
                                onPressed: _speakCurrentQuestion,
                                icon: const Icon(Icons.replay,
                                    color: Color(0xFF006689), size: 20),
                                label: Text(
                                    isUrdu ? 'دہرائیں' : 'Repeat',
                                    style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF1B1C19),
                                  elevation: 2,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                  side: const BorderSide(
                                      color: Color(0xFFF0EEE8)),
                                  shadowColor: const Color(0xFFDBDAD4),
                                ),
                                onPressed: _skipQuestion,
                                icon: const Icon(Icons.skip_next,
                                    color: Color(0xFF6E7980), size: 20),
                                label: Text(
                                    isUrdu ? 'چھوڑیں' : 'Skip',
                                    style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ...sparkleParticles,
                  if (showToastFlag)
                    Positioned(
                      top: 90,
                      left: 20,
                      right: 20,
                      child: Center(
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: toastBgColor,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 10)
                              ],
                            ),
                            child: Text(
                              toastMessage ?? '',
                              style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontWeight: FontWeight.bold,
                                  color: toastTextColor,
                                  fontSize: 13),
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
    );
  }

  Widget _buildDynamicQuizStage() {
    if (currentMode == 'PG') {
      final q = pgQuestions[currentQuestionIndex % pgQuestions.length];
      final displayedOptions = isUrdu ? q.optionsUrdu : q.options;

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.1,
        ),
        itemCount: displayedOptions.length,
        itemBuilder: (context, idx) {
          final bool isDisabled = disabledOptionIndex == idx;
          final accent = cardBadgeAccents[idx % cardBadgeAccents.length];
          final bool isCorrect = q.options[idx] == q.target;
          final Color boxColor = sequenceBoxColors[idx % sequenceBoxColors.length];

          return Opacity(
            opacity: isDisabled ? 0.3 : 1.0,
            child: InkWell(
              onTap: isDisabled
                  ? null
                  : () => _handleAnswerSelection(
                      isCorrect, idx, displayedOptions[idx]),
              child: Container(
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: accent['bg'] as Color, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFDBDAD4), offset: Offset(0, 5))
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: accent['bg'] as Color,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          accent['badge'] as String,
                          style: TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: accent['text'] as Color),
                        ),
                      ),
                    ),
                    Text(
                      '${displayedOptions[idx]}',
                      style: const TextStyle(
                        fontFamily: 'Rubik',
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1B1C19),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } else {
      final q = kgQuestions[currentQuestionIndex % kgQuestions.length];
      final displayedOptions = isUrdu ? q.optionsUrdu : q.options;

      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFF0EEE8)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x0D40352C),
                    offset: Offset(0, 4),
                    blurRadius: 16)
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.extension,
                        color: Color(0xFFFFAA1D), size: 20),
                    const SizedBox(width: 6),
                    Text(
                      isUrdu
                          ? 'نمبر کا تسلسل مکمل کریں'
                          : 'COMPLETE THE NUMBER SEQUENCE',
                      style: const TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF3E484F)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(q.sequence.length, (idx) {
                    final bool isMissingSlot = idx == q.missingIndex;
                    final Color seqColor =
                        sequenceBoxColors[idx % sequenceBoxColors.length];
                    return Row(
                      children: [
                        Container(
                          width: 58,
                          height: 72,
                          decoration: BoxDecoration(
                            color: isMissingSlot
                                ? (filledSequenceAnswer != null
                                    ? const Color(0xFF73FDA3)
                                    : const Color(0xFFFFDDB6))
                                : seqColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isMissingSlot
                                  ? const Color(0xFF845400)
                                  : Colors.amber.shade200,
                              width: isMissingSlot ? 2 : 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isMissingSlot
                                    ? const Color(0xFFFFB958)
                                    : const Color(0xFFDBDAD4),
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            isMissingSlot
                                ? (filledSequenceAnswer != null
                                    ? '${displayedOptions[filledSequenceAnswer!]}'
                                    : '?')
                                : q.sequence[idx],
                            style: TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: isMissingSlot
                                  ? const Color(0xFF845400)
                                  : const Color(0xFF1B1C19),
                            ),
                          ),
                        ),
                        if (idx < q.sequence.length - 1)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.0),
                            child: Icon(Icons.arrow_forward,
                                size: 16, color: Color(0xFFBDC8D0)),
                          ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.1,
            ),
            itemCount: displayedOptions.length,
            itemBuilder: (context, idx) {
              final bool isDisabled = disabledOptionIndex == idx;
              final bool isCorrect = q.options[idx] == q.answer;
              final Color gridBoxColor =
                  sequenceBoxColors[idx % sequenceBoxColors.length];

              return Opacity(
                opacity: isDisabled ? 0.3 : 1.0,
                child: InkWell(
                  onTap: isDisabled
                      ? null
                      : () => _handleAnswerSelection(
                          isCorrect, idx, displayedOptions[idx]),
                  child: Container(
                    decoration: BoxDecoration(
                      color: gridBoxColor,
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: Colors.blue.shade100, width: 1.5),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFFDBDAD4), offset: Offset(0, 4))
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${displayedOptions[idx]}',
                      style: const TextStyle(
                        fontFamily: 'Rubik',
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1B1C19),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    }
  }
}