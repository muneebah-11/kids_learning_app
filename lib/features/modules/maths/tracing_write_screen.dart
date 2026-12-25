import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';

class _NumberInfo {
  final String en;
  final String ur;

  const _NumberInfo({required this.en, required this.ur});
}

class _DrawnStroke {
  final Color color;
  final List<Offset> points;

  _DrawnStroke({required this.color, required this.points});
}

enum _MathGroupMode { playGroup, kinder }

String _resolveTracingModeFromAge(dynamic childAge, dynamic childClass) {
  final String ageStr = (childAge ?? '').toString().trim();
  final double? parsedAge = double.tryParse(ageStr);
  if (parsedAge != null) {
    return parsedAge >= 4.0 ? 'kinder' : 'playGroup';
  }

  final String classStr = (childClass ?? '').toString().toLowerCase().trim();
  if (classStr.contains('kinder') ||
      classStr.contains('kg') ||
      classStr.contains('4-5') ||
      classStr.contains('4.5')) {
    return 'kinder';
  }
  if (classStr.contains('play') ||
      classStr.contains('pg') ||
      classStr.contains('3-4') ||
      classStr.contains('3.5')) {
    return 'playGroup';
  }

  if (ageStr.contains('4.5') ||
      ageStr.contains('4') ||
      ageStr.contains('5')) {
    return 'kinder';
  }
  return 'playGroup';
}

String _normalizeTracingAgeGroup(
  dynamic rawAgeGroup, {
  required _MathGroupMode fallbackMode,
}) {
  final value = (rawAgeGroup ?? '').toString().trim().toLowerCase();
  if (value.contains('4-5') || value.contains('kg') || value.contains('kinder')) {
    return '4-5';
  }
  if (value.contains('3-4') || value.contains('pg') || value.contains('play')) {
    return '3-4';
  }
  return fallbackMode == _MathGroupMode.kinder ? '4-5' : '3-4';
}

Future<int> _resolveTracingChildId(int? providedChildId) async {
  return DatabaseHelper.instance.resolveTargetChildId(providedChildId);
}

class MathsTracingScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const MathsTracingScreen({
    super.key,
    this.childId,
    this.childAge,
    this.childClass,
  });

  @override
  State<MathsTracingScreen> createState() => _MathsTracingScreenState();
}

class _MathsTracingScreenState extends State<MathsTracingScreen> {
  static const Color _bgSurface = Color(0xFFFBF9F3);
  static const Color _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color _surfaceContainerLow = Color(0xFFF5F3EE);
  static const Color _surfaceContainer = Color(0xFFF0EEE8);
  static const Color _surfaceContainerHigh = Color(0xFFEAE8E2);
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _onPrimaryFixed = Color(0xFF001E2C);
  static const Color _onPrimaryFixedVariant = Color(0xFF004D68);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _tertiaryContainer = Color(0xFF006D39);
  static const Color _tertiaryFixed = Color(0xFF73FDA3);
  static const Color _onTertiaryFixed = Color(0xFF00210D);
  static const Color _error = Color(0xFFBA1A1A);
  static const Color _errorContainer = Color(0xFFFFDAD6);
  static const Color _onErrorContainer = Color(0xFF93000A);
  static const Color _onSurface = Color(0xFF1B1C19);
  static const Color _onSurfaceVariant = Color(0xFF40484D);
  static const Color _amberShadow = Color(0xFFD4880E);

