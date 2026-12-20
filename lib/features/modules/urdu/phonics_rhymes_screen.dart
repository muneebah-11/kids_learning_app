import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;

class PhonicItem {
  final String char;
  final String sound;
  final String title;
  final String subtitle;
  final String emoji;
  final String rhyme;
  final Color themeColor;

  const PhonicItem({
    required this.char,
    required this.sound,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.rhyme,
    required this.themeColor,
  });
}

String _resolvePhonicsGradeFromAge(dynamic childAge, dynamic childClass) {
  final String classStr = (childClass ?? '').toString().toLowerCase().trim();
  if (classStr.contains('kinder') ||
      classStr.contains('kg') ||
      classStr.contains('4-5') ||
      classStr.contains('کے جی')) {
    return 'kg';
  }
  if (classStr.contains('play') ||
      classStr.contains('pg') ||
      classStr.contains('3-4') ||
      classStr.contains('پلے گروپ')) {
    return 'pg';
  }

  final String ageStr = (childAge ?? '').toString().trim();
  final int? parsedAge = int.tryParse(ageStr);
  if (parsedAge != null) {
    return parsedAge >= 4 ? 'kg' : 'pg';
  }
  if (ageStr.contains('4') || ageStr.contains('5')) {
    return 'kg';
  }
  return 'pg';
}

Future<int> _resolvePhonicsChildId(int? providedChildId) async {
  final int targetId = await db_helper.DatabaseHelper.instance
      .resolveTargetChildId(providedChildId);
  await db_helper.DatabaseHelper.instance.setActiveChildId(targetId);
  return targetId;
}

class PhonicsAndRhymesScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const PhonicsAndRhymesScreen({
    Key? key,
    this.childId,
    this.childAge,
    this.childClass,
  }) : super(key: key);

  @override
  State<PhonicsAndRhymesScreen> createState() => _PhonicsAndRhymesScreenState();
}

class _PhonicsAndRhymesScreenState extends State<PhonicsAndRhymesScreen> {
  late String currentGrade; // 'pg' | 'kg'
  late String childAllowedGrade; // 'pg' | 'kg' based on child's age/class
  int totalStars = 0;
  String? activePlayingCard;
  FlutterTts? flutterTts;

