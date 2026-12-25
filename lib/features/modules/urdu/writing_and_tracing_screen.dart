import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import '../../../../services/admin_content_sync.dart';

class TracingLetterModel {
  final String char;
  final String name;
  final String urduWord;
  final String enWord;
  final String emoji;
  final String? sourceAgeGroup; // '3-4' | '4-5' | null (base)

  const TracingLetterModel({
    required this.char,
    required this.name,
    required this.urduWord,
    required this.enWord,
    required this.emoji,
    this.sourceAgeGroup,
  });
}

String _resolveTracingGradeFromAge(dynamic childAge, dynamic childClass) {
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
  final int? parsedAge = int.tryParse(ageStr);
  if (parsedAge != null) {
    return parsedAge >= 4 ? 'kg' : 'pg';
  }
  if (ageStr.contains('4') || ageStr.contains('5')) {
    return 'kg';
  }
  return 'pg';
}

Future<int> _resolveTracingChildId(int? providedChildId) async {
  final int targetId = await db_helper.DatabaseHelper.instance
      .resolveTargetChildId(providedChildId);
  await db_helper.DatabaseHelper.instance.setActiveChildId(targetId);
  return targetId;
}

class WritingAndTracingScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const WritingAndTracingScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<WritingAndTracingScreen> createState() =>
      _WritingAndTracingScreenState();
}

class _WritingAndTracingScreenState extends State<WritingAndTracingScreen> {
  late String currentGrade; // 'pg' | 'kg'
  late String childAllowedGrade; // 'pg' | 'kg' based on child's age/class
  int currentLetterIndex = 0;
  int totalStars = 0;

  List<TracingLetterModel> _adminPgLetters = [];
  List<TracingLetterModel> _adminKgLetters = [];

  Color selectedColor = const Color(0xFF006689); // Default Teal
  List<DrawnLine> lines = [];
  DrawnLine? currentLine;
  final GlobalKey _canvasKey = GlobalKey();

  bool showHint = false;

  // PG Letters: Alif to Seen (ا تا س)
  final List<TracingLetterModel> pgLetters = const [
    TracingLetterModel(char: 'ا', name: 'Alif', urduWord: 'انار', enWord: 'Anaar • Pomegranate', emoji: '🍎'),
    TracingLetterModel(char: 'آ', name: 'Alif Madd', urduWord: 'آم', enWord: 'Aam • Mango', emoji: '🥭'),
    TracingLetterModel(char: 'ب', name: 'Bay', urduWord: 'بلی', enWord: 'Billi • Cat', emoji: '🐱'),
    TracingLetterModel(char: 'پ', name: 'Pay', urduWord: 'پتنگ', enWord: 'Patang • Kite', emoji: '🪁'),
    TracingLetterModel(char: 'ت', name: 'Tay', urduWord: 'تتلی', enWord: 'Titli • Butterfly', emoji: '🦋'),
    TracingLetterModel(char: 'ٹ', name: 'Ttay', urduWord: 'ٹماٹر', enWord: 'Tamaatar • Tomato', emoji: '🍅'),
    TracingLetterModel(char: 'ث', name: 'Say', urduWord: 'ثمر', enWord: 'Samar • Fruits', emoji: '🍇'),
    TracingLetterModel(char: 'ج', name: 'Jeem', urduWord: 'جہاز', enWord: 'Jahaaz • Aeroplane', emoji: '✈️'),
    TracingLetterModel(char: 'چ', name: 'Chay', urduWord: 'چڑیا', enWord: 'Chirya • Sparrow', emoji: '🐦'),
    TracingLetterModel(char: 'ح', name: 'Hay', urduWord: 'حلوہ', enWord: 'Halwa • Sweet Pudding', emoji: '🍮'),
    TracingLetterModel(char: 'خ', name: 'Khay', urduWord: 'خرگوش', enWord: 'Khargosh • Rabbit', emoji: '🐰'),
    TracingLetterModel(char: 'د', name: 'Daal', urduWord: 'درخت', enWord: 'Darakht • Tree', emoji: '🌳'),
    TracingLetterModel(char: 'ڈ', name: 'Ddaal', urduWord: 'ڈھول', enWord: 'Dhol • Drum', emoji: '🥁'),
    TracingLetterModel(char: 'ذ', name: 'Zaal', urduWord: 'ذخیرہ', enWord: 'Zakheera • Treasure', emoji: '💎'),
    TracingLetterModel(char: 'ر', name: 'Ray', urduWord: 'ریل گاڑی', enWord: 'Rail Gaadi • Train', emoji: '🚂'),
    TracingLetterModel(char: 'ڑ', name: 'Rray', urduWord: 'پہاڑ', enWord: 'Pahaad • Mountain', emoji: '⛰️'),
    TracingLetterModel(char: 'ز', name: 'Zay', urduWord: 'زرافہ', enWord: 'Zarafa • Giraffe', emoji: '🦒'),
    TracingLetterModel(char: 'ژ', name: 'Zhay', urduWord: 'ژالہ باری', enWord: 'Zhalabari • Hail', emoji: '🌨️'),
    TracingLetterModel(char: 'س', name: 'Seen', urduWord: 'سیب', enWord: 'Saib • Apple', emoji: '🍏'),
  ];