  static const Map<int, _NumberInfo> _baseNumbersData = {
    1: _NumberInfo(en: 'One', ur: 'ایک'),
    2: _NumberInfo(en: 'Two', ur: 'دو'),
    3: _NumberInfo(en: 'Three', ur: 'تین'),
    4: _NumberInfo(en: 'Four', ur: 'چار'),
    5: _NumberInfo(en: 'Five', ur: 'پانچ'),
    6: _NumberInfo(en: 'Six', ur: 'چھ'),
    7: _NumberInfo(en: 'Seven', ur: 'سات'),
    8: _NumberInfo(en: 'Eight', ur: 'آٹھ'),
    9: _NumberInfo(en: 'Nine', ur: 'نو'),
    10: _NumberInfo(en: 'Ten', ur: 'دس'),
    11: _NumberInfo(en: 'Eleven', ur: 'گیارہ'),
    12: _NumberInfo(en: 'Twelve', ur: 'بارہ'),
    13: _NumberInfo(en: 'Thirteen', ur: 'تیرہ'),
    14: _NumberInfo(en: 'Fourteen', ur: 'چودہ'),
    15: _NumberInfo(en: 'Fifteen', ur: 'پندرہ'),
    16: _NumberInfo(en: 'Sixteen', ur: 'سولہ'),
    17: _NumberInfo(en: 'Seventeen', ur: 'سترہ'),
    18: _NumberInfo(en: 'Eighteen', ur: 'اٹھارہ'),
    19: _NumberInfo(en: 'Nineteen', ur: 'انیس'),
    20: _NumberInfo(en: 'Twenty', ur: 'بیس'),
  };

  static const List<Color> _swatches = [
    _primaryContainer,
    _secondaryContainer,
    _error,
    _tertiaryContainer,
  ];

  late Map<int, _NumberInfo> _numbersData;
  late List<int> _pgNumbers;
  late List<int> _kgNumbers;

  late _MathGroupMode _currentMode;
  late _MathGroupMode _childProfileMode;
  late int _activeNumber;
  Color _penColor = _primaryContainer;
  String _primaryLang = 'en';
  int _earnedStars = 0;
  bool _isTracingPadActive = false;

  String? _statusMessage;
  bool _statusIsSuccess = false;

  final FlutterTts _flutterTts = FlutterTts();

  final Map<String, List<_DrawnStroke>> _strokesByKey = {};
  final Set<String> _rewardedKeys = {};
  _DrawnStroke? _activeStroke;
  Size _padSize = const Size(320, 224);

  String get _stateKey => '${_currentMode.name}_$_activeNumber';

  List<_DrawnStroke> get _currentStrokes =>
      _strokesByKey.putIfAbsent(_stateKey, () => []);

  List<int> get _modeNumbers =>
      _currentMode == _MathGroupMode.playGroup ? _pgNumbers : _kgNumbers;

  (int, int) get _range {
    final nums = _modeNumbers;
    if (nums.isEmpty) {
      return _currentMode == _MathGroupMode.playGroup ? (1, 10) : (11, 20);
    }
    return (nums.first, nums.last);
  }

  bool get _isAllowedSectionForStars => _currentMode == _childProfileMode;

  String get _profileSectionLabel => _childProfileMode == _MathGroupMode.kinder
      ? 'Kinder (4-5)'
      : 'Play Group (3-4)';

  @override
  void initState() {
    super.initState();
    _numbersData = Map<int, _NumberInfo>.from(_baseNumbersData);
    _pgNumbers = List<int>.generate(10, (i) => i + 1);
    _kgNumbers = List<int>.generate(10, (i) => i + 11);

    final resolved =
        _resolveTracingModeFromAge(widget.childAge, widget.childClass);
    _childProfileMode =
        resolved == 'kinder' ? _MathGroupMode.kinder : _MathGroupMode.playGroup;
    _currentMode = _childProfileMode;
    _activeNumber = _currentMode == _MathGroupMode.playGroup ? 1 : 11;
    _initTts();
    _loadOverallStars();
    _syncAdminTracingNumbers(_currentMode);
  }

