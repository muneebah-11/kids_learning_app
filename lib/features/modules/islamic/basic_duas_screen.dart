import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import 'package:kids_learning_app/services/admin_content_sync.dart';

class DuaModel {
  final String id;
  final String grade; // 'pg' | 'kg'
  final String titleEn;
  final String titleUr;
  final String categoryEn;
  final String categoryUr;
  final String arabic;
  final String translationEn;
  final String translationUr;
  final String instructionEn;
  final String instructionUr;
  final String imagePath;

  const DuaModel({
    required this.id,
    required this.grade,
    required this.titleEn,
    required this.titleUr,
    required this.categoryEn,
    required this.categoryUr,
    required this.arabic,
    required this.translationEn,
    required this.translationUr,
    required this.instructionEn,
    required this.instructionUr,
    required this.imagePath,
  });
}

class BasicDuasScreen extends StatefulWidget {
  final int? childId;
  final int initialStars;
  final ValueChanged<int>? onStarsSaved;

  const BasicDuasScreen({
    Key? key,
    this.childId,
    this.initialStars = 0,
    this.onStarsSaved,
  }) : super(key: key);

  @override
  State<BasicDuasScreen> createState() => _BasicDuasScreenState();
}

class _BasicDuasScreenState extends State<BasicDuasScreen> {
  String currentGrade = 'pg'; // Active viewed tab: 'pg' (3-4) | 'kg' (4-5)
  String childGrade = 'pg'; // Resolved child's actual grade: 'pg' | 'kg'
  String currentLang = 'en'; // 'en' | 'ur'
  late int totalStars;
  int badgesWon = 0;
  int? _resolvedChildId;
  String _resolvedChildName = 'Child';

  String? currentlyPlayingId;
  double audioProgress = 0.0;
  Timer? audioTimer;
  bool _cancelSpeechRequested = false;

  final Set<String> claimedRewards = {};
  late FlutterTts flutterTts;

  StreamSubscription<List<AdminSyncedItem>>? _islamicStreamSub;
  List<DuaModel> _jsonPgDuas = [];
  List<DuaModel> _jsonKgDuas = [];
  List<DuaModel> _firestorePgDuas = [];
  List<DuaModel> _firestoreKgDuas = [];

  final List<DuaModel> _basePgDuas = const [
    DuaModel(
      id: 'pg_1',
      grade: 'pg',
      titleEn: '1. Before Eating',
      titleUr: '۱۔ کھانا شروع کرنے کی دعا',
      categoryEn: 'Dining Etiquette',
      categoryUr: 'کھانے کے آداب',
      arabic: 'بِسْمِ اللَّهِ وَعَلَى بَرَكَةِ اللَّهِ',
      translationEn: 'In the name of Allah and upon the blessings of Allah.',
      translationUr: 'اللہ کے نام کے ساتھ اور اللہ کی برکت پر۔',
      instructionEn:
          'Say this with your right hand before enjoying your yummy meal!',
      instructionUr: 'مزے دار کھانا شروع کرنے سے پہلے دائیں ہاتھ سے یہ دعا پڑھیں',
      imagePath: 'assets/images/pg_eating.png',
    ),
    DuaModel(
      id: 'pg_2',
      grade: 'pg',
      titleEn: '2. Drinking Water',
      titleUr: '۲۔ پانی پینے کے بعد کی دعا',
      categoryEn: 'Hydration Sunnah',
      categoryUr: 'پانی پینے کی سنت',
      arabic: 'الْحَمْدُ لِلَّهِ',
      translationEn: 'All praise is due to Allah.',
      translationUr: 'تمام تعریفیں اللہ ہی کے لیے ہیں۔',
      instructionEn:
          'Sit down, take 3 small sips, then say Alhamdulillah happily!',
      instructionUr: 'بیٹھ کر تین گھونٹ میں پانی پیئں اور پھر خوشی سے الحمد للہ کہیں۔',
      imagePath: 'assets/images/pg_water.png',
    ),
    DuaModel(
      id: 'pg_3',
      grade: 'pg',
      titleEn: '3. Drinking Milk',
      titleUr: '۳۔ دودھ پینے کی دعا',
      categoryEn: 'Healthy Toddler',
      categoryUr: 'صحت مند غذا',
      arabic: 'اللَّهُمَّ بَارِكْ لَنَا فِيهِ وَزِدْنَا مِنْهُ',
      translationEn: 'O Allah, bless it for us and increase it for us.',
      translationUr: 'اے اللہ! ہمارے لیے اس میں برکت دے اور اس سے زیادہ عطا فرما۔',
      instructionEn: 'Milk gives you strong bones! Recite this for strength.',
      instructionUr: 'دودھ پینے سے طاقت ملتی ہے، برکت کے لیے یہ دعا پڑھیں۔',
      imagePath: 'assets/images/pg_milk.png',
    ),
    DuaModel(
      id: 'pg_4',
      grade: 'pg',
      titleEn: '4. Before Sleeping',
      titleUr: '۴۔ سوتے وقت کی دعا',
      categoryEn: 'Bedtime Peace',
      categoryUr: 'سونے کی دعا',
      arabic: 'اللَّهُمَّ بِاسْمِكَ أَمُوتُ وَأَحْيَا',
      translationEn: 'O Allah, in Your name I die and live.',
      translationUr: 'اے اللہ! تیرے نام کے ساتھ ہی میں مرتا اور جیتا ہوں۔',
      instructionEn:
          'Snuggle into your cozy bed and ask Allah for sweet dreams.',
      instructionUr: 'اپنے نرم بستر میں لیٹ کر پیارے خوابوں کے لیے دعا مانگیں۔',
      imagePath: 'assets/images/pg_sleeping.png',
    ),
    DuaModel(
      id: 'pg_5',
      grade: 'pg',
      titleEn: '5. Climbing Stairs',
      titleUr: '۵۔ سیڑھیاں چڑھنے اور اترنے کی دعا',
      categoryEn: 'Daily Movement',
      categoryUr: 'روزمرہ کی حرکات',
      arabic: 'سُبْحَانَ اللَّهِ / وَاللَّهُ أَكْبَرُ',
      translationEn:
          'Say Allahu Akbar when going up, and SubhanAllah when coming down.',
      translationUr: 'چڑھتے وقت اللہ اکبر اور اترتے وقت سبحان اللہ کہیں۔',
      instructionEn:
          'Climb safely holding the handrail while remembering Allah!',
      instructionUr: 'سیڑھیاں چڑھتے اور اترتے ہوئے اللہ کو یاد رکھیں۔',
      imagePath: 'assets/images/pg_stairs.png',
    ),
  ];

