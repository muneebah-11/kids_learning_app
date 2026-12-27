import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';

void main() {
  runApp(const WonderKidsShapesColorsApp());
}

class WonderKidsShapesColorsApp extends StatelessWidget {
  const WonderKidsShapesColorsApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WonderKids - Shapes & Colors',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const ShapesAndColorsScreen(),
    );
  }
}

String _resolveShapesAgeGroup({
  dynamic childAge,
  String? childClass,
  String? initialAgeGroup,
}) {
  final String combined =
      '${childClass ?? ''} ${initialAgeGroup ?? ''}'.toLowerCase().trim();
  if (combined.contains('kinder') ||
      combined.contains('kg') ||
      combined.contains('4-5') ||
      combined.contains('4–5') ||
      combined.contains('کے جی')) {
    return 'kg';
  }
  if (combined.contains('play') ||
      combined.contains('pg') ||
      combined.contains('3-4') ||
      combined.contains('3–4') ||
      combined.contains('پلے گروپ')) {
    return 'pg';
  }

  final String ageStr = (childAge ?? '').toString().trim();
  final double? parsedAge = double.tryParse(ageStr);
  if (parsedAge != null) {
    return parsedAge > 4.0 ? 'kg' : 'pg';
  }
  if (ageStr.contains('4.5') || ageStr.contains('5')) {
    return 'kg';
  }
  return 'pg';
}

bool _matchesAgeGroupTag(dynamic rawAgeGroup, String expected) {
  final normalized = (rawAgeGroup ?? '').toString().toLowerCase().trim();
  if (normalized.isEmpty) return true;
  if (expected == 'pg') {
    return normalized.contains('3-4') ||
        normalized.contains('3–4') ||
        normalized.contains('pg') ||
        normalized.contains('play');
  }
  return normalized.contains('4-5') ||
      normalized.contains('4–5') ||
      normalized.contains('kg') ||
      normalized.contains('kinder');
}

Map<String, dynamic>? _toAdminItemMap(dynamic raw) {
  if (raw is AdminSyncedItem) return raw.toMap();
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return null;
}

class PaletteItem {
  final String nameEn;
  final String nameUr;
  final String hintEn;
  final String hintUr;
  final String iconEmoji;
  final String descriptionEn;
  final String descriptionUr;
  final Color cardBgColor;
  final Color cardBorderColor;

  const PaletteItem({
    required this.nameEn,
    required this.nameUr,
    required this.hintEn,
    required this.hintUr,
    required this.iconEmoji,
    required this.descriptionEn,
    required this.descriptionUr,
    required this.cardBgColor,
    required this.cardBorderColor,
  });
}

class ShapesAndColorsScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;
  final String? initialAgeGroup;

  const ShapesAndColorsScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
    this.initialAgeGroup,
  }) : super(key: key);

  @override
  State<ShapesAndColorsScreen> createState() => _ShapesAndColorsScreenState();
}

class _ShapesAndColorsScreenState extends State<ShapesAndColorsScreen> {
  final FlutterTts flutterTts = FlutterTts();
  bool isUrduLanguage = false;
  late String childAllowedGroup; // 'pg' or 'kg'
  bool isKindergartenMode = false; // false = Play Group (3-4), true = Kindergarten (4-5)
  int totalStars = 0;
  final Set<String> _exploredItemKeys = <String>{};

  List<PaletteItem> _adminPgColors = [];
  List<PaletteItem> _adminPgShapes = [];
  List<PaletteItem> _adminKgColors = [];
  List<PaletteItem> _adminKgShapes = [];
  List<ChallengeQuestion> _adminPgQuizRounds = [];
  List<MonsterQuest> _adminKgMonsterQuests = [];

  bool get _canEarnInCurrentSection =>
      (isKindergartenMode ? 'kg' : 'pg') == childAllowedGroup;

  final List<PaletteItem> pgColors = const [
    PaletteItem(
      nameEn: 'Red',
      nameUr: 'لال',
      hintEn: 'Like a sweet, juicy strawberry!',
      hintUr: 'میٹھی اور مزیدار اسٹرابیری کی طرح!',
      iconEmoji: '🍓',
      descriptionEn: 'Juicy Strawberry',
      descriptionUr: 'مزیدار اسٹرابیری',
      cardBgColor: Color(0xFFFFEBE9),
      cardBorderColor: Color(0xFFFFB4AB),
    ),
    PaletteItem(
      nameEn: 'Blue',
      nameUr: 'نیلا',
      hintEn: 'Like the clear blue sky and ocean!',
      hintUr: 'صاف نیلی رنگت کے آسمان کی طرح!',
      iconEmoji: '🎈',
      descriptionEn: 'Sky Balloon',
      descriptionUr: 'آسمانی غبارہ',
      cardBgColor: Color(0xFFE1F5FE),
      cardBorderColor: Color(0xFF81D4FA),
    ),
    PaletteItem(
      nameEn: 'Yellow',
      nameUr: 'پیلا',
      hintEn: 'Like a smiling warm sunny star!',
      hintUr: 'چمکتے ہوئے سورج اور ستارے کی طرح!',
      iconEmoji: '⭐',
      descriptionEn: 'Shining Sun',
      descriptionUr: 'چمکتا سورج',
      cardBgColor: Color(0xFFFFF8E1),
      cardBorderColor: Color(0xFFFFE082),
    ),
    PaletteItem(
      nameEn: 'Green',
      nameUr: 'سبز',
      hintEn: 'Like a happy little hopping frog!',
      hintUr: 'سرسبز پودوں اور مینڈک کی طرح!',
      iconEmoji: '🐸',
      descriptionEn: 'Leafy Frog',
      descriptionUr: 'ہرے پتے',
      cardBgColor: Color(0xFFE8F5E9),
      cardBorderColor: Color(0xFFA5D6A7),
    ),
    PaletteItem(
      nameEn: 'Orange',
      nameUr: 'نارنجی',
      hintEn: 'Like a sweet round orange fruit!',
      hintUr: 'میٹھے اور گول مالٹے کی طرح!',
      iconEmoji: '🍊',
      descriptionEn: 'Citrus Fruit',
      descriptionUr: 'رس دار مالٹا',
      cardBgColor: Color(0xFFFFF3E0),
      cardBorderColor: Color(0xFFFFCC80),
    ),
    PaletteItem(
      nameEn: 'Pink',
      nameUr: 'گلابی',
      hintEn: 'Like a gentle blooming flower petal!',
      hintUr: 'نرم و نازک گلاب کے پھول کی طرح!',
      iconEmoji: '🌸',
      descriptionEn: 'Flower Bloom',
      descriptionUr: 'گلابی پھول',
      cardBgColor: Color(0xFFFCE4EC),
      cardBorderColor: Color(0xFFF48FB1),
    ),
  ];

  final List<PaletteItem> pgShapes = const [
    PaletteItem(
      nameEn: 'Circle',
      nameUr: 'دائرہ',
      hintEn: 'Round and round like a bouncing ball!',
      hintUr: 'گول مٹول گیند کی طرح!',
      iconEmoji: '🔴',
      descriptionEn: 'Round & Rolls',
      descriptionUr: 'گول مٹول',
      cardBgColor: Color(0xFFFFEBE9),
      cardBorderColor: Color(0xFFFFB4AB),
    ),
    PaletteItem(
      nameEn: 'Square',
      nameUr: 'مربع',
      hintEn: 'Four equal sides like a building block!',
      hintUr: 'چار برابر کونوں والا ڈبہ!',
      iconEmoji: '🟦',
      descriptionEn: '4 Equal Sides',
      descriptionUr: '۴ برابر کونے',
      cardBgColor: Color(0xFFE1F5FE),
      cardBorderColor: Color(0xFF81D4FA),
    ),
    PaletteItem(
      nameEn: 'Triangle',
      nameUr: 'مثلث',
      hintEn: 'Three pointy corners like a slice of pizza!',
      hintUr: 'پیزا کی سلائس کی طرح ۳ نوک دار کونے!',
      iconEmoji: '🔺',
      descriptionEn: '3 Pointy Corners',
      descriptionUr: '۳ نوک دار کونے',
      cardBgColor: Color(0xFFFFF8E1),
      cardBorderColor: Color(0xFFFFE082),
    ),
    PaletteItem(
      nameEn: 'Star',
      nameUr: 'ستارہ',
      hintEn: 'Twinkle twinkle little star, shining bright!',
      hintUr: 'آسمان پر چمکتا ہوا پیارا ستارہ!',
      iconEmoji: '⭐',
      descriptionEn: '5 Bright Points',
      descriptionUr: '۵ چمکدار نوکیں',
      cardBgColor: Color(0xFFFFF8E1),
      cardBorderColor: Color(0xFFFFE082),
    ),
    PaletteItem(
      nameEn: 'Rectangle',
      nameUr: 'مستطیل',
      hintEn: 'Long and tall like a storybook or door!',
      hintUr: 'لمبا کھلونا یا کتاب کی شکل!',
      iconEmoji: '🔲',
      descriptionEn: 'Long Toy Box',
      descriptionUr: 'لمبا صندوق',
      cardBgColor: Color(0xFFE8F5E9),
      cardBorderColor: Color(0xFFA5D6A7),
    ),
    PaletteItem(
      nameEn: 'Heart',
      nameUr: 'دل',
      hintEn: 'Full of warmth, kindness, and love!',
      hintUr: 'محبت اور پیار سے بھرا دل!',
      iconEmoji: '💖',
      descriptionEn: 'Kind & Warm',
      descriptionUr: 'پیار اور محبت',
      cardBgColor: Color(0xFFFCE4EC),
      cardBorderColor: Color(0xFFF48FB1),
    ),
  ];

