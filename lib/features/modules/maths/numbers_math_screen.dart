import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'counting_objects_screen.dart';
import 'find_numbers_screen.dart';
import 'tracing_write_screen.dart';
import 'match_puzzle_screen.dart';
import 'drag_drop_counting_screen.dart';

void main() {
  runApp(const NumbersMathApp());
}

class NumbersMathApp extends StatelessWidget {
  const NumbersMathApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Numbers & Math - WonderKids',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const NumbersMathScreen(),
    );
  }
}

// ==========================================
// LOCAL DATABASE HELPER FOR NUMBERS MODULE
// ==========================================
class NumbersDatabaseHelper {
  static final NumbersDatabaseHelper instance = NumbersDatabaseHelper._init();
  static Database? _database;

  NumbersDatabaseHelper._init();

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
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_name TEXT NOT NULL,
        stars_earned INTEGER NOT NULL,
        timestamp TEXT NOT NULL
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

  Future<int> getTotalStars() async {
    final db = await instance.database;
    final result =
        await db.rawQuery('SELECT SUM(stars_earned) as total FROM user_progress');
    if (result.isNotEmpty && result.first['total'] != null) {
      return Sqflite.firstIntValue(result) ?? 0;
    }
    return 0;
  }
}

class NumbersMathScreen extends StatefulWidget {
  const NumbersMathScreen({super.key});

  @override
  State<NumbersMathScreen> createState() => _NumbersMathScreenState();
}