  // Complete PG Letters: Alif to Seen (ا تا س)
  final List<PhonicItem> pgItems = const [
    PhonicItem(char: 'ا', sound: '/aa/', title: 'ا سے انار', subtitle: 'A... A... Anaar (Pomegranate)', emoji: '🍎', rhyme: 'ا سے انار، میٹھا اور لال!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'آ', sound: '/aa-madd/', title: 'آ سے آم', subtitle: 'Aa... Aa... Aam (Mango)', emoji: '🥭', rhyme: 'آ سے آم، پھلوں کا بادشاہ!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ب', sound: '/ba/', title: 'ب سے بلی', subtitle: 'B... B... Billi (Cat)', emoji: '🐱', rhyme: 'ب سے بلی، میانو میانو بولی!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'پ', sound: '/pa/', title: 'پ سے پنکھا', subtitle: 'P... P... Pankha (Fan)', emoji: '🪭', rhyme: 'پ سے پنکھا، ہوا چلائے سر سر!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ت', sound: '/ta/', title: 'ت سے تتلی', subtitle: 'T... T... Titli (Butterfly)', emoji: '🦋', rhyme: 'ت سے تتلی، رنگ برنگی اڑتی!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ٹ', sound: '/tta/', title: 'ٹ سے ٹماٹر', subtitle: 'Tt... Tt... Tamaatar (Tomato)', emoji: '🍅', rhyme: 'ٹ سے ٹماٹر، گول اور لال!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ث', sound: '/sa/', title: 'ث سے ثمر', subtitle: 'S... S... Samar (Fruits)', emoji: '🍇', rhyme: 'ث سے ثمر، میٹھے میٹھے پھل!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ج', sound: '/ja/', title: 'ج سے جگنو', subtitle: 'J... J... Jugnoo (Firefly)', emoji: '✨', rhyme: 'ج سے جگنو، رات کو چمکے تارے جیسا!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'چ', sound: '/cha/', title: 'چ سے چڑیا', subtitle: 'Ch... Ch... Chirya (Sparrow)', emoji: '🐦', rhyme: 'چ سے چڑیا، چوں چوں گائے!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ح', sound: '/ha/', title: 'ح سے حلوہ', subtitle: 'H... H... Halwa (Pudding)', emoji: '🍮', rhyme: 'ح سے حلوہ، گرم اور میٹھا!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'خ', sound: '/kha/', title: 'خ سے خرگوش', subtitle: 'Kh... Kh... Khargosh (Rabbit)', emoji: '🐰', rhyme: 'خ سے خرگوش، تیز دوڑے پیارا!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'د', sound: '/da/', title: 'د سے درخت', subtitle: 'D... D... Darakht (Tree)', emoji: '🌳', rhyme: 'د سے درخت، سایہ دے ٹھنڈا پیارا!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ڈ', sound: '/dda/', title: 'ڈ سے ڈھول', subtitle: 'Dd... Dd... Dhol (Drum)', emoji: '🥁', rhyme: 'ڈ سے ڈھول، دھم دھم باجے!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ذ', sound: '/za/', title: 'ذ سے ذخیرہ', subtitle: 'Z... Z... Zakheera (Treasure)', emoji: '💎', rhyme: 'ذ سے ذخیرہ، ہیروں کا خزانہ!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ر', sound: '/ra/', title: 'ر سے ریل گاڑی', subtitle: 'R... R... Rail Gaadi (Train)', emoji: '🚂', rhyme: 'ر سے ریل، چھک چھک چلتی گاڑی!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ڑ', sound: '/rra/', title: 'ڑ سے پہاڑ', subtitle: 'Rr... Rr... Pahaad (Mountain)', emoji: '⛰️', rhyme: 'ڑ سے پہاڑ، اونچا اور بڑا!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ز', sound: '/za/', title: 'ز سے زرافہ', subtitle: 'Z... Z... Zarafa (Giraffe)', emoji: '🦒', rhyme: 'ز سے زرافہ، لمبی گردن والا!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ژ', sound: '/zha/', title: 'ژ سے ژالہ باری', subtitle: 'Zh... Zh... Zhalabari (Hail)', emoji: '🌨️', rhyme: 'ژ سے ژالہ باری، برسے ٹھنڈے اولے!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'س', sound: '/sa/', title: 'س سے سیب', subtitle: 'S... S... Saib (Green Apple)', emoji: '🍏', rhyme: 'س سے سیب، صحت بخشے روزانہ!', themeColor: Color(0xFF005229)),
  ];

