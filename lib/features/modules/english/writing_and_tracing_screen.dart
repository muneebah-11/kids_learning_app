import 'package:flutter/material.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';

class _LetterEntry {
  final String letter;
  final String emoji;
  final String word;

  const _LetterEntry({
    required this.letter,
    required this.emoji,
    required this.word,
  });
}

class _InkStroke {
  final Color color;
  final List<Offset> points;

  _InkStroke({
    required this.color,
    required this.points,
  });
}

class _SlotTarget {
  final int row;
  final int col;
  final Offset center;
  final Rect bounds;

  const _SlotTarget({
    required this.row,
    required this.col,
    required this.center,
    required this.bounds,
  });
}

class _TracingCheckResult {
  final bool allCompleted;
  final int tracedCount;
  final int totalSlots;
  final String? message;

  const _TracingCheckResult({
    required this.allCompleted,
    required this.tracedCount,
    required this.totalSlots,
    this.message,
  });
}

class WritingTracingPadScreen extends StatefulWidget {
  final int? childId;
  final int? initialStars;
  final ValueChanged<int>? onStarsSaved;

  const WritingTracingPadScreen({
    super.key,
    this.childId,
    this.initialStars,
    this.onStarsSaved,
  });

  @override
  State<WritingTracingPadScreen> createState() =>
      _WritingTracingPadScreenState();
}

class _WritingTracingPadScreenState extends State<WritingTracingPadScreen> {
  static const Color _bgSurface = Color(0xFFFBF9F3);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _surfaceContainer = Color(0xFFF0EEE8);
  static const Color _surfaceContainerHigh = Color(0xFFEAE8E2);
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _tertiary = Color(0xFF005229);
  static const Color _tertiaryFixed = Color(0xFF73FDA3);
  static const Color _onSurfaceVariant = Color(0xFF40484D);

  static const List<_LetterEntry> _lettersData = [
    _LetterEntry(letter: 'A', emoji: '🍎', word: 'Apple'),
    _LetterEntry(letter: 'B', emoji: '🏀', word: 'Ball'),
    _LetterEntry(letter: 'C', emoji: '🐱', word: 'Cat'),
    _LetterEntry(letter: 'D', emoji: '🐶', word: 'Dog'),
    _LetterEntry(letter: 'E', emoji: '🐘', word: 'Elephant'),
    _LetterEntry(letter: 'F', emoji: '🐟', word: 'Fish'),
    _LetterEntry(letter: 'G', emoji: '🍇', word: 'Grapes'),
    _LetterEntry(letter: 'H', emoji: '🏠', word: 'House'),
    _LetterEntry(letter: 'I', emoji: '🍦', word: 'Ice Cream'),
    _LetterEntry(letter: 'J', emoji: '🧃', word: 'Juice'),
    _LetterEntry(letter: 'K', emoji: '🪁', word: 'Kite'),
    _LetterEntry(letter: 'L', emoji: '🦁', word: 'Lion'),
    _LetterEntry(letter: 'M', emoji: '🌙', word: 'Moon'),
    _LetterEntry(letter: 'N', emoji: '🪹', word: 'Nest'),
    _LetterEntry(letter: 'O', emoji: '🍊', word: 'Orange'),
    _LetterEntry(letter: 'P', emoji: '🐼', word: 'Panda'),
    _LetterEntry(letter: 'Q', emoji: '👑', word: 'Queen'),
    _LetterEntry(letter: 'R', emoji: '🌈', word: 'Rainbow'),
    _LetterEntry(letter: 'S', emoji: '☀️', word: 'Sun'),
    _LetterEntry(letter: 'T', emoji: '🐢', word: 'Turtle'),
    _LetterEntry(letter: 'U', emoji: '☂️', word: 'Umbrella'),
    _LetterEntry(letter: 'V', emoji: '🎻', word: 'Violin'),
    _LetterEntry(letter: 'W', emoji: '🐳', word: 'Whale'),
    _LetterEntry(letter: 'X', emoji: '🎸', word: 'Xylophone'),
    _LetterEntry(letter: 'Y', emoji: '🪀', word: 'Yo-Yo'),
    _LetterEntry(letter: 'Z', emoji: '🦓', word: 'Zebra'),
  ];

  static const List<Color> _penColors = [
    Color(0xFF006689),
    Color(0xFFFFAA1D),
    Color(0xFFEF4444),
    Color(0xFF10B981),
  ];

  final ScrollController _letterScrollController = ScrollController();