  final List<PaletteItem> kgColors = const [
    PaletteItem(
      nameEn: 'Purple',
      nameUr: 'جامنی',
      hintEn: 'Like sweet sweet grapes on a vine!',
      hintUr: 'میٹھے اور رسیلے انگوروں کی طرح!',
      iconEmoji: '🍇',
      descriptionEn: 'Royal Grapes',
      descriptionUr: 'شاہی انگور',
      cardBgColor: Color(0xFFF3E5F5),
      cardBorderColor: Color(0xFFCE93D8),
    ),
    PaletteItem(
      nameEn: 'Brown',
      nameUr: 'بھورا',
      hintEn: 'Warm and snuggly like a teddy bear!',
      hintUr: 'پیارے بھالو کی نرم اون کی طرح!',
      iconEmoji: '🧸',
      descriptionEn: 'Teddy Bear Fur',
      descriptionUr: 'بھالو کا رنگ',
      cardBgColor: Color(0xFFEFEBE9),
      cardBorderColor: Color(0xFFBCAAA4),
    ),
    PaletteItem(
      nameEn: 'Black',
      nameUr: 'سیاہ',
      hintEn: 'Like a friendly penguin walking in snow!',
      hintUr: 'برف پر چلنے والے پینگوئن کی طرح!',
      iconEmoji: '🐧',
      descriptionEn: 'Night Penguin',
      descriptionUr: 'رات کی رنگت',
      cardBgColor: Color(0xFFECEFF1),
      cardBorderColor: Color(0xFFB0BEC5),
    ),
    PaletteItem(
      nameEn: 'White',
      nameUr: 'سفید',
      hintEn: 'Soft and puffy like a summer cloud!',
      hintUr: 'آسمان پر اڑتے نرم بادل کی طرح!',
      iconEmoji: '☁️',
      descriptionEn: 'Fluffy Cloud',
      descriptionUr: 'نرم بادل',
      cardBgColor: Color(0xFFFAFAFA),
      cardBorderColor: Color(0xFFE0E0E0),
    ),
    PaletteItem(
      nameEn: 'Gray',
      nameUr: 'سرمئی',
      hintEn: 'Strong and kind like a gentle elephant!',
      hintUr: 'طاقتور اور پیارے ہاتھی کی طرح!',
      iconEmoji: '🐘',
      descriptionEn: 'Kind Elephant',
      descriptionUr: 'ہاتھی کی رنگت',
      cardBgColor: Color(0xFFECEFF1),
      cardBorderColor: Color(0xFFB0BEC5),
    ),
    PaletteItem(
      nameEn: 'Gold',
      nameUr: 'سنہرا',
      hintEn: 'Gleaming bright like a champion trophy!',
      hintUr: 'جیتے ہوئے شاندار ٹرافی کی طرح!',
      iconEmoji: '🏆',
      descriptionEn: 'Shining Trophy',
      descriptionUr: 'چمکتی ٹرافی',
      cardBgColor: Color(0xFFFFF8E1),
      cardBorderColor: Color(0xFFFFE082),
    ),
  ];

  final List<PaletteItem> kgShapes = const [
    PaletteItem(
      nameEn: 'Oval',
      nameUr: 'بیضوی',
      hintEn: 'Curved and stretched like a bird egg!',
      hintUr: 'انڈے کی طرح گول اور لمبا!',
      iconEmoji: '🥚',
      descriptionEn: 'Egg Shape',
      descriptionUr: 'انڈے کی شکل',
      cardBgColor: Color(0xFFE1F5FE),
      cardBorderColor: Color(0xFF81D4FA),
    ),
    PaletteItem(
      nameEn: 'Diamond',
      nameUr: 'ہیرا',
      hintEn: 'Sparkly like a kite high in the sky!',
      hintUr: 'آسمان پر اڑتی پتنگ کی طرح!',
      iconEmoji: '🪁',
      descriptionEn: 'Flying Kite',
      descriptionUr: 'اڑتی پتنگ',
      cardBgColor: Color(0xFFFFF8E1),
      cardBorderColor: Color(0xFFFFE082),
    ),
    PaletteItem(
      nameEn: 'Pentagon',
      nameUr: 'مخمس',
      hintEn: 'Five strong sides like a playhouse roof!',
      hintUr: 'پنج گوشہ - ۵ مضبوط کونوں والی شکل!',
      iconEmoji: '⬟',
      descriptionEn: '5 Equal Sides',
      descriptionUr: '۵ برابر کونے',
      cardBgColor: Color(0xFFE8F5E9),
      cardBorderColor: Color(0xFFA5D6A7),
    ),
    PaletteItem(
      nameEn: 'Hexagon',
      nameUr: 'مسدس',
      hintEn: 'Six sides like sweet honey in a beehive!',
      hintUr: 'شہد کے چھتے کے ۶ کونے!',
      iconEmoji: '⬢',
      descriptionEn: '6 Honey Sides',
      descriptionUr: '۶ کونے',
      cardBgColor: Color(0xFFFFF3E0),
      cardBorderColor: Color(0xFFFFCC80),
    ),
    PaletteItem(
      nameEn: 'Crescent',
      nameUr: 'ہلال',
      hintEn: 'Curved in the night sky like the young moon!',
      hintUr: 'آسمان پر چمکتا نیا چاند!',
      iconEmoji: '🌙',
      descriptionEn: 'Moon Silhouette',
      descriptionUr: 'چاند کی شکل',
      cardBgColor: Color(0xFFE1F5FE),
      cardBorderColor: Color(0xFF81D4FA),
    ),
    PaletteItem(
      nameEn: 'Cross',
      nameUr: 'جمع',
      hintEn: 'Plus shape for helpers and first-aid kits!',
      hintUr: 'مددگار فرسٹ ایڈ باکس کا نشان!',
      iconEmoji: '➕',
      descriptionEn: 'Helper Plus',
      descriptionUr: 'جمع کا نشان',
      cardBgColor: Color(0xFFFFEBE9),
      cardBorderColor: Color(0xFFFFB4AB),
    ),
  ];

  List<PaletteItem> get _activeColors => isKindergartenMode
      ? [...kgColors, ..._adminKgColors]
      : [...pgColors, ..._adminPgColors];

  List<PaletteItem> get _activeShapes => isKindergartenMode
      ? [...kgShapes, ..._adminKgShapes]
      : [...pgShapes, ..._adminPgShapes];

  @override
  void initState() {
    super.initState();
    childAllowedGroup = _resolveShapesAgeGroup(
      childAge: widget.childAge,
      childClass: widget.childClass,
      initialAgeGroup: widget.initialAgeGroup,
    );
    isKindergartenMode = childAllowedGroup == 'kg';
    AdminContentScan.instance.syncRevision.addListener(_onSyncRevisionChanged);
    _initTts();
    _loadInitialStars();
    _syncAdminContent();
  }

  void _onSyncRevisionChanged() {
    if (!mounted) return;
    _syncAdminContent();
  }