  // Complete KG Letters: Sheen to Yeh (ش تا ے)
  final List<PhonicItem> kgItems = const [
    PhonicItem(char: 'ش', sound: '/sha/', title: 'ش سے شیر', subtitle: 'Sh... Sh... Sher (Lion)', emoji: '🦁', rhyme: 'ش سے شیر، جنگل کا ہے راجہ بہادر!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ص', sound: '/sua/', title: 'ص سے صندوق', subtitle: 'S... S... Sandooq (Box)', emoji: '📦', rhyme: 'ص سے صندوق، بڑا سا ڈبا!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ض', sound: '/zua/', title: 'ض سے ضعیف', subtitle: 'Z... Z... Zaeef (Elder)', emoji: '👴', rhyme: 'ض سے ضعیف، بابا جی کا احترام کرو!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ط', sound: '/toy/', title: 'ط سے طوطا', subtitle: 'T... T... Tota (Parrot)', emoji: '🦜', rhyme: 'ط سے طوطا، مٹھو میاں بولے میٹھا بول!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ظ', sound: '/zoy/', title: 'ظ سے ظروف', subtitle: 'Z... Z... Zuroof (Pottery)', emoji: '🏺', rhyme: 'ظ سے ظروف، مٹی کے خوبصورت برتن!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ع', sound: '/ain/', title: 'ع سے عینک', subtitle: 'Aa... Aa... Ainak (Glasses)', emoji: '👓', rhyme: 'ع سے عینک، دادا ابو کی پیاری عینک!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'غ', sound: '/gha/', title: 'غ سے غبارہ', subtitle: 'Gh... Gh... Ghubara (Balloon)', emoji: '🎈', rhyme: 'غ سے غبارہ، ہوا میں اڑتا جائے!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ف', sound: '/fay/', title: 'ف سے فوارہ', subtitle: 'F... F... Fawara (Fountain)', emoji: '⛲', rhyme: 'ف سے فوارہ، پانی برسائے پیارا!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ق', sound: '/qaf/', title: 'ق سے قلم', subtitle: 'Q... Q... Qalam (Pen)', emoji: '✒️', rhyme: 'ق سے قلم، لکھیں پیارے سبق!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ک', sound: '/kaf/', title: 'ک سے کتاب', subtitle: 'K... K... Kitab (Book)', emoji: '📖', rhyme: 'ک سے کتاب، علم کا خزانہ کھولے!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'گ', sound: '/gaf/', title: 'گ سے گیند', subtitle: 'G... G... Gaind (Ball)', emoji: '⚽', rhyme: 'گ سے گیند، آؤ مل کے کھیلیں!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ل', sound: '/lam/', title: 'ل سے لومڑی', subtitle: 'L... L... Lomri (Fox)', emoji: '🦊', rhyme: 'ل سے لومڑی، چلاک اور تیز!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'م', sound: '/meem/', title: 'م سے مور', subtitle: 'M... M... Mor (Peacock)', emoji: '🦚', rhyme: 'م سے مور، پر پھیلائے ناچے جھوم کے!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ن', sound: '/noon/', title: 'ن سے نلکا', subtitle: 'N... N... Nalka (Tap)', emoji: '🚰', rhyme: 'ن سے نلکا، پانی ٹپکے چھم چھم!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'و', sound: '/wao/', title: 'و سے وردی', subtitle: 'W... W... Wardi (Uniform)', emoji: '🥋', rhyme: 'و سے وردی، اسکول چلیں سج دھج کے!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ہ', sound: '/hay/', title: 'ہ سے ہاتھی', subtitle: 'H... H... Haathi (Elephant)', emoji: '🐘', rhyme: 'ہ سے ہاتھی، لمبی سونڈ والا!', themeColor: Color(0xFF006689)),
    PhonicItem(char: 'ء', sound: '/hamza/', title: 'ء سے چائے', subtitle: 'H... H... Chaye (Tea)', emoji: '☕', rhyme: 'ء سے چائے، گرم گرم پیو!', themeColor: Color(0xFF845400)),
    PhonicItem(char: 'ی', sound: '/yeh/', title: 'ی سے یکہ', subtitle: 'Y... Y... Yakkah (Carriage)', emoji: '🐎', rhyme: 'ی سے یکہ، ٹپ ٹپ گھوڑا دوڑے!', themeColor: Color(0xFF005229)),
    PhonicItem(char: 'ے', sound: '/badi-yeh/', title: 'ے سے لڑکے', subtitle: 'Y... Y... Larkay (Boys)', emoji: '👦', rhyme: 'ے سے لڑکے، خوشی سے گائیں!', themeColor: Color(0xFF006689)),
  ];

  bool get _canEarnStarsInCurrentGrade => currentGrade == childAllowedGrade;

  @override
  void initState() {
    super.initState();
    childAllowedGrade =
        _resolvePhonicsGradeFromAge(widget.childAge, widget.childClass);
    currentGrade = childAllowedGrade;
    _initTts();
    _loadUserProgressFromDatabase();
  }

  Future<void> _initTts() async {
    flutterTts = FlutterTts();
    try {
      await flutterTts?.setLanguage("ur-PK");
      await flutterTts?.setSpeechRate(0.4);
      await flutterTts?.setPitch(1.2);
    } catch (e) {
      debugPrint("TTS init error: $e");
    }
  }

  Future<void> _loadUserProgressFromDatabase() async {
    try {
      await db_helper.DatabaseHelper.instance.database;
      final int childId = await _resolvePhonicsChildId(widget.childId);
      final report =
          await db_helper.DatabaseHelper.instance.getReportForChild(childId);

      if (!mounted) return;

      final String resolvedGrade =
          _resolvePhonicsGradeFromAge(widget.childAge, widget.childClass);

      setState(() {
        childAllowedGrade = resolvedGrade;
        currentGrade = resolvedGrade;
        totalStars = report.totalStars;
      });
    } catch (e) {
      debugPrint("Database load error: $e");
    }
  }