  // KG Letters: Sheen to Yeh (ش تا ے)
  final List<TracingLetterModel> kgLetters = const [
    TracingLetterModel(char: 'ش', name: 'Sheen', urduWord: 'شیر', enWord: 'Shair • Lion', emoji: '🦁'),
    TracingLetterModel(char: 'ص', name: 'Suad', urduWord: 'صندوق', enWord: 'Sandooq • Box', emoji: '📦'),
    TracingLetterModel(char: 'ض', name: 'Zuad', urduWord: 'ضعیف', enWord: 'Zaeef • Elder', emoji: '👴'),
    TracingLetterModel(char: 'ط', name: 'Toye', urduWord: 'طوطا', enWord: 'Tota • Parrot', emoji: '🦜'),
    TracingLetterModel(char: 'ظ', name: 'Zoye', urduWord: 'ظروف', enWord: 'Zuroof • Pottery', emoji: '🏺'),
    TracingLetterModel(char: 'ع', name: 'Ain', urduWord: 'عینک', enWord: 'Ainak • Glasses', emoji: '👓'),
    TracingLetterModel(char: 'غ', name: 'Ghain', urduWord: 'غبارہ', enWord: 'Ghubara • Balloon', emoji: '🎈'),
    TracingLetterModel(char: 'ف', name: 'Fay', urduWord: 'فوارہ', enWord: 'Fawara • Fountain', emoji: '⛲'),
    TracingLetterModel(char: 'ق', name: 'Qaaf', urduWord: 'قلم', enWord: 'Qalam • Pen', emoji: '✒️'),
    TracingLetterModel(char: 'ک', name: 'Kaaf', urduWord: 'کتاب', enWord: 'Kitaab • Book', emoji: '📖'),
    TracingLetterModel(char: 'گ', name: 'Gaaf', urduWord: 'گیند', enWord: 'Gaind • Ball', emoji: '⚽'),
    TracingLetterModel(char: 'ل', name: 'Laam', urduWord: 'لومڑی', enWord: 'Lomri • Fox', emoji: '🦊'),
    TracingLetterModel(char: 'م', name: 'Meem', urduWord: 'مچھلی', enWord: 'Machli • Fish', emoji: '🐟'),
    TracingLetterModel(char: 'ن', name: 'Noon', urduWord: 'نل', enWord: 'Nal • Water Tap', emoji: '🚰'),
    TracingLetterModel(char: 'و', name: 'Wao', urduWord: 'ورق', enWord: 'Waraq • Leaf', emoji: '🍃'),
    TracingLetterModel(char: 'ہ', name: 'Choti Hay', urduWord: 'ہاتھی', enWord: 'Haathi • Elephant', emoji: '🐘'),
    TracingLetterModel(char: 'ء', name: 'Hamza', urduWord: 'چائے', enWord: 'Chaye • Warm Tea', emoji: '☕'),
    TracingLetterModel(char: 'ی', name: 'Choti Yeh', urduWord: 'یکہ', enWord: 'Yakka • Cart', emoji: '🛺'),
    TracingLetterModel(char: 'ے', name: 'Badi Yeh', urduWord: 'لڑکے', enWord: 'Larkay • Boys', emoji: '👦'),
  ];