  Future<void> _syncAdminTracingNumbers(_MathGroupMode mode) async {
    final expectedAgeGroup = mode == _MathGroupMode.kinder ? '4-5' : '3-4';
    final baseList = mode == _MathGroupMode.playGroup
        ? List<int>.generate(10, (i) => i + 1)
        : List<int>.generate(10, (i) => i + 11);

    try {
      final rawItems = await AdminContentScan.instance.fetchFilteredQuizItems(
        moduleId: 'math_numbers',
        ageGroup: expectedAgeGroup,
        subModule: 'maths_tracing',
      );
      if (!mounted) return;

      final filteredItems = rawItems.where((item) {
        try {
          final itemAge = _normalizeTracingAgeGroup(
            (item as dynamic).ageGroup,
            fallbackMode: mode,
          );
          return itemAge == expectedAgeGroup;
        } catch (_) {
          return true;
        }
      }).toList();

      final updatedMap = Map<int, _NumberInfo>.from(_baseNumbersData);
      final adminNums = <int>[];

      for (final adminItem in filteredItems) {
        final parsed = int.tryParse(adminItem.correctAnswer.trim()) ??
            int.tryParse(adminItem.id.replaceAll(RegExp(r'[^0-9]'), ''));
        if (parsed == null) continue;
        if (!adminNums.contains(parsed)) {
          adminNums.add(parsed);
        }
        final existing = updatedMap[parsed];
        updatedMap[parsed] = _NumberInfo(
          en: adminItem.questionEn.isNotEmpty
              ? adminItem.questionEn
              : (existing?.en ?? '$parsed'),
          ur: adminItem.questionUr.isNotEmpty
              ? adminItem.questionUr
              : (existing?.ur ?? '$parsed'),
        );
      }

      final mergedList = <int>[
        ...adminNums,
        ...baseList.where((n) => !adminNums.contains(n)),
      ];

      setState(() {
        _numbersData = updatedMap;
        if (mode == _MathGroupMode.playGroup) {
          _pgNumbers = mergedList;
        } else {
          _kgNumbers = mergedList;
        }
        if (!mergedList.contains(_activeNumber) && mergedList.isNotEmpty) {
          _activeNumber = mergedList.first;
        }
      });
    } catch (e) {
      debugPrint('MathsTracing admin sync error: $e');
    }
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage(_primaryLang == 'ur' ? 'ur-PK' : 'en-US');
    await _flutterTts.setSpeechRate(0.45);
  }

  Future<void> _pronounceNumber(int number) async {
    final info = _numbersData[number];
    if (info == null) return;
    final bool isUr = _primaryLang == 'ur';
    await _flutterTts.setLanguage(isUr ? 'ur-PK' : 'en-US');
    await _flutterTts.speak(isUr ? info.ur : info.en);
  }

