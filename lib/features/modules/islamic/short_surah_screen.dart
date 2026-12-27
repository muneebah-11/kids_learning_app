import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart';
import 'package:kids_learning_app/services/admin_content_sync.dart';

class SurahModel {
  final int id;
  final String syncKey;
  final String titleEn;
  final String titleUr;
  final String subEn;
  final String subUr;
  final String versesTag;
  final String arabic;
  final String transEn;
  final String transUr;
  final int audioSeconds;
  final String audioTag;
  final int rewardStars;
  final String assetImagePath;
  final String stage; // 'pg' | 'kg'

  const SurahModel({
    required this.id,
    this.syncKey = '',
    required this.titleEn,
    required this.titleUr,
    required this.subEn,
    required this.subUr,
    required this.versesTag,
    required this.arabic,
    required this.transEn,
    required this.transUr,
    required this.audioSeconds,
    required this.audioTag,
    required this.rewardStars,
    required this.assetImagePath,
    required this.stage,
  });

  factory SurahModel.fromMap(Map<String, dynamic> map) {
    final rawStage =
        (map['stage'] ?? map['section_grade'] ?? map['grade'] ?? 'pg')
            .toString()
            .trim()
            .toLowerCase();
    final normalizedStage =
        (rawStage.contains('kg') || rawStage.contains('kinder')) ? 'kg' : 'pg';

    final titleEn =
        (map['title_en'] ?? map['titleEn'] ?? map['title'] ?? '').toString();
    final titleUr = (map['title_ur'] ?? map['titleUr'] ?? titleEn).toString();
    final subEn =
        (map['sub_en'] ?? map['subEn'] ?? map['subtitle_en'] ?? '').toString();
    final subUr =
        (map['sub_ur'] ?? map['subUr'] ?? map['subtitle_ur'] ?? subEn)
            .toString();

    final versesCount = map['verses_count'] ?? map['versesCount'];
    final versesTag = (map['verses_tag'] ??
            map['versesTag'] ??
            (versesCount != null ? '🌟 $versesCount Verses' : '🌟 Short Surah'))
        .toString();

    final rawIdStr = (map['id'] ?? '').toString().trim();
    final parsedInt = int.tryParse(rawIdStr);
    final stableId = parsedInt ??
        (rawIdStr.isEmpty ? 0 : (rawIdStr.hashCode.abs() % 900000) + 1000);

    return SurahModel(
      id: stableId,
      syncKey: rawIdStr.isEmpty ? '$stableId' : rawIdStr,
      titleEn: titleEn,
      titleUr: titleUr,
      subEn: subEn,
      subUr: subUr,
      versesTag: versesTag,
      arabic: (map['arabic'] ?? map['arabic_text'] ?? '').toString(),
      transEn:
          (map['trans_en'] ?? map['transEn'] ?? map['translation_en'] ?? '')
              .toString(),
      transUr:
          (map['trans_ur'] ?? map['transUr'] ?? map['translation_ur'] ?? '')
              .toString(),
      audioSeconds: (map['audio_seconds'] as int?) ??
          (map['audioSeconds'] as int?) ??
          30,
      audioTag: (map['audio_tag'] ?? map['audioTag'] ?? 'Verse-by-Verse Pace')
          .toString(),
      rewardStars: (map['reward_stars'] as int?) ??
          (map['rewardStars'] as int?) ??
          2,
      assetImagePath: (map['asset_image_path'] ??
              map['assetImagePath'] ??
              (normalizedStage == 'kg'
                  ? 'assets/images/surah_icon_1.png'
                  : 'assets/images/surah_icon_2.png'))
          .toString(),
      stage: normalizedStage,
    );
  }
}

class ShortSurahsScreen extends StatefulWidget {
  final int? childId;
  final int initialStars;
  final ValueChanged<int>? onStarsSaved;

  const ShortSurahsScreen({
    super.key,
    this.childId,
    this.initialStars = 0,
    this.onStarsSaved,
  });

  @override
  State<ShortSurahsScreen> createState() => _ShortSurahsScreenState();
}

class _ShortSurahsScreenState extends State<ShortSurahsScreen> {
  String currentStage = 'pg'; // 'pg' | 'kg'
  String childGrade = 'pg'; // 'pg' | 'kg'
  int? resolvedChildId;
  String resolvedChildName = 'Child';
  bool isUrduLanguage = false;
  late int totalStars;

  int? currentlyPlayingId;
  int currentAudioProgressMs = 0;
  int currentVerseIndex = 0;
  int totalVersesCount = 0;
  Timer? audioTimer;
  int _playbackSessionId = 0;
  Completer<void>? _currentVerseCompleter;

