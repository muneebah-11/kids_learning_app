import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';

class PuzzleRoundData {
  final String prompt;
  final String targetLabel;
  final String answer;
  final List<String> choices;

  const PuzzleRoundData({
    required this.prompt,
    required this.targetLabel,
    required this.answer,
    required this.choices,
  });
}

class PuzzleActivityData {
  final String id;
  final String title;
  final String desc;
  final String category;
  final IconData icon;
  final List<PuzzleRoundData> rounds;

  const PuzzleActivityData({
    required this.id,
    required this.title,
    required this.desc,
    required this.category,
    required this.icon,
    required this.rounds,
  });
}

class FunActivitiesPuzzlesScreen extends StatefulWidget {
  final int? childId;
  final int? initialStars;
  final ValueChanged<int>? onStarsSaved;

  const FunActivitiesPuzzlesScreen({
    super.key,
    this.childId,
    this.initialStars,
    this.onStarsSaved,
  });

  @override
  State<FunActivitiesPuzzlesScreen> createState() =>
      _FunActivitiesPuzzlesScreenState();
}

class _FunActivitiesPuzzlesScreenState
    extends State<FunActivitiesPuzzlesScreen> {
  // Exact theme palette from HTML / screenshot
  static const Color _bgSurface = Color(0xFFFBF9F3);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _surfaceLow = Color(0xFFF5F3EE);
  static const Color _surfaceContainer = Color(0xFFF0EEE8);
  static const Color _surfaceVariant = Color(0xFFE4E2DD);
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _onPrimaryFixed = Color(0xFF001E2C);
  static const Color _onPrimaryFixedVariant = Color(0xFF004D68);
  static const Color _secondary = Color(0xFF845400);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _tertiary = Color(0xFF005229);
  static const Color _tertiaryFixed = Color(0xFF73FDA3);
  static const Color _onTertiaryFixed = Color(0xFF00210D);
  static const Color _errorContainer = Color(0xFFFFDAD6);
  static const Color _onErrorContainer = Color(0xFF93000A);
  static const Color _onSurface = Color(0xFF1B1C19);
  static const Color _onSurfaceVariant = Color(0xFF40484D);
  static const Color _outlineVariant = Color(0xFFBFC8CE);

  String _currentGrade = 'playgroup'; // 'playgroup' | 'kindergarten'
  int _totalStars = 0;
  int? _resolvedChildId;
  bool _starBadgePop = false;
  final Set<String> _savedPuzzleIdsInSession = <String>{};

  static const List<PuzzleActivityData> _playGroupActivities = [
    PuzzleActivityData(
      id: 'pg-1',
      title: 'Drag Letter to Picture',
      desc: 'Match letters A, B, and C to their friendly pictures.',
      category: 'Letters',
      icon: Icons.abc,
      rounds: [
        PuzzleRoundData(
          prompt: 'Match the letter to the Apple!',
          targetLabel: '🍎 Apple',
          answer: 'A',
          choices: ['A', 'B', 'C'],
        ),
        PuzzleRoundData(
          prompt: 'Match the letter to the Cat!',
          targetLabel: '🐱 Cat',
          answer: 'C',
          choices: ['A', 'B', 'C'],
        ),
        PuzzleRoundData(
          prompt: 'Match the letter to the Cake!',
          targetLabel: '🎂 Cake',
          answer: 'C',
          choices: ['B', 'C', 'A'],
        ),
      ],
    ),
    PuzzleActivityData(
      id: 'pg-2',
      title: 'Big & Little Letter Pairs',
      desc: 'Pair lowercase letters a, b, and d with their big capitals.',
      category: 'Matching',
      icon: Icons.text_fields,
      rounds: [
        PuzzleRoundData(
          prompt: 'Find the little partner for BIG A!',
          targetLabel: 'BIG A',
          answer: 'a',
          choices: ['a', 'b', 'd'],
        ),
        PuzzleRoundData(
          prompt: 'Find the little partner for BIG B!',
          targetLabel: 'BIG B',
          answer: 'b',
          choices: ['a', 'b', 'd'],
        ),
        PuzzleRoundData(
          prompt: 'Find the little partner for BIG D!',
          targetLabel: 'BIG D',
          answer: 'd',
          choices: ['a', 'b', 'd'],
        ),
      ],
    ),
    PuzzleActivityData(
      id: 'pg-3',
      title: 'Shadow & Silhouette Match',
      desc: 'Drag cute shapes into their matching shadow silhouettes.',
      category: 'Shapes',
      icon: Icons.pets,
      rounds: [
        PuzzleRoundData(
          prompt: 'Match the Kitty to its shadow!',
          targetLabel: '🐱 Kitty Shadow',
          answer: '🐱',
          choices: ['🐱', '🦆', '⭐'],
        ),
        PuzzleRoundData(
          prompt: 'Match the Duck to its shadow!',
          targetLabel: '🦆 Duck Shadow',
          answer: '🦆',
          choices: ['🐱', '🦆', '⭐'],
        ),
        PuzzleRoundData(
          prompt: 'Match the Star to its shadow!',
          targetLabel: '⭐ Star Shadow',
          answer: '⭐',
          choices: ['🐱', '🦆', '⭐'],
        ),
      ],
    ),
  ];

  static const List<PuzzleActivityData> _kindergartenActivities = [
    PuzzleActivityData(
      id: 'kg-1',
      title: 'Initial Letter Sound Match',
      desc: 'Match starting sound letters L, S, and G to the right picture.',
      category: 'Phonics',
      icon: Icons.record_voice_over,
      rounds: [
        PuzzleRoundData(
          prompt: 'Which letter starts the word Lion?',
          targetLabel: '🦁 Lion',
          answer: 'L',
          choices: ['L', 'S', 'G'],
        ),
        PuzzleRoundData(
          prompt: 'Which letter starts the word Sun?',
          targetLabel: '🌞 Sun',
          answer: 'S',
          choices: ['L', 'S', 'G'],
        ),
        PuzzleRoundData(
          prompt: 'Which letter starts the word Grapes?',
          targetLabel: '🍇 Grapes',
          answer: 'G',
          choices: ['L', 'S', 'G'],
        ),
      ],
    ),
    PuzzleActivityData(
      id: 'kg-2',
      title: 'Word Builder (Missing Letter)',
      desc: 'Complete 3-letter words by dragging the missing first letter.',
      category: 'Spelling',
      icon: Icons.spellcheck,
      rounds: [
        PuzzleRoundData(
          prompt: 'Complete the word: _at',
          targetLabel: '_at',
          answer: 'C',
          choices: ['C', 'D', 'S'],
        ),
        PuzzleRoundData(
          prompt: 'Complete the word: _og',
          targetLabel: '_og',
          answer: 'D',
          choices: ['C', 'D', 'S'],
        ),
        PuzzleRoundData(
          prompt: 'Complete the word: _un',
          targetLabel: '_un',
          answer: 'S',
          choices: ['C', 'D', 'S'],
        ),
      ],
    ),
    PuzzleActivityData(
      id: 'kg-3',
      title: 'Uppercase to Lowercase Challenge',
      desc: 'Match lowercase letters e, f, and g to their capital cards.',
      category: 'Alphabet',
      icon: Icons.text_fields,
      rounds: [
        PuzzleRoundData(
          prompt: 'Match the lowercase letter to CAPITAL E!',
          targetLabel: 'CAPITAL E',
          answer: 'e',
          choices: ['e', 'f', 'g'],
        ),
        PuzzleRoundData(
          prompt: 'Match the lowercase letter to CAPITAL F!',
          targetLabel: 'CAPITAL F',
          answer: 'f',
          choices: ['e', 'f', 'g'],
        ),
        PuzzleRoundData(
          prompt: 'Match the lowercase letter to CAPITAL G!',
          targetLabel: 'CAPITAL G',
          answer: 'g',
          choices: ['e', 'f', 'g'],
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialStars != null) {
      _totalStars = widget.initialStars!;
    }
    _loadChildAndStars();
  }

  @override
  void didUpdateWidget(covariant FunActivitiesPuzzlesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _savedPuzzleIdsInSession.clear();
      _loadChildAndStars();
    }
  }

  Future<void> _loadChildAndStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        _resolvedChildId = childId;
        _totalStars = report.totalStars;
      });
    } catch (e) {
      debugPrint('FunActivitiesPuzzles load stars error: $e');
    }
  }

  Future<void> _savePuzzleProgressToDb(
    PuzzleActivityData puzzle,
    int earnedStars,
  ) async {
    if (earnedStars <= 0) return;
    if (_savedPuzzleIdsInSession.contains(puzzle.id)) return;

    _savedPuzzleIdsInSession.add(puzzle.id);

    try {
      await DatabaseHelper.instance.database;
      final int childId = _resolvedChildId ??
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      _resolvedChildId = childId;

      final totalActivitiesInGrade = _activeList.length;

      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'fun_puzzle_${puzzle.id}',
        subjectKey: 'english',
        starsEarned: earnedStars,
        completedLessons: 1,
        totalLessons: totalActivitiesInGrade,
        minutesSpent: 2,
      );

      final updatedReport =
          await DatabaseHelper.instance.getReportForChild(childId);

      if (!mounted) return;
      setState(() {
        _totalStars = updatedReport.totalStars;
        _starBadgePop = true;
      });

      widget.onStarsSaved?.call(_totalStars);

      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted) {
          setState(() => _starBadgePop = false);
        }
      });
    } catch (e) {
      _savedPuzzleIdsInSession.remove(puzzle.id);
      debugPrint('FunActivitiesPuzzles save progress error: $e');
    }
  }

  List<PuzzleActivityData> get _activeList => _currentGrade == 'playgroup'
      ? _playGroupActivities
      : _kindergartenActivities;

  PuzzleActivityData get _featuredActivity => _activeList.first;

  Future<void> _openPuzzleModal(PuzzleActivityData puzzle) async {
    final earned = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: _PuzzleModalSheet(puzzle: puzzle),
        ),
      ),
    );

    if (earned != null && earned > 0 && mounted) {
      await _savePuzzleProgressToDb(puzzle, earned);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPlayGroup = _currentGrade == 'playgroup';
    final featured = _featuredActivity;
    final activities = _activeList;

    return Scaffold(
      backgroundColor: _bgSurface,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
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
                          color: Color(0x12006689),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.arrow_back, color: _primary, size: 21),
                  ),
                ),
              ),
              titleSpacing: 4,
              title: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.extension, color: _primaryContainer, size: 20),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Fun & Puzzles',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: AnimatedScale(
                    scale: _starBadgePop ? 1.12 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: _secondaryFixed,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12006689),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star,
                              color: _secondaryContainer, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            '$_totalStars',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _onSecondaryFixed,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  // Grade Switcher Tabs
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _surfaceLow,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _currentGrade = 'playgroup'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              constraints: const BoxConstraints(minHeight: 46),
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
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _currentGrade = 'kindergarten'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              constraints: const BoxConstraints(minHeight: 46),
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
                  const SizedBox(height: 18),

                  // Featured Puzzle Banner (Preview Only - No Button Inside)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _primaryFixed,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12006689),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: _cardWhite,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                "TODAY'S FEATURED",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: _primary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: _secondaryFixed,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '+10',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _onSecondaryFixed,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.star,
                                      color: _secondaryContainer, size: 15),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          featured.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _onPrimaryFixed,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          featured.desc,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _onPrimaryFixedVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _cardWhite,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _secondaryContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  isPlayGroup ? 'A' : 'L',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: _onSecondaryFixed,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Icon(
                                  Icons.arrow_forward,
                                  color: _primaryContainer,
                                ),
                              ),
                              Container(
                                width: 72,
                                height: 58,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _surfaceLow,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _outlineVariant,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  isPlayGroup ? '🍎' : '🦁',
                                  style: const TextStyle(fontSize: 28),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isPlayGroup
                            ? 'Play Group Activities'
                            : 'Kindergarten Activities',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _primary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _surfaceContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${activities.length} Puzzles',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Activity Cards
                  ...activities.map(
                    (act) => Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _cardWhite,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12006689),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: _primaryFixed,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(act.icon, color: _primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: _secondaryFixed,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        act.category,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _onSecondaryFixed,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      act.title,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: _primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            act.desc,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: _onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _secondaryContainer,
                                foregroundColor: _onSecondaryFixed,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: () => _openPuzzleModal(act),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Start Activity',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                      '♡ 100% Safe • Ad-Free Kids Zone • WonderKids v2.4',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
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

class _PuzzleModalSheet extends StatefulWidget {
  final PuzzleActivityData puzzle;

  const _PuzzleModalSheet({required this.puzzle});

  @override
  State<_PuzzleModalSheet> createState() => _PuzzleModalSheetState();
}

class _PuzzleModalSheetState extends State<_PuzzleModalSheet> {
  int _roundIndex = 0;
  String? _selectedChoice;
  bool _roundCompleted = false;
  bool _isFinished = false;
  String? _feedbackMessage;
  bool _isPositiveFeedback = true;
  bool _wiggleTarget = false;
  Timer? _autoAdvanceTimer;

  PuzzleRoundData get _currentRound => widget.puzzle.rounds[_roundIndex];

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    super.dispose();
  }

  void _evaluateChoice(String choice) {
    if (_roundCompleted || _isFinished) return;

    if (choice == _currentRound.answer) {
      _autoAdvanceTimer?.cancel();
      setState(() {
        _roundCompleted = true;
        _selectedChoice = choice;
        _isPositiveFeedback = true;
        _feedbackMessage = 'Great job! +10 ⭐';
      });

      _autoAdvanceTimer = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (_roundIndex < widget.puzzle.rounds.length - 1) {
          setState(() {
            _roundIndex++;
            _selectedChoice = null;
            _roundCompleted = false;
            _feedbackMessage = null;
          });
        } else {
          setState(() {
            _isFinished = true;
            _feedbackMessage = null;
          });
        }
      });
    } else {
      setState(() {
        _isPositiveFeedback = false;
        _feedbackMessage = 'Oops! Try another one!';
        _wiggleTarget = true;
      });
      Future.delayed(const Duration(milliseconds: 320), () {
        if (mounted) {
          setState(() => _wiggleTarget = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      decoration: const BoxDecoration(
        color: _FunActivitiesPuzzlesScreenState._bgSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Modal Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _FunActivitiesPuzzlesScreenState._primaryFixed,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Round ${_roundIndex + 1}/${widget.puzzle.rounds.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _FunActivitiesPuzzlesScreenState
                                ._onPrimaryFixed,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.puzzle.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _FunActivitiesPuzzlesScreenState._primary,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => Navigator.pop(context, _isFinished ? 10 : 0),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: _FunActivitiesPuzzlesScreenState._cardWhite,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: _FunActivitiesPuzzlesScreenState._onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (!_isFinished) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _FunActivitiesPuzzlesScreenState._cardWhite,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _currentRound.prompt,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: _FunActivitiesPuzzlesScreenState._onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Drop Target Box
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                transform: Matrix4.translationValues(
                  _wiggleTarget ? 6 : 0,
                  0,
                  0,
                ),
                child: DragTarget<String>(
                  onAcceptWithDetails: (details) =>
                      _evaluateChoice(details.data),
                  builder: (context, candidateData, _) {
                    final hovering = candidateData.isNotEmpty;
                    return GestureDetector(
                      onTap: () {
                        if (_selectedChoice != null) {
                          _evaluateChoice(_selectedChoice!);
                        }
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 112),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _roundCompleted
                              ? _FunActivitiesPuzzlesScreenState._tertiaryFixed
                              : hovering
                                  ? _FunActivitiesPuzzlesScreenState
                                      ._primaryFixed
                                  : _FunActivitiesPuzzlesScreenState._cardWhite,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: _roundCompleted
                                ? _FunActivitiesPuzzlesScreenState._tertiary
                                : _FunActivitiesPuzzlesScreenState
                                    ._primaryContainer,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentRound.targetLabel,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: _FunActivitiesPuzzlesScreenState._primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _roundCompleted
                                  ? 'Matched: $_selectedChoice ✓'
                                  : 'Drag or tap here to match!',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _FunActivitiesPuzzlesScreenState
                                    ._onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Draggable & Tappable Choices
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _FunActivitiesPuzzlesScreenState._surfaceLow,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    const Text(
                      'DRAG OR TAP TO MATCH',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color:
                            _FunActivitiesPuzzlesScreenState._onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: _currentRound.choices.map((choice) {
                        final isSelected = _selectedChoice == choice;
                        return Draggable<String>(
                          data: choice,
                          onDragStarted: () {
                            setState(() => _selectedChoice = choice);
                          },
                          feedback: Material(
                            color: Colors.transparent,
                            child: _ChoiceTile(
                              label: choice,
                              highlighted: true,
                            ),
                          ),
                          childWhenDragging: Opacity(
                            opacity: 0.35,
                            child: _ChoiceTile(
                              label: choice,
                              highlighted: isSelected,
                            ),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _selectedChoice = choice);
                            },
                            child: _ChoiceTile(
                              label: choice,
                              highlighted: isSelected,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              if (_feedbackMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _isPositiveFeedback
                        ? _FunActivitiesPuzzlesScreenState._tertiaryFixed
                        : _FunActivitiesPuzzlesScreenState._errorContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _feedbackMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _isPositiveFeedback
                          ? _FunActivitiesPuzzlesScreenState._onTertiaryFixed
                          : _FunActivitiesPuzzlesScreenState._onErrorContainer,
                    ),
                  ),
                ),
              ],
            ] else ...[
              // Final Summary View
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: _FunActivitiesPuzzlesScreenState._secondaryFixed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.star,
                        size: 46,
                        color:
                            _FunActivitiesPuzzlesScreenState._secondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Awesome Job!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _FunActivitiesPuzzlesScreenState._primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: _FunActivitiesPuzzlesScreenState._onSurface,
                        ),
                        children: [
                          TextSpan(text: 'You earned '),
                          TextSpan(
                            text: '+10 ⭐',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color:
                                  _FunActivitiesPuzzlesScreenState._secondary,
                            ),
                          ),
                          TextSpan(text: ' and saved your stars!'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _FunActivitiesPuzzlesScreenState._primaryContainer,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, 10),
                        child: const Text(
                          'Back to Activities',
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
            ],
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _ChoiceTile({
    required this.label,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 68, minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: highlighted
            ? _FunActivitiesPuzzlesScreenState._secondaryContainer
            : _FunActivitiesPuzzlesScreenState._cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlighted
              ? _FunActivitiesPuzzlesScreenState._secondary
              : _FunActivitiesPuzzlesScreenState._surfaceVariant,
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12006689),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: highlighted
              ? _FunActivitiesPuzzlesScreenState._onSecondaryFixed
              : _FunActivitiesPuzzlesScreenState._primary,
        ),
      ),
    );
  }
}