  Future<void> _syncAdminContent() async {
    try {
      final syncService = AdminContentScan.instance;
      final pgAll = await _safeFetchAllAge(syncService, '3-4');
      final kgAll = await _safeFetchAllAge(syncService, '4-5');

      final pgColorRaw = await _safeFetchSub(syncService, '3-4', 'colors');
      final pgShapeRaw = await _safeFetchSub(syncService, '3-4', 'shapes');
      final pgQuizRaw = await _safeFetchSub(syncService, '3-4', 'quiz');
      final kgColorRaw = await _safeFetchSub(syncService, '4-5', 'colors');
      final kgShapeRaw = await _safeFetchSub(syncService, '4-5', 'shapes');
      final kgMonsterRaw = await _safeFetchSub(syncService, '4-5', 'monster');

      final pgLessons = pgAll.where((e) => _resolveBucketFromAny(e) != 'quiz').toList();
final pgColorSource = _filterByBucket(pgColorRaw.isNotEmpty ? pgColorRaw : pgLessons, 'colors');
final pgShapeSource = _filterByBucket(pgShapeRaw.isNotEmpty ? pgShapeRaw : pgLessons, 'shapes');
final pgQuizSource = pgQuizRaw.where((e) => _resolveBucketFromAny(e) == 'quiz').toList();

final kgLessons = kgAll.where((e) => _resolveBucketFromAny(e) != 'quiz').toList();
final kgColorSource = _filterByBucket(kgColorRaw.isNotEmpty ? kgColorRaw : kgLessons, 'colors');
final kgShapeSource = _filterByBucket(kgShapeRaw.isNotEmpty ? kgShapeRaw : kgLessons, 'shapes');
final kgMonsterSource = kgMonsterRaw.where((e) => _resolveBucketFromAny(e) == 'quiz').toList();

      if (!mounted) return;
      setState(() {
        _adminPgColors = _parsePalette(
          pgColorSource,
          expectedAgeGroup: 'pg',
          isShape: false,
          strictSubModule: pgColorRaw.isNotEmpty,
        );
        _adminPgShapes = _parsePalette(
          pgShapeSource,
          expectedAgeGroup: 'pg',
          isShape: true,
          strictSubModule: pgShapeRaw.isNotEmpty,
        );
        _adminPgQuizRounds = _parseQuizRounds(pgQuizSource, 'pg');
        _adminKgColors = _parsePalette(
          kgColorSource,
          expectedAgeGroup: 'kg',
          isShape: false,
          strictSubModule: kgColorRaw.isNotEmpty,
        );
        _adminKgShapes = _parsePalette(
          kgShapeSource,
          expectedAgeGroup: 'kg',
          isShape: true,
          strictSubModule: kgShapeRaw.isNotEmpty,
        );
        _adminKgMonsterQuests = _parseMonsterQuests(kgMonsterSource, 'kg');
      });
    } catch (e) {
      debugPrint('Shapes/Colors admin sync error: $e');
    }
  }
  String _resolveBucket(Map<String, dynamic> raw) {
  final type = (raw['itemType'] ?? raw['type'] ?? '').toString().toLowerCase().trim();
  final sub = (raw['subModule'] ?? raw['sub_module'] ?? '').toString().toLowerCase().trim();
  final id = (raw['id'] ?? '').toString().toLowerCase().trim();

  if (type == 'quiz' || sub == 'quiz' || sub.contains('monster')) return 'quiz';
  if (sub.contains('shape') || id.contains('_shape_')) return 'shapes';
  return 'colors';
}

String _resolveBucketFromAny(dynamic item) {
  final raw = _toAdminItemMap(item);
  if (raw == null) return 'colors';
  return _resolveBucket(raw);
}

List<dynamic> _filterByBucket(List<dynamic> items, String targetBucket) {
  return items.where((e) => _resolveBucketFromAny(e) == targetBucket).toList();
}
bool _isQuizEntry(Map<String, dynamic> raw) {
    final type = (raw['itemType'] ?? raw['type'] ?? '')
        .toString()
        .toLowerCase()
        .trim();
    final sub = (raw['subModule'] ?? raw['sub_module'] ?? '')
        .toString()
        .toLowerCase()
        .trim();
    return type == 'quiz' || sub == 'quiz';
  }

  List<dynamic> _onlyLessons(List<dynamic> items) {
    return items.where((e) {
      final raw = _toAdminItemMap(e);
      if (raw == null) return false;
      return !_isQuizEntry(raw);
    }).toList();
  }
  Future<List<dynamic>> _safeFetchAllAge(
    AdminContentScan syncService,
    String ageGroup,
  ) async {
    try {
      return await syncService.fetchFilteredQuizItems(
        moduleId: 'shapes_colors',
        ageGroup: ageGroup,
      );
    } catch (_) {}
    return const [];
  }

  Future<List<dynamic>> _safeFetchSub(
    AdminContentScan syncService,
    String ageGroup,
    String subModule,
  ) async {
    try {
      return await syncService.fetchFilteredQuizItems(
        moduleId: 'shapes_colors',
        ageGroup: ageGroup,
        subModule: subModule,
      );
    } catch (_) {}
    return const [];
  }

  List<PaletteItem> _parsePalette(
    List<dynamic> rawItems, {
    required String expectedAgeGroup,
    required bool isShape,
    required bool strictSubModule,
  }) {
    final items = <PaletteItem>[];
    final seen = <String>{};

    for (final entry in rawItems) {
      final raw = _toAdminItemMap(entry);
      if (raw == null) continue;
      if (!_matchesAgeGroupTag(raw['ageGroup'], expectedAgeGroup)) continue;

      final sub = (raw['subModule'] ?? '').toString().toLowerCase().trim();
      final itemType = (raw['itemType'] ?? '').toString().toLowerCase().trim();
      final isMainTag = sub == 'shapes_colors_main' || sub == 'main';

      if (!strictSubModule && itemType == 'quiz' && !isMainTag) continue;
      final bucket = _resolveBucket(raw);
if (bucket == 'quiz') continue;
if (strictSubModule) {
  final expectedBucket = isShape ? 'shapes' : 'colors';
  if (bucket != expectedBucket) continue;
}

      final titleEn = (raw['titleEn'] ?? '').toString().trim();
      final titleUr = (raw['titleUr'] ?? '').toString().trim();
      final qEn = (raw['questionEn'] ?? '').toString().trim();
      final qUr = (raw['questionUr'] ?? '').toString().trim();
      final correct = (raw['correctAnswer'] ?? '').toString().trim();

      final text = '$titleEn $qEn $correct'.toLowerCase();
      final looksLikeShape = sub.contains('shape') ||
          text.contains('circle') ||
          text.contains('square') ||
          text.contains('triangle') ||
          text.contains('star') ||
          text.contains('rectangle') ||
          text.contains('heart') ||
          text.contains('oval') ||
          text.contains('diamond') ||
          text.contains('pentagon') ||
          text.contains('hexagon') ||
          text.contains('crescent') ||
          text.contains('cross') ||
          text.contains('octagon');

      if (!strictSubModule && !isMainTag && sub.isNotEmpty) {
        if (isShape != looksLikeShape) continue;
      }

      final nameEn = (raw['nameEn'] ??
              (correct.isNotEmpty
                  ? correct
                  : (titleEn.contains('—')
                      ? titleEn.split('—').first.trim()
                      : (qEn.contains('—')
                          ? qEn.split('—').first.trim()
                          : (titleEn.isNotEmpty ? titleEn : qEn)))))
          .toString()
          .trim();
      final nameUr = (raw['nameUr'] ??
              (titleUr.contains('—')
                  ? titleUr.split('—').first.trim()
                  : (qUr.contains('—')
                      ? qUr.split('—').first.trim()
                      : (titleUr.isNotEmpty ? titleUr : qUr))))
          .toString()
          .trim();

      if (nameEn.isEmpty && nameUr.isEmpty) continue;
      final dedupeKey = (nameEn.isNotEmpty ? nameEn : nameUr).toLowerCase();
      if (!seen.add(dedupeKey)) continue;

      final emojiFromField =
          (raw['emoji'] ?? raw['imagePath'] ?? '').toString().trim();
      final emoji =
          emojiFromField.isNotEmpty ? emojiFromField : (isShape ? '🔷' : '🎨');

      items.add(
        PaletteItem(
          nameEn: nameEn.isEmpty ? nameUr : nameEn,
          nameUr: nameUr.isEmpty ? nameEn : nameUr,
          hintEn: (raw['hintEn'] ?? (qEn.isNotEmpty ? qEn : 'Admin synced item'))
              .toString(),
          hintUr: (raw['hintUr'] ?? (qUr.isNotEmpty ? qUr : 'نیا آئٹم'))
              .toString(),
          iconEmoji: emoji,
          descriptionEn: (raw['descriptionEn'] ??
                  (titleEn.contains('—')
                      ? titleEn.split('—').last.trim()
                      : (qEn.contains('—')
                          ? qEn.split('—').last.trim()
                          : (isShape ? 'Shape Item' : 'Color Item'))))
              .toString(),
          descriptionUr: (raw['descriptionUr'] ??
                  (titleUr.contains('—')
                      ? titleUr.split('—').last.trim()
                      : (qUr.contains('—')
                          ? qUr.split('—').last.trim()
                          : (isShape ? 'نئی شکل' : 'نیا رنگ'))))
              .toString(),
          cardBgColor: const Color(0xFFFFF8E1),
          cardBorderColor: const Color(0xFFFFE082),
        ),
      );
    }
    return items;
  }

