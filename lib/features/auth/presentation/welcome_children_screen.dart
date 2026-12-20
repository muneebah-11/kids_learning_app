import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'learn_screen.dart';

class ChildProfileItem {
  final String id;
  final String name;
  final String emoji;
  final String grade;
  final int stars;

  const ChildProfileItem({
    required this.id,
    required this.name,
    this.emoji = '🧒',
    this.grade = 'Play Group',
    this.stars = 0,
  });

  ChildProfileItem copyWith({
    String? id,
    String? name,
    String? emoji,
    String? grade,
    int? stars,
  }) {
    return ChildProfileItem(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      grade: grade ?? this.grade,
      stars: stars ?? this.stars,
    );
  }
}

typedef OnChildStartLearning = void Function(ChildProfileItem selectedChild);

class WonderKidsWelcomeScreen extends StatefulWidget {
  final List<ChildProfileItem> children;
  final String? initialSelectedChildId;
  final String mascotAssetPath;
  final OnChildStartLearning? onStartLearning;
  final ValueChanged<ChildProfileItem>? onChildChanged;

  const WonderKidsWelcomeScreen({
    super.key,
    this.children = const [
      ChildProfileItem(
        id: 'explorer',
        name: 'Little Explorer',
        emoji: '🧒',
        grade: 'Play Group',
        stars: 20,
      ),
      ChildProfileItem(
        id: 'ayaan',
        name: 'Ayaan',
        emoji: '🌟',
        grade: 'Play Group',
        stars: 45,
      ),
      ChildProfileItem(
        id: 'zara',
        name: 'Zara',
        emoji: '🦋',
        grade: 'Kindergarten',
        stars: 60,
      ),
    ],
    this.initialSelectedChildId,
    this.mascotAssetPath = 'assets/images/welcome.png',
    this.onStartLearning,
    this.onChildChanged,
  });

  @override
  State<WonderKidsWelcomeScreen> createState() =>
      _WonderKidsWelcomeScreenState();
}