class _NumbersMathScreenState extends State<NumbersMathScreen> {
  // Theme Palette
  static const Color kSurface = Color(0xFFFBF9F3);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF5F3EE);
  static const Color kSurfaceContainer = Color(0xFFF0EEE8);
  static const Color kPrimary = Color(0xFF004D68);
  static const Color kPrimaryContainer = Color(0xFF006689);
  static const Color kPrimaryFixed = Color(0xFFC2E8FF);
  static const Color kOnPrimaryFixedVariant = Color(0xFF004D68);
  static const Color kSecondaryContainer = Color(0xFFFFAA1D);
  static const Color kSecondaryFixed = Color(0xFFFFDDB6);
  static const Color kOnSecondaryFixed = Color(0xFF2A1800);
  static const Color kOnSecondaryFixedVariant = Color(0xFF643F00);
  static const Color kTertiaryFixed = Color(0xFF73FDA3);
  static const Color kOnTertiaryFixed = Color(0xFF00210D);
  static const Color kOnSurface = Color(0xFF1B1C19);
  static const Color kOnSurfaceVariant = Color(0xFF40484D);

  static const Color kAmberShadow = Color(0xFFD4880E);
  static const Color kTealShadow = Color(0xFF004B65);

  // Card Pastel Colors
  static const Color kCard1Bg = Color(0xFFE6F4FE);
  static const Color kCard1Border = Color(0xFFC2E8FF);

  static const Color kCard2Bg = Color(0xFFFFF3DF);
  static const Color kCard2Border = Color(0xFFFFE0B2);

  static const Color kCard3Bg = Color(0xFFFCEEF5);
  static const Color kCard3Border = Color(0xFFF8D0E4);

  static const Color kCard4Bg = Color(0xFFE8F8EE);
  static const Color kCard4Border = Color(0xFFC4EED2);

  int _basketCount = 0;
  final List<String> _packedFruits = [];
  final List<bool> _usedTrayItems = [false, false, false, false, false];
  static const List<String> _trayEmojis = ['🍎', '🍊', '🍎', '🍊', '🍎'];

  void _openScreen(Widget destination) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => destination),
    );
  }

  void _packFruitAt(int index) {
    if (_basketCount >= 5 || _usedTrayItems[index]) return;
    setState(() {
      _usedTrayItems[index] = true;
      _basketCount++;
      _packedFruits.add(_trayEmojis[index]);
    });
  }

  void _handleDropFruit(String emoji) {
    if (_basketCount >= 5) return;
    final nextUnused = _usedTrayItems.indexWhere((used) => !used);
    setState(() {
      if (nextUnused != -1) {
        _usedTrayItems[nextUnused] = true;
      }
      _basketCount++;
      _packedFruits.add(emoji);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                // TopAppBar: Arrow + Normal text aligned left
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      _PressScaleBox(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: kSurfaceContainerLowest,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: kPrimaryContainer.withValues(alpha: 0.07),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: kPrimary,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Numbers & Math',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 18,
                                height: 24 / 18,
                                fontWeight: FontWeight.w600,
                                color: kOnSurface,
                              ),
                            ),
                            Text(
                              'Explore numbers & counting',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Nunito Sans',
                                fontSize: 13,
                                height: 18 / 13,
                                fontWeight: FontWeight.w400,
                                color: kOnSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Vertical Stacked Content (One card per row)
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Card 1: Counting Objects
                        _MathModuleCard(
                          backgroundColor: kCard1Bg,
                          borderColor: kCard1Border,
                          badgeText: '1-30 Range',
                          badgeBg: kPrimaryFixed,
                          badgeFg: kOnPrimaryFixedVariant,
                          title: 'Counting Objects',
                          subtitle: 'Touch & count fruits',
                          buttonLabel: 'Start',
                          buttonIcon: Icons.play_arrow,
                          buttonBg: kSecondaryContainer,
                          buttonFg: kOnSecondaryFixed,
                          buttonShadow: kAmberShadow,
                          onActionPressed: () =>
                              _openScreen(const CountingObjectsScreen()),
                          leadingWidget: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: kSecondaryFixed,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '🍎🍌🍓',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Card 2: Find Numbers
                        _MathModuleCard(
                          backgroundColor: kCard2Bg,
                          borderColor: kCard2Border,
                          badgeText: 'Fun Quiz',
                          badgeBg: kTertiaryFixed,
                          badgeFg: kOnTertiaryFixed,
                          title: 'Find Numbers',
                          subtitle: 'Identify & match',
                          buttonLabel: 'Play',
                          buttonIcon: Icons.play_arrow,
                          buttonBg: kPrimaryContainer,
                          buttonFg: Colors.white,
                          buttonShadow: kTealShadow,
                          onActionPressed: () =>
                              _openScreen(const FindNumbersQuizScreen()),
                          leadingWidget: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: kPrimaryFixed,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '123',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: kPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Card 3: Tracing & Write
                        _MathModuleCard(
                          backgroundColor: kCard3Bg,
                          borderColor: kCard3Border,
                          badgeText: 'PG & KG',
                          badgeBg: kSecondaryFixed,
                          badgeFg: kOnSecondaryFixedVariant,
                          title: 'Tracing & Write',
                          subtitle: 'Dotted line guides',
                          buttonLabel: 'Trace',
                          buttonIcon: Icons.edit,
                          buttonBg: kSecondaryContainer,
                          buttonFg: kOnSecondaryFixed,
                          buttonShadow: kAmberShadow,
                          onActionPressed: () =>
                              _openScreen(const MathsTracingScreen()),
                          leadingWidget: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: kTertiaryFixed,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.edit,
                              size: 28,
                              color: kOnTertiaryFixed,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Card 4: Match Puzzle
                        _MathModuleCard(
                          backgroundColor: kCard4Bg,
                          borderColor: kCard4Border,
                          badgeText: 'Puzzles',
                          badgeBg: kPrimaryFixed,
                          badgeFg: kOnPrimaryFixedVariant,
                          title: 'Match Puzzle',
                          subtitle: 'Group & numbers',
                          buttonLabel: 'Match',
                          buttonIcon: Icons.extension,
                          buttonBg: kPrimaryContainer,
                          buttonFg: Colors.white,
                          buttonShadow: kTealShadow,
                          onActionPressed: () =>
                              _openScreen(const MatchPuzzleScreen()),
                          leadingWidget: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: kPrimaryFixed,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.extension,
                              size: 28,
                              color: kPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Card 5: Drag & Drop Counting
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: kSurfaceContainerLowest,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: kSurfaceContainer,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: kPrimaryContainer.withValues(alpha: 0.07),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Drag & Drop Counting',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 18,
                                            height: 24 / 18,
                                            fontWeight: FontWeight.w500,
                                            color: kOnSurface,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Tap or drop items into the basket!',
                                          style: TextStyle(
                                            fontFamily: 'Nunito Sans',
                                            fontSize: 14,
                                            height: 20 / 14,
                                            fontWeight: FontWeight.w400,
                                            color: kOnSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kTertiaryFixed,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Basket: $_basketCount / 5',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 13,
                                        height: 18 / 13,
                                        fontWeight: FontWeight.w500,
                                        color: kOnTertiaryFixed,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Interactive Item Packing Area
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: kSurfaceContainerLow,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: List.generate(
                                        _trayEmojis.length,
                                        (index) {
                                          final emoji = _trayEmojis[index];
                                          final used = _usedTrayItems[index];
                                          return Draggable<String>(
                                            data: emoji,
                                            feedback: Material(
                                              color: Colors.transparent,
                                              child: Container(
                                                width: 56,
                                                height: 56,
                                                decoration: BoxDecoration(
                                                  color: kSurfaceContainerLowest,
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  emoji,
                                                  style: const TextStyle(
                                                    fontSize: 28,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            childWhenDragging: Opacity(
                                              opacity: 0.35,
                                              child: _FruitTile(
                                                emoji: emoji,
                                                disabled: true,
                                                onTap: null,
                                              ),
                                            ),
                                            child: _FruitTile(
                                              emoji: emoji,
                                              disabled: used,
                                              onTap: () => _packFruitAt(index),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // Basket Drop Zone
                                    DragTarget<String>(
                                      onAcceptWithDetails: (details) =>
                                          _handleDropFruit(details.data),
                                      builder: (context, candidateData,
                                          rejectedData) {
                                        final isHovering =
                                            candidateData.isNotEmpty;
                                        return Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 64,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isHovering
                                                ? kPrimaryFixed
                                                : kPrimaryFixed.withValues(
                                                    alpha: 0.40,
                                                  ),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                              color: kPrimaryContainer,
                                              width: 2,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.shopping_basket,
                                                color: kPrimary,
                                                size: 24,
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  _packedFruits.isEmpty
                                                      ? 'Tap fruits above or drop here!'
                                                      : _packedFruits.join('  '),
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    height: 22 / 15,
                                                    fontWeight: FontWeight.w400,
                                                    color: kPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Drop & Learn Adventure Button
                              _TactileActionButton(
                                label: 'Drop & Learn Adventure',
                                icon: Icons.play_arrow,
                                backgroundColor: kSecondaryContainer,
                                foregroundColor: kOnSecondaryFixed,
                                shadowColor: kAmberShadow,
                                onTap: () => _openScreen(
                                    const DragDropCountingScreen()),
                              ),
                            ],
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

class _MathModuleCard extends StatelessWidget {
  final Color backgroundColor;
  final Color borderColor;
  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final IconData buttonIcon;
  final Color buttonBg;
  final Color buttonFg;
  final Color buttonShadow;
  final Widget leadingWidget;
  final VoidCallback onActionPressed;

  const _MathModuleCard({
    required this.backgroundColor,
    required this.borderColor,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.buttonIcon,
    required this.buttonBg,
    required this.buttonFg,
    required this.buttonShadow,
    required this.leadingWidget,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    return _PressScaleBox(
      onTap: onActionPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF006689).withValues(alpha: 0.07),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                leadingWidget,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w500,
                            color: badgeFg,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1B1C19),
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: 'Nunito Sans',
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF40484D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _TactileActionButton(
              label: buttonLabel,
              icon: buttonIcon,
              backgroundColor: buttonBg,
              foregroundColor: buttonFg,
              shadowColor: buttonShadow,
              onTap: onActionPressed,
            ),
          ],
        ),
      ),
    );
  }
}

class _TactileActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color shadowColor;
  final VoidCallback onTap;

  const _TactileActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.shadowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressScaleBox(
      onTap: onTap,
      child: Container(
        height: 50,
        width: double.infinity,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Rubik',
                fontSize: 15,
                height: 20 / 15,
                fontWeight: FontWeight.w500,
                color: foregroundColor,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 20, color: foregroundColor),
          ],
        ),
      ),
    );
  }
}

class _FruitTile extends StatelessWidget {
  final String emoji;
  final bool disabled;
  final VoidCallback? onTap;

  const _FruitTile({
    required this.emoji,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressScaleBox(
      onTap: disabled ? null : onTap,
      child: Opacity(
        opacity: disabled ? 0.40 : 1.0,
        child: Transform.scale(
          scale: disabled ? 0.90 : 1.0,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF006689).withValues(alpha: 0.07),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 28),
            ),
          ),
        ),
      ),
    );
  }
}

class _PressScaleBox extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _PressScaleBox({
    required this.child,
    required this.onTap,
  });

  @override
  State<_PressScaleBox> createState() => _PressScaleBoxState();
}

class _PressScaleBoxState extends State<_PressScaleBox> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (widget.onTap != null) {
          setState(() => _pressed = true);
        }
      },
      onTapUp: (_) {
        if (widget.onTap != null) {
          setState(() => _pressed = false);
          widget.onTap!();
        }
      },
      onTapCancel: () {
        if (_pressed) {
          setState(() => _pressed = false);
        }
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}