  List<ChallengeQuestion> _parseQuizRounds(
    List<dynamic> rawItems,
    String expectedAgeGroup,
  ) {
    final rounds = <ChallengeQuestion>[];
    for (final entry in rawItems) {
      final raw = _toAdminItemMap(entry);
      if (raw == null) continue;
      if (!_matchesAgeGroupTag(raw['ageGroup'], expectedAgeGroup)) continue;

      final itemType = (raw['itemType'] ?? '').toString().toLowerCase().trim();
      final sub = (raw['subModule'] ?? '').toString().toLowerCase().trim();
      if (itemType == 'quiz' || sub == 'quiz') continue;

      final qEn = (raw['questionEn'] ?? raw['titleEn'] ?? '').toString().trim();
      final qUr = (raw['questionUr'] ?? raw['titleUr'] ?? qEn).toString().trim();
      final correct = (raw['correctAnswer'] ?? qEn).toString().trim();
      if (qEn.isEmpty && correct.isEmpty) continue;

      final rawOpts = raw['options'];
      final List<String> opts = rawOpts is List
          ? rawOpts
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : const [];

      final optLabels = opts.length >= 3
          ? opts.take(3).toList()
          : [
              correct.isNotEmpty ? correct : 'Match Item',
              'Blue Square',
              'Red Circle',
            ];

      final correctIdx = math.max(
        0,
        optLabels.indexWhere((o) => o.toLowerCase() == correct.toLowerCase()),
      );

      rounds.add(
        ChallengeQuestion(
          questionEn: qEn.isEmpty ? 'Find $correct' : qEn,
          questionUr: qUr.isEmpty ? '$correct تلاش کریں' : qUr,
          phonics: (raw['phonics'] ?? 'Admin Quiz').toString(),
          targetTitle: correct.isNotEmpty ? correct : optLabels.first,
          targetSub: qUr,
          targetIcon: Icons.star,
          targetColor: const Color(0xFF006689),
          correctOptionIndex: correctIdx,
          options: List.generate(optLabels.length, (i) {
            final label = optLabels[i];
            return OptionCardData(
              shapeLabel: 'SHAPE ${i + 1}',
              nameEn: label,
              nameUr: label,
              icon: i == 0 ? Icons.star : (i == 1 ? Icons.square : Icons.circle),
              color: i == 0
                  ? const Color(0xFF006689)
                  : (i == 1 ? const Color(0xFF006D39) : const Color(0xFFBA1A1A)),
            );
          }),
        ),
      );
    }
    return rounds;
  }

  List<MonsterQuest> _parseMonsterQuests(
    List<dynamic> rawItems,
    String expectedAgeGroup,
  ) {
    final quests = <MonsterQuest>[];
    for (final entry in rawItems) {
      final raw = _toAdminItemMap(entry);
      if (raw == null) continue;
      if (!_matchesAgeGroupTag(raw['ageGroup'], expectedAgeGroup)) continue;

      final sub = (raw['subModule'] ?? '').toString().toLowerCase().trim();
      final itemType = (raw['itemType'] ?? '').toString().toLowerCase().trim();
      if (!sub.contains('monster') && itemType != 'quiz') continue;

      final id = (raw['id'] ?? raw['correctAnswer'] ?? '').toString().trim();
      final nameEn =
          (raw['questionEn'] ?? raw['titleEn'] ?? id).toString().trim();
      final nameUr =
          (raw['questionUr'] ?? raw['titleUr'] ?? nameEn).toString().trim();
      if (id.isEmpty && nameEn.isEmpty) continue;

      final emoji = (raw['emoji'] ?? raw['imagePath'] ?? '⭐').toString().trim();
      quests.add(
        MonsterQuest(
          id: id.isEmpty ? nameEn.toLowerCase().replaceAll(' ', '_') : id,
          nameEn: nameEn.isEmpty ? nameUr : nameEn,
          nameUr: nameUr.isEmpty ? nameEn : nameUr,
          emoji: emoji.isEmpty ? '⭐' : emoji,
          color: const Color(0xFF006689),
        ),
      );
    }
    return quests;
  }

  void _initTts() async {
    try {
      await flutterTts.setSpeechRate(0.45);
      await flutterTts.setVolume(1.0);
      await flutterTts.setPitch(1.1);
    } catch (_) {}
  }

  Future<void> _speakText(String text, bool isUrdu) async {
    try {
      await flutterTts.setLanguage(isUrdu ? "ur-PK" : "en-US");
      await flutterTts.stop();
      await flutterTts.speak(text);
    } catch (_) {}
  }

