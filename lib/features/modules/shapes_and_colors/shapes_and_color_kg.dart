import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';

void main() {
  runApp(const WonderKidsKindergartenApp());
}

class WonderKidsKindergartenApp extends StatelessWidget {
  const WonderKidsKindergartenApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WonderKids - Shapes & Colors (4-5)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBF9F3),
        fontFamily: 'Rubik',
      ),
      home: const ShapesAndColorsKgScreen(),
    );
  }
}

bool _matchesKgAgeGroup(dynamic rawAgeGroup) {
  final normalized = (rawAgeGroup ?? '').toString().toLowerCase().trim();
  if (normalized.isEmpty) return true;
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

class ShapesAndColorsKgScreen extends StatefulWidget {
  final int? childId;

  const ShapesAndColorsKgScreen({Key? key, this.childId}) : super(key: key);

  @override
  State<ShapesAndColorsKgScreen> createState() => _ShapesAndColorsKgScreenState();
}

class _ShapesAndColorsKgScreenState extends State<ShapesAndColorsKgScreen> {
  final FlutterTts flutterTts = FlutterTts();
  bool isUrduLanguage = false;
  int totalStars = 0;
  final Set<String> _exploredItemKeys = <String>{};

  List<PaletteItem> _adminKgColors = [];
  List<PaletteItem> _adminKgShapes = [];
  List<MonsterQuest> _adminKgQuests = [];

  String currentWordEn = "Kindergarten";
  String currentWordUr = "کنڈرگارٹن";
  String currentHintEn =
      "Welcome to Kindergarten! Ready for tricky shapes & puzzle building?";
  String currentHintUr =
      "کنڈرگارٹن میں خوش آمدید! پزلز اور اشکال حل کرنے کے لیے تیار ہیں؟";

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

  List<PaletteItem> get _activeColors => [...kgColors, ..._adminKgColors];
  List<PaletteItem> get _activeShapes => [...kgShapes, ..._adminKgShapes];

  @override
  void initState() {
    super.initState();
    AdminContentScan.instance.syncRevision.addListener(_onSyncRevisionChanged);
    _initTts();
    _loadInitialStars();
    _syncAdminKgContent();
  }

  void _onSyncRevisionChanged() {
    if (!mounted) return;
    _syncAdminKgContent();
  }

  Future<void> _syncAdminKgContent() async {
    try {
      final syncService = AdminContentScan.instance;
      final colorRaw = await _safeFetch(syncService, 'colors');
      final shapeRaw = await _safeFetch(syncService, 'shapes');
      final monsterRaw = await _safeFetch(syncService, 'monster');

      List<dynamic> fallbackAll = const [];
      if (colorRaw.isEmpty && shapeRaw.isEmpty && monsterRaw.isEmpty) {
        fallbackAll = await syncService.fetchFilteredQuizItems(
          moduleId: 'shapes_colors',
          ageGroup: '4-5',
        );
      }

      if (!mounted) return;
      setState(() {
        _adminKgColors = _parsePalette(
          colorRaw.isNotEmpty ? colorRaw : fallbackAll,
          isShape: false,
          strictSubModule: colorRaw.isNotEmpty,
        );
        _adminKgShapes = _parsePalette(
          shapeRaw.isNotEmpty ? shapeRaw : fallbackAll,
          isShape: true,
          strictSubModule: shapeRaw.isNotEmpty,
        );
        _adminKgQuests = _parseQuests(
          monsterRaw.isNotEmpty ? monsterRaw : fallbackAll,
        );
      });
    } catch (e) {
      debugPrint('KG Shapes/Colors admin sync error: $e');
    }
  }

  Future<List<dynamic>> _safeFetch(
    AdminContentScan syncService,
    String subModule,
  ) async {
    try {
      return await syncService.fetchFilteredQuizItems(
        moduleId: 'shapes_colors',
        ageGroup: '4-5',
        subModule: subModule,
      );
    } catch (_) {}
    return const [];
  }

  List<PaletteItem> _parsePalette(
    List<dynamic> rawItems, {
    required bool isShape,
    required bool strictSubModule,
  }) {
    final items = <PaletteItem>[];
    final seen = <String>{};

    for (final entry in rawItems) {
      final raw = _toAdminItemMap(entry);
      if (raw == null) continue;
      if (!_matchesKgAgeGroup(raw['ageGroup'])) continue;

      final sub = (raw['subModule'] ?? '').toString().toLowerCase().trim();
      final itemType = (raw['itemType'] ?? '').toString().toLowerCase().trim();
      final isMainTag = sub == 'shapes_colors_main' || sub == 'main';

      if (!strictSubModule && itemType == 'quiz' && !isMainTag) continue;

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

      final emojiField =
          (raw['emoji'] ?? raw['imagePath'] ?? '').toString().trim();
      final emoji =
          emojiField.isNotEmpty ? emojiField : (isShape ? '🔷' : '🎨');

      items.add(
        PaletteItem(
          nameEn: nameEn.isEmpty ? nameUr : nameEn,
          nameUr: nameUr.isEmpty ? nameEn : nameUr,
          hintEn: qEn.isNotEmpty ? qEn : 'Admin KG item',
          hintUr: qUr.isNotEmpty ? qUr : 'نیا آئٹم',
          iconEmoji: emoji,
          descriptionEn: itemType == 'lesson' ? 'KG Lesson' : 'KG Quiz',
          descriptionUr: itemType == 'lesson' ? 'کنڈرگارٹن سبق' : 'کوئز',
          cardBgColor: const Color(0xFFFFF8E1),
          cardBorderColor: const Color(0xFFFFE082),
        ),
      );
    }
    return items;
  }

  List<MonsterQuest> _parseQuests(List<dynamic> rawItems) {
    final items = <MonsterQuest>[];
    final seen = <String>{};

    for (int i = 0; i < rawItems.length; i++) {
      final raw = _toAdminItemMap(rawItems[i]);
      if (raw == null) continue;
      if (!_matchesKgAgeGroup(raw['ageGroup'])) continue;

      final itemType = (raw['itemType'] ?? '').toString().toLowerCase().trim();
      final sub = (raw['subModule'] ?? '').toString().toLowerCase().trim();
      if (itemType != 'quiz' && !sub.contains('monster')) continue;

      final correct = (raw['correctAnswer'] ?? '').toString().trim();
      final qEn = (raw['questionEn'] ?? raw['titleEn'] ?? '').toString().trim();
      final qUr = (raw['questionUr'] ?? raw['titleUr'] ?? qEn).toString().trim();
      final nameEn = correct.isNotEmpty ? correct : qEn;
      final nameUr = qUr.isNotEmpty ? qUr : nameEn;
      if (nameEn.isEmpty && nameUr.isEmpty) continue;

      final id = ((raw['id'] ?? nameEn).toString().trim())
          .toLowerCase()
          .replaceAll(' ', '_');
      if (!seen.add(id)) continue;

      final emojiField =
          (raw['emoji'] ?? raw['imagePath'] ?? '').toString().trim();
      items.add(
        MonsterQuest(
          id: id.isEmpty ? 'kg_admin_$i' : id,
          nameEn: nameEn.isEmpty ? nameUr : nameEn,
          nameUr: nameUr.isEmpty ? nameEn : nameUr,
          emoji: emojiField.isNotEmpty ? emojiField : '🔷',
          color: const Color(0xFF006689),
        ),
      );
    }
    return items;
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
      debugPrint("KG shapes/colors stars load error: $e");
    }
  }

  Future<void> _recordItemProgress(PaletteItem item, String categoryTag) async {
    final String itemKey = 'kg_${categoryTag}_${item.nameEn.toLowerCase()}';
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
      debugPrint("KG shapes/colors progress save error: $e");
    }
  }

  @override
  void dispose() {
    AdminContentScan.instance.syncRevision.removeListener(_onSyncRevisionChanged);
    flutterTts.stop();
    super.dispose();
  }

  void _announceItem(PaletteItem item, String categoryTag) {
    setState(() {
      currentWordEn = item.nameEn;
      currentWordUr = item.nameUr;
      currentHintEn = item.hintEn;
      currentHintUr = item.hintUr;
    });

    String speechText = isUrduLanguage
        ? "${item.nameUr}. ${item.hintUr}"
        : "${item.nameEn}. ${item.hintEn}";
    _speakText(speechText, isUrduLanguage);
    _recordItemProgress(item, categoryTag);
  }

  void _speakCurrentVoice() {
    String speechText = isUrduLanguage
        ? "$currentWordUr. $currentHintUr"
        : "$currentWordEn. $currentHintEn";
    _speakText(speechText, isUrduLanguage);
  }

  Future<void> _openFeedMonster() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FeedTheMonsterScreen(
          childId: widget.childId,
          extraQuests: _adminKgQuests,
        ),
      ),
    );
    _loadInitialStars();
  }

  @override
  Widget build(BuildContext context) {
    final activeColors = _activeColors;
    final activeShapes = _activeShapes;
    final int totalQuests = 6 + _adminKgQuests.length;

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
                                  color: Color(0xFF1B1C19),
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'WONDERKIDS • 4–5 YRS',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF845400),
                                    letterSpacing: 1,
                                  ),
                                ),
                                Text(
                                  isUrduLanguage
                                      ? 'اشکال اور رنگ 🎨'
                                      : 'Shapes & Colors 🎨',
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B1C19),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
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
                                children: [
                                  const Text(
                                    '⭐',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$totalStars',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFF2A1800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => setState(
                                () => isUrduLanguage = !isUrduLanguage,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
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
                                  children: [
                                    Text(
                                      'ENG',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: !isUrduLanguage
                                            ? const Color(0xFF006689)
                                            : const Color(0xFF6E7980),
                                      ),
                                    ),
                                    const Text(
                                      ' | ',
                                      style: TextStyle(
                                        color: Color(0xFFBDC8D0),
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      'اردو',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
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
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🎒', style: TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Text(
                          isUrduLanguage
                              ? 'کنڈرگارٹن (عمر ۴–۵ سال • پزلز)'
                              : 'Kindergarten (Ages 4–5 • Puzzles)',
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
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x102A1800),
                          offset: Offset(0, 6),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0EE),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFFFCC80),
                                ),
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
                                        'Pip the Paintbrush 🎨',
                                        style: TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF006689),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: _speakCurrentVoice,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF0EEE8),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.replay,
                                            size: 16,
                                            color: Color(0xFF3E484F),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F3EE),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      isUrduLanguage
                                          ? '$currentWordUr - $currentHintUr'
                                          : '$currentWordEn - $currentHintEn',
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1B1C19),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: Color(0xFFE4E2DD), height: 1),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  '🔊 ',
                                  style: TextStyle(fontSize: 12),
                                ),
                                Text(
                                  isUrduLanguage
                                      ? 'تلفظ: انگریزی اور اردو'
                                      : 'Pronunciation: English & اردو',
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF3E484F),
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFAA1D),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: _speakCurrentVoice,
                              icon: const Icon(
                                Icons.volume_up,
                                size: 16,
                                color: Color(0xFF6A4300),
                              ),
                              label: Text(
                                isUrduLanguage ? 'بولو!' : 'SPEAK!',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF6A4300),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isUrduLanguage ? '🎨 جدید رنگ' : '🎨 Advanced Colors',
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
                        isUrduLanguage ? '🔷 جدید اشکال' : '🔷 Advanced Shapes',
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
                    onTap: _openFeedMonster,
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
                                  color: const Color(0xFF73FDA3).withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Puzzle Builder • $totalQuests Quests',
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF004422),
                                  ),
                                ),
                              ),
                              const Text(
                                '⭐ +5 Stars',
                                style: TextStyle(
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
                            isUrduLanguage
                                ? '🧩 فیڈ دی مانسٹر کوئز!'
                                : '🧩 Feed The Monster Quiz!',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B1C19),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isUrduLanguage
                                ? 'گرامبل کو صحیح شکل کھلائیں اور ستارے حاصل کریں!'
                                : 'Feed Grumble the right shape and earn shiny stars!',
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
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF006D39),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _openFeedMonster,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isUrduLanguage
                                        ? 'مانسٹر کوئز شروع کریں'
                                        : 'START MONSTER QUIZ',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.extension,
                                    color: Colors.white,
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
                  const SizedBox(height: 20),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text('💖', style: TextStyle(fontSize: 12)),
                        SizedBox(width: 4),
                        Text(
                          'WonderKids Early Explorers • Child Safe • Ad-Free',
                          style: TextStyle(
                            fontFamily: 'Rubik',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6E7980),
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
  final List<MonsterQuest>? extraQuests;

  const FeedTheMonsterScreen({
    Key? key,
    this.childId,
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
    bool shouldAward = isCorrect && !_awardedQuests.contains(current.id);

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
    final int totalQuests = quests.length;
    final int safeIdx = questIndex % totalQuests;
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
                                  color: Color(0xFF1B1C19),
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Feed The Monster',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1B1C19),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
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
                                children: [
                                  const Text(
                                    '⭐',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$totalStars',
                                    style: const TextStyle(
                                      fontFamily: 'Rubik',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFF2A1800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => setState(
                                () => isUrduLanguage = !isUrduLanguage,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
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
                                  children: [
                                    Text(
                                      'ENG',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: !isUrduLanguage
                                            ? const Color(0xFF006689)
                                            : const Color(0xFF6E7980),
                                      ),
                                    ),
                                    const Text(
                                      ' | ',
                                      style: TextStyle(
                                        color: Color(0xFFBDC8D0),
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      'اردو',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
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
                              ? 'کنڈرگارٹن موڈ (عمر ۴–۵) • زیرو ٹائمرز'
                              : 'Kindergarten Mode (Ages 4–5) • Zero Timers',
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
                                      'Pip the Paintbrush',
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
                                          ? 'شاباش! آپ نے ${currentQuest.nameUr} کھلایا! +۵ ستارے!'
                                          : 'Super Job! You fed the ${currentQuest.nameEn}! +5 Stars!',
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