class _WonderKidsWelcomeScreenState extends State<WonderKidsWelcomeScreen>
    with TickerProviderStateMixin {
  static const Color _surface = Color(0xFFFBF9F3);
  static const Color _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color _surfaceContainer = Color(0xFFF0EEE8);
  static const Color _surfaceContainerHigh = Color(0xFFEAE8E2);
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _tertiaryContainer = Color(0xFF006D39);
  static const Color _onSurfaceVariant = Color(0xFF40484D);

  late final AnimationController _floatController;
  late final AnimationController _cloudController;
  late final AnimationController _twinkleController;

  late List<ChildProfileItem> _childList;
  late String _selectedChildId;
  bool _isStartPressed = false;
  String? _toastMessage;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _syncChildrenFromWidget();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _cloudController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7500),
    )..repeat(reverse: true);

    _twinkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant WonderKidsWelcomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children != widget.children ||
        oldWidget.initialSelectedChildId != widget.initialSelectedChildId) {
      _syncChildrenFromWidget();
    }
  }

  void _syncChildrenFromWidget() {
    if (widget.children.isNotEmpty) {
      _childList = List<ChildProfileItem>.from(widget.children);
    } else {
      _childList = const [
        ChildProfileItem(
          id: 'default-child',
          name: 'Little Explorer',
          emoji: '🧒',
        ),
      ];
    }

    final preferredId = widget.initialSelectedChildId;
    final hasPreferred =
        preferredId != null && _childList.any((c) => c.id == preferredId);
    _selectedChildId = hasPreferred ? preferredId : _childList.first.id;
  }

  ChildProfileItem get _selectedChild {
    return _childList.firstWhere(
      (c) => c.id == _selectedChildId,
      orElse: () => _childList.first,
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    _cloudController.dispose();
    _twinkleController.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _selectChild(ChildProfileItem child) {
    setState(() {
      _selectedChildId = child.id;
    });
    widget.onChildChanged?.call(child);
  }

  void _handleStartLearning() {
    final activeChild = _selectedChild;
    final int? parsedChildId = int.tryParse(activeChild.id);

    if (widget.onStartLearning != null) {
      widget.onStartLearning!(activeChild);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LearnScreen(
          childId: parsedChildId,
          childName: activeChild.name,
          childClass: activeChild.grade,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeChild = _selectedChild;

    return Scaffold(
      backgroundColor: _surface,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _primaryFixed,
              _surface,
              _secondaryFixed,
            ],
            stops: [0.0, 0.52, 1.0],
          ),
        ),
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _cloudController,
              builder: (context, _) {
                final wave = math.sin(_cloudController.value * math.pi);
                return CustomPaint(
                  size: Size.infinite,
                  painter: _WelcomeBackdropPainter(wave: wave),
                );
              },
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _surfaceContainerLowest.withValues(
                              alpha: 0.88,
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _surfaceContainer),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                size: 20,
                                color: _secondaryContainer,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'WonderKids',
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 18 / 14,
                                  fontWeight: FontWeight.w700,
                                  color: _primary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 256,
                                    height: 256,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      clipBehavior: Clip.none,
                                      children: [
                                        Positioned(
                                          top: -8,
                                          child: CustomPaint(
                                            size: const Size(256, 132),
                                            painter: _WelcomeRainbowPainter(),
                                          ),
                                        ),
                                        AnimatedBuilder(
                                          animation: _twinkleController,
                                          builder: (context, _) {
                                            final t = _twinkleController.value;
                                            final inv = 1.0 - t;
                                            return Stack(
                                              children: [
                                                Positioned(
                                                  top: 14,
                                                  left: 6,
                                                  child: Opacity(
                                                    opacity: 0.45 + 0.55 * t,
                                                    child: Transform.scale(
                                                      scale: 0.9 + 0.25 * t,
                                                      child: const Icon(
                                                        Icons.star,
                                                        size: 24,
                                                        color:
                                                            _secondaryContainer,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  top: 30,
                                                  right: 4,
                                                  child: Opacity(
                                                    opacity: 0.45 + 0.55 * inv,
                                                    child: Transform.scale(
                                                      scale: 0.9 + 0.25 * inv,
                                                      child: const Icon(
                                                        Icons.edit,
                                                        size: 20,
                                                        color:
                                                            _primaryContainer,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  bottom: 22,
                                                  left: 2,
                                                  child: Opacity(
                                                    opacity: 0.45 + 0.55 * inv,
                                                    child: Transform.scale(
                                                      scale: 0.9 + 0.25 * inv,
                                                      child: const Icon(
                                                        Icons.star,
                                                        size: 18,
                                                        color:
                                                            _tertiaryContainer,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  bottom: 30,
                                                  right: 6,
                                                  child: Opacity(
                                                    opacity: 0.45 + 0.55 * t,
                                                    child: Transform.scale(
                                                      scale: 0.9 + 0.25 * t,
                                                      child: const Icon(
                                                        Icons.auto_awesome,
                                                        size: 22,
                                                        color:
                                                            _secondaryContainer,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                        AnimatedBuilder(
                                          animation: _floatController,
                                          builder: (context, child) {
                                            final wave = math.sin(
                                              _floatController.value * math.pi,
                                            );
                                            return Transform.translate(
                                              offset: Offset(0, -10.0 * wave),
                                              child: child,
                                            );
                                          },
                                          child: Container(
                                            width: 192,
                                            height: 192,
                                            decoration: BoxDecoration(
                                              color: _surfaceContainerLowest,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: _surfaceContainerLowest,
                                                width: 4,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.65),
                                                  spreadRadius: 8,
                                                  blurRadius: 0,
                                                ),
                                                BoxShadow(
                                                  color: _primaryContainer
                                                      .withValues(alpha: 0.14),
                                                  blurRadius: 36,
                                                  offset: const Offset(0, 14),
                                                ),
                                              ],
                                            ),
                                            child: ClipOval(
                                              child: Image.asset(
                                                widget.mascotAssetPath,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const Center(
                                                  child: Icon(
                                                    Icons.pets,
                                                    size: 72,
                                                    color: _primaryContainer,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Welcome',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 28,
                                      height: 36 / 28,
                                      fontWeight: FontWeight.w800,
                                      color: _primary,
                                      letterSpacing: -0.28,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Welcome back, ${activeChild.name}!',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      height: 26 / 18,
                                      fontWeight: FontWeight.w600,
                                      color: _onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Who is learning today?',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 16 / 12,
                                      fontWeight: FontWeight.w700,
                                      color: _onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: _childList.map((child) {
                                      final isSelected =
                                          child.id == _selectedChildId;
                                      return GestureDetector(
                                        onTap: () => _selectChild(child),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 150,
                                          ),
                                          constraints: const BoxConstraints(
                                            minHeight: 52,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? _primaryContainer
                                                : _surfaceContainerLowest,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? _primaryContainer
                                                  : _surfaceContainerHigh,
                                              width: 2,
                                            ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                        alpha: 0.08,
                                                      ),
                                                      blurRadius: 4,
                                                      offset: const Offset(0, 1),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                child.emoji,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                child.name,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  height: 18 / 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: isSelected
                                                      ? Colors.white
                                                      : _primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                          child: GestureDetector(
                            onTapDown: (_) =>
                                setState(() => _isStartPressed = true),
                            onTapUp: (_) {
                              setState(() => _isStartPressed = false);
                              _handleStartLearning();
                            },
                            onTapCancel: () =>
                                setState(() => _isStartPressed = false),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              height: 60,
                              width: double.infinity,
                              transform: Matrix4.translationValues(
                                0,
                                _isStartPressed ? 4.0 : 0.0,
                                0,
                              ),
                              decoration: BoxDecoration(
                                color: _secondaryContainer,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFD4880E),
                                    offset: Offset(
                                      0,
                                      _isStartPressed ? 2.0 : 6.0,
                                    ),
                                    blurRadius: 0,
                                  ),
                                  BoxShadow(
                                    color: _secondaryContainer.withValues(
                                      alpha: 0.28,
                                    ),
                                    offset: const Offset(0, 12),
                                    blurRadius: 24,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Start Learning! 🚀',
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 22 / 16,
                                  fontWeight: FontWeight.w700,
                                  color: _onSecondaryFixed,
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
            if (_toastMessage != null)
              Positioned(
                bottom: 96,
                left: 20,
                right: 20,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 384),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _primary,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Text(
                        _toastMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 18 / 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBackdropPainter extends CustomPainter {
  final double wave;

  const _WelcomeBackdropPainter({required this.wave});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final leftShift = wave * 12.0;
    final rightShift = -wave * 12.0;

    _drawCloud(
      canvas,
      center: Offset(w * 0.08 + leftShift, 54),
      width: 128,
      height: 48,
      alpha: 0.88,
    );
    _drawCloud(
      canvas,
      center: Offset(w * 0.90 + rightShift, 82),
      width: 144,
      height: 48,
      alpha: 0.84,
    );

    final leftHill = Path()
      ..moveTo(-48, h + 30)
      ..quadraticBezierTo(w * 0.24, h - 135, w * 0.58, h - 42)
      ..lineTo(w * 0.58, h + 30)
      ..close();
    canvas.drawPath(
      leftHill,
      Paint()
        ..color = const Color(0xFF73FDA3).withValues(alpha: 0.75),
    );

    final rightHill = Path()
      ..moveTo(w * 0.22, h + 30)
      ..quadraticBezierTo(w * 0.68, h - 150, w + 48, h - 55)
      ..lineTo(w + 48, h + 30)
      ..close();
    canvas.drawPath(
      rightHill,
      Paint()
        ..color = const Color(0xFF53DF89).withValues(alpha: 0.70),
    );
  }

  void _drawCloud(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double height,
    required double alpha,
  }) {
    final paint = Paint()..color = Colors.white.withValues(alpha: alpha);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: width, height: height),
        Radius.circular(height / 2),
      ),
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx - width * 0.16, center.dy - height * 0.34),
      height * 0.56,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx + width * 0.12, center.dy - height * 0.24),
      height * 0.48,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _WelcomeBackdropPainter oldDelegate) =>
      oldDelegate.wave != wave;
}

class _WelcomeRainbowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final arcs = [
      (radius: 122.0, color: const Color(0xFFFFDDB6).withValues(alpha: 0.70)),
      (radius: 108.0, color: const Color(0xFF87CFF7).withValues(alpha: 0.55)),
      (radius: 94.0, color: const Color(0xFF73FDA3).withValues(alpha: 0.65)),
    ];

    for (final arc in arcs) {
      final paint = Paint()
        ..color = arc.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: arc.radius),
        math.pi,
        math.pi,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}