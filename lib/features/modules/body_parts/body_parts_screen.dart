import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';

class _LocalizedPartText {
  final String name;
  final String caption;
  final String shortDesc;

  const _LocalizedPartText({
    required this.name,
    required this.caption,
    required this.shortDesc,
  });
}

class _BodyPartCardPalette {
  final Color cardBg;
  final Color borderColor;
  final Color badgeBg;
  final Color iconColor;

  const _BodyPartCardPalette({
    required this.cardBg,
    required this.borderColor,
    required this.badgeBg,
    required this.iconColor,
  });
}

class _BodyPartInfo {
  final String key;
  final IconData icon;
  final _LocalizedPartText en;
  final _LocalizedPartText ur;
  final Offset fromNorm;
  final Offset toNorm;
  final Alignment zoomAlignment;
  final double zoomScale;
  final _BodyPartCardPalette palette;

  const _BodyPartInfo({
    required this.key,
    required this.icon,
    required this.en,
    required this.ur,
    required this.fromNorm,
    required this.toNorm,
    required this.zoomAlignment,
    required this.zoomScale,
    required this.palette,
  });

  _LocalizedPartText byLang(String lang) => lang == 'ur' ? ur : en;
}

class _TouchHitboxSpec {
  final String? targetPart;
  final Rect normRect;

  const _TouchHitboxSpec({
    required this.targetPart,
    required this.normRect,
  });
}

class _QuickMatchRound {
  final String enQuestion;
  final List<String> enOptions;
  final String urQuestion;
  final List<String> urOptions;
  final int correctIndex;

  const _QuickMatchRound({
    required this.enQuestion,
    required this.enOptions,
    required this.urQuestion,
    required this.urOptions,
    required this.correctIndex,
  });
}

class BodyPartsRecognitionScreen extends StatefulWidget {
  final int? childId;
  final int initialStars;
  final ValueChanged<int>? onStarsSaved;
  final String characterImageAsset;

  const BodyPartsRecognitionScreen({
    super.key,
    this.childId,
    this.initialStars = 0,
    this.onStarsSaved,
    this.characterImageAsset = 'assets/images/body_parts_buddy.png',
  });

  @override
  State<BodyPartsRecognitionScreen> createState() =>
      _BodyPartsRecognitionScreenState();
}