  int _currentIndex = 0;
  String _gradeMode = 'playgroup'; // 'playgroup' | 'kindergarten'
  int _stars = 0;
  int _badgesWon = 0;
  int? _resolvedChildId;
  Color _penColor = _penColors[0];
  final List<_InkStroke> _strokes = [];
  final Set<String> _awardedPracticeKeys = <String>{};
  Size _canvasSize = const Size(340, 260);

  String? _bannerMessage;
  String? _bannerBadge;
  bool _bannerSuccess = true;
  int _bannerAnimationKey = 0;

  @override
  void initState() {
    super.initState();
    _loadChildAndStars();
  }

  @override
  void didUpdateWidget(covariant WritingTracingPadScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _awardedPracticeKeys.clear();
      _strokes.clear();
      _bannerMessage = null;
      _bannerBadge = null;
      _loadChildAndStars();
    }
  }

  @override
  void dispose() {
    _letterScrollController.dispose();
    super.dispose();
  }

  _LetterEntry get _currentEntry => _lettersData[_currentIndex];

  Future<void> _loadChildAndStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        _resolvedChildId = childId;
        _stars = report.totalStars;
        _badgesWon = report.badgesWon;
      });
    } catch (e) {
      debugPrint('WritingTracing load stars error: $e');
      if (!mounted) return;
      setState(() {
        _stars = 0;
        _badgesWon = 0;
      });
    }
  }

  List<_SlotTarget> _buildSlots(Size size, String gradeMode) {
    const rows = 2;
    const rowPaddingTop = 22.0;
    final rowHeight = (size.height - rowPaddingTop * 2) / rows;
    final lineGap = (rowHeight - 24.0) / 3.0;
    final cols = size.width > 340 ? 4 : 3;
    final usableWidth = size.width - 48.0;
    final step = usableWidth / cols;

    final slots = <_SlotTarget>[];
    for (int r = 0; r < rows; r++) {
      final topY = rowPaddingTop + r * rowHeight;
      final y1 = topY;
      final yMax =
          gradeMode == 'playgroup' ? topY + lineGap * 2.0 : topY + lineGap * 3.0;
      final slotHeight = (yMax - y1).clamp(24.0, rowHeight);

      for (int c = 0; c < cols; c++) {
        final cx = 24.0 + step * c + step / 2.0;
        final cy = y1 + slotHeight / 2.0;
        final rect = Rect.fromCenter(
          center: Offset(cx, cy),
          width: (step * 0.78).clamp(26.0, 72.0),
          height: (slotHeight * 0.92).clamp(24.0, 80.0),
        );
        slots.add(
          _SlotTarget(
            row: r,
            col: c,
            center: Offset(cx, cy),
            bounds: rect,
          ),
        );
      }
    }
    return slots;
  }

  double _strokeLength(List<Offset> pts) {
    double total = 0;
    for (int i = 1; i < pts.length; i++) {
      final dx = pts[i].dx - pts[i - 1].dx;
      final dy = pts[i].dy - pts[i - 1].dy;
      final sq = dx * dx + dy * dy;
      if (sq > 0) {
        total += _sqrtPositive(sq);
      }
    }
    return total;
  }

  _TracingCheckResult _checkAllSlotsTraced() {
    final slots = _buildSlots(_canvasSize, _gradeMode);
    if (slots.isEmpty) {
      return const _TracingCheckResult(
        allCompleted: false,
        tracedCount: 0,
        totalSlots: 0,
        message: 'Please trace all letters on the pad first.',
      );
    }

    int tracedSlots = 0;
    for (final slot in slots) {
      final expanded = slot.bounds.inflate(8.0);
      int pointsInSlot = 0;
      double lengthInSlot = 0;

      for (final stroke in _strokes) {
        final pts = stroke.points;
        for (int i = 0; i < pts.length; i++) {
          final p = pts[i];
          if (expanded.contains(p)) {
            pointsInSlot++;
            if (i > 0 && expanded.contains(pts[i - 1])) {
              final dx = p.dx - pts[i - 1].dx;
              final dy = p.dy - pts[i - 1].dy;
              final sq = dx * dx + dy * dy;
              if (sq > 0) {
                lengthInSlot += _sqrtPositive(sq);
              }
            }
          }
        }
      }

      // A slot counts as traced when the child draws meaningful ink over it
      if (pointsInSlot >= 4 && lengthInSlot >= 16.0) {
        tracedSlots++;
      }
    }

    // Also ensure total stroke length is substantial for full pad completion
    double overallLength = 0;
    for (final s in _strokes) {
      overallLength += _strokeLength(s.points);
    }

    final bool completed =
        tracedSlots >= slots.length && overallLength >= slots.length * 18.0;

    if (!completed) {
      return _TracingCheckResult(
        allCompleted: false,
        tracedCount: tracedSlots,
        totalSlots: slots.length,
        message:
            'Complete all letters ($tracedSlots/${slots.length} traced) before saving!',
      );
    }

    return _TracingCheckResult(
      allCompleted: true,
      tracedCount: tracedSlots,
      totalSlots: slots.length,
    );
  }

  double _sqrtPositive(double value) {
    if (value <= 0) return 0;
    double x = value;
    for (int i = 0; i < 12; i++) {
      x = 0.5 * (x + value / x);
    }
    return x;
  }

  Future<void> _saveTracingProgressToDb(_LetterEntry entry) async {
    final String practiceKey = '${_gradeMode}_${entry.letter}';
    final bool alreadyAwardedInSession =
        _awardedPracticeKeys.contains(practiceKey);

    try {
      await DatabaseHelper.instance.database;
      final int childId = _resolvedChildId ??
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      _resolvedChildId = childId;

      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'writing_tracing_$practiceKey',
        subjectKey: 'english',
        starsEarned: alreadyAwardedInSession ? 0 : 10,
        completedLessons: 1,
        totalLessons: _lettersData.length,
        minutesSpent: 1,
      );

      if (!alreadyAwardedInSession) {
        _awardedPracticeKeys.add(practiceKey);
      }

      final updatedReport =
          await DatabaseHelper.instance.getReportForChild(childId);

      if (!mounted) return;
      setState(() {
        _stars = updatedReport.totalStars;
        _badgesWon = updatedReport.badgesWon;
        _bannerAnimationKey++;
        _bannerSuccess = true;
        _bannerMessage = alreadyAwardedInSession
            ? 'All letters traced! Already saved for ${entry.letter}.'
            : 'All letters completed! Well Done! +10 ⭐';
        _bannerBadge = _badgesWon > 0
            ? '🏅 $_badgesWon Badge${_badgesWon > 1 ? 's' : ''}'
            : 'Saved!';
      });

      widget.onStarsSaved?.call(_stars);
    } catch (e) {
      debugPrint('WritingTracing save progress error: $e');
      if (!mounted) return;
      setState(() {
        _bannerAnimationKey++;
        _bannerSuccess = false;
        _bannerMessage = 'Could not save progress right now. Please try again.';
        _bannerBadge = 'Retry';
      });
    }
  }

  void _selectLetter(int idx) {
    final normalized = (idx + _lettersData.length) % _lettersData.length;
    setState(() {
      _currentIndex = normalized;
      _strokes.clear();
      _bannerMessage = null;
      _bannerBadge = null;
    });

    if (_letterScrollController.hasClients) {
      final targetOffset = (normalized * 56.0) - 90.0;
      _letterScrollController.animateTo(
        targetOffset.clamp(
          0.0,
          _letterScrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _prevLetter() => _selectLetter(_currentIndex - 1);

  void _nextLetter() => _selectLetter(_currentIndex + 1);

  void _setGradeMode(String mode) {
    setState(() {
      _gradeMode = mode;
      _strokes.clear();
      _bannerMessage = null;
      _bannerBadge = null;
    });
  }

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _bannerMessage = null;
      _bannerBadge = null;
      _strokes.add(
        _InkStroke(
          color: _penColor,
          points: [details.localPosition],
        ),
      );
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.last.points.add(details.localPosition);
    });
  }

  void _undoStroke() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _bannerMessage = null;
      _bannerBadge = null;
    });
  }

  void _clearCanvas() {
    setState(() {
      _strokes.clear();
      _bannerMessage = null;
      _bannerBadge = null;
    });
  }

  Future<void> _completePractice() async {
    final check = _checkAllSlotsTraced();
    if (!check.allCompleted) {
      setState(() {
        _bannerAnimationKey++;
        _bannerSuccess = false;
        _bannerMessage = check.message ??
            'Please trace all letters on the pad before saving!';
        _bannerBadge = '${check.tracedCount}/${check.totalSlots}';
      });
      return;
    }

    await _saveTracingProgressToDb(_currentEntry);
  }

  @override
  Widget build(BuildContext context) {
    final isPlayGroup = _gradeMode == 'playgroup';
    final entry = _currentEntry;
    final slots = _buildSlots(_canvasSize, _gradeMode);
    final tracedNow = _checkAllSlotsTraced().tracedCount;

    return Scaffold(
      backgroundColor: _bgSurface,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: Scaffold(
            backgroundColor: _bgSurface,
            appBar: AppBar(
              backgroundColor: _bgSurface,
              elevation: 0,
              scrolledUnderElevation: 0,
              leadingWidth: 64,
              leading: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: _cardWhite,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x14006689),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.arrow_back,
                        color: _primary, size: 22),
                  ),
                ),
              ),
              titleSpacing: 4,
              title: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit, color: _primaryContainer, size: 21),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Writing & Tracing',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: _primary,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: _secondaryFixed,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40FFAA1D),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_stars',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _onSecondaryFixed,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Text('⭐', style: TextStyle(fontSize: 13)),
                        if (_badgesWon > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            '🏅$_badgesWon',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _onSecondaryFixed,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // Grade Tab Switcher
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _surfaceContainer, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12006689),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _setGradeMode('playgroup'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              constraints: const BoxConstraints(minHeight: 46),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isPlayGroup
                                    ? _primaryContainer
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Play Group (3-4)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isPlayGroup
                                      ? Colors.white
                                      : _onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _setGradeMode('kindergarten'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              constraints: const BoxConstraints(minHeight: 46),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: !isPlayGroup
                                    ? _primaryContainer
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Kindergarten (4-5)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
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
                  const SizedBox(height: 14),

                  // Reference Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: _surfaceContainer, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12006689),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _primaryFixed,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            entry.letter,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: _primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    entry.emoji,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      entry.word,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: _primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isPlayGroup
                                    ? 'Trace all dotted letters on the pad!'
                                    : 'Write all letters across the four lines!',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _prevLetter,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: _surfaceContainer,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chevron_left,
                              color: _primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _nextLetter,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: _surfaceContainer,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chevron_right,
                              color: _primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // A - Z Horizontal Letter Selector
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      controller: _letterScrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      itemCount: _lettersData.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final isSelected = idx == _currentIndex;
                        return GestureDetector(
                          onTap: () => _selectLetter(idx),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? _secondaryContainer
                                  : _cardWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? _secondaryContainer
                                    : _surfaceContainerHigh,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              _lettersData[idx].letter,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? _onSecondaryFixed
                                    : _primary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Completion / Feedback Banner
                  if (_bannerMessage != null) ...[
                    const SizedBox(height: 12),
                    TweenAnimationBuilder<double>(
                      key: ValueKey(_bannerAnimationKey),
                      tween: Tween(begin: 0.9, end: 1.0),
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) => Transform.scale(
                        scale: scale,
                        child: child,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: _bannerSuccess
                              ? _tertiaryFixed
                              : _secondaryFixed,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _bannerSuccess
                                  ? const Color(0x5973FDA3)
                                  : const Color(0x59FFB958),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    _bannerSuccess
                                        ? Icons.check_circle
                                        : Icons.info,
                                    size: 22,
                                    color: _bannerSuccess
                                        ? _tertiary
                                        : _onSecondaryFixed,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _bannerMessage!,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: _bannerSuccess
                                            ? _tertiary
                                            : _onSecondaryFixed,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _bannerBadge ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _bannerSuccess
                                    ? _tertiary
                                    : _onSecondaryFixed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Interactive Four-Line Writing & Tracing Canvas Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: _surfaceContainer, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12006689),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _primaryFixed,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isPlayGroup
                                      ? 'Dotted Tracing Mode'
                                      : 'Four-Line Tracing Mode',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _primary,
                                  ),
                                ),
                              ),
                              Text(
                                'Traced: $tracedNow/${slots.length}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Canvas
                        Container(
                          height: 260,
                          decoration: BoxDecoration(
                            color: _bgSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _surfaceContainerHigh,
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                _canvasSize = Size(
                                  constraints.maxWidth,
                                  constraints.maxHeight,
                                );
                                return GestureDetector(
                                  onPanStart: _onPanStart,
                                  onPanUpdate: _onPanUpdate,
                                  child: CustomPaint(
                                    size: Size(
                                      constraints.maxWidth,
                                      constraints.maxHeight,
                                    ),
                                    painter: _FourLineNotebookPainter(
                                      letter: entry.letter,
                                      isPlayGroup: isPlayGroup,
                                      strokes: _strokes,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Color Picker + Undo & Clear Controls
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          runAlignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: _penColors.map((color) {
                                final selected = _penColor == color;
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _penColor = color),
                                  child: AnimatedScale(
                                    scale: selected ? 1.1 : 1.0,
                                    duration:
                                        const Duration(milliseconds: 140),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? _primaryFixed
                                              : _surfaceContainerHigh,
                                          width: selected ? 4 : 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: _undoStroke,
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(minHeight: 42),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.undo,
                                            size: 17, color: _primary),
                                        SizedBox(width: 4),
                                        Text(
                                          'Undo',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: _primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: _clearCanvas,
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(minHeight: 42),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.delete,
                                            size: 17,
                                            color: _onSurfaceVariant),
                                        SizedBox(width: 4),
                                        Text(
                                          'Clear',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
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
                        const SizedBox(height: 14),

                        // Primary Done / Save Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _secondaryContainer,
                              foregroundColor: _onSecondaryFixed,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            onPressed: _completePractice,
                            child: const Text(
                              'Done / Save ⭐',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const Center(
                    child: Text(
                      '♡ 100% Safe • Ad-Free Kids Zone • WonderKids v2.4',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _onSurfaceVariant,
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

class _FourLineNotebookPainter extends CustomPainter {
  final String letter;
  final bool isPlayGroup;
  final List<_InkStroke> strokes;

  const _FourLineNotebookPainter({
    required this.letter,
    required this.isPlayGroup,
    required this.strokes,
  });

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dashLength = 5.0,
    double gapLength = 5.0,
  }) {
    final totalDx = end.dx - start.dx;
    final totalDy = end.dy - start.dy;
    double distance = 0;
    while (distance < totalDx) {
      final segmentEnd = (distance + dashLength).clamp(0.0, totalDx);
      canvas.drawLine(
        Offset(start.dx + distance, start.dy),
        Offset(start.dx + segmentEnd, end.dy),
        paint,
      );
      distance += dashLength + gapLength;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const rows = 2;
    const rowPaddingTop = 22.0;
    final rowHeight = (size.height - rowPaddingTop * 2) / rows;
    final lineGap = (rowHeight - 24.0) / 3.0;

    for (int r = 0; r < rows; r++) {
      final topY = rowPaddingTop + r * rowHeight;
      final y1 = topY;
      final y2 = topY + lineGap;
      final y3 = topY + lineGap * 2.0;
      final y4 = topY + lineGap * 3.0;

      // Line 1: Top red line
      final topRedPaint = Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(12, y1), Offset(size.width - 12, y1), topRedPaint);

      // Line 2: Middle dashed blue line
      final midBluePaint = Paint()
        ..color = const Color(0xFF60A5FA)
        ..strokeWidth = 1.5;
      _drawDashedLine(
        canvas,
        Offset(12, y2),
        Offset(size.width - 12, y2),
        midBluePaint,
      );

      // Line 3: Baseline solid blue line
      final baseBluePaint = Paint()
        ..color = const Color(0xFF3B82F6)
        ..strokeWidth = 1.75;
      canvas.drawLine(
          Offset(12, y3), Offset(size.width - 12, y3), baseBluePaint);

      // Line 4: Bottom red descender line
      final botRedPaint = Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(12, y4), Offset(size.width - 12, y4), botRedPaint);

      // Dotted tracing letters strictly inside top 3 lines (y1 to y3) in Play Group
      if (isPlayGroup) {
        final boxHeight = y3 - y1;
        final fontSize = (boxHeight * 1.18).roundToDouble();
        final count = size.width > 340 ? 4 : 3;
        final usableWidth = size.width - 48.0;
        final step = usableWidth / count;

        for (int c = 0; c < count; c++) {
          final cx = 24.0 + step * c + step / 2.0;
          final tp = TextPainter(
            text: TextSpan(
              text: letter,
              style: TextStyle(
                fontSize: fontSize,
                height: 1.0,
                fontWeight: FontWeight.w700,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 2.0
                  ..color = const Color(0xFF94A3B8),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          tp.paint(
            canvas,
            Offset(cx - tp.width / 2.0, y1 - 2.0),
          );
        }
      }
    }

    // Drawn strokes
    for (final stroke in strokes) {
      if (stroke.points.length < 2) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (int i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FourLineNotebookPainter oldDelegate) {
    return oldDelegate.letter != letter ||
        oldDelegate.isPlayGroup != isPlayGroup ||
        oldDelegate.strokes != strokes;
  }
}