  Future<void> _loadOverallStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId = await _resolveTracingChildId(widget.childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        _earnedStars = report.totalStars;
      });
    } catch (e) {
      debugPrint('Overall stars load error: $e');
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  void _selectNumber(int n) {
    setState(() {
      _activeNumber = n;
      _statusMessage = null;
    });
  }

  void _stepNumber(int delta) {
    final nums = _modeNumbers;
    if (nums.isEmpty) return;
    final currentIdx = nums.indexOf(_activeNumber);
    final safeIdx = currentIdx < 0 ? 0 : currentIdx;
    final nextIdx = (safeIdx + delta + nums.length) % nums.length;
    _selectNumber(nums[nextIdx]);
  }

  void _switchMode(_MathGroupMode mode) {
    if (_currentMode == mode) return;
    final targetNums = mode == _MathGroupMode.playGroup ? _pgNumbers : _kgNumbers;
    setState(() {
      _currentMode = mode;
      _activeNumber =
          targetNums.isNotEmpty ? targetNums.first : (mode == _MathGroupMode.playGroup ? 1 : 11);
      _statusMessage = null;
    });
    _syncAdminTracingNumbers(mode);
  }

  void _undoStroke() {
    if (_currentStrokes.isEmpty) return;
    setState(() {
      _currentStrokes.removeLast();
      _statusMessage = null;
    });
  }

  void _clearStrokes() {
    if (_currentStrokes.isEmpty && _statusMessage == null) return;
    setState(() {
      _currentStrokes.clear();
      _statusMessage = null;
    });
  }

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    if (pos.dx < 0 ||
        pos.dy < 0 ||
        pos.dx > _padSize.width ||
        pos.dy > _padSize.height) {
      return;
    }
    setState(() {
      _isTracingPadActive = true;
      _activeStroke = _DrawnStroke(color: _penColor, points: [pos]);
      _currentStrokes.add(_activeStroke!);
      _statusMessage = null;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_activeStroke == null) return;
    final clamped = Offset(
      details.localPosition.dx.clamp(0.0, _padSize.width),
      details.localPosition.dy.clamp(0.0, _padSize.height),
    );
    setState(() {
      _activeStroke!.points.add(clamped);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _activeStroke = null;
      _isTracingPadActive = false;
    });
  }

  Rect _numberCenterBox(Size size) {
    final double w = size.width * 0.56;
    final double h = size.height * 0.72;
    return Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.52),
      width: w.clamp(120.0, 240.0),
      height: h.clamp(110.0, 185.0),
    );
  }

  /// Strict shape/zone check so drawn strokes match the selected number (1-20+)
  bool _isWorkValidForNumber(int number) {
    final strokes = _currentStrokes;
    if (strokes.isEmpty || _padSize.width <= 0 || _padSize.height <= 0) {
      return false;
    }

    final box = _numberCenterBox(_padSize);
    final tolerance = _currentMode == _MathGroupMode.playGroup ? 16.0 : 22.0;

    final insidePoints = <Offset>[];
    int outsideCount = 0;
    double totalLength = 0.0;

    for (final stroke in strokes) {
      for (int i = 0; i < stroke.points.length; i++) {
        final p = stroke.points[i];
        if (box.inflate(tolerance).contains(p)) {
          insidePoints.add(p);
        } else {
          outsideCount++;
        }
        if (i > 0) {
          totalLength += (p - stroke.points[i - 1]).distance;
        }
      }
    }

    if (insidePoints.length < 12) return false;
    if (outsideCount > insidePoints.length * 0.35) return false;

    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    int topHits = 0, midHits = 0, botHits = 0;
    int leftHits = 0, centerHits = 0, rightHits = 0;

    for (final p in insidePoints) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;

      final ny = ((p.dy - box.top) / box.height).clamp(0.0, 1.0);
      final nx = ((p.dx - box.left) / box.width).clamp(0.0, 1.0);

      if (ny < 0.34) {
        topHits++;
      } else if (ny <= 0.66) {
        midHits++;
      } else {
        botHits++;
      }

      if (nx < 0.38) {
        leftHits++;
      } else if (nx <= 0.62) {
        centerHits++;
      } else {
        rightHits++;
      }
    }

    final spanX = maxX - minX;
    final spanY = maxY - minY;
    final n = insidePoints.length.toDouble();
    final centerRatio = centerHits / n;
    final leftRatio = leftHits / n;
    final rightRatio = rightHits / n;

    if (number == 1) {
      return totalLength >= 55.0 &&
          spanY >= 40.0 &&
          spanX <= box.width * 0.62 &&
          centerRatio >= 0.30 &&
          topHits > 0 &&
          midHits > 0 &&
          botHits > 0;
    }

    final minLength =
        _currentMode == _MathGroupMode.playGroup ? 85.0 : 105.0;
    if (totalLength < minLength || spanY < 32.0) return false;

    if (number >= 10) {
      return spanX >= 52.0 &&
          leftRatio >= 0.12 &&
          rightRatio >= 0.12 &&
          topHits > 0 &&
          botHits > 0;
    }

    switch (number) {
      case 2:
      case 3:
      case 5:
      case 7:
        return spanX >= 28.0 && topHits > 0 && midHits > 0 && botHits > 0;
      case 4:
        return spanX >= 32.0 &&
            leftRatio >= 0.12 &&
            rightRatio >= 0.12 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0;
      case 6:
      case 8:
      case 9:
        return spanX >= 28.0 &&
            topHits > 0 &&
            midHits > 0 &&
            botHits > 0 &&
            (leftRatio >= 0.10 || rightRatio >= 0.10);
      default:
        return spanX >= 24.0 && topHits > 0 && botHits > 0;
    }
  }

  Future<void> _onSaveAndDone() async {
    final info = _numbersData[_activeNumber] ??
        _NumberInfo(en: '$_activeNumber', ur: '$_activeNumber');
    final isValid = _isWorkValidForNumber(_activeNumber);

    if (!isValid) {
      setState(() {
        _statusIsSuccess = false;
        _statusMessage =
            'Number mismatch / incomplete tracing! Please trace "$_activeNumber (${info.en})" properly before saving.';
      });
      return;
    }

    if (!_isAllowedSectionForStars) {
      setState(() {
        _statusIsSuccess = false;
        _statusMessage =
            'Stars & progress are only awarded in your age section ($_profileSectionLabel).';
      });
      return;
    }

    final int totalInRange = _modeNumbers.length.clamp(1, 999);
    final int completedCount = _rewardedKeys
        .where((k) => k.startsWith('${_currentMode.name}_'))
        .length;
    final bool isNewCompletion = !_rewardedKeys.contains(_stateKey);
    final int effectiveCompleted =
        (completedCount + (isNewCompletion ? 1 : 0)).clamp(0, totalInRange);
    final int progressPercent =
        ((effectiveCompleted / totalInRange) * 100).round().clamp(0, 100);

    if (isNewCompletion) {
      _rewardedKeys.add(_stateKey);
    }

    int syncedStars = _earnedStars;
    bool dbSaved = false;

    if (isNewCompletion) {
      try {
        await DatabaseHelper.instance.database;
        final int childId = await _resolveTracingChildId(widget.childId);
        final String modeSuffix =
            _currentMode == _MathGroupMode.kinder ? 'kinder' : 'pg';
        await DatabaseHelper.instance.saveChildProgress(
          childId: childId,
          moduleName: 'tracing_${modeSuffix}_$_activeNumber',
          subjectKey: 'counting',
          starsEarned: 10,
          completedLessons: effectiveCompleted,
          totalLessons: totalInRange,
          minutesSpent: 1,
        );
        unawaited(
          AdminContentScan.instance
              .recordProgressAndSync(
            childId: childId,
            childName: 'Child',
            ageGroup: _currentMode == _MathGroupMode.kinder ? '4-5' : '3-4',
            moduleId: 'math_numbers',
            itemId: 'tracing_${modeSuffix}_$_activeNumber',
            stars: 10,
            subjectKey: 'math',
            subModule: 'maths_tracing',
            itemType: 'content',
            completedLessonsDelta: 1,
          )
              .catchError((_) {}),
        );
        final refreshedReport =
            await DatabaseHelper.instance.getReportForChild(childId);
        syncedStars = refreshedReport.totalStars;
        dbSaved = true;
      } catch (e) {
        debugPrint('Tracing progress save error: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      if (dbSaved) {
        _earnedStars = syncedStars;
      }
      _statusIsSuccess = true;
      _statusMessage = dbSaved
          ? 'Great job! "$_activeNumber (${info.en})" saved ($progressPercent%). Total stars: $_earnedStars ⭐'
          : 'Already saved! "$_activeNumber (${info.en})" progress is $progressPercent%. Total stars: $_earnedStars ⭐';
    });
  }

  Widget _buildVisualCueBadge(int number, bool isPlayGroup) {
    if (!isPlayGroup && number >= 10) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _secondaryFixed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🧺', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 3),
            const Text('🍎', style: TextStyle(fontSize: 15)),
            const SizedBox(width: 3),
            Text(
              '×$number',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _onSecondaryFixed,
              ),
            ),
          ],
        ),
      );
    }

    final int visibleApples = number.clamp(1, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(
          visibleApples,
          (_) => const Padding(
            padding: EdgeInsets.only(right: 2),
            child: Text('🍎', style: TextStyle(fontSize: 16)),
          ),
        ),
        if (number > 5)
          Text(
            '+${number - 5}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _secondaryContainer,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _numbersData[_activeNumber] ??
        _NumberInfo(en: '$_activeNumber', ur: '$_activeNumber');
    final nums = _modeNumbers;
    final isPlayGroup = _currentMode == _MathGroupMode.playGroup;

    return Scaffold(
      backgroundColor: _bgSurface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                Container(
                  color: _surfaceContainerLow,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _surfaceContainerLowest,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _primaryContainer.withValues(
                                  alpha: 0.07,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: _primary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Tracing & Write ✍️',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            color: _onSurface,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _secondaryFixed,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$_earnedStars ⭐',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _onSecondaryFixed,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _primaryLang = _primaryLang == 'en' ? 'ur' : 'en';
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: _primaryContainer.withValues(
                                  alpha: 0.07,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Text(
                            'English ↔ اردو',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: _isTracingPadActive
                        ? const NeverScrollableScrollPhysics()
                        : const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      _switchMode(_MathGroupMode.playGroup),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPlayGroup
                                          ? _primaryContainer
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Play Group (3-4)',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isPlayGroup
                                            ? Colors.white
                                            : _onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      _switchMode(_MathGroupMode.kinder),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: !isPlayGroup
                                          ? _primaryContainer
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Kinder (4-5)',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: !isPlayGroup
                                            ? Colors.white
                                            : _onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: _surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: _surfaceContainerHigh,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _primaryContainer.withValues(
                                  alpha: 0.07,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: _primaryFixed,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$_activeNumber',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        color: _onPrimaryFixed,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        info.en,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: _primaryLang == 'en'
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: _onSurface,
                                        ),
                                      ),
                                      Text(
                                        info.ur,
                                        textDirection: TextDirection.rtl,
                                        style: TextStyle(
                                          fontSize: 21,
                                          fontWeight: _primaryLang == 'ur'
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: _primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildVisualCueBadge(
                                      _activeNumber, isPlayGroup),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => _pronounceNumber(_activeNumber),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: const BoxDecoration(
                                        color: _secondaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.volume_up,
                                        color: _onSecondaryFixed,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: nums.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              final numVal = nums[idx];
                              final isSelected = numVal == _activeNumber;
                              return GestureDetector(
                                onTap: () => _selectNumber(numVal),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? _primaryContainer
                                        : _surfaceContainerLowest,
                                    borderRadius: BorderRadius.circular(16),
                                    border: isSelected
                                        ? null
                                        : Border.all(
                                            color: _surfaceContainerHigh,
                                          ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$numVal',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : _onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: _surfaceContainerHigh,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _primaryContainer.withValues(
                                  alpha: 0.07,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPlayGroup
                                          ? _primaryFixed
                                          : _secondaryFixed,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isPlayGroup
                                          ? 'Dotted Tracing Mode'
                                          : 'Writing Lines Mode',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isPlayGroup
                                            ? _onPrimaryFixedVariant
                                            : _onSecondaryFixed,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    isPlayGroup
                                        ? 'Trace the dotted number'
                                        : 'Write on the lines',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  _padSize = Size(constraints.maxWidth, 224);
                                  return Container(
                                    width: double.infinity,
                                    height: 224,
                                    decoration: BoxDecoration(
                                      color: _surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: _surfaceContainerHigh,
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onPanStart: _onPanStart,
                                        onPanUpdate: _onPanUpdate,
                                        onPanEnd: _onPanEnd,
                                        onPanCancel: () {
                                          setState(() {
                                            _activeStroke = null;
                                            _isTracingPadActive = false;
                                          });
                                        },
                                        child: CustomPaint(
                                          size: _padSize,
                                          painter: _MathNumberPadPainter(
                                            numberText: '$_activeNumber',
                                            showDottedGuide: isPlayGroup,
                                            strokes: List.of(_currentStrokes),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                runSpacing: 10,
                                spacing: 8,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: _swatches.map((swatchColor) {
                                      final selected = _penColor == swatchColor;
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
                                        child: GestureDetector(
                                          onTap: () => setState(
                                            () => _penColor = swatchColor,
                                          ),
                                          child: Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: swatchColor,
                                              shape: BoxShape.circle,
                                              border: selected
                                                  ? Border.all(
                                                      color: _primary,
                                                      width: 2.5,
                                                    )
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        onTap: _undoStroke,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _secondaryFixed,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.undo,
                                                size: 16,
                                                color: _onSecondaryFixed,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'Undo',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: _onSecondaryFixed,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: _clearStrokes,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _surfaceContainer,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.delete_outline,
                                                size: 16,
                                                color: _onSurfaceVariant,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'Clear',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: _onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_statusMessage != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _statusIsSuccess
                                  ? _tertiaryFixed
                                  : _errorContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              _statusMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _statusIsSuccess
                                    ? _onTertiaryFixed
                                    : _onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        GestureDetector(
                          onTap: _onSaveAndDone,
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: _tertiaryFixed,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _tertiaryContainer,
                                width: 1.5,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Save & Done ⭐',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _onTertiaryFixed,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _stepNumber(-1),
                                child: Container(
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: _primaryFixed,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.arrow_back,
                                        size: 20,
                                        color: _onPrimaryFixedVariant,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Prev Worksheet',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _onPrimaryFixedVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _stepNumber(1),
                                child: Container(
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: _secondaryContainer,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: _amberShadow,
                                        offset: Offset(0, 5),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Next Worksheet',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _onSecondaryFixed,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Icon(
                                        Icons.arrow_forward,
                                        size: 20,
                                        color: _onSecondaryFixed,
                                      ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MathNumberPadPainter extends CustomPainter {
  final String numberText;
  final bool showDottedGuide;
  final List<_DrawnStroke> strokes;

  _MathNumberPadPainter({
    required this.numberText,
    required this.showDottedGuide,
    required this.strokes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final w = size.width;
    final h = size.height;

    final topY = h * 0.22;
    final midY = h * 0.50;
    final botY = h * 0.78;

    final solidLinePaint = Paint()
      ..color = const Color(0xFFD8D4CA)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(16, topY), Offset(w - 16, topY), solidLinePaint);
    canvas.drawLine(Offset(16, botY), Offset(w - 16, botY), solidLinePaint);

    final dashLinePaint = Paint()
      ..color = const Color(0xFFBFC8CE)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    double x = 16;
    while (x < w - 16) {
      final segEnd = (x + 6).clamp(16.0, w - 16.0);
      canvas.drawLine(Offset(x, midY), Offset(segEnd, midY), dashLinePaint);
      x += 12;
    }

    if (showDottedGuide) {
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFF87CFF7);

      final tp = TextPainter(
        text: TextSpan(
          text: numberText,
          style: TextStyle(
            fontSize: 104,
            fontWeight: FontWeight.w800,
            foreground: strokePaint,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final dx = (w - tp.width) / 2;
      final dy = (h / 2 + 4) - tp.height / 2;
      tp.paint(canvas, Offset(dx, dy));

      final gapPaint = Paint()
        ..color = const Color(0xFFF5F3EE)
        ..strokeWidth = 2.4;
      for (double gy = dy; gy <= dy + tp.height; gy += 9) {
        canvas.drawLine(
          Offset(dx - 2, gy),
          Offset(dx + tp.width + 2, gy),
          gapPaint,
        );
      }
    }

    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          5.0,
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

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MathNumberPadPainter oldDelegate) => true;
}