  final Set<int> completedSurahs = {};
  late FlutterTts flutterTts;
  List<SurahModel> activeSurahsSource = [];
  List<SurahModel> _dbSurahs = [];
  List<SurahModel> _firestoreSurahs = [];
  StreamSubscription<List<AdminSyncedItem>>? _islamicStreamSub;

  static const List<SurahModel> defaultSurahsList = [
    // --- PLAY GROUP (3-4) ---
    SurahModel(
      id: 1,
      syncKey: 'surah_1',
      titleEn: 'Surah Al-Fatihah',
      titleUr: 'سورۃ الفاتحہ',
      subEn: 'The Opening',
      subUr: 'الفاتحہ • آغاز',
      versesTag: '🌟 7 Verses',
      arabic:
          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ ۝',
      transEn:
          "In the name of Allah, the Entirely Merciful, the Especially Merciful. All praise is due to Allah, Lord of the worlds. The Entirely Merciful, the Especially Merciful. Sovereign of the Day of Recompense. It is You we worship and You we ask for help. Guide us to the straight path — the path of those upon whom You have bestowed favor, not of those who have evoked anger or of those who are astray.",
      transUr:
          'شروع اللہ کے نام سے جو بڑا مہربان نہایت رحم والا ہے۔ سب تعریفیں اللہ ہی کے لیے ہیں جو تمام جہانوں کا رب ہے۔ بڑا مہربان نہایت رحم والا ہے۔ جزا کے دن کا مالک ہے۔ ہم تیری ہی عبادت کرتے ہیں اور تجھ ہی سے مدد مانگتے ہیں۔ ہمیں سیدھا راستہ دکھا۔ ان لوگوں کا راستہ جن پر تو نے انعام کیا، نہ کہ ان کا جن پر تیرا غضب ہوا اور نہ بھٹکنے والوں کا۔',
      audioSeconds: 40,
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: 2,
      assetImagePath: 'assets/images/surah_icon_1.png',
      stage: 'pg',
    ),
    SurahModel(
      id: 2,
      syncKey: 'surah_2',
      titleEn: 'Surah Al-Ikhlas',
      titleUr: 'سورۃ الاخلاص',
      subEn: 'The Sincerity',
      subUr: 'الاخلاص • توحید',
      versesTag: '🌟 4 Verses',
      arabic:
          'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ ۝',
      transEn:
          "Say, 'He is Allah, who is One, Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent.'",
      transUr:
          'کہہ دیجیے کہ وہ اللہ ایک ہے۔ اللہ بے نیاز ہے۔ نہ اس نے کسی کو جنا اور نہ وہ کسی سے جنا گیا۔ اور نہ کوئی اس کے برابر ہے۔',
      audioSeconds: 24,
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: 2,
      assetImagePath: 'assets/images/surah_icon_2.png',
      stage: 'pg',
    ),
    SurahModel(
      id: 3,
      syncKey: 'surah_3',
      titleEn: 'Surah Al-Kawthar',
      titleUr: 'سورۃ الکوثر',
      subEn: 'The Abundance',
      subUr: 'الکوثر • خیرِ کثیر',
      versesTag: '🌟 3 Verses',
      arabic:
          'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ ۝ فَصَلِّ لِرَبِّكَ وَانْحَرْ ۝ إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ ۝',
      transEn:
          'Indeed, We have granted you, [O Muhammad], al-Kawthar. So pray to your Lord and sacrifice [to Him alone]. Indeed, your enemy is the one cut off.',
      transUr:
          'بے شک ہم نے آپ کو کوثر عطا فرمائی۔ پس اپنے رب کے لیے نماز پڑھیں اور قربانی کریں۔ بے شک آپ کا دشمن ہی بے نام و نشان ہے۔',
      audioSeconds: 18,
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: 2,
      assetImagePath: 'assets/images/surah_icon_3.png',
      stage: 'pg',
    ),

    // --- KINDERGARTEN (4-5) ---
    SurahModel(
      id: 4,
      syncKey: 'surah_4',
      titleEn: 'Surah Al-Falaq',
      titleUr: 'سورۃ الفلق',
      subEn: 'The Daybreak',
      subUr: 'الفلق • صبح کی پناہ',
      versesTag: '🌟 5 Verses',
      arabic:
          'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ ۝',
      transEn:
          "Say, 'I seek refuge in the Lord of daybreak, from the evil of that which He created, and from the evil of darkness when it settles, and from the evil of the blowers in knots, and from the evil of an envier when he envies.'",
      transUr:
          'کہہ دیجیے میں صبح کے رب کی پناہ مانگتا ہوں۔ ہر اس چیز کے شر سے جو اس نے پیدا کی۔ اور اندھیری رات کے شر سے جب وہ چھا جائے۔ اور گرہوں میں پھونک مارنے والیوں کے شر سے۔ اور حسد کرنے والے کے شر سے جب وہ حسد کرے۔',
      audioSeconds: 30,
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: 2,
      assetImagePath: 'assets/images/surah_icon_1.png',
      stage: 'kg',
    ),
    SurahModel(
      id: 5,
      syncKey: 'surah_5',
      titleEn: 'Surah An-Nas',
      titleUr: 'سورۃ الناس',
      subEn: 'Mankind',
      subUr: 'الناس • ربِ کائنات کی پناہ',
      versesTag: '🌟 6 Verses',
      arabic:
          'قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ ۝',
      transEn:
          "Say, 'I seek refuge in the Lord of mankind, the Sovereign of mankind, the God of mankind, from the evil of the retreating whisperer — who whispers [evil] into the breasts of mankind — from among the jinn and mankind.'",
      transUr:
          'کہہ دیجیے میں لوگوں کے رب کی پناہ مانگتا ہوں۔ لوگوں کے بادشاہ کی۔ لوگوں کے معبود کی۔ پیچھے ہٹ کر وسوسہ ڈالنے والے کے شر سے۔ جو لوگوں کے سینوں میں وسوسہ ڈالتا ہے۔ جنوں میں سے ہو یا انسانوں میں سے۔',
      audioSeconds: 34,
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: 2,
      assetImagePath: 'assets/images/surah_icon_2.png',
      stage: 'kg',
    ),
    SurahModel(
      id: 6,
      syncKey: 'surah_6',
      titleEn: 'Surah Al-Kafirun',
      titleUr: 'سورۃ الکافرون',
      subEn: 'The Disbelievers',
      subUr: 'الکافرون • عقیدہ و استقامت',
      versesTag: '🌟 6 Verses',
      arabic:
          'قُلْ يَا أَيُّهَا الْكَافِرُونَ ۝ لَا أَعْبُدُ مَا تَعْبُدُونَ ۝ وَلَا أَنتُمْ عَابِدُونَ مَا أَعْبُدُ ۝ وَلَا أَنَا عَابِدٌ مَّا عَبَدتُّمْ ۝ وَلَا أَنتُمْ عَابِدُونَ مَا أَعْبُدُ ۝ لَكُمْ دِينُكُمْ وَلِيَ دِينِ ۝',
      transEn:
          "Say, 'O disbelievers, I do not worship what you worship. Nor are you worshippers of what I worship. Nor will I be a worshipper of what you worship. Nor will you be worshippers of what I worship. For you is your religion, and for me is my religion.'",
      transUr:
          'کہہ دیجیے اے کافرو! میں ان کی عبادت نہیں کرتا جن کی تم عبادت کرتے ہو۔ اور نہ تم اس کی عبادت کرنے والے ہو جس کی میں عبادت کرتا ہوں۔ اور نہ میں ان کی عبادت کرنے والا ہوں جن کی تم نے عبادت کی۔ اور نہ تم اس کی عبادت کرنے والے ہو جس کی میں عبادت کرتا ہوں۔ تمہارے لیے تمہارا دین اور میرے لیے میرا دین۔',
      audioSeconds: 36,
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: 2,
      assetImagePath: 'assets/images/surah_icon_3.png',
      stage: 'kg',
    ),
  ];