  final List<DuaModel> _baseKgDuas = const [
    DuaModel(
      id: 'kg_1',
      grade: 'kg',
      titleEn: '1. After Eating',
      titleUr: '۱۔ کھانے کے بعد کی دعا',
      categoryEn: 'Gratitude',
      categoryUr: 'شکر گزاری',
      arabic:
          'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
      translationEn:
          'All praise is for Allah who gave us food and drink and made us Muslims.',
      translationUr:
          'تمام تعریفیں اللہ کے لیے جس نے ہمیں کھلایا، پلایا اور مسلمان بنایا۔',
      instructionEn:
          'Wipe your gentle hands and thank Allah for today\'s yummy feast!',
      instructionUr: 'کھانے کے بعد اللہ کا شکر ادا کریں کہ اس نے ہمیں رزق دیا۔',
      imagePath: 'assets/images/kg_after_eating.png',
    ),
    DuaModel(
      id: 'kg_2',
      grade: 'kg',
      titleEn: '2. Eating Fresh Fruits',
      titleUr: '۲۔ پھل کھانے کی دعا',
      categoryEn: 'Sunnah Snack',
      categoryUr: 'پھل کھانے کی سنت',
      arabic: 'اللَّهُمَّ بَارِكْ لَنَا فِي ثَمَرِنَا',
      translationEn: 'O Allah, bless us in our fruits.',
      translationUr: 'اے اللہ! ہمارے پھلوں میں برکت عطا فرما۔',
      instructionEn:
          'When tasting apples, dates, or bananas, pray for sweet blessings.',
      instructionUr: 'کوئی بھی تازہ اور لذیذ پھل کھاتے وقت یہ پیاری دعا مانگیں۔',
      imagePath: 'assets/images/kg_fruits.png',
    ),
    DuaModel(
      id: 'kg_3',
      grade: 'kg',
      titleEn: '3. Looking in Mirror',
      titleUr: '۳۔ آئینہ دیکھنے کی دعا',
      categoryEn: 'Character & Manners',
      categoryUr: 'خوبصورت اخلاق',
      arabic:
          'اللَّهُمَّ كَمَا حَسَّنْتَ خَلْقِي فَحَسِّنْ خُلُقِي',
      translationEn:
          'O Allah, just as You made my appearance good, make my character good.',
      translationUr:
          'اے اللہ! جیسا تو نے میری صورت کو اچھا بنایا، ویسے ہی میرے اخلاق کو بھی اچھا بنا دے۔',
      instructionEn:
          'Smile at your reflection and ask Allah for beautiful manners.',
      instructionUr: 'آئینے میں مسکراتے ہوئے اچھے اور پیارے اخلاق کی دعا کریں۔',
      imagePath: 'assets/images/kg_mirror.png',
    ),
    DuaModel(
      id: 'kg_4',
      grade: 'kg',
      titleEn: '4. Safe Journey',
      titleUr: '۴۔ سفر کی دعا',
      categoryEn: 'Travel Protection',
      categoryUr: 'سفر کی حفاظت',
      arabic:
          'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ',
      translationEn:
          'Glory unto Him who has subjected this unto us, and we were not able to subdue it.',
      translationUr: 'پاک ہے وہ ذات جس نے اس کو ہمارے تابع کر دیا۔',
      instructionEn:
          'Buckle up in the car or bus, and recite together for a safe trip!',
      instructionUr: 'گاڑی میں بیٹھتے وقت حفاظتی بیلٹ باندھیں اور یہ دعا پڑھیں۔',
      imagePath: 'assets/images/kg_journey.png',
    ),
    DuaModel(
      id: 'kg_5',
      grade: 'kg',
      titleEn: '5. Leaving Home',
      titleUr: '۵۔ گھر سے نکلتے وقت کی دعا',
      categoryEn: 'Daily Protection',
      categoryUr: 'گھر سے روانگی',
      arabic:
          'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      translationEn:
          'In the name of Allah, I place my trust in Allah, there is no might nor power except with Allah.',
      translationUr:
          'اللہ کے نام کے ساتھ، میں نے اللہ پر بھروسہ کیا، گناہوں سے بچنے اور نیکی کرنے کی طاقت صرف اللہ سے ہے۔',
      instructionEn:
          'Step out with your right foot and put your full trust in Allah.',
      instructionUr: 'دایاں پاؤں باہر رکھتے ہوئے اللہ پر بھروسہ کر کے نکلیں۔',
      imagePath: 'assets/images/kg_leaving_home.png',
    ),
  ];