  List<TracingLetterModel> get currentList => currentGrade == 'pg'
      ? _mergeUniqueLetters(pgLetters, _adminPgLetters)
      : _mergeUniqueLetters(kgLetters, _adminKgLetters);

  List<TracingLetterModel> _mergeUniqueLetters(
    List<TracingLetterModel> base,
    List<TracingLetterModel> admin,
  ) {
    final map = <String, TracingLetterModel>{};
    for (final item in base) {
      map[item.char.trim()] = item;
    }
    for (final item in admin) {
      map[item.char.trim()] = item;
    }
    return map.values.toList();
  }

  TracingLetterModel get currentLetter =>
      currentList[currentLetterIndex.clamp(0, currentList.length - 1)];

  bool get _canEarnStarsInCurrentGrade => currentGrade == childAllowedGrade;

  @override
  void initState() {
    super.initState();
    childAllowedGrade =
        _resolveTracingGradeFromAge(widget.childAge, widget.childClass);
    currentGrade = childAllowedGrade;
    AdminContentScan.instance.syncRevision.addListener(_onAdminSyncRevision);
    _loadUserProgressFromDatabase();
    _syncAdminTracingLetters();
  }

  void _onAdminSyncRevision() {
    if (!mounted) return;
    _syncAdminTracingLetters();
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onAdminSyncRevision);
    super.dispose();
  }

  Future<void> _syncAdminTracingLetters() async {
    try {
      final pgItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'urdu',
        ageGroup: '3-4',
        subModule: 'tracing',
      );
      final kgItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'urdu',
        ageGroup: '4-5',
        subModule: 'tracing',
      );

      if (!mounted) return;
      setState(() {
        _adminPgLetters = _parseTracingLetters(pgItems, sourceAgeGroup: '3-4');
        _adminKgLetters = _parseTracingLetters(kgItems, sourceAgeGroup: '4-5');
        if (currentLetterIndex >= currentList.length) {
          currentLetterIndex = 0;
        }
      });
    } catch (e) {
      debugPrint('Urdu Tracing admin sync error: $e');
    }
  }

  List<TracingLetterModel> _parseTracingLetters(
    List<AdminSyncedItem> items, {
    required String sourceAgeGroup,
  }) {
    final letters = <TracingLetterModel>[];
    for (final item in items) {
      final char = (item.titleUr.isNotEmpty ? item.titleUr : item.questionUr)
          .trim();
      if (char.isEmpty) continue;
      letters.add(
        TracingLetterModel(
          char: char,
          name: item.titleEn.isNotEmpty ? item.titleEn : 'Admin Letter',
          urduWord: item.correctAnswer.isNotEmpty ? item.correctAnswer : 'لفظ',
          enWord: item.questionEn.isNotEmpty ? item.questionEn : 'Admin Content',
          emoji: item.imagePath.isNotEmpty ? item.imagePath : '✏️',
          sourceAgeGroup: sourceAgeGroup,
        ),
      );
    }
    return letters;
  }

  Future<void> _loadUserProgressFromDatabase() async {
    try {
      await db_helper.DatabaseHelper.instance.database;
      final int childId = await _resolveTracingChildId(widget.childId);
      final report =
          await db_helper.DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        totalStars = report.totalStars;
      });
    } catch (e) {
      debugPrint("Database load error: $e");
    }
  }

  Future<bool> _updateDatabaseStars(int addedStars) async {
    if (!_canEarnStarsInCurrentGrade) {
      return false;
    }

    try {
      await db_helper.DatabaseHelper.instance.database;
      final int childId = await _resolveTracingChildId(widget.childId);
      final String suffix = currentGrade == 'kg' ? 'kg' : 'pg';
      final String moduleKey = 'urdu_tracing_${suffix}_${currentLetter.char}';

      await db_helper.DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: moduleKey,
        subjectKey: 'urdu_haroof',
        starsEarned: addedStars,
        completedLessons: 1,
        totalLessons: 1,
        minutesSpent: 1,
      );

      final updatedReport =
          await db_helper.DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return false;
      setState(() {
        totalStars = updatedReport.totalStars;
      });

     unawaited(
        AdminContentScan.instance.recordProgressAndSync(
          childId: childId,
          childName: 'Child',
          ageGroup: currentGrade == 'kg' ? '4-5' : '3-4',
          moduleId: 'urdu',
          itemId: moduleKey,
          stars: addedStars,
          subjectKey: 'urdu_haroof',
          subModule: 'tracing',
          itemType: 'lesson',
          completedLessonsDelta: 1,
        ),
      );
      return true;
    } catch (e) {
      debugPrint("Database update error: $e");
      return false;
    }
  }

  bool _isTracingValidForCurrentLetter() {
    final allLines = <DrawnLine>[
      ...lines,
      if (currentLine != null) currentLine!,
    ];

    if (allLines.isEmpty) return false;

    final allPoints = <Offset>[];
    double totalLength = 0.0;

    for (final line in allLines) {
      if (line.path.isEmpty) continue;
      allPoints.addAll(line.path);
      for (int i = 1; i < line.path.length; i++) {
        totalLength += (line.path[i] - line.path[i - 1]).distance;
      }
    }

    if (allPoints.length < 4 || totalLength < 25.0) {
      return false;
    }

    double minX = allPoints.first.dx;
    double maxX = allPoints.first.dx;
    double minY = allPoints.first.dy;
    double maxY = allPoints.first.dy;

    for (final p in allPoints) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }

    final double dx = maxX - minX;
    final double dy = maxY - minY;
    final String ch = currentLetter.char.trim();

    if (ch == 'ا') {
      return dy >= 35.0 && dy >= dx * 0.8;
    }

    if (ch == 'آ') {
      return totalLength >= 45.0 && (dy >= 25.0 || dx >= 20.0);
    }

    if (ch == 'ء') {
      return totalLength >= 20.0 && (dx >= 10.0 || dy >= 10.0);
    }

    final bool isSingleTinyVerticalStick =
        allLines.length == 1 && dx < 18.0 && dy > dx * 3.0;
    if (isSingleTinyVerticalStick) {
      return false;
    }

    return totalLength >= 35.0 && (dx >= 20.0 || dy >= 20.0);
  }

  void _clearSlate() {
    setState(() {
      lines.clear();
      currentLine = null;
      showHint = false;
    });
  }

  void _selectGrade(String grade) {
    if (currentGrade == grade) return;
    setState(() {
      currentGrade = grade;
      currentLetterIndex = 0;
      _clearSlate();
    });
  }

  void _navigateLetter(int delta) {
    int next = currentLetterIndex + delta;
    if (next < 0) return;
    if (next >= currentList.length) {
      if (currentGrade == 'pg') {
        _selectGrade('kg');
      }
      return;
    }
    setState(() {
      currentLetterIndex = next;
      _clearSlate();
    });
  }

  void _playSound(String letterChar, String wordName) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🔊 آواز: حرف "$letterChar" — $wordName',
          style: const TextStyle(
            fontFamily: 'Rubik',
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        backgroundColor: const Color(0xFF006689),
        duration: const Duration(milliseconds: 1600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontFamily: 'Rubik',
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFFFAA1D),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Future<void> _finishAndReward() async {
    if (!_isTracingValidForCurrentLetter()) {
      _showToast('پہلے حرف "${currentLetter.char}" کو رائٹنگ پیڈ پر لکھیں');
      return;
    }

    final bool earned = await _updateDatabaseStars(10);
    if (!earned) {
      _showToast(
        'اس سیکشن کے سٹارز آپ کی پروفائل میں شامل نہیں ہوں گے؛ اپنے سیکشن میں کام کریں',
      );
      return;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: Color(0xFFFFDDB6),
              child: Text('⭐', style: TextStyle(fontSize: 40)),
            ),
            const SizedBox(height: 12),
            const Text(
              'بہت خوب!',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF004D68),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF73FDA3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '+10 Stars Earned!',
                style: TextStyle(
                  fontFamily: 'Rubik',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00210D),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _navigateLetter(1);
      }
    });
  }

  Offset _toLocalCanvasPosition(Offset globalPosition) {
    final RenderBox? box =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return globalPosition;
    return box.globalToLocal(globalPosition);
  }

  @override
  Widget build(BuildContext context) {
    final activeLetter = currentLetter;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF9F3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(66),
              child: AppBar(
                backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.95),
                elevation: 0,
                automaticallyImplyLeading: false,
                flexibleSpace: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            InkWell(
                              onTap: () => Navigator.maybePop(context),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAE8E2),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.arrow_back,
                                  color: Color(0xFF004D68),
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Tracing & Write',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  'لکھائی اور ٹریسنگ',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDDB6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.stars,
                                size: 18,
                                color: Color(0xFF845400),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$totalStars',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 13,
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
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Grade Level Selector Tabs (PG vs KG)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAE8E2),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectGrade('pg'),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: currentGrade == 'pg'
                                    ? const Color(0xFF006689)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '👶 پلے گروپ (3-4)',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: currentGrade == 'pg'
                                      ? Colors.white
                                      : const Color(0xFF40484D),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectGrade('kg'),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: currentGrade == 'kg'
                                    ? const Color(0xFFFFAA1D)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '🎒 کے جی (4-5)',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: currentGrade == 'kg'
                                      ? const Color(0xFF6A4300)
                                      : const Color(0xFF40484D),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Horizontal Haroof Selection Row (RTL)
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      itemCount: currentList.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        bool isSelected = index == currentLetterIndex;
                        final item = currentList[index];
                        return InkWell(
                          onTap: () {
                            setState(() {
                              currentLetterIndex = index;
                              _clearSlate();
                            });
                          },
                          child: Container(
                            width: 50,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFFAA1D)
                                  : const Color(0xFFF0EEE8),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              item.char,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? const Color(0xFF6A4300)
                                    : const Color(0xFF004D68),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Tracing Canvas Slate Container
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x10006689),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Slate Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFDDB6),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    activeLetter.char,
                                    style: const TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF6A4300),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          activeLetter.urduWord,
                                          style: const TextStyle(
                                            fontFamily: 'Amiri',
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF004D68),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          activeLetter.emoji,
                                          style: const TextStyle(fontSize: 18),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      activeLetter.enWord,
                                      style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF40484D),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            IconButton(
                              onPressed: () => _playSound(
                                activeLetter.char,
                                activeLetter.urduWord,
                              ),
                              icon: const Icon(
                                Icons.graphic_eq,
                                color: Color(0xFF004D68),
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFFC2E8FF),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Tracing Canvas Area
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return Container(
                              key: _canvasKey,
                              width: double.infinity,
                              height: 300,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBF9F3),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFEAE8E2),
                                ),
                              ),
                              child: Stack(
                                children: [
                                  if (currentGrade == 'pg') ...[
                                    Center(
                                      child: Text(
                                        activeLetter.char,
                                        style: TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 180,
                                          fontWeight: FontWeight.bold,
                                          color: showHint
                                              ? const Color(0xFFFFAA1D)
                                                  .withOpacity(0.4)
                                              : const Color(0xFFE4E2DD),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 20,
                                      left: 0,
                                      right: 0,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFAA1D),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            '🖊️ Dotted Finger Tracing Guide',
                                            style: TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF6A4300),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (currentGrade == 'kg') ...[
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        _buildRuledLine(
                                          'Top Line (اوپر)',
                                          const Color(0xFFBA1A1A)
                                              .withOpacity(0.4),
                                        ),
                                        _buildRuledLine(
                                          'Mid Line 1',
                                          const Color(0xFF006689)
                                              .withOpacity(0.3),
                                        ),
                                        _buildRuledLine(
                                          'Baseline (بنیادی لائن)',
                                          const Color(0xFF006D39),
                                          height: 2,
                                        ),
                                        _buildRuledLine(
                                          'Mid Line 2',
                                          const Color(0xFF006689)
                                              .withOpacity(0.3),
                                        ),
                                        _buildRuledLine(
                                          'Base Loop (نیچے)',
                                          const Color(0xFFBA1A1A)
                                              .withOpacity(0.4),
                                        ),
                                      ],
                                    ),
                                    Center(
                                      child: Text(
                                        activeLetter.char,
                                        style: TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 140,
                                          fontWeight: FontWeight.bold,
                                          color: showHint
                                              ? const Color(0xFFFFAA1D)
                                                  .withOpacity(0.3)
                                              : const Color(0xFFE4E2DD)
                                                  .withOpacity(0.4),
                                        ),
                                      ),
                                    ),
                                  ],
                                  Listener(
                                    behavior: HitTestBehavior.opaque,
                                    onPointerDown: (details) {
                                      final localPos =
                                          _toLocalCanvasPosition(details.position);
                                      setState(() {
                                        currentLine = DrawnLine(
                                          [localPos],
                                          selectedColor,
                                          12.0,
                                        );
                                      });
                                    },
                                    onPointerMove: (details) {
                                      final localPos =
                                          _toLocalCanvasPosition(details.position);
                                      setState(() {
                                        if (currentLine != null) {
                                          List<Offset> path =
                                              List.from(currentLine!.path)
                                                ..add(localPos);
                                          currentLine = DrawnLine(
                                            path,
                                            selectedColor,
                                            12.0,
                                          );
                                        }
                                      });
                                    },
                                    onPointerUp: (details) {
                                      setState(() {
                                        if (currentLine != null) {
                                          lines.add(currentLine!);
                                          currentLine = null;
                                        }
                                      });
                                    },
                                    child: SizedBox(
                                      width: constraints.maxWidth,
                                      height: constraints.maxHeight,
                                      child: CustomPaint(
                                        size: Size(
                                          constraints.maxWidth,
                                          constraints.maxHeight,
                                        ),
                                        painter: SlatePainter(
                                          lines: lines,
                                          currentLine: currentLine,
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

                        // Bottom Tool Subtext
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              currentGrade == 'pg'
                                  ? 'Dotted Tracing Guide (نقطہ دار رہنمائی)'
                                  : '5 Ruled Urdu Notebook (پانچ لائنوں والی کاپی)',
                              style: const TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF70787E),
                              ),
                            ),
                            const Text(
                              'Mouse & Touch Enabled ✨',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF006689),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Drawing Tool Palette Bar & Actions
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0F006689),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _buildColorPicker(const Color(0xFF006689)),
                            _buildColorPicker(const Color(0xFFFFAA1D)),
                            _buildColorPicker(const Color(0xFF006D39)),
                            _buildColorPicker(const Color(0xFFBA1A1A)),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  showHint = !showHint;
                                });
                              },
                              icon: const Icon(
                                Icons.lightbulb,
                                color: Color(0xFF845400),
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFFFFDDB6),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              onPressed: _clearSlate,
                              icon: const Icon(
                                Icons.delete_sweep,
                                color: Color(0xFF40484D),
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFFEAE8E2),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ElevatedButton.icon(
                              onPressed: _finishAndReward,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF73FDA3),
                                foregroundColor: const Color(0xFF00210D),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              icon: const Icon(Icons.task_alt, size: 18),
                              label: const Text(
                                'مکمل',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Footer Navigation Buttons
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => _navigateLetter(1),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEAE8E2),
                              foregroundColor: const Color(0xFF004D68),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text(
                              'اگلا (Next)',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () => _navigateLetter(-1),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFAA1D),
                              foregroundColor: const Color(0xFF6A4300),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Text(
                                  'پچھلا (Prev)',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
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

  Widget _buildRuledLine(String label, Color color, {double height = 1.0}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Rubik',
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Container(height: height, color: color)),
        ],
      ),
    );
  }

  Widget _buildColorPicker(Color color) {
    bool isSelected = selectedColor == color;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedColor = color;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: Colors.white, width: 3)
              : null,
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 6)]
              : null,
        ),
      ),
    );
  }
}

class DrawnLine {
  final List<Offset> path;
  final Color color;
  final double strokeWidth;

  DrawnLine(this.path, this.color, this.strokeWidth);
}

class SlatePainter extends CustomPainter {
  final List<DrawnLine> lines;
  final DrawnLine? currentLine;

  SlatePainter({required this.lines, required this.currentLine});

  @override
  void paint(Canvas canvas, Size size) {
    for (var line in lines) {
      _drawLine(canvas, line);
    }
    if (currentLine != null) {
      _drawLine(canvas, currentLine!);
    }
  }

  void _drawLine(Canvas canvas, DrawnLine line) {
    if (line.path.isEmpty) return;

    final paint = Paint()
      ..color = line.color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = line.strokeWidth
      ..style = PaintingStyle.stroke;

    if (line.path.length == 1) {
      canvas.drawCircle(
        line.path.first,
        line.strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
    } else {
      Path path = Path();
      path.moveTo(line.path.first.dx, line.path.first.dy);
      for (int i = 1; i < line.path.length; i++) {
        path.lineTo(line.path[i].dx, line.path[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SlatePainter oldDelegate) => true;
}