  @override
  void initState() {
    super.initState();
    totalStars = widget.initialStars;
    activeSurahsSource = List<SurahModel>.from(defaultSurahsList);
    _initTts();
    _loadChildAndProgress();
    _bindFirestoreIslamicSync();
  }

  @override
  void didUpdateWidget(covariant ShortSurahsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _stopPlayback();
      completedSurahs.clear();
      totalStars = widget.initialStars;
      _loadChildAndProgress();
    }
  }

  Future<void> _initTts() async {
    flutterTts = FlutterTts();
    try {
      await flutterTts.setLanguage("ar-SA");
      await flutterTts.setSpeechRate(0.32);
      await flutterTts.setVolume(0.78);
      await flutterTts.setPitch(0.96);
      await flutterTts.awaitSpeakCompletion(true);

      flutterTts.setCompletionHandler(() {
        final completer = _currentVerseCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      });

      flutterTts.setCancelHandler(() {
        final completer = _currentVerseCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      });

      flutterTts.setErrorHandler((_) {
        final completer = _currentVerseCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      });
    } catch (e) {
      debugPrint('ShortSurahs TTS init error: $e');
    }
  }

  String _normalizeImagePath(String rawPath, String stage) {
    String val = rawPath.trim().replaceAll('"', '').replaceAll('\\', '/');
    if (val.isEmpty) {
      return stage == 'kg'
          ? 'assets/images/surah_icon_1.png'
          : 'assets/images/surah_icon_2.png';
    }
    if (val.startsWith('assets/')) return val;
    if (val.startsWith('images/')) return 'assets/$val';
    return 'assets/images/$val';
  }

  bool _isSurahCategory(String rawCategory) {
    final cat = rawCategory.trim().toLowerCase();
    return cat.contains('surah') || cat.contains('quran');
  }

  SurahModel _surahFromSyncedItem(AdminSyncedItem item) {
    final stage = item.ageGroup == '4-5' ? 'kg' : 'pg';
    final cleanId = item.id.trim();
    final parsedInt = int.tryParse(cleanId);
    final stableId = parsedInt ?? ((cleanId.hashCode.abs() % 900000) + 1000);
    final titleEn = item.titleEn.isNotEmpty
        ? item.titleEn
        : (item.questionEn.isNotEmpty
            ? item.questionEn
            : cleanId.replaceAll('_', ' '));
    final titleUr = item.titleUr.isNotEmpty ? item.titleUr : titleEn;
    final arabic = item.arabic.isNotEmpty ? item.arabic : titleEn;
    final verses = _splitIntoVerses(arabic);

    return SurahModel(
      id: stableId,
      syncKey: cleanId,
      titleEn: titleEn,
      titleUr: titleUr,
      subEn: item.category.isNotEmpty ? item.category : 'Short Surah',
      subUr: 'مختصر سورت',
      versesTag: '🌟 ${verses.length} Verses',
      arabic: arabic,
      transEn: titleEn,
      transUr: titleUr,
      audioSeconds: math.max(18, verses.length * 6),
      audioTag: 'Verse-by-Verse Pace',
      rewardStars: item.starsReward > 0 ? item.starsReward : 2,
      assetImagePath: _normalizeImagePath(item.imagePath, stage),
      stage: stage,
    );
  }

  void _recomputeSurahsList() {
    final baseList = _dbSurahs.isNotEmpty ? _dbSurahs : defaultSurahsList;
    final removedIds = AdminContentScan.instance.lastRemovedIslamicIds.value;

    final merged = AdminContentScan.instance.mergeWithBaseList<SurahModel>(
      baseItems: baseList,
      adminItems: _firestoreSurahs
          .map((s) => AdminSyncedItem(
                id: s.syncKey.isNotEmpty ? s.syncKey : '${s.id}',
                moduleId: 'islamic_content',
                ageGroup: s.stage == 'kg' ? '4-5' : '3-4',
                subModule: 'short_surahs',
                itemType: 'lesson',
                starsReward: s.rewardStars,
                order: s.id,
                questionEn: s.titleEn,
                questionUr: s.titleUr,
                correctAnswer: s.arabic,
                options: const [],
                category: s.subEn,
                arabic: s.arabic,
                titleEn: s.titleEn,
                titleUr: s.titleUr,
                imagePath: s.assetImagePath,
                isAdminItem: true,
              ))
          .toList(),
      getId: (s) => s.syncKey.isNotEmpty ? s.syncKey : '${s.id}',
      removedAdminIds: removedIds,
      convertItem: (admin, existing) => SurahModel(
        id: existing?.id ?? ((admin.id.hashCode.abs() % 900000) + 1000),
        syncKey: admin.id,
        titleEn: admin.titleEn.isNotEmpty
            ? admin.titleEn
            : (existing?.titleEn ?? admin.id),
        titleUr: admin.titleUr.isNotEmpty
            ? admin.titleUr
            : (existing?.titleUr ?? admin.titleEn),
        subEn: existing?.subEn ??
            (admin.category.isNotEmpty ? admin.category : 'Short Surah'),
        subUr: existing?.subUr ?? 'مختصر سورت',
        versesTag: existing?.versesTag ??
            '🌟 ${_splitIntoVerses(admin.arabic).length} Verses',
        arabic: admin.arabic.isNotEmpty
            ? admin.arabic
            : (existing?.arabic ?? admin.titleEn),
        transEn: existing?.transEn ??
            (admin.titleEn.isNotEmpty ? admin.titleEn : ''),
        transUr: existing?.transUr ??
            (admin.titleUr.isNotEmpty ? admin.titleUr : ''),
        audioSeconds: existing?.audioSeconds ??
            math.max(18, _splitIntoVerses(admin.arabic).length * 6),
        audioTag: existing?.audioTag ?? 'Verse-by-Verse Pace',
        rewardStars: existing?.rewardStars ?? 2,
        assetImagePath: admin.imagePath.isNotEmpty
            ? _normalizeImagePath(
                admin.imagePath,
                admin.ageGroup == '4-5' ? 'kg' : 'pg',
              )
            : (existing?.assetImagePath ?? 'assets/images/surah_icon_1.png'),
        stage: admin.ageGroup == '4-5' ? 'kg' : 'pg',
      ),
    );

    if (!mounted) return;
    setState(() {
      activeSurahsSource = merged;
    });
  }

  void _applySyncedIslamicItems(List<AdminSyncedItem> items) {
    final surahs = <SurahModel>[];
    for (final item in items) {
      if (item.isDeleted || item.id.isEmpty) continue;
      if (!_isSurahCategory(item.category)) continue;
      surahs.add(_surahFromSyncedItem(item));
    }
    _firestoreSurahs = surahs;
    _recomputeSurahsList();
  }

  void _bindFirestoreIslamicSync() {
    AdminContentScan.instance.fetchIslamicItems().then((items) {
      if (mounted) _applySyncedIslamicItems(items);
    }).catchError((_) {});

    _islamicStreamSub =
        AdminContentScan.instance.streamIslamicItems().listen((items) {
      if (mounted) _applySyncedIslamicItems(items);
    }, onError: (e) {
      debugPrint('ShortSurahs Firestore stream error: $e');
    });
  }

  List<String> _splitIntoVerses(String arabicText) {
    final cleaned = arabicText.trim();
    if (cleaned.isEmpty) return [];

    final rawParts = cleaned.split(RegExp(r'(?:۝|\r?\n)+'));
    final verses = <String>[];

    for (final part in rawParts) {
      final item = part.trim();
      if (item.isNotEmpty) {
        verses.add(item);
      }
    }

    if (verses.isNotEmpty) return verses;
    return [cleaned];
  }

  Future<void> _stopPlayback() async {
    _playbackSessionId++;
    audioTimer?.cancel();
    audioTimer = null;

    final completer = _currentVerseCompleter;
    _currentVerseCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }

    try {
      await flutterTts.stop();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      currentlyPlayingId = null;
      currentAudioProgressMs = 0;
      currentVerseIndex = 0;
      totalVersesCount = 0;
    });
  }

  String _inferGradeFromChild(ChildProfile? child) {
    if (child == null) return 'pg';

    final prog = child.classProgram.trim().toLowerCase();
    if (prog.contains('kg') || prog.contains('kinder')) {
      return 'kg';
    }
    if (prog.contains('pg') || prog.contains('play')) {
      return 'pg';
    }

    final ageNum = int.tryParse(
      RegExp(r'\d+').firstMatch(child.age)?.group(0) ?? '',
    );
    if (ageNum != null) {
      return ageNum <= 3 ? 'pg' : 'kg';
    }

    return 'pg';
  }

  Future<void> _loadDynamicSurahsFromDb() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND (name LIKE '%islamic%' OR name LIKE '%surah%' OR name LIKE '%content%')",
      );

      final List<SurahModel> loaded = [];
      for (final t in tables) {
        final tableName = t['name']?.toString() ?? '';
        if (tableName.isEmpty) continue;

        final rows = await db.query(tableName);
        for (final row in rows) {
          final category =
              (row['category'] ?? row['module'] ?? row['type'] ?? '')
                  .toString()
                  .toLowerCase();
          if (category.contains('surah') || tableName.contains('surah')) {
            final model = SurahModel.fromMap(row);
            if (model.titleEn.isNotEmpty && model.arabic.isNotEmpty) {
              loaded.add(model);
            }
          }
        }
        if (loaded.isNotEmpty) break;
      }

      if (loaded.isNotEmpty && mounted) {
        _dbSurahs = loaded;
        _recomputeSurahsList();
      }
    } catch (e) {
      debugPrint('ShortSurahs dynamic load fallback: $e');
    }
  }

  Future<void> _loadChildAndProgress() async {
    try {
      await DatabaseHelper.instance.database;
      await _loadDynamicSurahsFromDb();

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
      final int syncedStars = math.max(totalStars, report.totalStars);

      if (!mounted) return;
      setState(() {
        resolvedChildId = childId;
        resolvedChildName = (activeChild?.name.trim().isNotEmpty ?? false)
            ? activeChild!.name.trim()
            : 'Child';
        childGrade = resolvedGrade;
        currentStage = resolvedGrade;
        totalStars = syncedStars;
      });
      widget.onStarsSaved?.call(totalStars);
    } catch (e) {
      debugPrint('ShortSurahs load progress error: $e');
    }
  }

  bool _canEarnInStage(String stage) => stage == childGrade;

  @override
  void dispose() {
    _islamicStreamSub?.cancel();
    _playbackSessionId++;
    audioTimer?.cancel();
    flutterTts.stop();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.stars, color: Color(0xFFFFAA1D), size: 22),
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
        backgroundColor: const Color(0xFF004D68),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(milliseconds: 2400),
      ),
    );
  }

  Future<void> _toggleAudioPlay(SurahModel surah) async {
    if (currentlyPlayingId == surah.id) {
      await _stopPlayback();
      return;
    }

    await _stopPlayback();
    final int sessionId = _playbackSessionId;
    final List<String> verses = _splitIntoVerses(surah.arabic);
    if (verses.isEmpty) return;

    final int totalDurationMs = surah.audioSeconds * 1000;
    const int intervalStep = 200;

    if (!mounted) return;
    setState(() {
      currentlyPlayingId = surah.id;
      currentAudioProgressMs = 0;
      currentVerseIndex = 1;
      totalVersesCount = verses.length;
    });

    audioTimer =
        Timer.periodic(const Duration(milliseconds: intervalStep), (timer) {
      if (!mounted || sessionId != _playbackSessionId) {
        timer.cancel();
        return;
      }
      setState(() {
        if (currentAudioProgressMs + intervalStep < totalDurationMs) {
          currentAudioProgressMs += intervalStep;
        }
      });
    });

    try {
      await flutterTts.setLanguage("ar-SA");
      await flutterTts.setSpeechRate(0.32);
      await flutterTts.setVolume(0.78);
      await flutterTts.setPitch(0.96);
    } catch (e) {
      debugPrint('ShortSurahs TTS configure error: $e');
    }

    for (int i = 0; i < verses.length; i++) {
      if (!mounted || sessionId != _playbackSessionId) break;

      setState(() {
        currentVerseIndex = i + 1;
        currentAudioProgressMs =
            ((i / verses.length) * totalDurationMs).round();
      });

      final completer = Completer<void>();
      _currentVerseCompleter = completer;

      try {
        await flutterTts.speak(verses[i]);
        await completer.future.timeout(
          const Duration(seconds: 25),
          onTimeout: () {},
        );
      } catch (e) {
        debugPrint('ShortSurahs verse speak error: $e');
      } finally {
        if (_currentVerseCompleter == completer) {
          _currentVerseCompleter = null;
        }
      }

      if (!mounted || sessionId != _playbackSessionId) break;

      if (i < verses.length - 1) {
        await Future.delayed(const Duration(milliseconds: 900));
      }
    }

    if (!mounted || sessionId != _playbackSessionId) return;

    audioTimer?.cancel();
    audioTimer = null;
    setState(() {
      currentAudioProgressMs = totalDurationMs;
      currentlyPlayingId = null;
      currentVerseIndex = 0;
      totalVersesCount = 0;
    });

    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted && sessionId == _playbackSessionId) {
        setState(() {
          currentAudioProgressMs = 0;
        });
      }
    });

    _showToast(
      isUrduLanguage
          ? 'ماشاء اللہ! تلاوت مکمل ہو گئی۔ ⭐'
          : 'MashaAllah! Recitation Completed! ⭐',
    );
  }

  Future<void> _awardStars(SurahModel surah) async {
    if (!_canEarnInStage(surah.stage)) {
      final String childSectionLabel = childGrade == 'kg'
          ? (isUrduLanguage ? 'کنڈرگارٹن (4-5)' : 'Kindergarten (4-5)')
          : (isUrduLanguage ? 'پلے گروپ (3-4)' : 'Play Group (3-4)');
      _showToast(
        isUrduLanguage
            ? 'یہ سیکشن آپ کی پروفائل ($childSectionLabel) سے مختلف ہے، اس لیے ستارے شامل نہیں ہوں گے۔'
            : 'Section does not match your profile ($childSectionLabel). Stars only earn in your own section!',
      );
      return;
    }

    if (completedSurahs.contains(surah.id)) {
      _showToast(
        isUrduLanguage
            ? 'آپ پہلے ہی اس سورت کے ستارے حاصل کر چکے ہیں!'
            : 'You already collected stars for this Surah!',
      );
      return;
    }

    final int expectedStars = totalStars + surah.rewardStars;

    setState(() {
      completedSurahs.add(surah.id);
      totalStars = expectedStars;
    });
    widget.onStarsSaved?.call(totalStars);

    try {
      await DatabaseHelper.instance.database;
      final int childId = resolvedChildId ??
          await DatabaseHelper.instance.resolveTargetChildId(widget.childId);
      resolvedChildId = childId;

      final stageSurahs =
          activeSurahsSource.where((s) => s.stage == surah.stage).length;
      final syncId = surah.syncKey.isNotEmpty ? surah.syncKey : '${surah.id}';

      await DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: 'surah_${syncId}_${surah.stage}',
        subjectKey: 'islamic',
        starsEarned: surah.rewardStars,
        completedLessons: 1,
        totalLessons: stageSurahs > 0 ? stageSurahs : 1,
        minutesSpent: 1,
        sectionGrade: surah.stage,
      );

      await AdminContentScan.instance.recordProgressAndSync(
        childId: childId,
        childName: resolvedChildName,
        ageGroup: surah.stage == 'kg' ? '4-5 Years' : '3-4 Years',
        moduleId: 'islamic_content',
        itemId: syncId,
        stars: surah.rewardStars,
        subjectKey: 'islamic',
        subModule: 'short_surahs',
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
      });
      widget.onStarsSaved?.call(totalStars);
    } catch (e) {
      debugPrint('ShortSurahs save progress error: $e');
      if (!mounted) return;
      setState(() {
        totalStars = expectedStars;
      });
      widget.onStarsSaved?.call(totalStars);
    }

    _showToast(
      isUrduLanguage
          ? 'ماشاءاللہ! ${surah.titleUr} کی تلاوت پر +${surah.rewardStars} ستارے ملے! ⭐'
          : 'MashaAllah! +${surah.rewardStars} ⭐ for reciting ${surah.titleEn}!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<SurahModel> activeSurahs =
        activeSurahsSource.where((s) => s.stage == currentStage).toList();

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
                      horizontal: 12.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () async {
                                await _stopPlayback();
                                if (!context.mounted) return;
                                Navigator.of(context).pop();
                              },
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAE8E2),
                                  borderRadius: BorderRadius.circular(19),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(Icons.arrow_back,
                                    color: Color(0xFF004D68), size: 20),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isUrduLanguage
                                        ? 'چھوٹی سورتیں'
                                        : 'Short Surahs',
                                    style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF1B1C19)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    isUrduLanguage
                                        ? 'تلاوت و حفظ'
                                        : 'Recitation & Audio',
                                    style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF40484D)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () {
                              setState(() {
                                isUrduLanguage = !isUrduLanguage;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAE8E2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                'EN⇄UR',
                                style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B1C19)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFDDB6),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0xFFFFB958),
                                    offset: Offset(0, 2))
                              ],
                            ),
                            child: Text(
                              '⭐ $totalStars',
                              style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF2A1800)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Directionality(
                  textDirection:
                      isUrduLanguage ? TextDirection.rtl : TextDirection.ltr,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                                    await _stopPlayback();
                                    if (!mounted) return;
                                    setState(() {
                                      currentStage = 'pg';
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    decoration: BoxDecoration(
                                      color: currentStage == 'pg'
                                          ? const Color(0xFF004D68)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(26),
                                      boxShadow: currentStage == 'pg'
                                          ? const [
                                              BoxShadow(
                                                  color: Color(0xFF003348),
                                                  offset: Offset(0, 3))
                                            ]
                                          : [],
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      isUrduLanguage
                                          ? '👶 پلے گروپ (3-4)'
                                          : '👶 Play Group (3-4)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: currentStage == 'pg'
                                            ? Colors.white
                                            : const Color(0xFF1B1C19),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    await _stopPlayback();
                                    if (!mounted) return;
                                    setState(() {
                                      currentStage = 'kg';
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    decoration: BoxDecoration(
                                      color: currentStage == 'kg'
                                          ? const Color(0xFFFFAA1D)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(26),
                                      boxShadow: currentStage == 'kg'
                                          ? const [
                                              BoxShadow(
                                                  color: Color(0xFFD4880E),
                                                  offset: Offset(0, 3))
                                            ]
                                          : [],
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      isUrduLanguage
                                          ? '🎒 کنڈرگارٹن (4-5)'
                                          : '🎒 Kindergarten (4-5)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: currentStage == 'kg'
                                            ? const Color(0xFF2A1800)
                                            : const Color(0xFF1B1C19),
                                      ),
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
                          itemCount: activeSurahs.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final surah = activeSurahs[index];
                            final bool isPlaying = currentlyPlayingId == surah.id;
                            final bool isCompleted =
                                completedSurahs.contains(surah.id);

                            final double progressPercent = isPlaying
                                ? (currentAudioProgressMs /
                                        (surah.audioSeconds * 1000))
                                    .clamp(0.0, 1.0)
                                : 0.0;

                            final int elapsedSec = isPlaying
                                ? (currentAudioProgressMs ~/ 1000)
                                : 0;

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: const Color(0xFFBFC8CE)
                                        .withValues(alpha: 0.3)),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x12006689),
                                      offset: Offset(0, 8),
                                      blurRadius: 24)
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            child: Image.asset(
                                              surah.assetImagePath,
                                              width: 52,
                                              height: 52,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error,
                                                      stackTrace) =>
                                                  Container(
                                                width: 52,
                                                height: 52,
                                                color: const Color(0xFFC2E8FF),
                                                alignment: Alignment.center,
                                                child: const Icon(Icons.mosque,
                                                    color: Color(0xFF004D68)),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                isUrduLanguage
                                                    ? surah.titleUr
                                                    : surah.titleEn,
                                                style: const TextStyle(
                                                    fontFamily: 'Rubik',
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF006689)),
                                              ),
                                              Text(
                                                isUrduLanguage
                                                    ? surah.subUr
                                                    : surah.subEn,
                                                style: const TextStyle(
                                                    fontFamily: 'Nunito Sans',
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF40484D)),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFDDB6),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          surah.versesTag,
                                          style: const TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF2A1800)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F3EE),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: const Color(0xFFE4E2DD)),
                                    ),
                                    child: Text(
                                      surah.arabic,
                                      textAlign: TextAlign.right,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1B1C19),
                                        height: 2.0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    isUrduLanguage
                                        ? surah.transUr
                                        : surah.transEn,
                                    textAlign: isUrduLanguage
                                        ? TextAlign.right
                                        : TextAlign.left,
                                    textDirection: isUrduLanguage
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                    style: const TextStyle(
                                        fontFamily: 'Nunito Sans',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF40484D),
                                        height: 1.4),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0EEE8),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.graphic_eq,
                                                    size: 18,
                                                    color: Color(0xFF004D68)),
                                                const SizedBox(width: 4),
                                                Text(
                                                  isPlaying &&
                                                          totalVersesCount > 0
                                                      ? 'Ayat $currentVerseIndex/$totalVersesCount • 0:${elapsedSec < 10 ? '0' : ''}$elapsedSec'
                                                      : '0:${elapsedSec < 10 ? '0' : ''}$elapsedSec / 0:${surah.audioSeconds}',
                                                  style: const TextStyle(
                                                      fontFamily: 'Rubik',
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF40484D)),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              surah.audioTag,
                                              style: const TextStyle(
                                                  fontFamily: 'Rubik',
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF005229)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: progressPercent,
                                            minHeight: 6,
                                            backgroundColor:
                                                const Color(0xFFE4E2DD),
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                    Color>(Color(0xFFFFAA1D)),
                                          ),
                                        ),
                                      ],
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
                                                  ? const Color(0xFF004D68)
                                                  : const Color(0xFFEAE8E2),
                                              foregroundColor: isPlaying
                                                  ? Colors.white
                                                  : const Color(0xFF004D68),
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(24)),
                                            ),
                                            onPressed: () =>
                                                _toggleAudioPlay(surah),
                                            icon: Icon(
                                                isPlaying
                                                    ? Icons.pause
                                                    : Icons.play_arrow,
                                                size: 22),
                                            label: Text(
                                              isPlaying
                                                  ? (isUrduLanguage
                                                      ? 'روکیں'
                                                      : 'Pause')
                                                  : (isUrduLanguage
                                                      ? 'سنیں'
                                                      : 'Listen'),
                                              style: const TextStyle(
                                                  fontFamily: 'Rubik',
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: SizedBox(
                                          height: 48,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: isCompleted
                                                  ? const Color(0xFF73FDA3)
                                                  : const Color(0xFFFFAA1D),
                                              foregroundColor: isCompleted
                                                  ? const Color(0xFF00210D)
                                                  : const Color(0xFF2A1800),
                                              elevation: isCompleted ? 0 : 2,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(24)),
                                            ),
                                            onPressed: () =>
                                                _awardStars(surah),
                                            icon: Icon(
                                                isCompleted
                                                    ? Icons.check_circle
                                                    : Icons.mic,
                                                size: 20),
                                            label: Text(
                                              isCompleted
                                                  ? (isUrduLanguage
                                                      ? 'مکمل'
                                                      : 'Completed')
                                                  : (isUrduLanguage
                                                      ? 'پڑھیں +${surah.rewardStars} ⭐'
                                                      : 'Recite +${surah.rewardStars} ⭐'),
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