  List<DuaModel> pgDuas = [];
  List<DuaModel> kgDuas = [];

  @override
  void initState() {
    super.initState();
    totalStars = widget.initialStars;
    pgDuas = List<DuaModel>.from(_basePgDuas);
    kgDuas = List<DuaModel>.from(_baseKgDuas);
    flutterTts = FlutterTts();
    _initTts();
    _loadChildAndStars();
    _loadDynamicDuasFromJson();
    _bindFirestoreIslamicSync();
  }

  Future<void> _initTts() async {
    try {
      await flutterTts.awaitSpeakCompletion(true);
      await flutterTts.setSpeechRate(0.34);
      await flutterTts.setPitch(0.98);
      await flutterTts.setVolume(0.75);
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  String _normalizeImagePath(dynamic rawPath, String fallbackPath) {
    String val = (rawPath ?? '').toString().trim();
    val = val.replaceAll('"', '').replaceAll('\\', '/');
    if (val.isEmpty) return fallbackPath;
    if (val.startsWith('assets/')) return val;
    if (val.startsWith('images/')) return 'assets/$val';
    return 'assets/images/$val';
  }

  String _resolveGradeFromSectionAndGrade(dynamic sectionRaw, dynamic gradeRaw) {
    final String sec = (sectionRaw ?? '').toString().trim().toLowerCase();
    final String grd = (gradeRaw ?? '').toString().trim().toLowerCase();
    if (sec == '4-5' ||
        sec.contains('4-5') ||
        sec.contains('4 to 5') ||
        grd == 'kg' ||
        grd.contains('kinder')) {
      return 'kg';
    }
    return 'pg';
  }

  bool _isDuaCategory(String rawCat) {
    final cat = rawCat.trim().toLowerCase();
    return cat == 'basic duas' || cat == 'dua' || cat == 'duas';
  }

  DuaModel _duaFromSyncedItem(AdminSyncedItem item, String grade) {
    final cleanId = item.id.trim();
    final titleEn = item.titleEn.isNotEmpty
        ? item.titleEn
        : (item.questionEn.isNotEmpty
            ? item.questionEn
            : cleanId.replaceAll('_', ' '));
    final titleUr = item.titleUr.isNotEmpty ? item.titleUr : titleEn;
    final arabic = item.arabic.isNotEmpty ? item.arabic : titleEn;
    final fallbackImg = grade == 'kg'
        ? 'assets/images/kg_after_eating.png'
        : 'assets/images/pg_eating.png';

    return DuaModel(
      id: cleanId,
      grade: grade,
      titleEn: titleEn,
      titleUr: titleUr,
      categoryEn: item.category.isNotEmpty ? item.category : 'Basic Duas',
      categoryUr: 'مسنون دعا',
      arabic: arabic,
      translationEn: titleEn,
      translationUr: titleUr,
      instructionEn: 'Listen carefully and recite slowly with barakah.',
      instructionUr: 'آرام سے سنیں اور برکت کے ساتھ یہ دعا دہرائیں۔',
      imagePath: _normalizeImagePath(item.imagePath, fallbackImg),
    );
  }

  void _recomputeDuasLists() {
    final removedIds = AdminContentScan.instance.lastRemovedIslamicIds.value;

    final mergedPg = AdminContentScan.instance.mergeWithBaseList<DuaModel>(
      baseItems: [..._basePgDuas, ..._jsonPgDuas],
      adminItems: _firestorePgDuas
          .map((d) => AdminSyncedItem(
                id: d.id,
                moduleId: 'islamic_content',
                ageGroup: '3-4',
                subModule: 'basic_duas',
                itemType: 'lesson',
                starsReward: 1,
                order: 999,
                questionEn: d.titleEn,
                questionUr: d.titleUr,
                correctAnswer: d.arabic,
                options: const [],
                category: d.categoryEn,
                arabic: d.arabic,
                titleEn: d.titleEn,
                titleUr: d.titleUr,
                imagePath: d.imagePath,
                isAdminItem: true,
              ))
          .toList(),
      getId: (d) => d.id,
      removedAdminIds: removedIds,
      convertItem: (admin, existing) => DuaModel(
        id: admin.id,
        grade: 'pg',
        titleEn: admin.titleEn.isNotEmpty
            ? admin.titleEn
            : (existing?.titleEn ?? admin.id),
        titleUr: admin.titleUr.isNotEmpty
            ? admin.titleUr
            : (existing?.titleUr ?? admin.titleEn),
        categoryEn: admin.category.isNotEmpty
            ? admin.category
            : (existing?.categoryEn ?? 'Basic Duas'),
        categoryUr: existing?.categoryUr ?? 'مسنون دعا',
        arabic: admin.arabic.isNotEmpty
            ? admin.arabic
            : (existing?.arabic ?? admin.titleEn),
        translationEn: admin.titleEn.isNotEmpty
            ? admin.titleEn
            : (existing?.translationEn ?? ''),
        translationUr: admin.titleUr.isNotEmpty
            ? admin.titleUr
            : (existing?.translationUr ?? ''),
        instructionEn: existing?.instructionEn ??
            'Listen carefully and recite slowly with barakah.',
        instructionUr: existing?.instructionUr ??
            'آرام سے سنیں اور برکت کے ساتھ یہ دعا دہرائیں۔',
        imagePath: admin.imagePath.isNotEmpty
            ? _normalizeImagePath(
                admin.imagePath,
                existing?.imagePath ?? 'assets/images/pg_eating.png',
              )
            : (existing?.imagePath ?? 'assets/images/pg_eating.png'),
      ),
    );

    final mergedKg = AdminContentScan.instance.mergeWithBaseList<DuaModel>(
      baseItems: [..._baseKgDuas, ..._jsonKgDuas],
      adminItems: _firestoreKgDuas
          .map((d) => AdminSyncedItem(
                id: d.id,
                moduleId: 'islamic_content',
                ageGroup: '4-5',
                subModule: 'basic_duas',
                itemType: 'lesson',
                starsReward: 1,
                order: 999,
                questionEn: d.titleEn,
                questionUr: d.titleUr,
                correctAnswer: d.arabic,
                options: const [],
                category: d.categoryEn,
                arabic: d.arabic,
                titleEn: d.titleEn,
                titleUr: d.titleUr,
                imagePath: d.imagePath,
                isAdminItem: true,
              ))
          .toList(),
      getId: (d) => d.id,
      removedAdminIds: removedIds,
      convertItem: (admin, existing) => DuaModel(
        id: admin.id,
        grade: 'kg',
        titleEn: admin.titleEn.isNotEmpty
            ? admin.titleEn
            : (existing?.titleEn ?? admin.id),
        titleUr: admin.titleUr.isNotEmpty
            ? admin.titleUr
            : (existing?.titleUr ?? admin.titleEn),
        categoryEn: admin.category.isNotEmpty
            ? admin.category
            : (existing?.categoryEn ?? 'Basic Duas'),
        categoryUr: existing?.categoryUr ?? 'مسنون دعا',
        arabic: admin.arabic.isNotEmpty
            ? admin.arabic
            : (existing?.arabic ?? admin.titleEn),
        translationEn: admin.titleEn.isNotEmpty
            ? admin.titleEn
            : (existing?.translationEn ?? ''),
        translationUr: admin.titleUr.isNotEmpty
            ? admin.titleUr
            : (existing?.translationUr ?? ''),
        instructionEn: existing?.instructionEn ??
            'Listen carefully and recite slowly with barakah.',
        instructionUr: existing?.instructionUr ??
            'آرام سے سنیں اور برکت کے ساتھ یہ دعا دہرائیں۔',
        imagePath: admin.imagePath.isNotEmpty
            ? _normalizeImagePath(
                admin.imagePath,
                existing?.imagePath ?? 'assets/images/kg_after_eating.png',
              )
            : (existing?.imagePath ?? 'assets/images/kg_after_eating.png'),
      ),
    );

    if (!mounted) return;
    setState(() {
      pgDuas = mergedPg;
      kgDuas = mergedKg;
    });
  }

  void _applySyncedIslamicItems(List<AdminSyncedItem> items) {
    final pgList = <DuaModel>[];
    final kgList = <DuaModel>[];

    for (final item in items) {
      if (item.isDeleted || item.id.isEmpty) continue;
      if (!_isDuaCategory(item.category)) continue;
      final grade = item.ageGroup == '4-5' ? 'kg' : 'pg';
      final dua = _duaFromSyncedItem(item, grade);
      if (grade == 'kg') {
        kgList.add(dua);
      } else {
        pgList.add(dua);
      }
    }

    _firestorePgDuas = pgList;
    _firestoreKgDuas = kgList;
    _recomputeDuasLists();
  }

  void _bindFirestoreIslamicSync() {
    AdminContentScan.instance.fetchIslamicItems().then((items) {
      if (mounted) _applySyncedIslamicItems(items);
    }).catchError((_) {});

    _islamicStreamSub = AdminContentScan.instance
        .streamIslamicItems()
        .listen((items) {
      if (mounted) _applySyncedIslamicItems(items);
    }, onError: (e) {
      debugPrint('BasicDuas Firestore stream error: $e');
    });
  }

  Future<void> _loadDynamicDuasFromJson() async {
    try {
      final String rawJson =
          await rootBundle.loadString('assets/islamic_content.json');
      final Map<String, dynamic> decoded = json.decode(rawJson);
      final List<dynamic> rawItems =
          decoded['islamicItems'] is List ? decoded['islamicItems'] : [];

      final List<DuaModel> dynamicPg = [];
      final List<DuaModel> dynamicKg = [];

      for (int i = 0; i < rawItems.length; i++) {
        final item = rawItems[i];
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);

        final String cat = (map['category'] ?? '').toString().trim();
        if (!_isDuaCategory(cat)) continue;

        final String resolvedGrade =
            _resolveGradeFromSectionAndGrade(map['section'], map['grade']);

        final String id = (map['id'] ?? 'json_dua_$i').toString().trim();
        final String arabic = (map['arabic'] ?? '').toString().trim();
        final String titleEn = (map['titleEn'] ??
                map['title'] ??
                (id.isNotEmpty ? id.replaceAll('_', ' ') : 'Basic Dua'))
            .toString()
            .trim();
        final String titleUr = (map['titleUr'] ?? titleEn).toString().trim();
        final String transEn =
            (map['translationEn'] ?? map['meaningEn'] ?? titleEn)
                .toString()
                .trim();
        final String transUr =
            (map['translationUr'] ?? map['meaningUr'] ?? titleUr)
                .toString()
                .trim();
        final String instEn = (map['instructionEn'] ??
                'Listen carefully and recite slowly with barakah.')
            .toString()
            .trim();
        final String instUr = (map['instructionUr'] ??
                'آرام سے سنیں اور برکت کے ساتھ یہ دعا دہرائیں۔')
            .toString()
            .trim();
        final String img = _normalizeImagePath(
          map['imagePath'] ?? map['image'] ?? map['assetImagePath'],
          resolvedGrade == 'kg'
              ? 'assets/images/kg_after_eating.png'
              : 'assets/images/pg_eating.png',
        );

        if (arabic.isEmpty && titleEn.isEmpty) continue;

        final dua = DuaModel(
          id: id,
          grade: resolvedGrade,
          titleEn: titleEn,
          titleUr: titleUr,
          categoryEn:
              (map['subCategoryEn'] ?? 'Basic Duas').toString().trim(),
          categoryUr:
              (map['subCategoryUr'] ?? 'مسنون دعا').toString().trim(),
          arabic: arabic.isEmpty ? titleEn : arabic,
          translationEn: transEn,
          translationUr: transUr,
          instructionEn: instEn,
          instructionUr: instUr,
          imagePath: img,
        );

        if (resolvedGrade == 'kg') {
          dynamicKg.add(dua);
        } else {
          dynamicPg.add(dua);
        }
      }

      _jsonPgDuas = dynamicPg;
      _jsonKgDuas = dynamicKg;
      _recomputeDuasLists();
    } catch (e) {
      debugPrint('BasicDuas JSON load error: $e');
    }
  }

  @override
  void didUpdateWidget(covariant BasicDuasScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      claimedRewards.clear();
      totalStars = widget.initialStars;
      _loadChildAndStars();
    }
  }