  Future<void> _loadInitialStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        totalStars = report.totalStars;
      });
    } catch (e) {
      debugPrint("Shapes/colors stars load error: $e");
    }
  }

  Future<void> _recordItemProgress(PaletteItem item, String categoryTag) async {
    if (!_canEarnInCurrentSection) return;

    final String prefix = isKindergartenMode ? 'kg' : 'pg';
    final String itemKey =
        '${prefix}_${categoryTag}_${item.nameEn.toLowerCase()}';
    if (_exploredItemKeys.contains(itemKey)) return;

    _exploredItemKeys.add(itemKey);

    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      final int totalLessons = _activeColors.length + _activeShapes.length;
      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'shapes_colors_$itemKey',
        subjectKey: 'shapes_and_colors',
        starsEarned: 1,
        completedLessons: _exploredItemKeys.length,
        totalLessons: totalLessons > 0 ? totalLessons : 1,
        minutesSpent: 1,
      );
      await _loadInitialStars();
    } catch (e) {
      debugPrint("Shapes/colors progress save error: $e");
    }
  }

  void _switchAgeGroup(bool toKindergarten) {
    if (isKindergartenMode == toKindergarten) return;
    setState(() {
      isKindergartenMode = toKindergarten;
    });
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onSyncRevisionChanged);
    flutterTts.stop();
    super.dispose();
  }

  void _announceItem(PaletteItem item, String categoryTag) {
    String speechText = isUrduLanguage
        ? "${item.nameUr}. ${item.hintUr}"
        : "${item.nameEn}. ${item.hintEn}";
    _speakText(speechText, isUrduLanguage);
    _recordItemProgress(item, categoryTag);
  }

  Future<void> _openQuizScreen() async {
    if (isKindergartenMode) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FeedTheMonsterScreen(
            childId: widget.childId,
            childAge: widget.childAge,
            childClass: widget.childClass,
            canEarnStars: _canEarnInCurrentSection,
            extraQuests: _adminKgMonsterQuests,
          ),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MatchChallengeScreen(
            childId: widget.childId,
            childAge: widget.childAge,
            childClass: widget.childClass,
            canEarnStars: _canEarnInCurrentSection,
            extraRounds: _adminPgQuizRounds,
          ),
        ),
      );
    }
    _loadInitialStars();
  }

  Widget _buildAgeSwitcherBar() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFEAE8E2),
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _switchAgeGroup(false),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color: !isKindergartenMode
                      ? const Color(0xFFC2E8FF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🧸', style: TextStyle(fontSize: 15)),
                      const SizedBox(width: 5),
                      Text(
                        isUrduLanguage
                            ? 'پلے گروپ (3-4)'
                            : 'Play Group (3-4)',
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: !isKindergartenMode
                              ? const Color(0xFF006689)
                              : const Color(0xFF6E7980),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _switchAgeGroup(true),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color: isKindergartenMode
                      ? const Color(0xFF73FDA3).withOpacity(0.55)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🎒', style: TextStyle(fontSize: 15)),
                      const SizedBox(width: 5),
                      Text(
                        isUrduLanguage
                            ? 'کنڈرگارٹن (4-5)'
                            : 'Kindergarten (4-5)',
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isKindergartenMode
                              ? const Color(0xFF006D39)
                              : const Color(0xFF6E7980),
                        ),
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

  @override
  Widget build(BuildContext context) {
    final activeColors = _activeColors;
    final activeShapes = _activeShapes;
    final kgQuestTotal = 6 + _adminKgMonsterQuests.length;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Scaffold(
            backgroundColor: const Color(0xFFFBF9F3),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(76),
              child: AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.92),
                elevation: 0,
                flexibleSpace: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFFEAE8E2),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.black,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isUrduLanguage
                                  ? 'اشکال اور رنگ → 🎨'
                                  : 'Shapes & Colors → 🎨',
                              style: const TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDDB6),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFFFFB958),
                                offset: Offset(0, 2),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 13)),
                              const SizedBox(width: 3),
                              Text(
                                '$totalStars',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF2A1800),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => setState(
                            () => isUrduLanguage = !isUrduLanguage,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0EEE8),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFE4E2DD),
                                  offset: Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ENG',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: !isUrduLanguage
                                        ? const Color(0xFF006689)
                                        : const Color(0xFF6E7980),
                                  ),
                                ),
                                const Text(
                                  ' | ',
                                  style: TextStyle(
                                    color: Color(0xFFBDC8D0),
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  'اردو',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isUrduLanguage
                                        ? const Color(0xFF006689)
                                        : const Color(0xFF6E7980),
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
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAgeSwitcherBar(),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isKindergartenMode
                            ? (isUrduLanguage
                                ? '🎨 جدید رنگ'
                                : '🎨 Advanced Colors')
                            : (isUrduLanguage
                                ? '🌈 بنیادی رنگ'
                                : '🌈 Rainbow Colors'),
                        style: const TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF006689),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFDDB6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          isUrduLanguage
                              ? '${activeColors.length} رنگ'
                              : '${activeColors.length} Colors',
                          style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF845400),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.25,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: activeColors.length,
                    itemBuilder: (context, index) {
                      final item = activeColors[index];
                      return InkWell(
                        onTap: () => _announceItem(item, 'color'),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: item.cardBgColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: item.cardBorderColor,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: item.cardBorderColor.withOpacity(0.4),
                                offset: const Offset(0, 4),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.06),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      item.iconEmoji,
                                      style: const TextStyle(fontSize: 30),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.volume_up,
                                      size: 16,
                                      color: Color(0xFF006689),
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.nameEn,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1B1C19),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item.nameUr,
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF006689),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    isUrduLanguage
                                        ? item.descriptionUr
                                        : item.descriptionEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Nunito Sans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF5E6870),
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
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isKindergartenMode
                            ? (isUrduLanguage
                                ? '🔷 جدید اشکال'
                                : '🔷 Advanced Shapes')
                            : (isUrduLanguage
                                ? '🔺 آسان اشکال'
                                : '🔺 Easy Shapes'),
                        style: const TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF006689),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF73FDA3).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          isUrduLanguage
                              ? '${activeShapes.length} اشکال'
                              : '${activeShapes.length} Shapes',
                          style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF004422),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.25,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: activeShapes.length,
                    itemBuilder: (context, index) {
                      final item = activeShapes[index];
                      return InkWell(
                        onTap: () => _announceItem(item, 'shape'),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: item.cardBgColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: item.cardBorderColor,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: item.cardBorderColor.withOpacity(0.4),
                                offset: const Offset(0, 4),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.06),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      item.iconEmoji,
                                      style: const TextStyle(fontSize: 30),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.volume_up,
                                      size: 16,
                                      color: Color(0xFF006689),
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.nameEn,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1B1C19),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item.nameUr,
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF006689),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    isUrduLanguage
                                        ? item.descriptionUr
                                        : item.descriptionEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Nunito Sans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF5E6870),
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
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: _openQuizScreen,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFEAE8E2),
                            offset: Offset(0, 6),
                            blurRadius: 0,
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
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isKindergartenMode
                                      ? const Color(0xFF73FDA3).withOpacity(0.5)
                                      : const Color(0xFFC2E8FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isKindergartenMode
                                      ? 'Puzzle Builder • $kgQuestTotal Quests'
                                      : 'Mini-Game • ${5 + _adminPgQuizRounds.length} Rounds',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isKindergartenMode
                                        ? const Color(0xFF004422)
                                        : const Color(0xFF003F57),
                                  ),
                                ),
                              ),
                              Text(
                                isKindergartenMode
                                    ? '⭐ +5 Stars'
                                    : '⭐ +3 Stars',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF845400),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isKindergartenMode
                                ? (isUrduLanguage
                                    ? '🧩 فیڈ دی مانسٹر کوئز!'
                                    : '🧩 Feed The Monster Quiz!')
                                : (isUrduLanguage
                                    ? '🎯 رنگ اور شکل تلاش کوئز!'
                                    : '🎯 Color & Shape Match Quiz!'),
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B1C19),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isKindergartenMode
                                ? (isUrduLanguage
                                    ? 'گرامبل کو صحیح شکل کھلائیں اور ستارے حاصل کریں!'
                                    : 'Feed Grumble the right shape and earn shiny stars!')
                                : (isUrduLanguage
                                    ? 'درست رنگ یا شکل کو منتخب کریں!'
                                    : 'Tap the matching color or shape card!'),
                            style: const TextStyle(
                              fontFamily: 'Nunito Sans',
                              fontSize: 12,
                              color: Color(0xFF3E484F),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F3EE),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: isKindergartenMode
                                ? Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: const [
                                      Text(
                                        '⬟',
                                        style: TextStyle(
                                          fontSize: 22,
                                          color: Color(0xFF6E7980),
                                        ),
                                      ),
                                      Text('🔷', style: TextStyle(fontSize: 26)),
                                      Text(
                                        '🌙',
                                        style: TextStyle(
                                          fontSize: 22,
                                          color: Color(0xFF6E7980),
                                        ),
                                      ),
                                      Text(
                                        '⬢',
                                        style: TextStyle(
                                          fontSize: 22,
                                          color: Color(0xFF006D39),
                                        ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: const [
                                      Text('🔴', style: TextStyle(fontSize: 22)),
                                      Text('⭐', style: TextStyle(fontSize: 28)),
                                      Text('🟦', style: TextStyle(fontSize: 22)),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isKindergartenMode
                                    ? const Color(0xFF006D39)
                                    : const Color(0xFFFFAA1D),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _openQuizScreen,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isKindergartenMode
                                        ? (isUrduLanguage
                                            ? 'مانسٹر کوئز شروع کریں'
                                            : 'START MONSTER QUIZ')
                                        : (isUrduLanguage
                                            ? 'میچ کوئز شروع کریں'
                                            : 'START MATCH QUIZ'),
                                    style: TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isKindergartenMode
                                          ? Colors.white
                                          : const Color(0xFF6A4300),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    isKindergartenMode
                                        ? Icons.extension
                                        : Icons.arrow_forward,
                                    color: isKindergartenMode
                                        ? Colors.white
                                        : const Color(0xFF6A4300),
                                    size: 18,
                                  ),
                                ],
                              ),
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
      ),
    );
  }
}

class ChallengeQuestion {
  final String questionEn;
  final String questionUr;
  final String phonics;
  final String targetTitle;
  final String targetSub;
  final IconData targetIcon;
  final Color targetColor;
  final int correctOptionIndex;
  final List<OptionCardData> options;

  const ChallengeQuestion({
    required this.questionEn,
    required this.questionUr,
    required this.phonics,
    required this.targetTitle,
    required this.targetSub,
    required this.targetIcon,
    required this.targetColor,
    required this.correctOptionIndex,
    required this.options,
  });
}

class OptionCardData {
  final String shapeLabel;
  final String nameEn;
  final String nameUr;
  final IconData icon;
  final Color color;

  const OptionCardData({
    required this.shapeLabel,
    required this.nameEn,
    required this.nameUr,
    required this.icon,
    required this.color,
  });
}

class MatchChallengeScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;
  final bool? canEarnStars;
  final List<ChallengeQuestion>? extraRounds;

  const MatchChallengeScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
    this.canEarnStars,
    this.extraRounds,
  }) : super(key: key);

  @override
  State<MatchChallengeScreen> createState() => _MatchChallengeScreenState();
}

class _MatchChallengeScreenState extends State<MatchChallengeScreen> {
  final FlutterTts flutterTts = FlutterTts();
  int totalStars = 0;
  int currentRound = 1;
  int? selectedOptionIndex;
  bool isCorrectSelected = false;
  bool isUrduLanguage = false;
  late bool _canEarnStars;
  final Set<int> _awardedRounds = <int>{};

