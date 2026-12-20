import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'signup_screen.dart';
import 'login_screen.dart';

class WonderKidsWelcomeScreen extends StatefulWidget {
  final VoidCallback? onLetPlayTap;
  final VoidCallback? onLoginSignupTap;
  final ImageProvider? mascotImage;

  const WonderKidsWelcomeScreen({
    super.key,
    this.onLetPlayTap,
    this.onLoginSignupTap,
    this.mascotImage,
  });

  @override
  State<WonderKidsWelcomeScreen> createState() => _WonderKidsWelcomeScreenState();
}

class _WonderKidsWelcomeScreenState extends State<WonderKidsWelcomeScreen>
    with TickerProviderStateMixin {
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _secondary = Color(0xFF845400);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _tertiaryFixed = Color(0xFF73FDA3);
  static const Color _surfaceLowest = Color(0xFFFFFFFF);
  static const Color _onSurfaceVariant = Color(0xFF40484D);

  late final AnimationController _floatController;
  late final AnimationController _bobController;
  late final AnimationController _twinkleController;
  late final AnimationController _driftController;

  bool _playPressed = false;
  bool _loginPressed = false;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat(reverse: true);

    _twinkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _driftController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    _bobController.dispose();
    _twinkleController.dispose();
    _driftController.dispose();
    super.dispose();
  }

  void _handleLetPlayTap() {
    if (widget.onLetPlayTap != null) {
      widget.onLetPlayTap!.call();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const WonderKidsSignupScreen()),
    );
  }

  void _handleLoginSignupTap() {
    if (widget.onLoginSignupTap != null) {
      widget.onLoginSignupTap!.call();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const WonderKidsLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Clouds + Greenery + Flowers Scenery Background
          AnimatedBuilder(
            animation: Listenable.merge([_driftController, _twinkleController]),
            builder: (context, _) {
              return CustomPaint(
                size: screenSize,
                painter: _StorybookSceneryPainter(
                  driftT: _driftController.value,
                  twinkleT: _twinkleController.value,
                ),
              );
            },
          ),

          // Main Centered Welcome Canvas
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(height: 8),

                      // 1. Animated Logo Medallion + 2. Title & Tagline
                      Column(
                        children: [
                          SizedBox(
                            width: 288,
                            height: 276,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                // Pastel Rainbow Arc behind Logo
                                Positioned(
                                  top: -12,
                                  child: CustomPaint(
                                    size: const Size(310, 150),
                                    painter: _PastelRainbowPainter(),
                                  ),
                                ),

                                // Outer Pastel Glow Halo
                                Container(
                                  width: 248,
                                  height: 248,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        _tertiaryFixed.withValues(alpha: 0.35),
                                        _primaryFixed.withValues(alpha: 0.30),
                                        _secondaryFixed.withValues(alpha: 0.12),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.2, 0.55, 0.8, 1.0],
                                    ),
                                  ),
                                ),

                                // Animated Circular Logo with assets/images/welcome_bg.png
                                AnimatedBuilder(
                                  animation: _floatController,
                                  builder: (context, child) {
                                    final wave = math.sin(
                                      _floatController.value * math.pi,
                                    );
                                    return Transform.translate(
                                      offset: Offset(0, -10.0 * wave),
                                      child: Transform.scale(
                                        scale: 1.0 + (0.025 * wave),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: 220,
                                    height: 220,
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: _surfaceLowest,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _primaryFixed.withValues(
                                            alpha: 0.85,
                                          ),
                                          spreadRadius: 4,
                                          blurRadius: 0,
                                        ),
                                        BoxShadow(
                                          color: _primaryContainer.withValues(
                                            alpha: 0.16,
                                          ),
                                          blurRadius: 28,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: widget.mascotImage != null
                                          ? Image(
                                              image: widget.mascotImage!,
                                              fit: BoxFit.cover,
                                            )
                                          : Image.asset(
                                              'assets/images/welcome_bg.png',
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Container(
                                                  color: const Color(0xFFFBF9F3),
                                                  alignment: Alignment.center,
                                                  child: const Icon(
                                                    Icons.pets,
                                                    size: 72,
                                                    color: _primary,
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                  ),
                                ),

                                // Floating ABC Pastel Bubble (Top Left)
                                Positioned(
                                  top: 18,
                                  left: 6,
                                  child: AnimatedBuilder(
                                    animation: _bobController,
                                    builder: (context, child) {
                                      final s = math.sin(
                                        _bobController.value * math.pi,
                                      );
                                      return Transform.translate(
                                        offset: Offset(0, -8.0 * s),
                                        child: Transform.rotate(
                                          angle: -0.05 + (0.10 * s),
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _surfaceLowest.withValues(
                                          alpha: 0.96,
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: _primaryFixed,
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: _primaryContainer.withValues(
                                              alpha: 0.12,
                                            ),
                                            blurRadius: 14,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        'ABC',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _primaryContainer,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Floating 123 Pastel Bubble (Bottom Right)
                                Positioned(
                                  bottom: 24,
                                  right: 6,
                                  child: AnimatedBuilder(
                                    animation: _bobController,
                                    builder: (context, child) {
                                      final s = math.sin(
                                        _bobController.value * math.pi,
                                      );
                                      return Transform.translate(
                                        offset: Offset(0, 7.0 * s - 4.0),
                                        child: Transform.rotate(
                                          angle: 0.05 - (0.10 * s),
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _surfaceLowest.withValues(
                                          alpha: 0.96,
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: _secondaryFixed,
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: _secondary.withValues(
                                              alpha: 0.12,
                                            ),
                                            blurRadius: 14,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        '123',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _secondary,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Twinkling Sparkle (Top Right)
                                Positioned(
                                  top: 14,
                                  right: 26,
                                  child: AnimatedBuilder(
                                    animation: _twinkleController,
                                    builder: (context, _) {
                                      final t = _twinkleController.value;
                                      return Opacity(
                                        opacity: 0.45 + 0.55 * t,
                                        child: Transform.scale(
                                          scale: 0.85 + 0.33 * t,
                                          child: const Icon(
                                            Icons.auto_awesome,
                                            color: _secondaryContainer,
                                            size: 28,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                // Twinkling Star (Bottom Left)
                                Positioned(
                                  bottom: 26,
                                  left: 16,
                                  child: AnimatedBuilder(
                                    animation: _twinkleController,
                                    builder: (context, _) {
                                      final inv = 1.0 - _twinkleController.value;
                                      return Opacity(
                                        opacity: 0.45 + 0.55 * inv,
                                        child: Transform.scale(
                                          scale: 0.85 + 0.33 * inv,
                                          child: const Icon(
                                            Icons.star,
                                            color: _secondaryContainer,
                                            size: 24,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // App Title
                          Text(
                            'WonderKids',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 34,
                              height: 40 / 34,
                              fontWeight: FontWeight.w800,
                              color: _primary,
                              letterSpacing: -0.35,
                              shadows: [
                                const Shadow(
                                  color: Colors.white,
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                                Shadow(
                                  color: _primary.withValues(alpha: 0.14),
                                  offset: const Offset(0, 6),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Subtitle (Non-const ConstrainedBox so const error never occurs)
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: Text(
                              "Welcome, Little Explorer! Let's Learn & Play Together ✨",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                height: 26 / 18,
                                fontWeight: FontWeight.w600,
                                color: _onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // 3. Bottom Controls
                      Column(
                        children: [
                          GestureDetector(
                            onTapDown: (_) =>
                                setState(() => _playPressed = true),
                            onTapUp: (_) {
                              setState(() => _playPressed = false);
                              _handleLetPlayTap();
                            },
                            onTapCancel: () =>
                                setState(() => _playPressed = false),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              height: 58,
                              width: double.infinity,
                              transform: Matrix4.translationValues(
                                0,
                                _playPressed ? 4.0 : 0.0,
                                0,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFFFC145),
                                    _secondaryContainer,
                                    Color(0xFFF59B00),
                                  ],
                                  stops: [0.0, 0.55, 1.0],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _secondary,
                                    offset: Offset(0, _playPressed ? 2.0 : 6.0),
                                    blurRadius: 0,
                                  ),
                                  BoxShadow(
                                    color: _secondary.withValues(alpha: 0.22),
                                    offset: const Offset(0, 12),
                                    blurRadius: 24,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                "Let's Play! 🚀",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _onSecondaryFixed,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTapDown: (_) =>
                                setState(() => _loginPressed = true),
                            onTapUp: (_) {
                              setState(() => _loginPressed = false);
                              _handleLoginSignupTap();
                            },
                            onTapCancel: () =>
                                setState(() => _loginPressed = false),
                            child: AnimatedScale(
                              scale: _loginPressed ? 0.96 : 1.0,
                              duration: const Duration(milliseconds: 120),
                              child: Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.70),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'Log In / Sign In',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: _primary,
                                  ),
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
        ],
      ),
    );
  }
}

class _StorybookSceneryPainter extends CustomPainter {
  final double driftT;
  final double twinkleT;

  _StorybookSceneryPainter({
    required this.driftT,
    required this.twinkleT,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final skyRect = Rect.fromLTWH(0, 0, w, h);
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFC2E8FF),
          Color(0xFFE5F4FF),
          Color(0xFFFBF9F3),
          Color(0xFFFFEBD2),
          Color(0xFFFFDDB6),
        ],
        stops: [0.0, 0.26, 0.56, 0.82, 1.0],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, skyPaint);

    final driftOffset = math.sin(driftT * math.pi) * 14.0;
    _drawCloud(
      canvas,
      center: Offset(w * 0.08 + driftOffset, h * 0.08),
      scale: 1.05,
      alpha: 0.95,
    );
    _drawCloud(
      canvas,
      center: Offset(w * 0.90 - driftOffset, h * 0.13),
      scale: 1.15,
      alpha: 0.90,
    );
    _drawCloud(
      canvas,
      center: Offset(w * 0.34 + driftOffset * 0.7, h * 0.18),
      scale: 0.72,
      alpha: 0.72,
    );

    final starAlpha = 0.45 + 0.55 * math.sin(twinkleT * math.pi);
    final starInvAlpha = 0.45 + 0.55 * math.cos(twinkleT * math.pi);
    _drawStar(
      canvas,
      center: Offset(w * 0.35, h * 0.10),
      radius: 10,
      color: const Color(0xFFFFAA1D).withValues(alpha: starAlpha),
    );
    _drawStar(
      canvas,
      center: Offset(w * 0.86, h * 0.22),
      radius: 9,
      color: const Color(0xFFFFAA1D).withValues(alpha: starInvAlpha),
    );
    _drawStar(
      canvas,
      center: Offset(w * 0.10, h * 0.31),
      radius: 8,
      color: const Color(0xFF87CFF7).withValues(alpha: starAlpha),
    );

    final hillLeftPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF9EFFC0),
          Color(0xFF73FDA3),
        ],
      ).createShader(Rect.fromLTWH(0, h - 150, w, 150));

    final hillLeftPath = Path()
      ..moveTo(-40, h + 20)
      ..quadraticBezierTo(w * 0.28, h - 135, w * 0.68, h - 65)
      ..quadraticBezierTo(w * 0.90, h - 25, w + 40, h - 60)
      ..lineTo(w + 40, h + 20)
      ..close();
    canvas.drawPath(hillLeftPath, hillLeftPaint);

    final hillRightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF73FDA3),
          Color(0xFF53DF89),
        ],
      ).createShader(Rect.fromLTWH(0, h - 110, w, 110));

    final hillRightPath = Path()
      ..moveTo(-30, h + 20)
      ..quadraticBezierTo(w * 0.35, h - 45, w * 0.78, h - 115)
      ..quadraticBezierTo(w * 0.96, h - 140, w + 30, h - 85)
      ..lineTo(w + 30, h + 20)
      ..close();
    canvas.drawPath(hillRightPath, hillRightPaint);

    _drawFlower(canvas, Offset(w * 0.12, h - 38), const Color(0xFFFFAA1D));
    _drawFlower(canvas, Offset(w * 0.24, h - 54), const Color(0xFF87CFF7));
    _drawFlower(canvas, Offset(w * 0.82, h - 46), const Color(0xFFFFAA1D));
    _drawFlower(canvas, Offset(w * 0.91, h - 26), const Color(0xFF87CFF7));
  }

  void _drawCloud(
    Canvas canvas, {
    required Offset center,
    required double scale,
    required double alpha,
  }) {
    final paint = Paint()..color = Colors.white.withValues(alpha: alpha);
    final shadowPaint = Paint()
      ..color = const Color(0xFFC2E8FF).withValues(alpha: alpha * 0.45);

    final baseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: 112 * scale,
        height: 36 * scale,
      ),
      Radius.circular(18 * scale),
    );
    canvas.drawRRect(baseRect, shadowPaint);
    canvas.drawRRect(baseRect, paint);
    canvas.drawCircle(
      Offset(center.dx - 22 * scale, center.dy - 12 * scale),
      20 * scale,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx + 6 * scale, center.dy - 18 * scale),
      24 * scale,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx + 28 * scale, center.dy - 8 * scale),
      16 * scale,
      paint,
    );
  }

  void _drawStar(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final path = Path();
    const points = 5;
    final innerR = radius * 0.46;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : innerR;
      final angle = (i * math.pi / points) - (math.pi / 2);
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawFlower(Canvas canvas, Offset center, Color petalColor) {
    final ringPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final centerPaint = Paint()..color = petalColor;
    canvas.drawCircle(center, 8.5, ringPaint);
    canvas.drawCircle(center, 4.5, centerPaint);
  }

  @override
  bool shouldRepaint(covariant _StorybookSceneryPainter oldDelegate) => true;
}

class _PastelRainbowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final bands = [
      (radius: 132.0, color: const Color(0xFFC2E8FF).withValues(alpha: 0.55)),
      (radius: 118.0, color: const Color(0xFFFFDDB6).withValues(alpha: 0.55)),
      (radius: 104.0, color: const Color(0xFF73FDA3).withValues(alpha: 0.42)),
    ];

    for (final band in bands) {
      final paint = Paint()
        ..color = band.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12.0
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: band.radius),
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