  Future<bool> _updateDatabaseStars(int addedStars, {String? itemKey}) async {
    if (!_canEarnStarsInCurrentGrade) {
      return false;
    }

    try {
      await db_helper.DatabaseHelper.instance.database;
      final int childId = await _resolvePhonicsChildId(widget.childId);

      final String actualGrade =
          _resolvePhonicsGradeFromAge(widget.childAge, widget.childClass);
      childAllowedGrade = actualGrade;

      if (currentGrade != actualGrade) {
        return false;
      }

      final String suffix = actualGrade == 'kg' ? 'kg' : 'pg';
      final String moduleKey = itemKey != null
          ? 'urdu_rhymes_${suffix}_$itemKey'
          : 'urdu_rhymes_$suffix';

      await db_helper.DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: moduleKey,
        subjectKey: 'urdu_haroof',
        starsEarned: addedStars,
        completedLessons: 1,
        totalLessons: 1,
        minutesSpent: 1,
      );

      final updatedReport =
          await db_helper.DatabaseHelper.instance.getReportForChild(childId);
      if (!mounted) return false;
      setState(() {
        totalStars = updatedReport.totalStars;
      });
      return true;
    } catch (e) {
      debugPrint("Database update error: $e");
      return false;
    }
  }

  Future<void> _triggerSound(String cardKey, String rhymeText) async {
    final bool earned = await _updateDatabaseStars(5, itemKey: cardKey);

    setState(() {
      activePlayingCard = cardKey;
    });

    try {
      if (flutterTts != null) {
        await flutterTts?.stop();
        await flutterTts?.speak(rhymeText);
      }
    } catch (e) {
      debugPrint("TTS speak error: $e");
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (earned) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.stars, color: Color(0xFF6A4300)),
              SizedBox(width: 8),
              Text(
                'بہت خوب',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6A4300),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFFFAA1D),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      );
    }

    Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          activePlayingCard = null;
        });
      }
    });
  }

  @override
  void dispose() {
    flutterTts?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeList = currentGrade == 'pg' ? pgItems : kgItems;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF9F3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(66),
              child: AppBar(
                backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.95),
                elevation: 0,
                automaticallyImplyLeading: false,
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
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAE8E2),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.arrow_back,
                                  color: Color(0xFF004D68),
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Text(
                                  'Phonics & Rhymes',
                                  style: TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  'آواز اور کہانی',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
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
                          child: Row(
                            children: [
                              const Icon(
                                Icons.stars,
                                size: 18,
                                color: Color(0xFF845400),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$totalStars',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF2A1800),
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
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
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
                            onTap: () => setState(() => currentGrade = 'pg'),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: currentGrade == 'pg'
                                    ? const Color(0xFF006689)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '👶 پلے گروپ (3-4)',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: currentGrade == 'pg'
                                      ? Colors.white
                                      : const Color(0xFF40484D),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => currentGrade = 'kg'),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: currentGrade == 'kg'
                                    ? const Color(0xFFFFAA1D)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '🎒 کے جی (4-5)',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: currentGrade == 'kg'
                                      ? const Color(0xFF6A4300)
                                      : const Color(0xFF40484D),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activeList.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = activeList[index];
                      final cardKey = '${currentGrade}_$index';
                      bool isPlaying = activePlayingCard == cardKey;

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x10006689),
                              offset: Offset(0, 6),
                              blurRadius: 16,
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
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFC2E8FF),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        item.char,
                                        style: TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: item.themeColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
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
                                            'Sound: ${item.sound}',
                                            style: TextStyle(
                                              fontFamily: 'Rubik',
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: item.themeColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            fontFamily: 'Amiri',
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: item.themeColor,
                                          ),
                                        ),
                                        Text(
                                          item.subtitle,
                                          style: const TextStyle(
                                            fontFamily: 'Nunito Sans',
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF40484D),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F3EE),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    item.emoji,
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F3EE),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.music_note,
                                    color: Color(0xFF004D68),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.rhyme,
                                      style: const TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF004D68),
                                      ),
                                    ),
                                  ),
                                  if (isPlaying)
                                    const Icon(
                                      Icons.multitrack_audio,
                                      color: Color(0xFFFFAA1D),
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isPlaying
                                      ? const Color(0xFF73FDA3)
                                      : const Color(0xFFFFAA1D),
                                  foregroundColor: isPlaying
                                      ? const Color(0xFF00210D)
                                      : const Color(0xFF6A4300),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                                onPressed: () =>
                                    _triggerSound(cardKey, item.rhyme),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.volume_up, size: 20),
                                    const SizedBox(width: 8),
                                    const Text(
                                      '🔊 Listen & Play (آواز سنیں)',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '+5 ⭐',
                                        style: TextStyle(
                                          fontFamily: 'Rubik',
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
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
          ),
        ),
      ),
    );
  }
}