  final List<ChallengeQuestion> _baseRounds = [
    ChallengeQuestion(
      questionEn: "Where is the Red Circle? 🔴",
      questionUr: "سرخ دائرہ کہاں ہے؟ 🔴",
      phonics: "Phonics: /r/ /r/",
      targetTitle: "Red Circle",
      targetSub: "سرخ دائرہ",
      targetIcon: Icons.circle,
      targetColor: const Color(0xFFBA1A1A),
      correctOptionIndex: 0,
      options: [
        OptionCardData(
          shapeLabel: "SHAPE 1",
          nameEn: "Red Circle",
          nameUr: "سرخ دائرہ",
          icon: Icons.circle,
          color: const Color(0xFFBA1A1A),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 2",
          nameEn: "Blue Square",
          nameUr: "نیلا مربع",
          icon: Icons.square,
          color: const Color(0xFF006689),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 3",
          nameEn: "Yellow Star",
          nameUr: "پیلا ستارہ",
          icon: Icons.star,
          color: const Color(0xFFFFAA1D),
        ),
      ],
    ),
    ChallengeQuestion(
      questionEn: "Where is the Blue Square? 🟦",
      questionUr: "نیلا مربع کہاں ہے؟ 🟦",
      phonics: "Phonics: /b/ /b/",
      targetTitle: "Blue Square",
      targetSub: "نیلا مربع",
      targetIcon: Icons.square,
      targetColor: const Color(0xFF006689),
      correctOptionIndex: 1,
      options: [
        OptionCardData(
          shapeLabel: "SHAPE 1",
          nameEn: "Green Triangle",
          nameUr: "سبز مثلث",
          icon: Icons.change_history,
          color: const Color(0xFF006D39),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 2",
          nameEn: "Blue Square",
          nameUr: "نیلا مربع",
          icon: Icons.square,
          color: const Color(0xFF006689),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 3",
          nameEn: "Red Circle",
          nameUr: "سرخ دائرہ",
          icon: Icons.circle,
          color: const Color(0xFFBA1A1A),
        ),
      ],
    ),
    ChallengeQuestion(
      questionEn: "Where is the Yellow Star? ⭐",
      questionUr: "پیلا ستارہ کہاں ہے؟ ⭐",
      phonics: "Phonics: /y/ /y/",
      targetTitle: "Yellow Star",
      targetSub: "پیلا ستارہ",
      targetIcon: Icons.star,
      targetColor: const Color(0xFFFFAA1D),
      correctOptionIndex: 1,
      options: [
        OptionCardData(
          shapeLabel: "SHAPE 1",
          nameEn: "Red Circle",
          nameUr: "سرخ دائرہ",
          icon: Icons.circle,
          color: const Color(0xFFBA1A1A),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 2",
          nameEn: "Yellow Star",
          nameUr: "پیلا ستارہ",
          icon: Icons.star,
          color: const Color(0xFFFFAA1D),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 3",
          nameEn: "Blue Square",
          nameUr: "نیلا مربع",
          icon: Icons.square,
          color: const Color(0xFF006689),
        ),
      ],
    ),
    ChallengeQuestion(
      questionEn: "Where is the Green Triangle? 🔺",
      questionUr: "سبز مثلث کہاں ہے؟ 🔺",
      phonics: "Phonics: /g/ /g/",
      targetTitle: "Green Triangle",
      targetSub: "سبز مثلث",
      targetIcon: Icons.change_history,
      targetColor: const Color(0xFF006D39),
      correctOptionIndex: 2,
      options: [
        OptionCardData(
          shapeLabel: "SHAPE 1",
          nameEn: "Yellow Star",
          nameUr: "پیلا ستارہ",
          icon: Icons.star,
          color: const Color(0xFFFFAA1D),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 2",
          nameEn: "Red Circle",
          nameUr: "سرخ دائرہ",
          icon: Icons.circle,
          color: const Color(0xFFBA1A1A),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 3",
          nameEn: "Green Triangle",
          nameUr: "سبز مثلث",
          icon: Icons.change_history,
          color: const Color(0xFF006D39),
        ),
      ],
    ),
    ChallengeQuestion(
      questionEn: "Where is the Pink Heart? 💖",
      questionUr: "گلابی دل کہاں ہے؟ 💖",
      phonics: "Phonics: /p/ /p/",
      targetTitle: "Pink Heart",
      targetSub: "گلابی دل",
      targetIcon: Icons.favorite,
      targetColor: const Color(0xFFD81B60),
      correctOptionIndex: 0,
      options: [
        OptionCardData(
          shapeLabel: "SHAPE 1",
          nameEn: "Pink Heart",
          nameUr: "گلابی دل",
          icon: Icons.favorite,
          color: const Color(0xFFD81B60),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 2",
          nameEn: "Blue Square",
          nameUr: "نیلا مربع",
          icon: Icons.square,
          color: const Color(0xFF006689),
        ),
        OptionCardData(
          shapeLabel: "SHAPE 3",
          nameEn: "Green Triangle",
          nameUr: "سبز مثلث",
          icon: Icons.change_history,
          color: const Color(0xFF006D39),
        ),
      ],
    ),
  ];

  List<ChallengeQuestion> get roundsData => [
        ..._baseRounds,
        if (widget.extraRounds != null) ...widget.extraRounds!,
      ];

  @override
  void initState() {
    super.initState();
    _canEarnStars = widget.canEarnStars ??
        (_resolveShapesAgeGroup(
              childAge: widget.childAge,
              childClass: widget.childClass,
            ) ==
            'pg');
    _initTts();
    _loadInitialStars();
  }

  void _initTts() async {
    try {
      await flutterTts.setSpeechRate(0.45);
      await flutterTts.setVolume(1.0);
      await flutterTts.setPitch(1.1);
    } catch (_) {}
  }

  Future<void> _speakText(String text, bool isUrdu) async {
    try {
      await flutterTts.setLanguage(isUrdu ? "ur-PK" : "en-US");
      await flutterTts.stop();
      await flutterTts.speak(text);
    } catch (_) {}
  }