class _BodyPartsRecognitionScreenState extends State<BodyPartsRecognitionScreen>
    with TickerProviderStateMixin {
  static const Color _surface = Color(0xFFFBF9F3);
  static const Color _cardLowest = Color(0xFFFFFFFF);
  static const Color _surfaceContainerLow = Color(0xFFF5F3EE);
  static const Color _surfaceContainerHighest = Color(0xFFE4E2DD);
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _onPrimaryFixedVariant = Color(0xFF004D68);
  static const Color _secondary = Color(0xFF845400);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _tertiary = Color(0xFF005229);
  static const Color _tertiaryFixed = Color(0xFF73FDA3);
  static const Color _tertiaryFixedDim = Color(0xFF53DF89);
  static const Color _onTertiaryFixed = Color(0xFF00210D);
  static const Color _error = Color(0xFFBA1A1A);
  static const Color _errorContainer = Color(0xFFFFDAD6);
  static const Color _onSurface = Color(0xFF1B1C19);
  static const Color _onSurfaceVariant = Color(0xFF40484D);
  static const Color _outlineVariant = Color(0xFFBFC8CE);

  final FlutterTts _flutterTts = FlutterTts();
  late final AudioPlayer _audioPlayer;
  bool _isSpeaking = false;

  late int _stars;
  int? _resolvedChildId;
  String _childGrade = 'playgroup';
  String _currentLang = 'en';
  String _currentGrade = 'playgroup';
  String _activePart = 'eyes';
  final Set<String> _earnedExploreParts = {};

  List<_BodyPartInfo> _adminPgParts = [];
  List<_BodyPartInfo> _adminKgParts = [];
  List<_QuickMatchRound> _adminKgMatchRounds = [];

  late final AnimationController _starBounceCtrl;
  late final Animation<double> _starBounceAnim;
  late final AnimationController _pulseCtrl;

  static const List<String> _challengeKeys = [
    'nose',
    'eyes',
    'ears',
    'mouth',
    'hands',
    'hair',
  ];
  int _currentChallengeIdx = 0;
  bool _touchLocked = false;
  String? _touchFeedbackText;
  bool _touchFeedbackSuccess = true;
  Offset? _tapRingPos;
  bool? _tapRingCorrect;
  Timer? _touchResetTimer;

  static const List<String> _assembleSequence = [
    'head',
    'torso',
    'arms',
    'legs',
  ];
  static const Map<String, String> _assembleEmojis = {
    'head': '😊',
    'torso': '👕',
    'arms': '💪',
    'legs': '👖',
  };
  static const Map<String, Map<String, String>> _assembleNames = {
    'en': {
      'head': 'Head',
      'torso': 'Torso',
      'arms': 'Arms',
      'legs': 'Legs',
    },
    'ur': {
      'head': 'سر',
      'torso': 'دھڑ',
      'arms': 'بازو',
      'legs': 'ٹانگیں',
    },
  };
  int _assembleStepIdx = 0;
  String? _assembleSequenceError;

  static const List<_QuickMatchRound> _baseQuickMatchRounds = [
    _QuickMatchRound(
      enQuestion: 'What do Knees do?',
      enOptions: ['Bend & Run', 'Hear Music', 'Smell Flowers'],
      urQuestion: 'گھٹنے کیا کرتے ہیں؟',
      urOptions: ['جھکتے اور دوڑتے ہیں', 'گانے سنتے ہیں', 'خوشبو سونگھتے ہیں'],
      correctIndex: 0,
    ),
    _QuickMatchRound(
      enQuestion: 'What do Fingers do?',
      enOptions: ['Walk & Jump', 'Hold & Write', 'See Colors'],
      urQuestion: 'انگلیاں کیا کرتی ہیں؟',
      urOptions: ['چلتی اور کودتی ہیں', 'پکڑتی اور لکھتی ہیں', 'رنگ دیکھتی ہیں'],
      correctIndex: 1,
    ),
    _QuickMatchRound(
      enQuestion: 'What do Feet do?',
      enOptions: ['Think & Nod', 'Carry a Bag', 'Walk, Jump & Run'],
      urQuestion: 'پاؤں کیا کرتے ہیں؟',
      urOptions: ['سوچتے ہیں', 'بیگ اٹھاتے ہیں', 'چلتے، کودتے اور دوڑتے ہیں'],
      correctIndex: 2,
    ),
  ];
  int _quickMatchIdx = 0;
  bool _quickMatchDone = false;
  String? _quickMatchFeedback;
  bool _quickMatchFeedbackSuccess = true;
  int? _highlightedOptionIdx;
  int? _errorOptionIdx;
  Timer? _quickMatchTimer;

  static const Map<String, List<_BodyPartInfo>> _gradePartsData = {
    'playgroup': [
      _BodyPartInfo(
        key: 'eyes',
        icon: Icons.visibility,
        en: _LocalizedPartText(
          name: 'Eyes',
          caption: 'These are my Eyes!',
          shortDesc: 'Tap to hear: Eyes',
        ),
        ur: _LocalizedPartText(
          name: 'آنکھیں',
          caption: 'یہ میری آنکھیں ہیں!',
          shortDesc: 'سننے کے لیے ٹیپ کریں: آنکھیں',
        ),
        fromNorm: Offset(88 / 360, 46 / 380),
        toNorm: Offset(168 / 360, 88 / 380),
        zoomAlignment: Alignment(0.0, -0.52),
        zoomScale: 3.1,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFE3F5FF),
          borderColor: Color(0xFF7CC8F8),
          badgeBg: Color(0xFFC2E8FF),
          iconColor: Color(0xFF005577),
        ),
      ),
      _BodyPartInfo(
        key: 'nose',
        icon: Icons.face,
        en: _LocalizedPartText(
          name: 'Nose',
          caption: 'This is my Nose!',
          shortDesc: 'Tap to hear: Nose',
        ),
        ur: _LocalizedPartText(
          name: 'ناک',
          caption: 'یہ میری ناک ہے!',
          shortDesc: 'سننے کے لیے ٹیپ کریں: ناک',
        ),
        fromNorm: Offset(88 / 360, 178 / 380),
        toNorm: Offset(180 / 360, 104 / 380),
        zoomAlignment: Alignment(0.0, -0.42),
        zoomScale: 3.4,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFFFF0D6),
          borderColor: Color(0xFFFFC86B),
          badgeBg: Color(0xFFFFDDB6),
          iconColor: Color(0xFF845400),
        ),
      ),
      _BodyPartInfo(
        key: 'hands',
        icon: Icons.front_hand,
        en: _LocalizedPartText(
          name: 'Hands',
          caption: 'These are my Hands!',
          shortDesc: 'Tap to hear: Hands',
        ),
        ur: _LocalizedPartText(
          name: 'ہاتھ',
          caption: 'یہ میرے ہاتھ ہیں!',
          shortDesc: 'سننے کے لیے ٹیپ کریں: ہاتھ',
        ),
        fromNorm: Offset(88 / 360, 332 / 380),
        toNorm: Offset(122 / 360, 215 / 380),
        zoomAlignment: Alignment(-0.40, 0.16),
        zoomScale: 2.8,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFE3FAEC),
          borderColor: Color(0xFF6EE7A3),
          badgeBg: Color(0xFFC2F7D7),
          iconColor: Color(0xFF005229),
        ),
      ),
      _BodyPartInfo(
        key: 'ears',
        icon: Icons.hearing,
        en: _LocalizedPartText(
          name: 'Ears',
          caption: 'These are my Ears!',
          shortDesc: 'Tap to hear: Ears',
        ),
        ur: _LocalizedPartText(
          name: 'کان',
          caption: 'یہ میرے کان ہیں!',
          shortDesc: 'سننے کے لیے ٹیپ کریں: کان',
        ),
        fromNorm: Offset(272 / 360, 46 / 380),
        toNorm: Offset(214 / 360, 94 / 380),
        zoomAlignment: Alignment(0.24, -0.50),
        zoomScale: 3.2,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFF3E8FF),
          borderColor: Color(0xFFC79BFF),
          badgeBg: Color(0xFFE5CFFF),
          iconColor: Color(0xFF4E1D95),
        ),
      ),
      _BodyPartInfo(
        key: 'mouth',
        icon: Icons.sentiment_satisfied,
        en: _LocalizedPartText(
          name: 'Mouth',
          caption: 'This is my Mouth!',
          shortDesc: 'Tap to hear: Mouth',
        ),
        ur: _LocalizedPartText(
          name: 'منہ',
          caption: 'یہ میرا منہ ہے!',
          shortDesc: 'سننے کے لیے ٹیپ کریں: منہ',
        ),
        fromNorm: Offset(272 / 360, 178 / 380),
        toNorm: Offset(180 / 360, 120 / 380),
        zoomAlignment: Alignment(0.0, -0.34),
        zoomScale: 3.4,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFFFE8EE),
          borderColor: Color(0xFFFF9EB8),
          badgeBg: Color(0xFFFFCCD9),
          iconColor: Color(0xFF961B44),
        ),
      ),
      _BodyPartInfo(
        key: 'hair',
        icon: Icons.face_retouching_natural,
        en: _LocalizedPartText(
          name: 'Hair',
          caption: 'This is my Hair!',
          shortDesc: 'Tap to hear: Hair',
        ),
        ur: _LocalizedPartText(
          name: 'بال',
          caption: 'یہ میرے بال ہیں!',
          shortDesc: 'سننے کے لیے ٹیپ کریں: بال',
        ),
        fromNorm: Offset(272 / 360, 332 / 380),
        toNorm: Offset(182 / 360, 52 / 380),
        zoomAlignment: Alignment(0.0, -0.76),
        zoomScale: 3.0,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFE6FCF5),
          borderColor: Color(0xFF63E6BE),
          badgeBg: Color(0xFFC3FAE8),
          iconColor: Color(0xFF087F5B),
        ),
      ),
    ],
    'kindergarten': [
      _BodyPartInfo(
        key: 'head',
        icon: Icons.psychology,
        en: _LocalizedPartText(
          name: 'Head',
          caption: 'This is my Head! I think & nod!',
          shortDesc: 'I think & nod',
        ),
        ur: _LocalizedPartText(
          name: 'سر',
          caption: 'یہ میرا سر ہے! میں سوچتا اور سر ہلاتا ہوں!',
          shortDesc: 'میں سوچتا اور سر ہلاتا ہوں',
        ),
        fromNorm: Offset(88 / 360, 46 / 380),
        toNorm: Offset(180 / 360, 74 / 380),
        zoomAlignment: Alignment(0.0, -0.64),
        zoomScale: 2.6,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFE3F5FF),
          borderColor: Color(0xFF7CC8F8),
          badgeBg: Color(0xFFC2E8FF),
          iconColor: Color(0xFF005577),
        ),
      ),
      _BodyPartInfo(
        key: 'arms',
        icon: Icons.accessibility_new,
        en: _LocalizedPartText(
          name: 'Arms',
          caption: 'These are my Arms! I hug & lift!',
          shortDesc: 'I hug & lift things',
        ),
        ur: _LocalizedPartText(
          name: 'بازو',
          caption: 'یہ میرے بازو ہیں! میں گلے لگاتا اور اٹھاتا ہوں!',
          shortDesc: 'میں گلے لگاتا اور اٹھاتا ہوں',
        ),
        fromNorm: Offset(88 / 360, 178 / 380),
        toNorm: Offset(138 / 360, 185 / 380),
        zoomAlignment: Alignment(-0.32, -0.04),
        zoomScale: 2.8,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFFFF0D6),
          borderColor: Color(0xFFFFC86B),
          badgeBg: Color(0xFFFFDDB6),
          iconColor: Color(0xFF845400),
        ),
      ),
      _BodyPartInfo(
        key: 'knees',
        icon: Icons.directions_run,
        en: _LocalizedPartText(
          name: 'Knees',
          caption: 'These are my Knees! I bend & run!',
          shortDesc: 'I bend & run fast',
        ),
        ur: _LocalizedPartText(
          name: 'گھٹنے',
          caption: 'یہ میرے گھٹنے ہیں! میں جھکتا اور دوڑتا ہوں!',
          shortDesc: 'میں جھکتا اور دوڑتا ہوں',
        ),
        fromNorm: Offset(88 / 360, 332 / 380),
        toNorm: Offset(162 / 360, 282 / 380),
        zoomAlignment: Alignment(-0.10, 0.52),
        zoomScale: 3.0,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFE3FAEC),
          borderColor: Color(0xFF6EE7A3),
          badgeBg: Color(0xFFC2F7D7),
          iconColor: Color(0xFF005229),
        ),
      ),
      _BodyPartInfo(
        key: 'shoulders',
        icon: Icons.boy,
        en: _LocalizedPartText(
          name: 'Shoulders',
          caption: 'These are my Shoulders! I carry my bag!',
          shortDesc: 'I carry & shrug',
        ),
        ur: _LocalizedPartText(
          name: 'کندھے',
          caption: 'یہ میرے کندھے ہیں! میں اپنا بیگ اٹھاتا ہوں!',
          shortDesc: 'میں بیگ اٹھاتا ہوں',
        ),
        fromNorm: Offset(272 / 360, 46 / 380),
        toNorm: Offset(205 / 360, 148 / 380),
        zoomAlignment: Alignment(0.16, -0.22),
        zoomScale: 2.9,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFF3E8FF),
          borderColor: Color(0xFFC79BFF),
          badgeBg: Color(0xFFE5CFFF),
          iconColor: Color(0xFF4E1D95),
        ),
      ),
      _BodyPartInfo(
        key: 'fingers',
        icon: Icons.pan_tool,
        en: _LocalizedPartText(
          name: 'Fingers',
          caption: 'These are my Fingers! I hold & write!',
          shortDesc: 'I hold, count & write',
        ),
        ur: _LocalizedPartText(
          name: 'انگلیاں',
          caption: 'یہ میری انگلیاں ہیں! میں پکڑتا اور لکھتا ہوں!',
          shortDesc: 'میں پکڑتا اور لکھتا ہوں',
        ),
        fromNorm: Offset(272 / 360, 178 / 380),
        toNorm: Offset(242 / 360, 222 / 380),
        zoomAlignment: Alignment(0.44, 0.20),
        zoomScale: 3.2,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFFFE8EE),
          borderColor: Color(0xFFFF9EB8),
          badgeBg: Color(0xFFFFCCD9),
          iconColor: Color(0xFF961B44),
        ),
      ),
      _BodyPartInfo(
        key: 'feet',
        icon: Icons.directions_walk,
        en: _LocalizedPartText(
          name: 'Feet',
          caption: 'These are my Feet! I walk, jump & run!',
          shortDesc: 'I walk, jump & run',
        ),
        ur: _LocalizedPartText(
          name: 'پاؤں',
          caption: 'یہ میرے پاؤں ہیں! میں چلتا اور کودتا ہوں!',
          shortDesc: 'میں چلتا اور کودتا ہوں',
        ),
        fromNorm: Offset(272 / 360, 332 / 380),
        toNorm: Offset(204 / 360, 330 / 380),
        zoomAlignment: Alignment(0.12, 0.76),
        zoomScale: 2.8,
        palette: _BodyPartCardPalette(
          cardBg: Color(0xFFE6FCF5),
          borderColor: Color(0xFF63E6BE),
          badgeBg: Color(0xFFC3FAE8),
          iconColor: Color(0xFF087F5B),
        ),
      ),
    ],
  };

  static const List<_TouchHitboxSpec> _characterHitboxes = [
    _TouchHitboxSpec(
      targetPart: 'hair',
      normRect: Rect.fromLTWH(0.34, 0.10, 0.32, 0.11),
    ),
    _TouchHitboxSpec(
      targetPart: 'eyes',
      normRect: Rect.fromLTWH(0.38, 0.21, 0.24, 0.07),
    ),
    _TouchHitboxSpec(
      targetPart: 'ears',
      normRect: Rect.fromLTWH(0.30, 0.25, 0.08, 0.08),
    ),
    _TouchHitboxSpec(
      targetPart: 'ears',
      normRect: Rect.fromLTWH(0.62, 0.25, 0.08, 0.08),
    ),
    _TouchHitboxSpec(
      targetPart: 'nose',
      normRect: Rect.fromLTWH(0.45, 0.26, 0.10, 0.06),
    ),
    _TouchHitboxSpec(
      targetPart: 'mouth',
      normRect: Rect.fromLTWH(0.42, 0.32, 0.16, 0.06),
    ),
    _TouchHitboxSpec(
      targetPart: 'hands',
      normRect: Rect.fromLTWH(0.18, 0.53, 0.14, 0.13),
    ),
    _TouchHitboxSpec(
      targetPart: 'hands',
      normRect: Rect.fromLTWH(0.68, 0.53, 0.14, 0.13),
    ),
  ];

  List<_BodyPartInfo> get _activePartsList {
    final base = _gradePartsData[_currentGrade] ?? _gradePartsData['playgroup']!;
    final extras =
        _currentGrade == 'kindergarten' ? _adminKgParts : _adminPgParts;
    return [...base, ...extras];
  }

  List<_QuickMatchRound> get _activeQuickMatchRounds =>
      [..._baseQuickMatchRounds, ..._adminKgMatchRounds];

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _stars = widget.initialStars;

    _starBounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _starBounceAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.22), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.22, end: 0.96), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _starBounceCtrl, curve: Curves.easeInOut));

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _initTts();
    _loadChildAndProgress();
    _syncAdminBodyPartsContent();
  }

  Future<void> _syncAdminBodyPartsContent() async {
    try {
      final dynamic syncService = AdminContentScan.instance;
      // Strictly isolated by age group: 3-4 (PG) vs 4-5 (KG)
      final pgPartsRaw = await _safeFetchItems(syncService, '3-4', 'parts');
      final kgPartsRaw = await _safeFetchItems(syncService, '4-5', 'parts');
      final kgQuizRaw = await _safeFetchItems(syncService, '4-5', 'quiz');

      if (!mounted) return;
      setState(() {
        _adminPgParts = _parseParts(pgPartsRaw, expectedGroup: '3-4');
        _adminKgParts = _parseParts(kgPartsRaw, expectedGroup: '4-5');
        _adminKgMatchRounds = _parseMatchRounds(kgQuizRaw);
        if (_quickMatchIdx >= _activeQuickMatchRounds.length) {
          _quickMatchIdx = 0;
        }
      });
    } catch (e) {
      debugPrint('BodyParts admin sync error: $e');
    }
  }

  Future<List<dynamic>> _safeFetchItems(
    dynamic syncService,
    String ageGroup,
    String subModule,
  ) async {
    try {
      final res = await syncService.fetchFilteredQuizItems(
        moduleId: 'body_parts',
        ageGroup: ageGroup,
        subModule: subModule,
      );
      if (res is List) return res;
    } catch (_) {}
    return const [];
  }

  List<_BodyPartInfo> _parseParts(
    List<dynamic> rawItems, {
    required String expectedGroup,
  }) {
    final items = <_BodyPartInfo>[];
    for (int i = 0; i < rawItems.length; i++) {
      final raw = rawItems[i];
      if (raw is Map<String, dynamic>) {
        final group = (raw['ageGroup'] ?? expectedGroup).toString().trim();
        if (group.isNotEmpty && group != expectedGroup) continue;

        final nameEn = (raw['nameEn'] ?? raw['title'] ?? '').toString().trim();
        final nameUr =
            (raw['nameUr'] ?? raw['questionUr'] ?? nameEn).toString().trim();
        if (nameEn.isEmpty && nameUr.isEmpty) continue;

        final key = (raw['id'] ?? 'admin_${expectedGroup}_$i').toString();
        items.add(
          _BodyPartInfo(
            key: key,
            icon: Icons.star_rounded,
            en: _LocalizedPartText(
              name: nameEn.isEmpty ? nameUr : nameEn,
              caption: (raw['captionEn'] ?? 'This is my $nameEn!').toString(),
              shortDesc: (raw['descEn'] ?? 'Admin body part').toString(),
            ),
            ur: _LocalizedPartText(
              name: nameUr.isEmpty ? nameEn : nameUr,
              caption: (raw['captionUr'] ?? 'یہ $nameUr ہے!').toString(),
              shortDesc: (raw['descUr'] ?? 'نیا حصہ').toString(),
            ),
            fromNorm: const Offset(180 / 360, 190 / 380),
            toNorm: const Offset(180 / 360, 190 / 380),
            zoomAlignment: Alignment.center,
            zoomScale: 2.2,
            palette: const _BodyPartCardPalette(
              cardBg: Color(0xFFFFF8E1),
              borderColor: Color(0xFFFFE082),
              badgeBg: Color(0xFFFFDDB6),
              iconColor: Color(0xFF845400),
            ),
          ),
        );
      }
    }
    return items;
  }

  List<_QuickMatchRound> _parseMatchRounds(List<dynamic> rawItems) {
    final rounds = <_QuickMatchRound>[];
    for (final raw in rawItems) {
      if (raw is Map<String, dynamic>) {
        final group = (raw['ageGroup'] ?? '4-5').toString().trim();
        if (group.isNotEmpty && group != '4-5') continue;

        final qEn = (raw['questionEn'] ?? raw['question'] ?? '').toString().trim();
        final qUr = (raw['questionUr'] ?? qEn).toString().trim();
        final optsEn = (raw['optionsEn'] is List)
            ? (raw['optionsEn'] as List).map((e) => e.toString()).toList()
            : const <String>[];
        final optsUr = (raw['optionsUr'] is List)
            ? (raw['optionsUr'] as List).map((e) => e.toString()).toList()
            : optsEn;
        if (qEn.isEmpty || optsEn.length < 3) continue;

        final correctIdx = (raw['correctIndex'] is int)
            ? (raw['correctIndex'] as int).clamp(0, 2)
            : 0;
        rounds.add(
          _QuickMatchRound(
            enQuestion: qEn,
            enOptions: optsEn.take(3).toList(),
            urQuestion: qUr,
            urOptions: optsUr.length >= 3 ? optsUr.take(3).toList() : optsEn.take(3).toList(),
            correctIndex: correctIdx,
          ),
        );
      }
    }
    return rounds;
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.1);
      await _flutterTts.setSpeechRate(0.46);
      _flutterTts.setStartHandler(() {
        if (mounted) setState(() => _isSpeaking = true);
      });
      _flutterTts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _flutterTts.setCancelHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _flutterTts.setErrorHandler((_) {
        if (mounted) setState(() => _isSpeaking = false);
      });
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  @override
  void didUpdateWidget(covariant BodyPartsRecognitionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _earnedExploreParts.clear();
      _loadChildAndProgress();
      _syncAdminBodyPartsContent();
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _flutterTts.stop();
    _starBounceCtrl.dispose();
    _pulseCtrl.dispose();
    _touchResetTimer?.cancel();
    _quickMatchTimer?.cancel();
    super.dispose();
  }

  String _inferGradeFromChild(ChildProfile? child) {
    if (child == null) return 'playgroup';

    final prog = child.classProgram.trim().toLowerCase();
    if (prog.contains('kg') || prog.contains('kinder')) {
      return 'kindergarten';
    }
    if (prog.contains('pg') || prog.contains('play')) {
      return 'playgroup';
    }

    final ageNum = int.tryParse(
      RegExp(r'\d+').firstMatch(child.age)?.group(0) ?? '',
    );
    if (ageNum != null) {
      return ageNum <= 3 ? 'playgroup' : 'kindergarten';
    }

    return 'playgroup';
  }

  Future<void> _loadChildAndProgress() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);

      ChildProfile? activeChild =
          await DatabaseHelper.instance.getActiveChildProfile();
      if (activeChild == null || activeChild.id != childId) {
        final children = await DatabaseHelper.instance.getChildrenList();
        for (final c in children) {
          if (c.id == childId) {
            activeChild = c;
            break;
          }
        }
      }

      final report = await DatabaseHelper.instance.getReportForChild(childId);
      final resolvedGrade = _inferGradeFromChild(activeChild);
      final initialParts =
          _gradePartsData[resolvedGrade] ?? _gradePartsData['playgroup']!;

      if (!mounted) return;
      setState(() {
        _resolvedChildId = childId;
        _childGrade = resolvedGrade;
        _currentGrade = resolvedGrade;
        _activePart = initialParts.first.key;
        _stars = report.totalStars;
      });
      widget.onStarsSaved?.call(_stars);
    } catch (e) {
      debugPrint('BodyParts load error: $e');
    }
  }

  bool _canEarnInGrade(String targetGrade) {
    return targetGrade == _childGrade;
  }

  void _showGradeLockedMessage(String targetGrade) {
    final isUr = _currentLang == 'ur';
    final childLabel = _childGrade == 'kindergarten'
        ? (isUr ? 'کنڈرگارٹن (KG)' : 'Kindergarten (KG)')
        : (isUr ? 'پلے گروپ (PG)' : 'Play Group (PG)');
    final targetLabel = targetGrade == 'kindergarten'
        ? (isUr ? 'کنڈرگارٹن (KG)' : 'Kindergarten (KG)')
        : (isUr ? 'پلے گروپ (PG)' : 'Play Group (PG)');

    final msg = isUr
        ? 'یہ سرگرمی $targetLabel کے لیے ہے۔ آپ کی پروفائل $childLabel کی ہے، اس لیے اسٹارز صرف $childLabel میں ملیں گے!'
        : 'This activity is for $targetLabel. Your profile is $childLabel, so stars are only awarded in $childLabel!';

    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🔒 $msg',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _awardStarsWithDatabase({
    required int amount,
    required String targetGrade,
    required String moduleName,
    int completedLessons = 1,
    int totalLessons = 1,
    int minutesSpent = 1,
  }) async {
    if (amount <= 0) return;

    if (!_canEarnInGrade(targetGrade)) {
      _showGradeLockedMessage(targetGrade);
      return;
    }

    try {
      await DatabaseHelper.instance.database;
      final int childId = _resolvedChildId ??
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      _resolvedChildId = childId;

      final shortSectionGrade = targetGrade == 'kindergarten' ? 'kg' : 'pg';

      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: '${moduleName}_$shortSectionGrade',
        subjectKey: 'body_parts',
        starsEarned: amount,
        completedLessons: completedLessons,
        totalLessons: totalLessons,
        minutesSpent: minutesSpent,
        sectionGrade: shortSectionGrade,
      );

      final updatedReport =
          await DatabaseHelper.instance.getReportForChild(childId);

      if (!mounted) return;
      setState(() {
        _stars = updatedReport.totalStars;
      });
      _starBounceCtrl.forward(from: 0);
      widget.onStarsSaved?.call(_stars);
    } catch (e) {
      debugPrint('BodyParts save progress error: $e');
      if (!mounted) return;
      setState(() {
        _stars += amount;
      });
      _starBounceCtrl.forward(from: 0);
      widget.onStarsSaved?.call(_stars);
    }
  }

  _BodyPartInfo get _selectedPartInfo {
    for (final item in _activePartsList) {
      if (item.key == _activePart) return item;
    }
    return _activePartsList.first;
  }

  _BodyPartInfo _playGroupPartByKey(String key) {
    final pgList = [..._gradePartsData['playgroup']!, ..._adminPgParts];
    for (final item in pgList) {
      if (item.key == key) return item;
    }
    return pgList.first;
  }

  Future<void> _speakText(String text, {bool playChime = false}) async {
    if (mounted) {
      setState(() => _isSpeaking = true);
    }

    if (playChime) {
      try {
        await _audioPlayer.stop();
        await _audioPlayer.play(AssetSource('audio/body_part_chime.mp3'));
      } catch (_) {}
    }

    try {
      await _flutterTts.stop();
      if (_currentLang == 'ur') {
        final available = await _flutterTts.isLanguageAvailable('ur-PK');
        if (available == true) {
          await _flutterTts.setLanguage('ur-PK');
        } else {
          await _flutterTts.setLanguage('hi-IN');
        }
      } else {
        await _flutterTts.setLanguage('en-GB');
      }
      await _flutterTts.setSpeechRate(0.46);
      await _flutterTts.setPitch(1.12);
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🔊 $text',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        duration: const Duration(milliseconds: 1100),
        behavior: SnackBarBehavior.floating,
      ),
    );

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    });
  }

  void _selectBodyPart(String partKey, {bool shouldSpeak = false}) {
    setState(() {
      _activePart = partKey;
    });
    if (shouldSpeak) {
      _speakText(_selectedPartInfo.byLang(_currentLang).caption,
          playChime: true);
    }
  }

  void _switchGrade(String grade) {
    final nextList = _gradePartsData[grade] ?? _gradePartsData['playgroup']!;
    setState(() {
      _currentGrade = grade;
      _activePart = nextList.first.key;
      _touchFeedbackText = null;
      _tapRingPos = null;
      _tapRingCorrect = null;
    });
  }

  void _toggleLanguage() {
    setState(() {
      _currentLang = _currentLang == 'en' ? 'ur' : 'en';
      _touchFeedbackText = null;
      _assembleSequenceError = null;
      _quickMatchFeedback = null;
    });
  }

  String get _touchPromptMessage {
    final expectedKey = _challengeKeys[_currentChallengeIdx];
    final name = _playGroupPartByKey(expectedKey).byLang(_currentLang).name;
    return _currentLang == 'en' ? 'Tap the $name!' : '$name پر ٹیپ کریں!';
  }

  void _handleCharacterStageTap(
      TapUpDetails details, Size stageSize, Size imageSize) {
    if (_touchLocked) return;

    final imgLeft = (stageSize.width - imageSize.width) / 2.0;
    final imgTop = (stageSize.height - imageSize.height) / 2.0;
    final localX = details.localPosition.dx - imgLeft;
    final localY = details.localPosition.dy - imgTop;

    String? tappedPart;
    if (localX >= 0 &&
        localX <= imageSize.width &&
        localY >= 0 &&
        localY <= imageSize.height) {
      final relX = localX / imageSize.width;
      final relY = localY / imageSize.height;
      for (final hb in _characterHitboxes) {
        if (hb.normRect.contains(Offset(relX, relY))) {
          tappedPart = hb.targetPart;
          break;
        }
      }
    }

    final expectedKey = _challengeKeys[_currentChallengeIdx];
    final expectedName =
        _playGroupPartByKey(expectedKey).byLang(_currentLang).name;

    if (tappedPart == expectedKey) {
      final canEarn = _canEarnInGrade('playgroup');
      _touchLocked = true;
      setState(() {
        _tapRingPos = details.localPosition;
        _tapRingCorrect = true;
        _touchFeedbackSuccess = true;
        if (canEarn) {
          _touchFeedbackText = _currentLang == 'en'
              ? "Yes! That's the $expectedName! +10 ⭐"
              : 'شاباش! یہ $expectedName ہے! +10 ⭐';
        } else {
          _touchFeedbackText = _currentLang == 'en'
              ? "Yes! That's the $expectedName! (PG only)"
              : 'شاباش! یہ $expectedName ہے! (صرف PG)';
        }
      });

      if (canEarn) {
        _awardStarsWithDatabase(
          amount: 10,
          targetGrade: 'playgroup',
          moduleName: 'body_parts_touch_$expectedKey',
          completedLessons: 1,
          totalLessons: _challengeKeys.length,
          minutesSpent: 1,
        );
      } else {
        _showGradeLockedMessage('playgroup');
      }

      _speakText(
        _currentLang == 'en'
            ? "Yes! That's the $expectedName!"
            : 'شاباش! یہ $expectedName ہے!',
        playChime: true,
      );
      _touchResetTimer?.cancel();
      _touchResetTimer = Timer(const Duration(milliseconds: 1250), () {
        if (!mounted) return;
        setState(() {
          _currentChallengeIdx =
              (_currentChallengeIdx + 1) % _challengeKeys.length;
          _touchLocked = false;
          _touchFeedbackText = null;
          _tapRingPos = null;
          _tapRingCorrect = null;
        });
      });
    } else {
      setState(() {
        _tapRingPos = details.localPosition;
        _tapRingCorrect = false;
        _touchFeedbackSuccess = false;
        _touchFeedbackText = _currentLang == 'en'
            ? 'Not quite! Try again!'
            : 'دوبارہ کوشش کریں!';
      });
      _speakText(
        _currentLang == 'en'
            ? "Not quite! That's not the $expectedName. Try again!"
            : 'یہ $expectedName نہیں ہے، دوبارہ کوشش کریں!',
      );
      _touchResetTimer?.cancel();
      _touchResetTimer = Timer(const Duration(milliseconds: 700), () {
        if (!mounted || _touchLocked) return;
        setState(() {
          _tapRingPos = null;
          _tapRingCorrect = null;
        });
      });
    }
  }

  void _nextTouchPrompt() {
    _touchResetTimer?.cancel();
    setState(() {
      _currentChallengeIdx = (_currentChallengeIdx + 1) % _challengeKeys.length;
      _touchLocked = false;
      _touchFeedbackText = null;
      _tapRingPos = null;
      _tapRingCorrect = null;
    });
    _speakText(_touchPromptMessage);
  }

  void _onAssemblePieceTap(String piece) {
    if (_assembleStepIdx >= _assembleSequence.length) return;
    final expectedPiece = _assembleSequence[_assembleStepIdx];

    if (piece != expectedPiece) {
      final expectedLabel =
          _assembleNames[_currentLang]![expectedPiece] ?? expectedPiece;
      final msg = _currentLang == 'en'
          ? 'First attach the $expectedLabel! (Step ${_assembleStepIdx + 1} of 4)'
          : 'پہلے $expectedLabel لگائیں! (مرحلہ ${_assembleStepIdx + 1} از 4)';
      setState(() {
        _assembleSequenceError = msg;
      });
      _speakText(msg);
      return;
    }

    setState(() {
      _assembleSequenceError = null;
      _assembleStepIdx++;
    });

    final attachedLabel = _assembleNames[_currentLang]![piece] ?? piece;
    if (_assembleStepIdx == _assembleSequence.length) {
      if (_canEarnInGrade('kindergarten')) {
        _awardStarsWithDatabase(
          amount: 10,
          targetGrade: 'kindergarten',
          moduleName: 'body_parts_assemble_buddy',
          completedLessons: 1,
          totalLessons: 1,
          minutesSpent: 1,
        );
      } else {
        _showGradeLockedMessage('kindergarten');
      }
      _speakText(
        _currentLang == 'en'
            ? 'Buddy is complete! Awesome job!'
            : 'بڈی مکمل ہو گیا! شاباش!',
        playChime: true,
      );
    } else {
      _speakText(
        _currentLang == 'en'
            ? '$attachedLabel attached!'
            : '$attachedLabel لگ گیا!',
        playChime: true,
      );
    }
  }

  void _resetAssemblePuzzle() {
    setState(() {
      _assembleStepIdx = 0;
      _assembleSequenceError = null;
    });
  }

  void _onQuickMatchOptionTap(int optionIdx) {
    if (_quickMatchDone) return;
    final rounds = _activeQuickMatchRounds;
    final round = rounds[_quickMatchIdx];

    if (optionIdx == round.correctIndex) {
      setState(() {
        _highlightedOptionIdx = optionIdx;
        _errorOptionIdx = null;
        _quickMatchFeedbackSuccess = true;
        _quickMatchFeedback = _currentLang == 'en'
            ? '✓ Correct! Great job!'
            : '✓ بالکل درست! شاباش!';
      });
      _speakText(
        _currentLang == 'en' ? 'Correct! Great job!' : 'بالکل درست! شاباش!',
        playChime: true,
      );

      _quickMatchTimer?.cancel();
      _quickMatchTimer = Timer(const Duration(milliseconds: 750), () {
        if (!mounted) return;
        if (_quickMatchIdx < rounds.length - 1) {
          setState(() {
            _quickMatchIdx++;
            _highlightedOptionIdx = null;
            _errorOptionIdx = null;
            _quickMatchFeedback = null;
          });
        } else {
          setState(() {
            _quickMatchDone = true;
            _highlightedOptionIdx = null;
            _errorOptionIdx = null;
          });
          if (_canEarnInGrade('kindergarten')) {
            _awardStarsWithDatabase(
              amount: 10,
              targetGrade: 'kindergarten',
              moduleName: 'body_parts_quick_match',
              completedLessons: rounds.length,
              totalLessons: rounds.length,
              minutesSpent: 1,
            );
          } else {
            _showGradeLockedMessage('kindergarten');
          }
        }
      });
    } else {
      setState(() {
        _errorOptionIdx = optionIdx;
        _quickMatchFeedbackSuccess = false;
        _quickMatchFeedback = _currentLang == 'en'
            ? 'Not quite! Try another answer.'
            : 'دوبارہ کوشش کریں!';
      });
      _speakText(_currentLang == 'en' ? 'Try again!' : 'دوبارہ کوشش کریں!');
      _quickMatchTimer?.cancel();
      _quickMatchTimer = Timer(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        setState(() {
          _errorOptionIdx = null;
        });
      });
    }
  }

  void _resetQuickMatch() {
    _quickMatchTimer?.cancel();
    setState(() {
      _quickMatchIdx = 0;
      _quickMatchDone = false;
      _quickMatchFeedback = null;
      _highlightedOptionIdx = null;
      _errorOptionIdx = null;
    });
  }

  Widget _buildOfflineCharacterImage({
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
  }) {
    return Image.asset(
      widget.characterImageAsset,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => Icon(
        Icons.child_care,
        size: (height ?? 140) * 0.5,
        color: _primaryContainer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPlayGroup = _currentGrade == 'playgroup';
    final canEarnInActiveTab = _canEarnInGrade(_currentGrade);
    final partsList = _activePartsList;
    final selectedPart = _selectedPartInfo;
    final selectedLocalized = selectedPart.byLang(_currentLang);
    final rounds = _activeQuickMatchRounds;
    final currentRound = rounds[_quickMatchIdx];

    return Scaffold(
      backgroundColor: const Color(0xFFECEAE3),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _surfaceContainerHighest, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Scaffold(
                  backgroundColor: _surface,
                  appBar: AppBar(
                    backgroundColor: _surface,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    leadingWidth: 56,
                    leading: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _cardLowest,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: _surfaceContainerHighest, width: 2),
                          ),
                          child: const Icon(Icons.arrow_back,
                              color: _primary, size: 20),
                        ),
                      ),
                    ),
                    title: const Text(
                      'Body Parts',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: _primary,
                      ),
                    ),
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _toggleLanguage,
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            decoration: BoxDecoration(
                              color: _primaryFixed,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.translate,
                                    size: 16, color: _onPrimaryFixedVariant),
                                const SizedBox(width: 4),
                                Text(
                                  _currentLang == 'en' ? 'ENG' : 'URDU',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _onPrimaryFixedVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: ScaleTransition(
                          scale: _starBounceAnim,
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _secondaryFixed,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x26000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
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
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  body: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: _surfaceContainerLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: _surfaceContainerHighest, width: 2),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _switchGrade('playgroup'),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  constraints:
                                      const BoxConstraints(minHeight: 44),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isPlayGroup
                                        ? _primaryContainer
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Play Group (PG)',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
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
                                onTap: () => _switchGrade('kindergarten'),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  constraints:
                                      const BoxConstraints(minHeight: 44),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: !isPlayGroup
                                        ? _primaryContainer
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Kindergarten (KG)',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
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

                      if (!canEarnInActiveTab) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: _secondaryFixed.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _secondaryContainer),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lock_outline,
                                  size: 16, color: _onSecondaryFixed),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _currentLang == 'en'
                                      ? 'Other grade view: Stars are only awarded in your own grade.'
                                      : 'دوسرا سیکشن: اسٹارز صرف آپ کے اپنے گریڈ میں ملیں گے۔',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _onSecondaryFixed,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _cardLowest,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                              color: _surfaceContainerHighest, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x12006689),
                              blurRadius: 20,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _currentLang == 'en'
                                              ? 'Tap a Body Part!'
                                              : 'باڈی پارٹ پر ٹیپ کریں!',
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: _primary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isPlayGroup
                                              ? (_currentLang == 'en'
                                                  ? 'See where it is & hear its name'
                                                  : 'دیکھیں اور نام سنیں')
                                              : (_currentLang == 'en'
                                                  ? 'See where it is & hear what it does'
                                                  : 'دیکھیں اور اس کا کام سنیں'),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: _onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _primaryFixed,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      _currentLang == 'en'
                                          ? '${partsList.length} Parts'
                                          : '${partsList.length} حصے',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _onPrimaryFixedVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            Container(
                              height: 360,
                              decoration: BoxDecoration(
                                color: _surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: _surfaceContainerHighest, width: 1),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final stageSize = Size(
                                      constraints.maxWidth,
                                      constraints.maxHeight,
                                    );
                                    final fromPt = Offset(
                                      selectedPart.fromNorm.dx * stageSize.width,
                                      selectedPart.fromNorm.dy *
                                          stageSize.height,
                                    );
                                    final toPt = Offset(
                                      selectedPart.toNorm.dx * stageSize.width,
                                      selectedPart.toNorm.dy * stageSize.height,
                                    );

                                    final leftParts = partsList.take(3).toList();
                                    final rightParts =
                                        partsList.skip(3).take(3).toList();

                                    return Stack(
                                      children: [
                                        Center(
                                          child: _buildOfflineCharacterImage(
                                            height: 325,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: AnimatedBuilder(
                                              animation: _pulseCtrl,
                                              builder: (context, _) =>
                                                  CustomPaint(
                                                painter: _PointerArrowPainter(
                                                  from: fromPt,
                                                  to: toPt,
                                                  pulseValue: _pulseCtrl.value,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        ...List.generate(leftParts.length,
                                            (idx) {
                                          final item = leftParts[idx];
                                          final isSelected =
                                              item.key == _activePart;
                                          final topVal = idx == 0
                                              ? 20.0
                                              : (idx == 1 ? 148.0 : null);
                                          final bottomVal =
                                              idx == 2 ? 20.0 : null;
                                          return Positioned(
                                            left: 6,
                                            top: topVal,
                                            bottom: bottomVal,
                                            child: _buildDiagramPill(
                                              item: item,
                                              isSelected: isSelected,
                                            ),
                                          );
                                        }),
                                        ...List.generate(rightParts.length,
                                            (idx) {
                                          final item = rightParts[idx];
                                          final isSelected =
                                              item.key == _activePart;
                                          final topVal = idx == 0
                                              ? 20.0
                                              : (idx == 1 ? 148.0 : null);
                                          final bottomVal =
                                              idx == 2 ? 20.0 : null;
                                          return Positioned(
                                            right: 6,
                                            top: topVal,
                                            bottom: bottomVal,
                                            child: _buildDiagramPill(
                                              item: item,
                                              isSelected: isSelected,
                                            ),
                                          );
                                        }),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: selectedPart.palette.cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: selectedPart.palette.borderColor,
                                    width: 2),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 58,
                                    height: 58,
                                    child: Stack(
                                      children: [
                                        Container(
                                          width: 58,
                                          height: 58,
                                          decoration: BoxDecoration(
                                            color: _cardLowest,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: _primaryContainer,
                                              width: 2,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Transform.scale(
                                              scale: selectedPart.zoomScale,
                                              alignment:
                                                  selectedPart.zoomAlignment,
                                              child: _buildOfflineCharacterImage(
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          right: 2,
                                          bottom: 2,
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: const BoxDecoration(
                                              color: _secondaryContainer,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.zoom_in,
                                              size: 12,
                                              color: _onSecondaryFixed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          selectedLocalized.name,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: _primary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          selectedLocalized.caption,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: _onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => _speakText(
                                      selectedLocalized.caption,
                                      playChime: true,
                                    ),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: _isSpeaking
                                            ? _primaryContainer
                                            : _secondaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        _isSpeaking
                                            ? Icons.graphic_eq
                                            : Icons.volume_up,
                                        color: _isSpeaking
                                            ? Colors.white
                                            : _onSecondaryFixed,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _currentLang == 'en'
                                ? 'Explore Body Parts'
                                : 'باڈی پارٹس دیکھیں',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: _primary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _secondaryFixed,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '+5 ⭐ each',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: partsList.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.18,
                        ),
                        itemBuilder: (context, index) {
                          final item = partsList[index];
                          final loc = item.byLang(_currentLang);
                          final earnedKey = '${_currentGrade}_${item.key}';
                          final earned = _earnedExploreParts.contains(earnedKey);
                          final canEarnItem = _canEarnInGrade(_currentGrade);
                          final pal = item.palette;

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              _selectBodyPart(item.key, shouldSpeak: true);
                              if (!earned) {
                                if (!canEarnItem) {
                                  _showGradeLockedMessage(_currentGrade);
                                  return;
                                }
                                setState(() {
                                  _earnedExploreParts.add(earnedKey);
                                });
                                _awardStarsWithDatabase(
                                  amount: 5,
                                  targetGrade: _currentGrade,
                                  moduleName: 'body_parts_explore_${item.key}',
                                  completedLessons: 1,
                                  totalLessons: partsList.length,
                                  minutesSpent: 1,
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: pal.cardBg,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: earned
                                      ? _tertiaryFixedDim
                                      : pal.borderColor,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        pal.borderColor.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: pal.badgeBg,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: pal.borderColor,
                                              width: 1.5),
                                        ),
                                        child: Icon(
                                          item.icon,
                                          size: 18,
                                          color: pal.iconColor,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: earned
                                              ? _tertiaryFixed
                                              : _cardLowest
                                                  .withValues(alpha: 0.85),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          earned
                                              ? '✓ +5 ⭐'
                                              : (canEarnItem ? '+5 ⭐' : '🔒'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: earned
                                                ? _tertiary
                                                : (canEarnItem
                                                    ? _secondary
                                                    : _onSurfaceVariant),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              loc.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: pal.iconColor,
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.volume_up,
                                            size: 15,
                                            color: pal.iconColor,
                                          ),
                                        ],
                                      ),
                                      Text(
                                        loc.shortDesc,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 18),

                      if (isPlayGroup) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8EB),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                                color: const Color(0xFFFFC86B), width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x14845400),
                                blurRadius: 20,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _primaryFixed,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _canEarnInGrade('playgroup')
                                              ? 'Play Group • +10 ⭐'
                                              : 'Play Group • Locked',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: _onPrimaryFixedVariant,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Touch & Find Challenge',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(999),
                                        onTap: () =>
                                            _speakText(_touchPromptMessage),
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: const BoxDecoration(
                                            color: _secondaryContainer,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.volume_up,
                                              color: _onSecondaryFixed,
                                              size: 19),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(999),
                                        onTap: _nextTouchPrompt,
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: _cardLowest,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: _surfaceContainerHighest),
                                          ),
                                          child: const Icon(Icons.refresh,
                                              color: _primary, size: 19),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _secondaryFixed.withValues(alpha: 0.75),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _touchPromptMessage,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: _onSecondaryFixed,
                                      ),
                                    ),
                                    if (_touchFeedbackText != null)
                                      Flexible(
                                        child: Text(
                                          _touchFeedbackText!,
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: _touchFeedbackSuccess
                                                ? _tertiary
                                                : _error,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                height: 290,
                                decoration: BoxDecoration(
                                  color: _cardLowest,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: _surfaceContainerHighest),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final stageSize = Size(
                                        constraints.maxWidth,
                                        constraints.maxHeight,
                                      );
                                      const imgHeight = 270.0;
                                      final imgWidth = math.min(
                                          stageSize.width * 0.72, 220.0);
                                      final effectiveImgSize =
                                          Size(imgWidth, imgHeight);

                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTapUp: (details) =>
                                            _handleCharacterStageTap(
                                          details,
                                          stageSize,
                                          effectiveImgSize,
                                        ),
                                        child: Stack(
                                          children: [
                                            Center(
                                              child: _buildOfflineCharacterImage(
                                                width: effectiveImgSize.width,
                                                height: effectiveImgSize.height,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                            if (_tapRingPos != null &&
                                                _tapRingCorrect != null)
                                              Positioned(
                                                left: _tapRingPos!.dx - 24,
                                                top: _tapRingPos!.dy - 24,
                                                child: IgnorePointer(
                                                  child: Container(
                                                    width: 48,
                                                    height: 48,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: _tapRingCorrect!
                                                          ? _tertiaryFixed
                                                              .withValues(
                                                                  alpha: 0.4)
                                                          : _errorContainer
                                                              .withValues(
                                                                  alpha: 0.5),
                                                      border: Border.all(
                                                        color: _tapRingCorrect!
                                                            ? _tertiaryFixedDim
                                                            : _error,
                                                        width: 4,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                                color: const Color(0xFF6EE7A3), width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x14005229),
                                blurRadius: 20,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _tertiaryFixed,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _canEarnInGrade('kindergarten')
                                              ? 'Kindergarten • +10 ⭐'
                                              : 'Kindergarten • Locked',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: _onTertiaryFixed,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Assemble Buddy',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: _resetAssemblePuzzle,
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: _cardLowest,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: _surfaceContainerHighest),
                                      ),
                                      child: const Icon(Icons.restart_alt,
                                          color: _primary, size: 20),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _primaryFixed.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _assembleStepIdx <
                                                _assembleSequence.length
                                            ? (_currentLang == 'en'
                                                ? 'Step ${_assembleStepIdx + 1} of 4: Attach ${_assembleNames['en']![_assembleSequence[_assembleStepIdx]]}'
                                                : 'مرحلہ ${_assembleStepIdx + 1} از 4: ${_assembleNames['ur']![_assembleSequence[_assembleStepIdx]]} لگائیں')
                                            : (_currentLang == 'en'
                                                ? 'All 4 Steps Complete!'
                                                : 'تمام مراحل مکمل!'),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _cardLowest,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        _assembleStepIdx <
                                                _assembleSequence.length
                                            ? '${_assembleStepIdx + 1}/4'
                                            : '4/4 ✓',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_assembleSequenceError != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _assembleSequenceError!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _error,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _cardLowest,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: _surfaceContainerHighest),
                                ),
                                child: GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _assembleSequence.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                    childAspectRatio: 2.3,
                                  ),
                                  itemBuilder: (context, idx) {
                                    final key = _assembleSequence[idx];
                                    final filled = idx < _assembleStepIdx;
                                    final label =
                                        _assembleNames[_currentLang]![key] ??
                                            key;

                                    return Container(
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: filled
                                            ? _tertiaryFixed
                                            : _surfaceContainerLow,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: filled
                                              ? _tertiaryFixedDim
                                              : _outlineVariant,
                                          width: 2,
                                        ),
                                      ),
                                      child: Text(
                                        filled
                                            ? '✓ $label'
                                            : '${idx + 1}. $label',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: filled
                                              ? _onTertiaryFixed
                                              : _onSurfaceVariant,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: _assembleSequence.map((piece) {
                                  final used = _assembleSequence
                                      .take(_assembleStepIdx)
                                      .contains(piece);
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      child: Opacity(
                                        opacity: used ? 0.5 : 1.0,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          onTap: () =>
                                              _onAssemblePieceTap(piece),
                                          child: Container(
                                            constraints: const BoxConstraints(
                                                minHeight: 50),
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              color: _secondaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  _assembleEmojis[piece] ??
                                                      '⭐',
                                                  style: const TextStyle(
                                                      fontSize: 17),
                                                ),
                                                Text(
                                                  _assembleNames[_currentLang]![
                                                          piece] ??
                                                      piece,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: _onSecondaryFixed,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (_assembleStepIdx ==
                                  _assembleSequence.length) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _tertiaryFixed,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _canEarnInGrade('kindergarten')
                                            ? '🎉 Buddy is Complete! +10 ⭐'
                                            : '🎉 Buddy is Complete! (KG only)',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _onTertiaryFixed,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _cardLowest,
                                          foregroundColor: _primary,
                                          elevation: 0,
                                        ),
                                        onPressed: _resetAssemblePuzzle,
                                        child: const Text('Play Again'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                                color: const Color(0xFFC79BFF), width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x144E1D95),
                                blurRadius: 20,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _primaryFixed,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _canEarnInGrade('kindergarten')
                                              ? 'Kindergarten • +10 ⭐'
                                              : 'Kindergarten • Locked',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: _onPrimaryFixedVariant,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'What Does It Do?',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(999),
                                        onTap: () {
                                          final q = _currentLang == 'en'
                                              ? currentRound.enQuestion
                                              : currentRound.urQuestion;
                                          _speakText(q);
                                        },
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: const BoxDecoration(
                                            color: _secondaryContainer,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.volume_up,
                                              color: _onSecondaryFixed,
                                              size: 19),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(999),
                                        onTap: _resetQuickMatch,
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: _cardLowest,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: _surfaceContainerHighest),
                                          ),
                                          child: const Icon(Icons.restart_alt,
                                              color: _primary, size: 19),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _secondaryFixed.withValues(alpha: 0.75),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _currentLang == 'en'
                                            ? currentRound.enQuestion
                                            : currentRound.urQuestion,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: _onSecondaryFixed,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 9, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _cardLowest,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '${_quickMatchIdx + 1}/${rounds.length}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_quickMatchFeedback != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _quickMatchFeedback!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _quickMatchFeedbackSuccess
                                        ? _tertiary
                                        : _error,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              ...List.generate(3, (idx) {
                                final optText = _currentLang == 'en'
                                    ? currentRound.enOptions[idx]
                                    : currentRound.urOptions[idx];
                                final isCorrectHighlight =
                                    _highlightedOptionIdx == idx;
                                final isErrHighlight = _errorOptionIdx == idx;
                                final optionColors = [
                                  const Color(0xFFE3F5FF),
                                  const Color(0xFFFFF0D6),
                                  const Color(0xFFE3FAEC),
                                ];

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _onQuickMatchOptionTap(idx),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 46),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isCorrectHighlight
                                            ? _tertiaryFixed
                                            : (isErrHighlight
                                                ? _errorContainer
                                                : optionColors[idx]),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isCorrectHighlight
                                              ? _tertiaryFixedDim
                                              : (isErrHighlight
                                                  ? _error
                                                  : _primaryFixed),
                                          width: 2,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              optText,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: isCorrectHighlight
                                                    ? _onTertiaryFixed
                                                    : _primary,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.arrow_forward_ios,
                                            size: 15,
                                            color: _primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              if (_quickMatchDone) ...[
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _tertiaryFixed,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _currentLang == 'en'
                                            ? '🌟 Quick Match Complete! (Total: $_stars ⭐)'
                                            : '🌟 کوئز مکمل! (کل: $_stars ⭐)',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _onTertiaryFixed,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _cardLowest,
                                          foregroundColor: _primary,
                                          elevation: 0,
                                        ),
                                        onPressed: _resetQuickMatch,
                                        child: const Text('Play Again'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),
                      const Center(
                        child: Text(
                          '♡ 100% Safe • WonderKids Mobile',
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
        ),
      ),
    );
  }

  Widget _buildDiagramPill({
    required _BodyPartInfo item,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _selectBodyPart(item.key, shouldSpeak: true),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minWidth: 74, minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? _secondaryContainer : item.palette.cardBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? _secondary : item.palette.borderColor,
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26E4E2DD),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.icon,
              size: 16,
              color: isSelected ? _onSecondaryFixed : item.palette.iconColor,
            ),
            const SizedBox(width: 4),
            Text(
              item.byLang(_currentLang).name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? _onSecondaryFixed : item.palette.iconColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PointerArrowPainter extends CustomPainter {
  final Offset from;
  final Offset to;
  final double pulseValue;

  const _PointerArrowPainter({
    required this.from,
    required this.to,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ctrlX = (from.dx + to.dx) / 2.0;
    final ctrlY = from.dy;

    final linePaint = Paint()
      ..color = const Color(0xFF006689)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const segments = 24;
    final pts = <Offset>[];
    for (int i = 0; i <= segments; i++) {
      final t = i / segments;
      final invT = 1.0 - t;
      final x = invT * invT * from.dx + 2 * invT * t * ctrlX + t * t * to.dx;
      final y = invT * invT * from.dy + 2 * invT * t * ctrlY + t * t * to.dy;
      pts.add(Offset(x, y));
    }

    for (int i = 0; i < pts.length - 1; i++) {
      if (i % 2 == 0) {
        canvas.drawLine(pts[i], pts[i + 1], linePaint);
      }
    }

    final prev = pts[pts.length - 2];
    final angle = math.atan2(to.dy - prev.dy, to.dx - prev.dx);
    const arrowLen = 10.0;
    const arrowSpread = 0.52;

    final p1 = Offset(
      to.dx - arrowLen * math.cos(angle - arrowSpread),
      to.dy - arrowLen * math.sin(angle - arrowSpread),
    );
    final p2 = Offset(
      to.dx - arrowLen * math.cos(angle + arrowSpread),
      to.dy - arrowLen * math.sin(angle + arrowSpread),
    );

    final arrowPaint = Paint()
      ..color = const Color(0xFF006689)
      ..style = PaintingStyle.fill;
    final arrowPath = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(arrowPath, arrowPaint);

    final outerRadius = 14.0 + (pulseValue * 4.0);
    final outerPaint = Paint()
      ..color =
          const Color(0xFFFFAA1D).withValues(alpha: 0.9 - pulseValue * 0.45)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(to, outerRadius, outerPaint);

    final innerFillPaint = Paint()
      ..color = const Color(0xFFFFAA1D).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final innerStrokePaint = Paint()
      ..color = const Color(0xFF006689)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(to, 7.0, innerFillPaint);
    canvas.drawCircle(to, 7.0, innerStrokePaint);
  }

  @override
  bool shouldRepaint(covariant _PointerArrowPainter oldDelegate) {
    return oldDelegate.from != from ||
        oldDelegate.to != to ||
        oldDelegate.pulseValue != pulseValue;
  }
}