  String _inferGradeFromChild(ChildProfile? child) {
    if (child == null) return 'pg';

    final prog = child.classProgram.trim().toLowerCase();
    if (prog.contains('pg') || prog.contains('play') || prog.contains('3-4')) {
      return 'pg';
    }
    if (prog.contains('kg') || prog.contains('kinder') || prog.contains('4-5')) {
      return 'kg';
    }

    final ageNum = int.tryParse(
      RegExp(r'\d+').firstMatch(child.age)?.group(0) ?? '',
    );
    if (ageNum != null) {
      return ageNum <= 3 ? 'pg' : 'kg';
    }

    return 'pg';
  }

  Future<void> _loadChildAndStars() async {
    try {
      await DatabaseHelper.instance.database;
      final int childId =
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);

      ChildProfile? activeChild =
          await DatabaseHelper.instance.getActiveChildProfile();
      if (activeChild == null || activeChild.id != childId) {
        final allChildren = await DatabaseHelper.instance.getChildrenList();
        for (final c in allChildren) {
          if (c.id == childId) {
            activeChild = c;
            break;
          }
        }
      }

      final report = await DatabaseHelper.instance.getReportForChild(childId);
      final detectedGrade = _inferGradeFromChild(activeChild);
      final int syncedStars = math.max(totalStars, report.totalStars);

      if (!mounted) return;
      setState(() {
        _resolvedChildId = childId;
        _resolvedChildName =
            (activeChild?.name.trim().isNotEmpty ?? false)
                ? activeChild!.name.trim()
                : 'Child';
        childGrade = detectedGrade;
        currentGrade = detectedGrade;
        totalStars = syncedStars;
        badgesWon = math.max(badgesWon, report.badgesWon);
      });
      widget.onStarsSaved?.call(totalStars);
    } catch (e) {
      debugPrint('BasicDuas load stars error: $e');
      if (!mounted) return;
      setState(() {
        totalStars = totalStars;
        badgesWon = badgesWon;
      });
    }
  }

  @override
  void dispose() {
    _islamicStreamSub?.cancel();
    _cancelSpeechRequested = true;
    flutterTts.stop();
    audioTimer?.cancel();
    super.dispose();
  }

  void _showToast(String message, {bool isWarning = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isWarning ? Icons.info_outline : Icons.stars,
              color:
                  isWarning ? const Color(0xFFFFDDB6) : const Color(0xFFFFAA1D),
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'Rubik',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF30312D),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(milliseconds: 2600),
      ),
    );
  }

  List<String> _splitIntoPauses(String text) {
    final parts = text
        .split(RegExp(r'[•/،,.؟!۔\n]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isEmpty ? [text.trim()] : parts;
  }

  Future<void> _speakSlowlyWithPauses(String duaId, String text) async {
    final segments = _splitIntoPauses(text);
    final int totalSegments = segments.length;

    try {
      await flutterTts.setLanguage('ar-SA');
      await flutterTts.setSpeechRate(0.34);
      await flutterTts.setPitch(0.98);
      await flutterTts.setVolume(0.75);
    } catch (_) {}

    for (int i = 0; i < totalSegments; i++) {
      if (_cancelSpeechRequested || !mounted || currentlyPlayingId != duaId) {
        return;
      }
      try {
        await flutterTts.speak(segments[i]);
      } catch (e) {
        debugPrint('TTS speak error: $e');
      }

      if (_cancelSpeechRequested || !mounted || currentlyPlayingId != duaId) {
        return;
      }

      setState(() {
        audioProgress = ((i + 1) / totalSegments).clamp(0.0, 0.95);
      });

      if (i < totalSegments - 1) {
        await Future.delayed(const Duration(milliseconds: 900));
      }
    }

    if (!_cancelSpeechRequested && mounted && currentlyPlayingId == duaId) {
      setState(() {
        audioProgress = 1.0;
      });
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() {
        currentlyPlayingId = null;
        audioProgress = 0.0;
      });
    }
  }

  Future<void> _toggleAudioPlay(DuaModel dua) async {
    if (currentlyPlayingId == dua.id) {
      _cancelSpeechRequested = true;
      audioTimer?.cancel();
      await flutterTts.stop();
      if (!mounted) return;
      setState(() {
        currentlyPlayingId = null;
        audioProgress = 0.0;
      });
      return;
    }

    _cancelSpeechRequested = true;
    audioTimer?.cancel();
    await flutterTts.stop();
    _cancelSpeechRequested = false;

    if (!mounted) return;
    setState(() {
      currentlyPlayingId = dua.id;
      audioProgress = 0.05;
    });

    await _speakSlowlyWithPauses(dua.id, dua.arabic);
  }

  Future<void> _claimReward(DuaModel dua) async {
    final bool isUr = currentLang == 'ur';

    // Strict grade lock: PG (3-4) child only earns PG stars; KG (4-5) child only earns KG stars
    if (dua.grade != childGrade) {
      final String childLabel = childGrade == 'kg'
          ? (isUr ? 'کنڈرگارٹن (4-5)' : 'Kindergarten (4-5)')
          : (isUr ? 'پلے گروپ (3-4)' : 'Play Group (3-4)');
      final String duaLabel = dua.grade == 'kg'
          ? (isUr ? 'کنڈرگارٹن (4-5)' : 'Kindergarten (4-5)')
          : (isUr ? 'پلے گروپ (3-4)' : 'Play Group (3-4)');

      _showToast(
        isUr
            ? 'یہ دعا $duaLabel سیکشن کی ہے۔ آپ کی پروفائل $childLabel کی ہے، اس لیے اسٹارز صرف $childLabel سیکشن میں ملیں گے!'
            : 'This dua is for $duaLabel. Your profile is $childLabel, so stars are only earned in $childLabel!',
        isWarning: true,
      );
      return;
    }

    if (claimedRewards.contains(dua.id)) return;

    final int expectedStars = totalStars + 1;

    setState(() {
      claimedRewards.add(dua.id);
      totalStars = expectedStars;
    });
    widget.onStarsSaved?.call(totalStars);

    try {
      await DatabaseHelper.instance.database;
      final int childId = _resolvedChildId ??
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      _resolvedChildId = childId;

      final List<DuaModel> gradeList = dua.grade == 'pg' ? pgDuas : kgDuas;

      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'basic_dua_${dua.id}',
        subjectKey: 'islamic',
        starsEarned: 1,
        completedLessons: 1,
        totalLessons: gradeList.length,
        minutesSpent: 1,
        sectionGrade: dua.grade,
      );

      await AdminContentScan.instance.recordProgressAndSync(
        childId: childId,
        childName: _resolvedChildName,
        ageGroup: dua.grade == 'kg' ? '4-5 Years' : '3-4 Years',
        moduleId: 'islamic_content',
        itemId: dua.id,
        stars: 1,
        subjectKey: 'islamic',
        subModule: 'basic_duas',
        itemType: 'lesson',
        completedLessonsDelta: 1,
      );

      final updatedReport =
          await DatabaseHelper.instance.getReportForChild(childId);
      final int syncedStars = math.max(expectedStars, updatedReport.totalStars);

      try {
        await DatabaseHelper.instance.updateStars(
          syncedStars,
          childId: childId,
        );
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        totalStars = syncedStars;
        badgesWon = math.max(badgesWon, updatedReport.badgesWon);
      });
      widget.onStarsSaved?.call(totalStars);
    } catch (e) {
      debugPrint('BasicDuas save progress error: $e');
      if (!mounted) return;
      setState(() {
        totalStars = expectedStars;
      });
      widget.onStarsSaved?.call(totalStars);
    }

    _showToast(
      isUr
          ? 'ماشاءاللہ! مبارک ہو، +1 سنہرا ستارہ حاصل کیا! ⭐'
          : 'MashaAllah! +1 Golden Star earned! ✨',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isUr = currentLang == 'ur';
    final List<DuaModel> activeList = currentGrade == 'pg' ? pgDuas : kgDuas;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.maybePop(context),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0EEE8),
                                borderRadius: BorderRadius.circular(21),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0xFFDBDAD4),
                                      offset: Offset(0, 3))
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Icon(Icons.arrow_back,
                                  color: Color(0xFF1B1C19), size: 22),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Dua Learning Session',
                                style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1B1C19)),
                              ),
                              Text(
                                isUr ? 'مسنون دعائیں (روزمرہ کی)' : 'Basic Duas',
                                style: const TextStyle(
                                    fontFamily: 'Nunito Sans',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF3E484F)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFDDB6),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0xFFFFB958),
                                offset: Offset(0, 2))
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '⭐ $totalStars',
                              style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF2A1800)),
                            ),
                            if (badgesWon > 0) ...[
                              const SizedBox(width: 6),
                              Text(
                                '🏅$badgesWon',
                                style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF2A1800)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Directionality(
                  textDirection: isUr ? TextDirection.rtl : TextDirection.ltr,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            InkWell(
                              onTap: () {
                                setState(() {
                                  currentLang =
                                      currentLang == 'en' ? 'ur' : 'en';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Color(0xFFBDC8D0),
                                        offset: Offset(0, 2))
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.translate,
                                        size: 16, color: Color(0xFF006689)),
                                    const SizedBox(width: 5),
                                    Text(
                                      isUr
                                          ? '🌐 اردو ⇄ English'
                                          : '🌐 English ⇄ اردو',
                                      style: const TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF006689)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAE8E2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    _cancelSpeechRequested = true;
                                    audioTimer?.cancel();
                                    await flutterTts.stop();
                                    if (!mounted) return;
                                    setState(() {
                                      currentGrade = 'pg';
                                      currentlyPlayingId = null;
                                      audioProgress = 0.0;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: currentGrade == 'pg'
                                          ? const Color(0xFF006689)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(26),
                                      boxShadow: currentGrade == 'pg'
                                          ? const [
                                              BoxShadow(
                                                  color: Color(0xFF004D68),
                                                  offset: Offset(0, 3))
                                            ]
                                          : [],
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(
                                      children: [
                                        Text(
                                          isUr
                                              ? '👶 پلے گروپ (3-4)'
                                              : '👶 Play Group (3-4)',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: currentGrade == 'pg'
                                                ? Colors.white
                                                : const Color(0xFF1B1C19),
                                          ),
                                        ),
                                        Text(
                                          isUr
                                              ? '${pgDuas.length} دعائیں'
                                              : '${pgDuas.length} Duas',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: currentGrade == 'pg'
                                                ? Colors.white.withOpacity(0.9)
                                                : const Color(0xFF6E7980),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    _cancelSpeechRequested = true;
                                    audioTimer?.cancel();
                                    await flutterTts.stop();
                                    if (!mounted) return;
                                    setState(() {
                                      currentGrade = 'kg';
                                      currentlyPlayingId = null;
                                      audioProgress = 0.0;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: currentGrade == 'kg'
                                          ? const Color(0xFF006689)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(26),
                                      boxShadow: currentGrade == 'kg'
                                          ? const [
                                              BoxShadow(
                                                  color: Color(0xFF004D68),
                                                  offset: Offset(0, 3))
                                            ]
                                          : [],
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(
                                      children: [
                                        Text(
                                          isUr
                                              ? '🎒 کنڈرگارٹن (4-5)'
                                              : '🎒 Kindergarten (4-5)',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: currentGrade == 'kg'
                                                ? Colors.white
                                                : const Color(0xFF1B1C19),
                                          ),
                                        ),
                                        Text(
                                          isUr
                                              ? '${kgDuas.length} دعائیں'
                                              : '${kgDuas.length} Duas',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: currentGrade == 'kg'
                                                ? Colors.white.withOpacity(0.9)
                                                : const Color(0xFF6E7980),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: activeList.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final dua = activeList[index];
                            final bool isClaimed =
                                claimedRewards.contains(dua.id);
                            final bool isPlaying = currentlyPlayingId == dua.id;

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0xFFDBDAD4),
                                      offset: Offset(0, 6))
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFC2E8FF),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          isUr
                                              ? dua.categoryUr
                                              : dua.categoryEn,
                                          style: const TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF001E2C)),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isClaimed
                                              ? const Color(0xFF73FDA3)
                                              : const Color(0xFFF0EEE8),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              isClaimed
                                                  ? Icons.check_circle
                                                  : Icons.star,
                                              size: 14,
                                              color: isClaimed
                                                  ? const Color(0xFF00210D)
                                                  : const Color(0xFFFFAA1D),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              isClaimed
                                                  ? (isUr
                                                      ? 'مکمل'
                                                      : 'Completed')
                                                  : '+1 Star',
                                              style: TextStyle(
                                                fontFamily: 'Rubik',
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: isClaimed
                                                    ? const Color(0xFF00210D)
                                                    : const Color(0xFF3E484F),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Stack(
                                      children: [
                                        Image.asset(
                                          dua.imagePath,
                                          height: 160,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Container(
                                            height: 160,
                                            color: const Color(0xFFC2E8FF),
                                            alignment: Alignment.center,
                                            child: const Icon(Icons.mosque,
                                                size: 50,
                                                color: Color(0xFF006689)),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 10,
                                          left: 12,
                                          right: 12,
                                          child: Text(
                                            isUr ? dua.titleUr : dua.titleEn,
                                            style: TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                              shadows: [
                                                Shadow(
                                                    color: Colors.black
                                                        .withOpacity(0.5),
                                                    blurRadius: 6)
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14, horizontal: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F3EE),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      dua.arabic,
                                      textAlign: TextAlign.center,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF006689),
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    isUr
                                        ? dua.translationUr
                                        : dua.translationEn,
                                    style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1B1C19)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '💡 ${isUr ? dua.instructionUr : dua.instructionEn}',
                                    style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF3E484F)),
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: isPlaying ? audioProgress : 0.0,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFEAE8E2),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                              Color(0xFF24BC6B)),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 48,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: isPlaying
                                                  ? const Color(0xFF006689)
                                                  : const Color(0xFFC2E8FF),
                                              foregroundColor: isPlaying
                                                  ? Colors.white
                                                  : const Color(0xFF001E2C),
                                              elevation: 2,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          24)),
                                            ),
                                            onPressed: () =>
                                                _toggleAudioPlay(dua),
                                            icon: Icon(
                                                isPlaying
                                                    ? Icons.pause_circle
                                                    : Icons.play_circle,
                                                size: 22),
                                            label: Text(
                                              isPlaying
                                                  ? (isUr
                                                      ? 'جاری ہے...'
                                                      : 'Playing...')
                                                  : (isUr ? 'سنیں' : 'Listen'),
                                              style: const TextStyle(
                                                  fontFamily: 'Rubik',
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: SizedBox(
                                          height: 48,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: isClaimed
                                                  ? const Color(0xFFE4E2DD)
                                                  : const Color(0xFFFFAA1D),
                                              foregroundColor: isClaimed
                                                  ? const Color(0xFF6E7980)
                                                  : const Color(0xFF2A1800),
                                              elevation: isClaimed ? 0 : 2,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          24)),
                                            ),
                                            onPressed: isClaimed
                                                ? null
                                                : () => _claimReward(dua),
                                            icon: Icon(
                                                Icons.stars,
                                                size: 20,
                                                color: isClaimed
                                                    ? const Color(0xFF6E7980)
                                                    : const Color(0xFF2A1800)),
                                            label: Text(
                                              isClaimed
                                                  ? (isUr
                                                      ? 'حاصل شدہ'
                                                      : 'Earned')
                                                  : (isUr
                                                      ? 'پڑھیں اور کمائیں'
                                                      : 'Recite & Earn'),
                                              style: const TextStyle(
                                                  fontFamily: 'Rubik',
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}