  Future<void> _loadInitialStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        totalStars = report.totalStars;
      });
    } catch (e) {
      debugPrint("MatchChallenge stars load error: $e");
    }
  }

  Future<void> _saveChallengeStars(int roundNumber) async {
    if (!_canEarnStars) return;
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'shapes_match_pg_r$roundNumber',
        subjectKey: 'shapes_and_colors',
        starsEarned: 3,
        completedLessons: _awardedRounds.length,
        totalLessons: roundsData.length,
        minutesSpent: 1,
      );
      await _loadInitialStars();
    } catch (e) {
      debugPrint("MatchChallenge progress save error: $e");
    }
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  void _speakQuestion() {
    ChallengeQuestion q = roundsData[currentRound - 1];
    _speakText(isUrduLanguage ? q.questionUr : q.questionEn, isUrduLanguage);
  }

  void _handleCardTap(int index) {
    ChallengeQuestion q = roundsData[currentRound - 1];
    bool isCorrect = (index == q.correctOptionIndex);
    bool shouldAward =
        isCorrect && _canEarnStars && !_awardedRounds.contains(currentRound);

    setState(() {
      selectedOptionIndex = index;
      isCorrectSelected = isCorrect;
      if (shouldAward) {
        _awardedRounds.add(currentRound);
      }
    });

    if (isCorrect) {
      if (shouldAward) {
        _saveChallengeStars(currentRound);
      }
      _speakText(
        isUrduLanguage
            ? "شاباش! آپ نے درست جواب دیا!"
            : "Woohoo! You found the correct shape!",
        isUrduLanguage,
      );
    } else {
      _speakText(
        isUrduLanguage
            ? "دوبارہ کوشش کریں!"
            : "Try again, little explorer!",
        isUrduLanguage,
      );
    }
  }

  void _nextQuestion() {
    setState(() {
      currentRound = currentRound < roundsData.length ? currentRound + 1 : 1;
      selectedOptionIndex = null;
      isCorrectSelected = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ChallengeQuestion q = roundsData[currentRound - 1];

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Scaffold(
            backgroundColor: const Color(0xFFFBF9F3),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(80),
              child: AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.85),
                elevation: 0,
                flexibleSpace: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFFEAE8E2),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.black,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isUrduLanguage
                                  ? 'کلر اینڈ شیپ میچ → 🎯'
                                  : 'Color & Shape Match → 🎯',
                              style: const TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDDB6),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFFFFB958),
                                offset: Offset(0, 2),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 13)),
                              const SizedBox(width: 3),
                              Text(
                                '$totalStars',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF2A1800),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => setState(
                            () => isUrduLanguage = !isUrduLanguage,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0EEE8),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFE4E2DD),
                                  offset: Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ENG',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: !isUrduLanguage
                                        ? const Color(0xFF006689)
                                        : const Color(0xFF6E7980),
                                  ),
                                ),
                                const Text(
                                  ' | ',
                                  style: TextStyle(
                                    color: Color(0xFFBDC8D0),
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  'اردو',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isUrduLanguage
                                        ? const Color(0xFF006689)
                                        : const Color(0xFF6E7980),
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
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFDDB6),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFFFB958),
                            offset: Offset(0, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🧸', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Text(
                            isUrduLanguage
                                ? 'پلے گروپ (3-4) • زیرو ٹائمرز'
                                : 'Play Group (3-4) • Zero Timers',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2A1800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFEAE8E2),
                          offset: Offset(0, 6),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFC2E8FF),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$currentRound',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF006689),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isUrduLanguage
                                      ? 'راؤنڈ $currentRound از ${roundsData.length}'
                                      : 'Round $currentRound of ${roundsData.length}',
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B1C19),
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              '🎨 Color & Shape Hunt',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6E7980),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          height: 14,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EEE8),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: currentRound / roundsData.length,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF24BC6B),
                                    Color(0xFFFFAA1D),
                                    Color(0xFFFFB958),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _speakQuestion,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC2E8FF).withOpacity(0.4),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFC2E8FF),
                            offset: Offset(0, 6),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFFEAE8E2),
                                      offset: Offset(0, 4),
                                      blurRadius: 0,
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  '🎨',
                                  style: TextStyle(fontSize: 32),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Question:',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF006689),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF0EEE8),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            q.phonics,
                                            style: const TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF3E484F),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isUrduLanguage
                                          ? q.questionUr
                                          : q.questionEn,
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1B1C19),
                                      ),
                                    ),
                                    Text(
                                      isUrduLanguage
                                          ? 'اسے چھوئیں!'
                                          : 'Tap it to check!',
                                      style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF845400),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Tap shape to check your answer!',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF3E484F),
                                ),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF006689),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: _speakQuestion,
                                icon: const Icon(
                                  Icons.volume_up,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  'TAP TO HEAR',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    children: List.generate(q.options.length, (index) {
                      final opt = q.options[index];
                      final isSelected = selectedOptionIndex == index;
                      final isTarget = index == q.correctOptionIndex;

                      return InkWell(
                        onTap: () => _handleCardTap(index),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: (isSelected && isTarget)
                                ? Border.all(
                                    color: const Color(0xFFFFAA1D),
                                    width: 2,
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: (isSelected && isTarget)
                                    ? const Color(0xFFFFAA1D)
                                    : const Color(0xFFEAE8E2),
                                offset: const Offset(0, 6),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 66,
                                    height: 66,
                                    decoration: BoxDecoration(
                                      color: opt.color.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    alignment: Alignment.center,
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: opt.color,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        opt.icon,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            (isTarget && isSelected)
                                                ? 'TARGET MATCH • '
                                                : '${opt.shapeLabel} • ',
                                            style: TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: (isTarget && isSelected)
                                                  ? const Color(0xFF845400)
                                                  : opt.color,
                                            ),
                                          ),
                                          if (isTarget && isSelected)
                                            const Icon(
                                              Icons.stars,
                                              size: 14,
                                              color: Color(0xFFFFAA1D),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        opt.nameEn,
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1B1C19),
                                        ),
                                      ),
                                      Text(
                                        isUrduLanguage ? opt.nameUr : opt.nameEn,
                                        style: TextStyle(
                                          fontFamily: 'Nunito Sans',
                                          fontSize: 13,
                                          fontWeight: (isTarget && isSelected)
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: (isTarget && isSelected)
                                              ? const Color(0xFF845400)
                                              : const Color(0xFF3E484F),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Icon(
                                (isTarget && isSelected)
                                    ? Icons.star
                                    : Icons.touch_app,
                                color: (isTarget && isSelected)
                                    ? const Color(0xFFFFAA1D)
                                    : const Color(0xFF6E7980),
                                size: 26,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  if (isCorrectSelected) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF73FDA3).withOpacity(0.4),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF53DF8A),
                            offset: Offset(0, 6),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF006D39),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.sentiment_very_satisfied,
                                  color: Colors.white,
                                  size: 28,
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
                                          isUrduLanguage
                                              ? 'واہ! زبردست!'
                                              : 'Woohoo! Super Star!',
                                          style: const TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF00210D),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _canEarnStars
                                                ? const Color(0xFFFFB958)
                                                : const Color(0xFFEAE8E2),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            _canEarnStars
                                                ? '⭐ +3 Stars'
                                                : 'Other Section',
                                            style: const TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF2A1800),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isUrduLanguage
                                          ? 'شاباش! آپ نے درست جواب کا انتخاب کیا!'
                                          : 'You spotted the correct shape! Great job!',
                                      style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 12,
                                        color: Color(0xFF3E484F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFAA1D),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(26),
                                ),
                              ),
                              onPressed: _nextQuestion,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    currentRound == roundsData.length
                                        ? (isUrduLanguage
                                            ? 'دوبارہ شروع کریں'
                                            : 'PLAY AGAIN 🔄')
                                        : (isUrduLanguage
                                            ? 'اگلا سوال'
                                            : 'NEXT QUESTION'),
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2A1800),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward,
                                    color: Color(0xFF2A1800),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _speakQuestion,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.replay,
                                    color: Color(0xFF006689),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isUrduLanguage
                                        ? 'سوال دوبارہ سنیں'
                                        : 'Hear Prompt Again',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF006689),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MonsterQuest {
  final String id;
  final String nameEn;
  final String nameUr;
  final String emoji;
  final Color color;

  const MonsterQuest({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.emoji,
    required this.color,
  });
}

class FeedTheMonsterScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;
  final bool? canEarnStars;
  final List<MonsterQuest>? extraQuests;

  const FeedTheMonsterScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
    this.canEarnStars,
    this.extraQuests,
  }) : super(key: key);

  @override
  State<FeedTheMonsterScreen> createState() => _FeedTheMonsterScreenState();
}

class _FeedTheMonsterScreenState extends State<FeedTheMonsterScreen> {
  final FlutterTts flutterTts = FlutterTts();
  int totalStars = 0;
  int questIndex = 0;
  bool isFedSuccess = false;
  bool isUrduLanguage = false;
  String? droppedShapeId;
  late bool _canEarnStars;
  final Set<String> _awardedQuests = <String>{};

  final List<MonsterQuest> _baseQuests = const [
    MonsterQuest(
      id: 'red_circle',
      nameEn: 'Red Circle',
      nameUr: 'سرخ دائرہ',
      emoji: '🔴',
      color: Color(0xFFBA1A1A),
    ),
    MonsterQuest(
      id: 'blue_square',
      nameEn: 'Blue Square',
      nameUr: 'نیلا مربع',
      emoji: '🟦',
      color: Color(0xFF006689),
    ),
    MonsterQuest(
      id: 'yellow_star',
      nameEn: 'Yellow Star',
      nameUr: 'پیلا ستارہ',
      emoji: '⭐',
      color: Color(0xFFFFB958),
    ),
    MonsterQuest(
      id: 'green_triangle',
      nameEn: 'Green Triangle',
      nameUr: 'سبز مثلث',
      emoji: '🔺',
      color: Color(0xFF006D39),
    ),
    MonsterQuest(
      id: 'pink_heart',
      nameEn: 'Pink Heart',
      nameUr: 'گلابی دل',
      emoji: '💖',
      color: Color(0xFFD81B60),
    ),
    MonsterQuest(
      id: 'purple_oval',
      nameEn: 'Purple Oval',
      nameUr: 'جامنی بیضوی',
      emoji: '🟣',
      color: Color(0xFF7B1FA2),
    ),
  ];

  List<MonsterQuest> get quests => [
        ..._baseQuests,
        if (widget.extraQuests != null) ...widget.extraQuests!,
      ];

  List<MonsterQuest> get allPoolShapes {
    final map = <String, MonsterQuest>{};
    for (final q in quests) {
      map[q.id] = q;
    }
    return map.values.toList();
  }

  @override
  void initState() {
    super.initState();
    _canEarnStars = widget.canEarnStars ??
        (_resolveShapesAgeGroup(
              childAge: widget.childAge,
              childClass: widget.childClass,
            ) ==
            'kg');
    _initTts();
    _loadInitialStars();
  }

  void _initTts() async {
    try {
      await flutterTts.setSpeechRate(0.45);
      await flutterTts.setVolume(1.0);
      await flutterTts.setPitch(1.1);
    } catch (_) {}
  }

  Future<void> _speakText(String text, bool isUrdu) async {
    try {
      await flutterTts.setLanguage(isUrdu ? "ur-PK" : "en-US");
      await flutterTts.stop();
      await flutterTts.speak(text);
    } catch (_) {}
  }

