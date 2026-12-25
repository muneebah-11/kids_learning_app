import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../main.dart';
import '../../../../services/admin_content_sync.dart';

class AlphabetTraceItem {
  final String letter;
  final String word;

  const AlphabetTraceItem({
    required this.letter,
    required this.word,
  });
}

class TraceStroke {
  final Color color;
  final List<Offset> points;

  TraceStroke({
    required this.color,
    required this.points,
  });
}

enum TracingMode { playgroup, kindergarten }

String _normalizeTracingAgeGroup(dynamic rawAgeGroup, {required TracingMode fallbackMode}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackMode == TracingMode.playgroup ? '3-4' : '4-5';
}

class WritingTracingScreen extends StatefulWidget {
  final String? parentEmail;
  final int? childId;
  final String? childName;
  final String? childAge;
  final String? childClass;

  const WritingTracingScreen({
    super.key,
    this.parentEmail,
    this.childId,
    this.childName,
    this.childAge,
    this.childClass,
  });

  @override
  State<WritingTracingScreen> createState() => _WritingTracingScreenState();
}

class _WritingTracingScreenState extends State<WritingTracingScreen> {
  static const Color kSurface = Color(0xFFFBF9F3);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF5F3EE);
  static const Color kSurfaceContainer = Color(0xFFF0EEE8);
  static const Color kSurfaceContainerHigh = Color(0xFFEAE8E2);
  static const Color kPrimary = Color(0xFF004D68);
  static const Color kPrimaryContainer = Color(0xFF006689);
  static const Color kPrimaryFixed = Color(0xFFC2E8FF);
  static const Color kOnPrimaryFixed = Color(0xFF001E2C);
  static const Color kSecondary = Color(0xFF845400);
  static const Color kSecondaryContainer = Color(0xFFFFAA1D);
  static const Color kSecondaryFixed = Color(0xFFFFDDB6);
  static const Color kOnSecondaryFixed = Color(0xFF2A1800);
  static const Color kTertiaryContainer = Color(0xFF006D39);
  static const Color kTertiaryFixed = Color(0xFF73FDA3);
  static const Color kOnTertiaryFixed = Color(0xFF00210D);
  static const Color kError = Color(0xFFBA1A1A);
  static const Color kErrorContainer = Color(0xFFFFDAD6);
  static const Color kOnErrorContainer = Color(0xFF93000A);
  static const Color kOnSurface = Color(0xFF1B1C19);
  static const Color kOnSurfaceVariant = Color(0xFF40484D);

  static const List<AlphabetTraceItem> _alphabetData = [
    AlphabetTraceItem(letter: 'A', word: '🍎 Apple'),
    AlphabetTraceItem(letter: 'B', word: '🐻 Bear'),
    AlphabetTraceItem(letter: 'C', word: '🐱 Cat'),
    AlphabetTraceItem(letter: 'D', word: '🦆 Duck'),
    AlphabetTraceItem(letter: 'E', word: '🐘 Elephant'),
    AlphabetTraceItem(letter: 'F', word: '🐟 Fish'),
    AlphabetTraceItem(letter: 'G', word: '🍇 Grapes'),
    AlphabetTraceItem(letter: 'H', word: '🏠 House'),
    AlphabetTraceItem(letter: 'I', word: '🍦 Ice Cream'),
    AlphabetTraceItem(letter: 'J', word: '🧃 Juice'),
    AlphabetTraceItem(letter: 'K', word: '🪁 Kite'),
    AlphabetTraceItem(letter: 'L', word: '🦁 Lion'),
    AlphabetTraceItem(letter: 'M', word: '🐒 Monkey'),
    AlphabetTraceItem(letter: 'N', word: '🪺 Nest'),
    AlphabetTraceItem(letter: 'O', word: '🍊 Orange'),
    AlphabetTraceItem(letter: 'P', word: '🐧 Penguin'),
    AlphabetTraceItem(letter: 'Q', word: '👑 Queen'),
    AlphabetTraceItem(letter: 'R', word: '🌈 Rainbow'),
    AlphabetTraceItem(letter: 'S', word: '☀️ Sun'),
    AlphabetTraceItem(letter: 'T', word: '🐯 Tiger'),
    AlphabetTraceItem(letter: 'U', word: '☂️ Umbrella'),
    AlphabetTraceItem(letter: 'V', word: '🎻 Violin'),
    AlphabetTraceItem(letter: 'W', word: '🐳 Whale'),
    AlphabetTraceItem(letter: 'X', word: '🩻 X-Ray'),
    AlphabetTraceItem(letter: 'Y', word: '🪀 Yo-Yo'),
    AlphabetTraceItem(letter: 'Z', word: '🦓 Zebra'),
  ];

  static const List<Color> _penColors = [
    kPrimaryContainer,
    kSecondaryContainer,
    kError,
    kTertiaryContainer,
  ];

  int _currentIndex = 0;
  TracingMode _currentMode = TracingMode.playgroup;
  TracingMode? _allowedStarMode;
  int _totalStars = 0;
  int? _resolvedChildId;
  Color _currentColor = kPrimaryContainer;
  TraceStroke? _activeStroke;
  Size _canvasSize = const Size(340, 220);

  String? _feedbackMessage;
  bool _feedbackIsSuccess = false;

  List<AlphabetTraceItem> _activeAlphabetData =
      List<AlphabetTraceItem>.from(_alphabetData);

  final Map<TracingMode, Map<String, List<TraceStroke>>> _strokeHistory = {
    TracingMode.playgroup: {},
    TracingMode.kindergarten: {},
  };

  List<TraceStroke> get _currentStrokes {
    final letter = _activeAlphabetData[_currentIndex].letter;
    return _strokeHistory[_currentMode]!.putIfAbsent(letter, () => []);
  }

  @override
  void initState() {
    super.initState();
    _initModeFromProfile();
    _loadSavedStarsAndSettings();
    _syncAdminTracingContent();
  }

  void _initModeFromProfile() {
    final cls = (widget.childClass ?? '').toLowerCase();
    final age = (widget.childAge ?? '').trim();

    if (cls.contains('kindergarten') ||
        cls.contains('kg') ||
        age == '4.5' ||
        age == '5') {
      _currentMode = TracingMode.kindergarten;
      _allowedStarMode = TracingMode.kindergarten;
    } else if (cls.contains('playgroup') ||
        cls.contains('pg') ||
        age == '3' ||
        age == '3.5') {
      _currentMode = TracingMode.playgroup;
      _allowedStarMode = TracingMode.playgroup;
    } else {
      _currentMode = TracingMode.playgroup;
      _allowedStarMode = TracingMode.playgroup;
    }
  }

  Future<void> _syncAdminTracingContent() async {
    final modeSnapshot = _currentMode;
    final expectedAgeGroup =
        modeSnapshot == TracingMode.playgroup ? '3-4' : '4-5';
    try {
      final rawItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'english_abc',
        ageGroup: expectedAgeGroup,
        subModule: 'writing_tracing',
        itemType: 'lesson',
      );
      if (!mounted) return;

      final filteredItems = rawItems.where((item) {
        final itemType =
            (item as dynamic).itemType?.toString().toLowerCase() ?? 'lesson';
        if (itemType != 'lesson') return false;
        try {
          final itemAge = _normalizeTracingAgeGroup(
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
          _activeAlphabetData = List<AlphabetTraceItem>.from(_alphabetData);
          if (_currentIndex >= _activeAlphabetData.length) {
            _currentIndex = 0;
          }
        });
        return;
      }

      final merged =
          AdminContentScan.instance.mergeWithBaseList<AlphabetTraceItem>(
        baseItems: _alphabetData,
        adminItems: filteredItems,
        getId: (item) => item.letter.toUpperCase(),
        convertItem: (adminItem, existing) {
          final letter = adminItem.id.trim().isNotEmpty
              ? adminItem.id.trim().substring(0, 1).toUpperCase()
              : (existing?.letter ?? 'A');
          final word = adminItem.questionEn.isNotEmpty
              ? adminItem.questionEn
              : (existing?.word ?? '⭐ $letter');
          return AlphabetTraceItem(letter: letter, word: word);
        },
      );

      if (!mounted) return;
      setState(() {
        _activeAlphabetData = merged;
        if (_currentIndex >= _activeAlphabetData.length) {
          _currentIndex = 0;
        }
      });
    } catch (e) {
      debugPrint('WritingTracing admin sync error: $e');
    }
  }

  Future<int> _ensureChildId() async {
    if (_resolvedChildId != null && _resolvedChildId! > 0) {
      return _resolvedChildId!;
    }
    try {
      final id =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      if (id > 0) {
        _resolvedChildId = id;
        return id;
      }
    } catch (_) {}
    final fallbackId = widget.childId ?? 1;
    _resolvedChildId = fallbackId;
    return fallbackId;
  }

  Future<void> _loadSavedStarsAndSettings() async {
    try {
      await AppSettingsController.loadFromDatabase();
    } catch (_) {}
    try {
      final childId = await _ensureChildId();
      final dbStars = await DatabaseHelper.instance.getStars(childId: childId);
      if (mounted) {
        setState(() => _totalStars = dbStars);
      }
    } catch (_) {}
  }

  Future<void> _savePermanentStars({
    required String letter,
    required String modeName,
    required int starsAwarded,
    required int expectedTotalAfterAward,
  }) async {
    try {
      final childId = await _ensureChildId();
      final sectionGrade = modeName == 'kindergarten' ? 'kg' : 'pg';
      final uniqueModuleKey =
          'tracing_${letter.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}';

      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: uniqueModuleKey,
        subjectKey: 'english',
        starsEarned: starsAwarded,
        completedLessons: 1,
        totalLessons: _activeAlphabetData.length,
        minutesSpent: 1,
        sectionGrade: sectionGrade,
      );

      final dbStars = await DatabaseHelper.instance.getStars(childId: childId);
      final finalTotal =
          dbStars >= expectedTotalAfterAward ? dbStars : expectedTotalAfterAward;

      await DatabaseHelper.instance.updateStars(
        finalTotal,
        childId: childId,
      );

      if (mounted) {
        setState(() => _totalStars = finalTotal);
      }

      unawaited(
        AdminContentScan.instance
            .recordProgressAndSync(
          childId: childId,
          childName: widget.childName ?? 'Child',
          ageGroup: modeName == 'kindergarten' ? '4-5' : '3-4',
          moduleId: 'english_abc',
          itemId: 'tracing_${letter.toLowerCase()}_$sectionGrade',
          stars: starsAwarded,
          subjectKey: 'english',
          subModule: 'writing_tracing',
          itemType: 'lesson',
          completedLessonsDelta: 1,
        )
            .catchError((_) {}),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _totalStars = expectedTotalAfterAward);
      }
    }
  }

  void _selectLetter(int idx) {
    setState(() {
      _currentIndex = idx;
      _feedbackMessage = null;
    });
  }

  void _prevLetter() {
    _selectLetter(
      (_currentIndex - 1 + _activeAlphabetData.length) %
          _activeAlphabetData.length,
    );
  }

  void _nextLetter() {
    _selectLetter((_currentIndex + 1) % _activeAlphabetData.length);
  }

  void _setMode(TracingMode mode) {
    setState(() {
      _currentMode = mode;
      _feedbackMessage = null;
    });
    _syncAdminTracingContent();
  }

  void _undoStroke() {
    final strokes = _currentStrokes;
    if (strokes.isNotEmpty) {
      setState(() {
        strokes.removeLast();
        _feedbackMessage = null;
      });
    }
  }

  void _clearCanvas() {
    final letter = _activeAlphabetData[_currentIndex].letter;
    setState(() {
      _strokeHistory[_currentMode]![letter] = [];
      _feedbackMessage = null;
    });
  }

  Rect _letterCenterBox(Size size) {
    return Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.52),
      width: math.min(size.width * 0.55, 190),
      height: math.min(size.height * 0.78, 175),
    );
  }

  /// Strict validation so drawn strokes match ONLY the selected letter in both modes
  bool _matchesSelectedLetter(String letter, Size size) {
    if (size.width <= 0 || size.height <= 0 || _currentStrokes.isEmpty) {
      return false;
    }

    final box = _letterCenterBox(size);
    final tolerance = _currentMode == TracingMode.playgroup ? 12.0 : 16.0;
    final insidePoints = <Offset>[];
    int outsideCount = 0;

    for (final stroke in _currentStrokes) {
      for (final pt in stroke.points) {
        if (box.inflate(tolerance).contains(pt)) {
          insidePoints.add(pt);
        } else {
          outsideCount++;
        }
      }
    }

    if (insidePoints.length < 16) return false;
    if (outsideCount > insidePoints.length * 0.25) return false;

    double minX = double.infinity, maxX = -double.infinity;
    double minY = double.infinity, maxY = -double.infinity;
    int topHits = 0, midHits = 0, botHits = 0;
    int leftHits = 0, centerXHits = 0, rightHits = 0;
    int upperLeftHits = 0, lowerLeftHits = 0;
    int upperRightHits = 0, lowerRightHits = 0;

    for (final pt in insidePoints) {
      if (pt.dx < minX) minX = pt.dx;
      if (pt.dx > maxX) maxX = pt.dx;
      if (pt.dy < minY) minY = pt.dy;
      if (pt.dy > maxY) maxY = pt.dy;

      final ny = ((pt.dy - box.top) / box.height).clamp(0.0, 1.0);
      final nx = ((pt.dx - box.left) / box.width).clamp(0.0, 1.0);

      if (ny < 0.34) {
        topHits++;
      } else if (ny <= 0.66) {
        midHits++;
      } else {
        botHits++;
      }

      if (nx < 0.38) {
        leftHits++;
        if (ny < 0.5) {
          upperLeftHits++;
        } else {
          lowerLeftHits++;
        }
      } else if (nx <= 0.62) {
        centerXHits++;
      } else {
        rightHits++;
        if (ny < 0.5) {
          upperRightHits++;
        } else {
          lowerRightHits++;
        }
      }
    }

    final spanW = maxX - minX;
    final spanH = maxY - minY;
    if (spanW < 36 || spanH < 44) return false;

    final n = insidePoints.length.toDouble();
    final leftRatio = leftHits / n;
    final centerRatio = centerXHits / n;
    final rightRatio = rightHits / n;
    final upperLeftRatio = upperLeftHits / n;
    final lowerLeftRatio = lowerLeftHits / n;
    final upperRightRatio = upperRightHits / n;
    final lowerRightRatio = lowerRightHits / n;

    switch (letter.toUpperCase()) {
      case 'A':
        return topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            leftHits > 0 &&
            rightHits > 0 &&
            centerXHits > 0 &&
            rightRatio >= 0.10;
      case 'B':
        return leftRatio >= 0.18 &&
            upperLeftRatio >= 0.07 &&
            lowerLeftRatio >= 0.07 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            upperRightRatio >= 0.09 &&
            lowerRightRatio >= 0.09;
      case 'C':
        return topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            leftHits > 0 &&
            spanW >= 38 &&
            !(upperLeftRatio >= 0.14 &&
                lowerLeftRatio >= 0.14 &&
                upperRightRatio >= 0.08 &&
                lowerRightRatio >= 0.08);
      case 'D':
        return leftRatio >= 0.18 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            rightRatio >= 0.12;
      case 'E':
        return leftRatio >= 0.18 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            rightHits > 0 &&
            upperRightRatio < 0.20 &&
            lowerRightRatio < 0.20;
      case 'F':
        return leftRatio >= 0.18 &&
            topHits > 0 &&
            midHits > 0 &&
            rightHits > 0 &&
            botHits <= (insidePoints.length * 0.10).round();
      case 'G':
      case 'O':
      case 'Q':
        return topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            leftRatio >= 0.14 &&
            rightRatio >= 0.14 &&
            spanW >= 40;
      case 'H':
        return leftRatio >= 0.16 &&
            rightRatio >= 0.16 &&
            midHits > 0 &&
            topHits > 0 &&
            botHits > 0;
      case 'I':
        return centerRatio >= 0.35 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            spanW < box.width * 0.65;
      case 'J':
        return topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            centerXHits > 0 &&
            leftRatio < 0.35;
      case 'K':
        return leftRatio >= 0.18 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            rightRatio >= 0.12;
      case 'L':
        return leftRatio >= 0.20 &&
            botHits > 0 &&
            rightHits > 0 &&
            topHits <= (insidePoints.length * 0.14).round();
      case 'M':
      case 'N':
      case 'W':
        return leftRatio >= 0.14 &&
            rightRatio >= 0.14 &&
            topHits > 0 &&
            botHits > 0 &&
            centerXHits > 0;
      case 'P':
        return leftRatio >= 0.20 &&
            upperRightRatio >= 0.10 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits <= (insidePoints.length * 0.14).round();
      case 'R':
        return leftRatio >= 0.18 &&
            upperRightRatio >= 0.08 &&
            lowerRightRatio >= 0.08 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0;
      case 'S':
      case 'Z':
        return topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            leftRatio >= 0.12 &&
            rightRatio >= 0.12;
      case 'T':
        return topHits > 0 &&
            centerRatio >= 0.25 &&
            midHits > 0 &&
            botHits > 0 &&
            leftRatio < 0.35 &&
            rightRatio < 0.35;
      case 'U':
        return leftRatio >= 0.15 &&
            rightRatio >= 0.15 &&
            botHits > 0 &&
            midHits > 0 &&
            topHits > 0;
      case 'V':
      case 'Y':
        return leftRatio >= 0.12 &&
            rightRatio >= 0.12 &&
            topHits > 0 &&
            botHits > 0 &&
            centerXHits > 0;
      case 'X':
        return leftRatio >= 0.14 &&
            rightRatio >= 0.14 &&
            centerRatio >= 0.14 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0;
      default:
        return true;
    }
  }

  /// Checks coverage across both horizontal and vertical zones of the single center letter
  int _computeLetterCoverageScore(Size size) {
    if (size.width <= 0 || size.height <= 0 || _currentStrokes.isEmpty) {
      return 0;
    }

    final centerBox = _letterCenterBox(size);

    final cells = <String>{};
    double minX = double.infinity;
    double maxX = -double.infinity;
    double minY = double.infinity;
    double maxY = -double.infinity;

    for (final stroke in _currentStrokes) {
      for (final pt in stroke.points) {
        if (centerBox.inflate(24).contains(pt)) {
          final gx = ((pt.dx - centerBox.left) / 22).floor();
          final gy = ((pt.dy - centerBox.top) / 22).floor();
          cells.add('$gx,$gy');
          if (pt.dx < minX) minX = pt.dx;
          if (pt.dx > maxX) maxX = pt.dx;
          if (pt.dy < minY) minY = pt.dy;
          if (pt.dy > maxY) maxY = pt.dy;
        }
      }
    }

    final hasHorizontalSpan = (maxX - minX) >= 36;
    final hasVerticalSpan = (maxY - minY) >= 40;
    final baseScore = math.min(100, (cells.length * 10).round());

    if (cells.length >= 4 && (hasHorizontalSpan || hasVerticalSpan)) {
      return math.max(80, baseScore);
    }
    return baseScore;
  }

  Future<void> _validateAndSave() async {
    final activeItem = _activeAlphabetData[_currentIndex];
    final bool eligibleForStars =
        _allowedStarMode == null || _allowedStarMode == _currentMode;

    final strokes = _currentStrokes;
    double totalLength = 0.0;
    for (final stroke in strokes) {
      for (int i = 1; i < stroke.points.length; i++) {
        totalLength += (stroke.points[i] - stroke.points[i - 1]).distance;
      }
    }

    final coverage = _computeLetterCoverageScore(_canvasSize);
    final hasMinimumTrace =
        strokes.isNotEmpty && totalLength >= 90.0 && coverage >= 50;

    if (!hasMinimumTrace) {
      setState(() {
        _feedbackIsSuccess = false;
        _feedbackMessage =
            'Trace the letter "${activeItem.letter}" (up-down & across) before tapping Save / Done!';
      });
      return;
    }

    final letterMatches = _matchesSelectedLetter(activeItem.letter, _canvasSize);
    if (!letterMatches) {
      setState(() {
        _feedbackIsSuccess = false;
        _feedbackMessage =
            'Letter mismatch! Please select and trace "${activeItem.letter}" accurately to earn stars.';
      });
      return;
    }

    if (!eligibleForStars) {
      setState(() {
        _feedbackIsSuccess = true;
        _feedbackMessage =
            'Practice saved! Stars only count in your assigned age/class section.';
      });
      return;
    }

    const int awarded = 10;
    final int nextTotal = _totalStars + awarded;

    setState(() {
      _totalStars = nextTotal;
      _feedbackIsSuccess = true;
      _feedbackMessage =
          'Great job tracing "${activeItem.letter}"! +10 ⭐ awarded!';
    });

    await _savePermanentStars(
      letter: activeItem.letter,
      modeName:
          _currentMode == TracingMode.playgroup ? 'playgroup' : 'kindergarten',
      starsAwarded: awarded,
      expectedTotalAfterAward: nextTotal,
    );
  }

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    if (pos.dx < 0 ||
        pos.dy < 0 ||
        pos.dx > _canvasSize.width ||
        pos.dy > _canvasSize.height) {
      return;
    }
    setState(() {
      _activeStroke = TraceStroke(color: _currentColor, points: [pos]);
      _currentStrokes.add(_activeStroke!);
      _feedbackMessage = null;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_activeStroke == null) return;
    final pos = Offset(
      details.localPosition.dx.clamp(0.0, _canvasSize.width),
      details.localPosition.dy.clamp(0.0, _canvasSize.height),
    );
    setState(() {
      _activeStroke!.points.add(pos);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _activeStroke = null;
    });
  }

  void _onPanCancel() {
    setState(() {
      _activeStroke = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeItem = _activeAlphabetData[_currentIndex];
    final coverage = _computeLetterCoverageScore(_canvasSize);

    return Scaffold(
      backgroundColor: kSurface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CircleActionButton(
                        icon: Icons.arrow_back,
                        backgroundColor: kSurfaceContainerLowest,
                        iconColor: kPrimary,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const Text(
                        'Writing & Tracing',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: kPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: kSecondaryFixed,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$_totalStars ⭐',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kOnSecondaryFixed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ModePillButton(
                          label: 'Play Group (3-4)',
                          isSelected: _currentMode == TracingMode.playgroup,
                          onTap: () => _setMode(TracingMode.playgroup),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ModePillButton(
                          label: 'Kindergarten (4-5)',
                          isSelected: _currentMode == TracingMode.kindergarten,
                          onTap: () => _setMode(TracingMode.kindergarten),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: kSurfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kSurfaceContainer, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        _CircleActionButton(
                          icon: Icons.chevron_left,
                          size: 38,
                          iconSize: 20,
                          backgroundColor: kSurfaceContainerLow,
                          iconColor: kPrimary,
                          hasShadow: false,
                          onTap: _prevLetter,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: kPrimaryFixed,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            activeItem.letter,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: kOnPrimaryFixed,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                activeItem.word,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: kOnSurface,
                                ),
                              ),
                              Text(
                                _currentMode == TracingMode.playgroup
                                    ? 'Trace the dotted letter!'
                                    : 'Write on the 4 lines!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: kOnSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CircleActionButton(
                          icon: Icons.chevron_right,
                          size: 38,
                          iconSize: 20,
                          backgroundColor: kSurfaceContainerLow,
                          iconColor: kPrimary,
                          hasShadow: false,
                          onTap: _nextLetter,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _activeAlphabetData.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, idx) {
                        final isActive = idx == _currentIndex;
                        return GestureDetector(
                          onTap: () => _selectLetter(idx),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? kPrimaryContainer
                                  : kSurfaceContainerLowest,
                              shape: BoxShape.circle,
                              border: isActive
                                  ? null
                                  : Border.all(
                                      color: kSurfaceContainerHigh,
                                      width: 1.5,
                                    ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _activeAlphabetData[idx].letter,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isActive ? Colors.white : kOnSurface,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kSurfaceContainerLowest,
                        borderRadius: BorderRadius.circular(24),
                        border:
                            Border.all(color: kSurfaceContainer, width: 1.5),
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
                                  color: kPrimaryFixed,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _currentMode == TracingMode.playgroup
                                      ? 'Dotted Letter Guide'
                                      : '4-Line Writing Pad',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: kOnPrimaryFixed,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: kSurfaceContainerLow,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Letter: ${activeItem.letter} • $coverage%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: kPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                _canvasSize = Size(
                                  constraints.maxWidth,
                                  constraints.maxHeight,
                                );
                                return Container(
                                  width: double.infinity,
                                  height: double.infinity,
                                  decoration: BoxDecoration(
                                    color: kSurface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: kSurfaceContainerHigh,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanStart: _onPanStart,
                                      onPanUpdate: _onPanUpdate,
                                      onPanEnd: _onPanEnd,
                                      onPanCancel: _onPanCancel,
                                      child: CustomPaint(
                                        size: _canvasSize,
                                        painter: _SingleLetterTracingPainter(
                                          letter: activeItem.letter,
                                          mode: _currentMode,
                                          strokes: List.of(_currentStrokes),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: List.generate(_penColors.length, (i) {
                                  final color = _penColors[i];
                                  final isSelected = _currentColor == color;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GestureDetector(
                                      onTap: () =>
                                          setState(() => _currentColor = color),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                          border: isSelected
                                              ? Border.all(
                                                  color: kPrimaryFixed,
                                                  width: 3,
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              Row(
                                children: [
                                  _CompactActionChip(
                                    icon: Icons.undo,
                                    label: 'Undo',
                                    color: kPrimary,
                                    onTap: _undoStroke,
                                  ),
                                  const SizedBox(width: 6),
                                  _CompactActionChip(
                                    icon: Icons.delete_outline,
                                    label: 'Clear',
                                    color: kError,
                                    onTap: _clearCanvas,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_feedbackMessage != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _feedbackIsSuccess
                            ? kTertiaryFixed
                            : kErrorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _feedbackMessage!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _feedbackIsSuccess
                              ? kOnTertiaryFixed
                              : kOnErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _validateAndSave,
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: kSecondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: kSecondary,
                            offset: Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Save / Done ⭐',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: kOnSecondaryFixed,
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
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onTap;
  final bool hasShadow;
  final double size;
  final double iconSize;

  const _CircleActionButton({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
    this.hasShadow = true,
    this.size = 42,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          boxShadow: hasShadow
              ? [
                  BoxShadow(
                    color: const Color(0xFF006689).withValues(alpha: 0.07),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }
}

class _ModePillButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModePillButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color:
              isSelected ? const Color(0xFF006689) : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: isSelected
              ? null
              : Border.all(color: const Color(0xFFEAE8E2), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : const Color(0xFF1B1C19),
          ),
        ),
      ),
    );
  }
}

class _CompactActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CompactActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F3EE),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SingleLetterTracingPainter extends CustomPainter {
  final String letter;
  final TracingMode mode;
  final List<TraceStroke> strokes;

  _SingleLetterTracingPainter({
    required this.letter,
    required this.mode,
    required this.strokes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final topY = h * 0.22;
    final guideH = h * 0.56;
    final lines = [
      (y: topY, color: const Color(0xFFBFC8CE), dashed: false),
      (y: topY + guideH * 0.33, color: const Color(0xFF87CFF7), dashed: true),
      (y: topY + guideH * 0.66, color: const Color(0xFF87CFF7), dashed: true),
      (y: topY + guideH, color: const Color(0xFFBFC8CE), dashed: false),
    ];

    for (final line in lines) {
      final paint = Paint()
        ..color = line.color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      if (!line.dashed) {
        canvas.drawLine(Offset(14, line.y), Offset(w - 14, line.y), paint);
      } else {
        _drawDashedLine(
          canvas,
          Offset(14, line.y),
          Offset(w - 14, line.y),
          paint,
          dashWidth: 6,
          dashSpace: 6,
        );
      }
    }

    final double fontSize = math.min(w * 0.45, h * 0.62).clamp(90.0, 155.0);
    final center = Offset(w * 0.5, h * 0.52);

    if (mode == TracingMode.playgroup) {
      final outlinePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = const Color(0xFF64748B);

      final tp = TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            foreground: outlinePaint,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final glyphRect = Rect.fromCenter(
        center: center,
        width: tp.width,
        height: tp.height,
      );
      tp.paint(canvas, glyphRect.topLeft);

      final dotGapPaint = Paint()
        ..color = const Color(0xFFFBF9F3)
        ..strokeWidth = 3.2;
      for (double y = glyphRect.top; y <= glyphRect.bottom; y += 10) {
        canvas.drawLine(
          Offset(glyphRect.left - 4, y),
          Offset(glyphRect.right + 4, y),
          dotGapPaint,
        );
      }
    } else {
      final faintGuidePainter = TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFE2E8F0),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      faintGuidePainter.paint(
        canvas,
        Offset(
          center.dx - faintGuidePainter.width / 2,
          center.dy - faintGuidePainter.height / 2,
        ),
      );
    }

    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = 9.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          4.5,
          Paint()..color = stroke.color,
        );
      } else {
        final path = Path()
          ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
        for (int i = 1; i < stroke.points.length; i++) {
          path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dashWidth = 6,
    double dashSpace = 6,
  }) {
    final totalDist = (end - start).distance;
    if (totalDist <= 0) return;
    final dir = (end - start) / totalDist;
    double current = 0.0;
    while (current < totalDist) {
      final segEnd = math.min(current + dashWidth, totalDist);
      canvas.drawLine(
        start + dir * current,
        start + dir * segEnd,
        paint,
      );
      current += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _SingleLetterTracingPainter oldDelegate) => true;
}