  Future<void> _loadInitialStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      final report = await DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return;
      setState(() {
        totalStars = report.totalStars;
      });
    } catch (e) {
      debugPrint("FeedTheMonster stars load error: $e");
    }
  }

  Future<void> _saveMonsterStars(String shapeId) async {
    if (!_canEarnStars) return;
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      await DatabaseHelper.instance.setActiveChildId(childId);
      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'feed_monster_kg_$shapeId',
        subjectKey: 'shapes_and_colors',
        starsEarned: 5,
        completedLessons: _awardedQuests.length,
        totalLessons: quests.length,
        minutesSpent: 1,
      );
      await _loadInitialStars();
    } catch (e) {
      debugPrint("FeedTheMonster progress save error: $e");
    }
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  void _speakMonsterPrompt() {
    MonsterQuest current = quests[questIndex % quests.length];
    String text = isUrduLanguage
        ? "مجھے ایک ${current.nameUr} کھلائیں! بڑا مزیدار!"
        : "Feed me a ${current.nameEn}! Yummy!";
    _speakText(text, isUrduLanguage);
  }

  void _feedMonster(String shapeId) {
    MonsterQuest current = quests[questIndex % quests.length];
    bool isCorrect = (shapeId == current.id);
    bool shouldAward =
        isCorrect && _canEarnStars && !_awardedQuests.contains(current.id);

    setState(() {
      droppedShapeId = shapeId;
      isFedSuccess = isCorrect;
      if (shouldAward) {
        _awardedQuests.add(current.id);
      }
    });

    if (shouldAward) {
      _saveMonsterStars(shapeId);
    }

    _speakText(
      isCorrect
          ? (isUrduLanguage
              ? "شاباش! ${current.nameUr} کھلا دیا!"
              : "Great Job! You fed the ${current.nameEn}!")
          : (isUrduLanguage
              ? "دوبارہ کوشش کریں!"
              : "Try again! Grumble wants ${current.nameEn}"),
      isUrduLanguage,
    );
  }

  void _nextShapeQuest() {
    setState(() {
      isFedSuccess = false;
      droppedShapeId = null;
      questIndex = questIndex < quests.length - 1 ? questIndex + 1 : 0;
    });
  }

  List<MonsterQuest> _getCurrentDockOptions() {
    MonsterQuest currentTarget = quests[questIndex % quests.length];
    List<MonsterQuest> options = [currentTarget];

    for (var shape in allPoolShapes) {
      if (options.length >= 3) break;
      if (shape.id != currentTarget.id) {
        options.add(shape);
      }
    }
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final totalQuests = quests.length;
    final safeIdx = questIndex % totalQuests;
    MonsterQuest currentQuest = quests[safeIdx];
    List<MonsterQuest> currentDock = _getCurrentDockOptions();
    MonsterQuest? droppedItem = droppedShapeId != null
        ? allPoolShapes.firstWhere(
            (s) => s.id == droppedShapeId,
            orElse: () => currentQuest,
          )
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Scaffold(
            backgroundColor: const Color(0xFFFBF9F3),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(80),
              child: AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.85),
                elevation: 0,
                flexibleSpace: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFFEAE8E2),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.black,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isUrduLanguage
                                  ? 'فیڈ دی مانسٹر → 👾'
                                  : 'Feed The Monster → 👾',
                              style: const TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFDDB6),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFFFFB958),
                                offset: Offset(0, 2),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 13)),
                              const SizedBox(width: 3),
                              Text(
                                '$totalStars',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF2A1800),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => setState(
                            () => isUrduLanguage = !isUrduLanguage,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0EEE8),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFE4E2DD),
                                  offset: Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ENG',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: !isUrduLanguage
                                        ? const Color(0xFF006689)
                                        : const Color(0xFF6E7980),
                                  ),
                                ),
                                const Text(
                                  ' | ',
                                  style: TextStyle(
                                    color: Color(0xFFBDC8D0),
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  'اردو',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isUrduLanguage
                                        ? const Color(0xFF006689)
                                        : const Color(0xFF6E7980),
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
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3EE),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFEAE8E2),
                          offset: Offset(0, 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Text('🎒', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Text(
                          isUrduLanguage
                              ? 'کنڈرگارٹن (4-5) • زیرو ٹائمرز'
                              : 'Kindergarten (4-5) • Zero Timers',
                          style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3E484F),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1040352C),
                          offset: Offset(0, 6),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text('🍉', style: TextStyle(fontSize: 22)),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isUrduLanguage
                                          ? 'گرامبل کا پیٹ'
                                          : 'Monster Belly Fullness',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF006689),
                                      ),
                                    ),
                                    Text(
                                      isUrduLanguage
                                          ? '${safeIdx + 1} از $totalQuests ٹریٹس کھلائے'
                                          : '${safeIdx + 1} of $totalQuests Treats Fed',
                                      style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 12,
                                        color: Color(0xFF3E484F),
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
                              child: Text(
                                '🌟 Quest ${safeIdx + 1} of $totalQuests',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2A1800),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EEE8),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              children: [
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: (safeIdx + 1) / totalQuests,
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(0xFF53DF8A),
                                          Color(0xFF24BC6B),
                                          Color(0xFFFFAA1D),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    '${(((safeIdx + 1) / totalQuests) * 100).toInt()}%',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC2E8FF).withOpacity(0.4),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2BB0E6),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    '🖌️',
                                    style: TextStyle(fontSize: 22),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Pip Prompt',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF001E2C),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '${currentQuest.nameEn} ${currentQuest.emoji}',
                                        style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF006689),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF006689),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                              onPressed: _speakMonsterPrompt,
                              icon: const Icon(
                                Icons.volume_up,
                                size: 18,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'HEAR VOICE',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '"Feed me a ${currentQuest.nameEn}! ${currentQuest.emoji} Yummy!"',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF006689),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '"مجھے ایک ${currentQuest.nameUr} کھلائیں! بڑا مزیدار!"',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF3E484F),
                                ),
                                textAlign: TextAlign.right,
                                textDirection: TextDirection.rtl,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFF5F3EE),
                          Colors.white,
                          Color(0xFFF5F3EE),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1440352C),
                          offset: Offset(0, 8),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 150,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'assets/images/feedmonster.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DragTarget<String>(
                          onAcceptWithDetails: (details) {
                            _feedMonster(details.data);
                          },
                          builder: (context, candidateData, rejectedData) {
                            bool isHovered = candidateData.isNotEmpty;
                            return InkWell(
                              onTap: () => _feedMonster(currentQuest.id),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isHovered
                                      ? const Color(0xFF73FDA3)
                                      : const Color(0xFFEAE8E2),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: isHovered
                                        ? const Color(0xFF006D39)
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    droppedItem != null
                                        ? Container(
                                            width: 50,
                                            height: 50,
                                            decoration: BoxDecoration(
                                              color: droppedItem.color,
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              droppedItem.emoji,
                                              style: const TextStyle(fontSize: 26),
                                            ),
                                          )
                                        : Container(
                                            width: 64,
                                            height: 64,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF30312D),
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                              Icons.download,
                                              color: Colors.white,
                                              size: 28,
                                            ),
                                          ),
                                    const SizedBox(height: 6),
                                    Text(
                                      droppedItem != null
                                          ? '🎉 DROPPED ${droppedItem.nameEn.toUpperCase()}!'
                                          : '👇 DROP OR TAP ${currentQuest.nameEn.toUpperCase()} HERE! 👄',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF006689),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🥣 Tummy Treats Dock (Drag or Tap)',
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF006689),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: currentDock.map((displayItem) {
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4.0),
                              child: Draggable<String>(
                                data: displayItem.id,
                                feedback: Material(
                                  color: Colors.transparent,
                                  child: Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: displayItem.color,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      displayItem.emoji,
                                      style: const TextStyle(fontSize: 30),
                                    ),
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.4,
                                  child: _buildTreatCard(displayItem),
                                ),
                                child: InkWell(
                                  onTap: () => _feedMonster(displayItem.id),
                                  child: _buildTreatCard(displayItem),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (isFedSuccess) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF73FDA3).withOpacity(0.35),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF006D39),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  '🎉',
                                  style: TextStyle(fontSize: 24),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isUrduLanguage
                                          ? 'بہت خوب! گرامبل خوش ہو گیا! 👾'
                                          : 'Great Job! Grumble is Happy! 👾',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF00210D),
                                      ),
                                    ),
                                    Text(
                                      isUrduLanguage
                                          ? 'شاباش! آپ نے ${currentQuest.nameUr} کھلایا!'
                                          : 'Super Job! You fed the ${currentQuest.nameEn}!',
                                      style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 12,
                                        color: Color(0xFF3E484F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFAA1D),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              onPressed: _nextShapeQuest,
                              child: Text(
                                isUrduLanguage
                                    ? 'اگلی شکل کھلائیں'
                                    : 'FEED NEXT SHAPE',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2A1800),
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
          ),
        ),
      ),
    );
  }

  Widget _buildTreatCard(MonsterQuest item) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFE4E2DD),
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EEE8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Shape',
              style: TextStyle(
                fontFamily: 'Rubik',
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3E484F),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: item.color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(item.emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(height: 8),
          Text(
            item.nameEn,
            style: TextStyle(
              fontFamily: 'Rubik',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: item.color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            item.nameUr,
            style: const TextStyle(
              fontFamily: 'Nunito Sans',
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3E484F),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}