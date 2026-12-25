import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import '../../../../services/admin_content_sync.dart';

class WordModel {
  final String id;
  final String titleUrdu;
  final String titleEng;
  final String subtitle;
  final String letterInfo;
  final String cardChar;
  final List<String> torrLetters;
  final String emoji;
  final Color pastelBg;
  final Color pastelFg;

  const WordModel({
    required this.id,
    required this.titleUrdu,
    required this.titleEng,
    required this.subtitle,
    required this.letterInfo,
    required this.cardChar,
    required this.torrLetters,
    required this.emoji,
    required this.pastelBg,
    required this.pastelFg,
  });
}

String _resolveWordExplorerGrade(dynamic childAge, dynamic childClass) {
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

Future<int> _resolveWordExplorerChildId(int? providedChildId) async {
  final int targetId = await db_helper.DatabaseHelper.instance
      .resolveTargetChildId(providedChildId);
  await db_helper.DatabaseHelper.instance.setActiveChildId(targetId);
  return targetId;
}

class WordExplorerScreen extends StatefulWidget {
  final int? childId;
  final dynamic childAge;
  final String? childClass;

  const WordExplorerScreen({
    super.key,
    this.childId,
    this.childAge,
    this.childClass,
  });

  @override
  State<WordExplorerScreen> createState() => _WordExplorerScreenState();
}

class _WordExplorerScreenState extends State<WordExplorerScreen> {
  late String currentGrade; // 'pg' (Alif to Seen) | 'kg' (Sheen to Yeh)
  late String childAllowedGrade;
  int selectedIndex = 0;
  late FlutterTts flutterTts;

  List<WordModel> _adminPgWords = [];
  List<WordModel> _adminKgWords = [];
  final Set<String> _viewedProgressKeys = {};

  static const List<List<Color>> _pastelPalette = [
    [Color(0xFFC2E8FF), Color(0xFF004D68)],
    [Color(0xFFFFDDB6), Color(0xFF643F00)],
    [Color(0xFFC5E8CF), Color(0xFF005229)],
    [Color(0xFFE7D6FF), Color(0xFF4E2B7A)],
    [Color(0xFFFFE0EC), Color(0xFF7A1C4B)],
  ];

  final Map<String, String> letterPronounciation = const {
    'ا': 'الف',
    'آ': 'الف مدہ',
    'ب': 'بے',
    'پ': 'پے',
    'ت': 'تے',
    'ٹ': 'ٹے',
    'ث': 'سے',
    'ج': 'جیم',
    'چ': 'چے',
    'ح': 'حے',
    'خ': 'خے',
    'د': 'دال',
    'ڈ': 'ڈال',
    'ذ': 'ذال',
    'ر': 'رے',
    'ڑ': 'ڑے',
    'ز': 'زے',
    'ژ': 'ژے',
    'س': 'سین',
    'ش': 'شین',
    'ص': 'صاد',
    'ض': 'ضاد',
    'ط': 'توئیں',
    'ظ': 'زوئیں',
    'ع': 'عین',
    'غ': 'غین',
    'ف': 'فے',
    'ق': 'قاف',
    'ک': 'کاف',
    'گ': 'گاف',
    'ل': 'لام',
    'م': 'میم',
    'ن': 'نون',
    'و': 'واؤ',
    'ہ': 'ہے',
    'ھ': 'دو چشمی ہے',
    'ء': 'حمزہ',
    'ئ': 'حمزہ',
    'ی': 'چھوٹی یے',
    'ے': 'بڑی یے',
  };

  // PG Words: Alif to Seen (ا سے س)
  final List<WordModel> pgWords = const [
    WordModel(id: 'wp-1', titleUrdu: 'انگور', titleEng: 'Angoor', subtitle: 'Grapes', letterInfo: 'حرف ا (Alif)', cardChar: 'ا', torrLetters: ['ا', 'ن', 'گ', 'و', 'ر'], emoji: '🍇', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wp-2', titleUrdu: 'آم', titleEng: 'Aam', subtitle: 'Mango', letterInfo: 'حرف آ (Alif Madd)', cardChar: 'آ', torrLetters: ['آ', 'م'], emoji: '🥭', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wp-3', titleUrdu: 'بلی', titleEng: 'Billi', subtitle: 'Cat', letterInfo: 'حرف ب (Bay)', cardChar: 'ب', torrLetters: ['ب', 'ل', 'ی'], emoji: '🐱', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wp-4', titleUrdu: 'پنکھا', titleEng: 'Pankha', subtitle: 'Fan', letterInfo: 'حرف پ (Pey)', cardChar: 'پ', torrLetters: ['پ', 'ن', 'ک', 'ھ', 'ا'], emoji: '🪭', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wp-5', titleUrdu: 'تتلی', titleEng: 'Titli', subtitle: 'Butterfly', letterInfo: 'حرف ت (Tey)', cardChar: 'ت', torrLetters: ['ت', 'ت', 'ل', 'ی'], emoji: '🦋', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wp-6', titleUrdu: 'ٹوپی', titleEng: 'Topi', subtitle: 'Cap', letterInfo: 'حرف ٹ (Ttey)', cardChar: 'ٹ', torrLetters: ['ٹ', 'و', 'پ', 'ی'], emoji: '🧢', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wp-7', titleUrdu: 'ثمر', titleEng: 'Samar', subtitle: 'Fruit', letterInfo: 'حرف ث (Sey)', cardChar: 'ث', torrLetters: ['ث', 'م', 'ر'], emoji: '🍓', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wp-8', titleUrdu: 'جہاز', titleEng: 'Jahaaz', subtitle: 'Aeroplane', letterInfo: 'حرف ج (Jeem)', cardChar: 'ج', torrLetters: ['ج', 'ہ', 'ا', 'ز'], emoji: '✈️', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wp-9', titleUrdu: 'چاند', titleEng: 'Chaand', subtitle: 'Moon', letterInfo: 'حرف چ (Chey)', cardChar: 'چ', torrLetters: ['چ', 'ا', 'ن', 'د'], emoji: '🌙', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wp-10', titleUrdu: 'حلوہ', titleEng: 'Halwa', subtitle: 'Sweet Dish', letterInfo: 'حرف ح (Hey)', cardChar: 'ح', torrLetters: ['ح', 'ل', 'و', 'ہ'], emoji: '🍯', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wp-11', titleUrdu: 'خرگوش', titleEng: 'Khargosh', subtitle: 'Rabbit', letterInfo: 'حرف خ (Khey)', cardChar: 'خ', torrLetters: ['خ', 'ر', 'گ', 'و', 'ش'], emoji: '🐰', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wp-12', titleUrdu: 'درخت', titleEng: 'Darakht', subtitle: 'Tree', letterInfo: 'حرف د (Daal)', cardChar: 'د', torrLetters: ['د', 'ر', 'خ', 'ت'], emoji: '🌳', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wp-13', titleUrdu: 'ڈھول', titleEng: 'Dhol', subtitle: 'Drum', letterInfo: 'حرف ڈ (Ddaal)', cardChar: 'ڈ', torrLetters: ['ڈ', 'ھ', 'و', 'ل'], emoji: '🥁', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wp-14', titleUrdu: 'ذخیرہ', titleEng: 'Zakheera', subtitle: 'Treasure', letterInfo: 'حرف ذ (Zaal)', cardChar: 'ذ', torrLetters: ['ذ', 'خ', 'ی', 'ر', 'ہ'], emoji: '💎', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wp-15', titleUrdu: 'ریل گاڑی', titleEng: 'Rail Gaadi', subtitle: 'Train', letterInfo: 'حرف ر (Ray)', cardChar: 'ر', torrLetters: ['ر', 'ی', 'ل', 'گ', 'ا', 'ڑ', 'ی'], emoji: '🚂', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wp-16', titleUrdu: 'پہاڑ', titleEng: 'Pahar', subtitle: 'Mountain', letterInfo: 'حرف ڑ (Rray)', cardChar: 'ڑ', torrLetters: ['پ', 'ہ', 'ا', 'ڑ'], emoji: '🏔️', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wp-17', titleUrdu: 'زرافہ', titleEng: 'Zarrafa', subtitle: 'Giraffe', letterInfo: 'حرف ز (Zay)', cardChar: 'ز', torrLetters: ['ز', 'ر', 'ا', 'ف', 'ہ'], emoji: '🦒', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wp-18', titleUrdu: 'ژالہ باری', titleEng: 'Hailstorm', subtitle: 'Snow', letterInfo: 'حرف ژ (Zhey)', cardChar: 'ژ', torrLetters: ['ژ', 'ا', 'ل', 'ہ', 'ب', 'ا', 'ر', 'ی'], emoji: '🌨️', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wp-19', titleUrdu: 'سیب', titleEng: 'Saib', subtitle: 'Apple', letterInfo: 'حرف س (Seen)', cardChar: 'س', torrLetters: ['س', 'ی', 'ب'], emoji: '🍏', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
  ];

  // KG Words: Sheen to Yeh (ش سے ے)
  final List<WordModel> kgWords = const [
    WordModel(id: 'wk-1', titleUrdu: 'شیر', titleEng: 'Sher', subtitle: 'Lion', letterInfo: 'حرف ش (Sheen)', cardChar: 'ش', torrLetters: ['ش', 'ی', 'ر'], emoji: '🦁', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wk-2', titleUrdu: 'صندوق', titleEng: 'Sandooq', subtitle: 'Box', letterInfo: 'حرف ص (Suad)', cardChar: 'ص', torrLetters: ['ص', 'ن', 'د', 'و', 'ق'], emoji: '📦', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wk-3', titleUrdu: 'ضیافت', titleEng: 'Ziyafat', subtitle: 'Feast', letterInfo: 'حرف ض (Zuad)', cardChar: 'ض', torrLetters: ['ض', 'ی', 'ا', 'ف', 'ت'], emoji: '🍽️', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wk-4', titleUrdu: 'طوطا', titleEng: 'Tota', subtitle: 'Parrot', letterInfo: 'حرف ط (Toyen)', cardChar: 'ط', torrLetters: ['ط', 'و', 'ط', 'ا'], emoji: '🦜', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wk-5', titleUrdu: 'ظروف', titleEng: 'Zuroof', subtitle: 'Utensils', letterInfo: 'حرف ظ (Zoyen)', cardChar: 'ظ', torrLetters: ['ظ', 'ر', 'و', 'ف'], emoji: '🏺', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wk-6', titleUrdu: 'عینک', titleEng: 'Ainak', subtitle: 'Glasses', letterInfo: 'حرف ع (Ain)', cardChar: 'ع', torrLetters: ['ع', 'ی', 'ن', 'ک'], emoji: '👓', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wk-7', titleUrdu: 'غبارہ', titleEng: 'Ghubara', subtitle: 'Balloon', letterInfo: 'حرف غ (Ghain)', cardChar: 'غ', torrLetters: ['غ', 'ب', 'ا', 'ر', 'ہ'], emoji: '🎈', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wk-8', titleUrdu: 'فوارہ', titleEng: 'Fawwara', subtitle: 'Fountain', letterInfo: 'حرف ف (Fay)', cardChar: 'ف', torrLetters: ['ف', 'و', 'ا', 'ر', 'ہ'], emoji: '⛲', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wk-9', titleUrdu: 'قلم', titleEng: 'Qalam', subtitle: 'Pen', letterInfo: 'حرف ق (Qaaf)', cardChar: 'ق', torrLetters: ['ق', 'ل', 'م'], emoji: '🖊️', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wk-10', titleUrdu: 'کتاب', titleEng: 'Kitab', subtitle: 'Book', letterInfo: 'حرف ک (Kaaf)', cardChar: 'ک', torrLetters: ['ک', 'ت', 'ا', 'ب'], emoji: '📖', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wk-11', titleUrdu: 'گڑیا', titleEng: 'Guriya', subtitle: 'Doll', letterInfo: 'حرف گ (Gaaf)', cardChar: 'گ', torrLetters: ['گ', 'ڑ', 'ی', 'ا'], emoji: '🪆', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wk-12', titleUrdu: 'لیمو', titleEng: 'Leemu', subtitle: 'Lemon', letterInfo: 'حرف ل (Laam)', cardChar: 'ل', torrLetters: ['ل', 'ی', 'م', 'و'], emoji: '🍋', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wk-13', titleUrdu: 'مور', titleEng: 'Mor', subtitle: 'Peacock', letterInfo: 'حرف م (Meem)', cardChar: 'م', torrLetters: ['م', 'و', 'ر'], emoji: '🦚', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wk-14', titleUrdu: 'نلکا', titleEng: 'Nalka', subtitle: 'Water Tap', letterInfo: 'حرف ن (Noon)', cardChar: 'ن', torrLetters: ['ن', 'ل', 'ک', 'ا'], emoji: '🚰', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wk-15', titleUrdu: 'ورق', titleEng: 'Waraq', subtitle: 'Page', letterInfo: 'حرف و (Wao)', cardChar: 'و', torrLetters: ['و', 'ر', 'ق'], emoji: '📄', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
    WordModel(id: 'wk-16', titleUrdu: 'ہاتھی', titleEng: 'Haathi', subtitle: 'Elephant', letterInfo: 'حرف ہ (Choti Hey)', cardChar: 'ہ', torrLetters: ['ہ', 'ا', 'ت', 'ھ', 'ی'], emoji: '🐘', pastelBg: Color(0xFFE7D6FF), pastelFg: Color(0xFF4E2B7A)),
    WordModel(id: 'wk-17', titleUrdu: 'چائے', titleEng: 'Chaye', subtitle: 'Tea', letterInfo: 'حرف ء (Hamzah)', cardChar: 'ء', torrLetters: ['چ', 'ا', 'ئ', 'ے'], emoji: '☕', pastelBg: Color(0xFFC2E8FF), pastelFg: Color(0xFF004D68)),
    WordModel(id: 'wk-18', titleUrdu: 'یکہ', titleEng: 'Yakka', subtitle: 'Horse Cart', letterInfo: 'حرف ی (Choti Yey)', cardChar: 'ی', torrLetters: ['ی', 'ک', 'ہ'], emoji: '🐴', pastelBg: Color(0xFFC5E8CF), pastelFg: Color(0xFF005229)),
    WordModel(id: 'wk-19', titleUrdu: 'طوطے', titleEng: 'Totay', subtitle: 'Parrots', letterInfo: 'حرف ے (Badi Yey)', cardChar: 'ے', torrLetters: ['ط', 'و', 'ط', 'ے'], emoji: '🦜', pastelBg: Color(0xFFFFDDB6), pastelFg: Color(0xFF643F00)),
  ];

  String _normalizeUrduCompare(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll(RegExp(r'[\-\s–—]+'), '')
        .trim()
        .toLowerCase();
  }

  String _inferEmojiFromText(String rawText, {String fallback = '📄'}) {
    final lower = rawText.toLowerCase();
    final norm = _normalizeUrduCompare(rawText);

    final List<MapEntry<List<String>, String>> rules = [
      MapEntry(['ورق', 'صفحہ', 'page', 'paper', 'waraq'], '📄'),
      MapEntry(['جگ', 'jug', 'صراحی'], '🫗'),
      MapEntry(['درخت', 'tree', 'darakht'], '🌳'),
      MapEntry(['جھاڑو', 'broom', 'jharoo'], '🧹'),
      MapEntry(['بلا', 'bat', 'balla'], '🏏'),
      MapEntry(['دروازہ', 'door', 'darwaza'], '🚪'),
      MapEntry(['یکہ', 'yakka', 'horse', 'گھوڑا'], '🐴'),
      MapEntry(['انگور', 'grapes', 'angoor'], '🍇'),
      MapEntry(['آم', 'aam', 'mango'], '🥭'),
      MapEntry(['بلی', 'billi', 'cat'], '🐱'),
      MapEntry(['بستہ', 'basta', 'bag'], '🎒'),
      MapEntry(['پنکھا', 'pankha', 'fan'], '🪭'),
      MapEntry(['پتنگ', 'patang', 'kite'], '🪁'),
      MapEntry(['تتلی', 'titli', 'butterfly'], '🦋'),
      MapEntry(['تالا', 'taala', 'lock'], '🔒'),
      MapEntry(['ٹماٹر', 'tamatar', 'tomato'], '🍅'),
      MapEntry(['ٹوپی', 'topi', 'cap'], '🧢'),
      MapEntry(['ثمر', 'samar', 'fruit'], '🍓'),
      MapEntry(['جہاز', 'jahaaz', 'plane'], '✈️'),
      MapEntry(['چڑیا', 'chiriya', 'bird'], '🐦'),
      MapEntry(['چاند', 'chaand', 'moon'], '🌙'),
      MapEntry(['حلوہ', 'halwa'], '🍯'),
      MapEntry(['خربوزہ', 'kharbooza', 'melon'], '🍈'),
      MapEntry(['خرگوش', 'khargosh', 'rabbit'], '🐰'),
      MapEntry(['ڈھول', 'dhol', 'drum'], '🥁'),
      MapEntry(['ریل', 'rail', 'train'], '🚂'),
      MapEntry(['پہاڑ', 'pahar', 'mountain'], '🏔️'),
      MapEntry(['زیبرا', 'zebra'], '🦓'),
      MapEntry(['زرافہ', 'zarrafa', 'giraffe'], '🦒'),
      MapEntry(['سیب', 'saib', 'apple'], '🍏'),
      MapEntry(['سورج', 'suraj', 'sun'], '☀️'),
      MapEntry(['شیر', 'sher', 'lion'], '🦁'),
      MapEntry(['شہد', 'shehad', 'honey'], '🍯'),
      MapEntry(['طوطا', 'طوطے', 'tota', 'parrot'], '🦜'),
      MapEntry(['عینک', 'ainak', 'glasses'], '👓'),
      MapEntry(['غبارہ', 'ghubara', 'balloon'], '🎈'),
      MapEntry(['قلم', 'qalam', 'pen'], '🖊️'),
      MapEntry(['کتاب', 'kitaab', 'kitab', 'book'], '📖'),
      MapEntry(['گڑیا', 'guriya', 'doll'], '🪆'),
      MapEntry(['لیمو', 'leemu', 'lemon'], '🍋'),
      MapEntry(['مور', 'more', 'mor', 'peacock'], '🦚'),
      MapEntry(['نلکا', 'nalka', 'tap'], '🚰'),
      MapEntry(['ہاتھی', 'haathi', 'elephant'], '🐘'),
      MapEntry(['چائے', 'chaye', 'tea'], '☕'),
      MapEntry(['چابی', 'key', 'chabi'], '🔑'),
      MapEntry(['گھر', 'home', 'house', 'ghar'], '🏠'),
      MapEntry(['مچھلی', 'fish', 'machli'], '🐟'),
      MapEntry(['ستارہ', 'star', 'sitara'], '⭐'),
      MapEntry(['پھول', 'flower', 'phool'], '🌸'),
      MapEntry(['پانی', 'water', 'paani'], '💧'),
      MapEntry(['گیند', 'ball', 'gaind'], '⚽'),
      MapEntry(['کار', 'car', 'gaari'], '🚗'),
      MapEntry(['بس', 'bus'], '🚌'),
      MapEntry(['جگنو', 'jugnoo'], '✨'),
    ];

    for (final rule in rules) {
      for (final key in rule.key) {
        final kLower = key.toLowerCase();
        final kNorm = _normalizeUrduCompare(key);
        if (lower.contains(kLower) ||
            (kNorm.isNotEmpty && norm.contains(kNorm))) {
          return rule.value;
        }
      }
    }
    return fallback;
  }

  String _wordDedupKey(WordModel item) {
    final c = item.cardChar.trim();
    final w = _normalizeUrduCompare(item.titleUrdu);
    if (c.isNotEmpty && w.isNotEmpty) return '$c|$w';
    if (w.isNotEmpty) return w;
    return item.id.trim();
  }

  List<WordModel> _mergeWordsWithoutDuplicates(
    List<WordModel> baseItems,
    List<WordModel> adminItems,
  ) {
    final result = List<WordModel>.from(baseItems);
    final indexByKey = <String, int>{};

    for (int i = 0; i < result.length; i++) {
      indexByKey[_wordDedupKey(result[i])] = i;
    }

    for (final item in adminItems) {
      final key = _wordDedupKey(item);
      final existingIdx = indexByKey[key];
      if (existingIdx != null && existingIdx >= 0) {
        final prev = result[existingIdx];
        result[existingIdx] = WordModel(
          id: prev.id,
          titleUrdu: item.titleUrdu.isNotEmpty ? item.titleUrdu : prev.titleUrdu,
          titleEng: item.titleEng.isNotEmpty ? item.titleEng : prev.titleEng,
          subtitle: item.subtitle.isNotEmpty ? item.subtitle : prev.subtitle,
          letterInfo:
              item.letterInfo.isNotEmpty ? item.letterInfo : prev.letterInfo,
          cardChar: item.cardChar.isNotEmpty ? item.cardChar : prev.cardChar,
          torrLetters:
              item.torrLetters.isNotEmpty ? item.torrLetters : prev.torrLetters,
          emoji: item.emoji.isNotEmpty ? item.emoji : prev.emoji,
          pastelBg: prev.pastelBg,
          pastelFg: prev.pastelFg,
        );
      } else {
        indexByKey[key] = result.length;
        result.add(item);
      }
    }
    return result;
  }

  List<WordModel> get activeDataset => currentGrade == 'pg'
      ? _mergeWordsWithoutDuplicates(pgWords, _adminPgWords)
      : _mergeWordsWithoutDuplicates(kgWords, _adminKgWords);

  @override
  void initState() {
    super.initState();
    childAllowedGrade =
        _resolveWordExplorerGrade(widget.childAge, widget.childClass);
    currentGrade = childAllowedGrade;
    _initTts();
    _syncAdminWords();
  }

  Future<void> _syncAdminWords() async {
    try {
      final syncService = AdminContentScan.instance;

      final pgItems = await syncService.fetchFilteredQuizItems(
        moduleId: 'urdu_haroof',
        ageGroup: '3-4',
        strictSubModule: false,
        strictItemType: false,
      );
      final kgItems = await syncService.fetchFilteredQuizItems(
        moduleId: 'urdu_haroof',
        ageGroup: '4-5',
        strictSubModule: false,
        strictItemType: false,
      );

      final pgLessons = pgItems.where((e) => e.itemType == 'lesson').toList();
      final kgLessons = kgItems.where((e) => e.itemType == 'lesson').toList();

      if (!mounted) return;
      setState(() {
        // Direct replacement so deleted admin items are removed immediately
        _adminPgWords = _parseAdminWords(
          pgLessons,
          prefix: 'adm-wp',
          paletteOffset: 0,
        );
        _adminKgWords = _parseAdminWords(
          kgLessons,
          prefix: 'adm-wk',
          paletteOffset: 2,
        );
        if (selectedIndex >= activeDataset.length) {
          selectedIndex = 0;
        }
      });
    } catch (e) {
      debugPrint('WordExplorer admin sync error: $e');
    }
  }

  List<WordModel> _parseAdminWords(
    List<AdminSyncedItem> rawItems, {
    required String prefix,
    required int paletteOffset,
  }) {
    final result = <WordModel>[];
    for (int i = 0; i < rawItems.length; i++) {
      final item = rawItems[i];
      String char = item.arabic.trim();
      String word = item.titleUr.trim();

      final combinedSource =
          item.questionUr.isNotEmpty ? item.questionUr : item.questionEn;
      if (char.isEmpty && combinedSource.contains('سے')) {
        final parts = combinedSource.split('سے');
        char = parts.first.trim();
        if (word.isEmpty && parts.length > 1) {
          word = parts.sublist(1).join('سے').trim();
        }
      }
      if (word.isEmpty && item.correctAnswer.isNotEmpty) {
        word = item.correctAnswer.trim();
      }
      if (word.isEmpty && combinedSource.isNotEmpty) {
        word = combinedSource.trim();
      }
      if (word.isEmpty) continue;

      final cleanWord = word.replaceAll(RegExp(r'\s+'), '');
      final torr = cleanWord.runes.map((r) => String.fromCharCode(r)).toList();
      if (char.isEmpty && torr.isNotEmpty) {
        char = torr.first;
      }

      final palette =
          _pastelPalette[(i + paletteOffset) % _pastelPalette.length];

      final emojiSource = [
        item.correctAnswer,
        word,
        item.titleUr,
        item.titleEn,
        item.questionUr,
        item.questionEn,
      ].where((s) => s.trim().isNotEmpty).join(' ');

      final inferredEmoji = _inferEmojiFromText(emojiSource, fallback: '✨');
      final pron = letterPronounciation[char] ?? char;

      result.add(
        WordModel(
          id: item.id.isNotEmpty ? item.id : '$prefix-$i',
          titleUrdu: word,
          titleEng: item.titleEn.isNotEmpty ? item.titleEn : 'Word',
          subtitle: item.questionEn.isNotEmpty ? item.questionEn : 'Admin Content',
          letterInfo: 'حرف $char ($pron)',
          cardChar: char.isEmpty ? 'ا' : char,
          torrLetters: torr.isEmpty ? [char] : torr,
          emoji: inferredEmoji,
          pastelBg: palette[0],
          pastelFg: palette[1],
        ),
      );
    }
    return result;
  }

  Future<void> _recordWordProgress(WordModel word, int idx) async {
    if (currentGrade != childAllowedGrade) return;
    final String key = '${currentGrade}_${word.id}_$idx';
    if (_viewedProgressKeys.contains(key)) return;
    _viewedProgressKeys.add(key);

    try {
      await db_helper.DatabaseHelper.instance.database;
      final int childId = await _resolveWordExplorerChildId(widget.childId);
      final bool isPg = currentGrade == 'pg';
      final String moduleKey = isPg ? 'word_explorer_pg' : 'word_explorer_kg';

      await db_helper.DatabaseHelper.instance.saveChildProgress(
        childId: childId,
        moduleName: moduleKey,
        subjectKey: 'urdu_haroof',
        starsEarned: 0,
        completedLessons: 1,
        totalLessons: activeDataset.length,
        minutesSpent: 1,
      );

      unawaited(
        AdminContentScan.instance.recordProgressAndSync(
          childId: childId,
          childName: 'Child #$childId',
          ageGroup: isPg ? '3-4' : '4-5',
          moduleId: 'urdu_haroof',
          itemId: word.id,
          stars: 0,
          subjectKey: 'urdu_haroof',
          subModule: moduleKey,
          itemType: 'lesson',
          completedLessonsDelta: 1,
        ),
      );
    } catch (e) {
      debugPrint('WordExplorer progress save error: $e');
    }
  }

  Future<void> _initTts() async {
    flutterTts = FlutterTts();
    try {
      await flutterTts.setLanguage("ur-PK");
      await flutterTts.setSpeechRate(0.4);
      await flutterTts.setVolume(1.0);
      await flutterTts.setPitch(1.1);
    } catch (e) {
      debugPrint("TTS initialization error: $e");
    }
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  Future<void> _speakText(String text) async {
    await flutterTts.stop();
    try {
      await flutterTts.setLanguage("ur-PK");
      await flutterTts.speak(text);
    } catch (e) {
      debugPrint("TTS speak error: $e");
    }
  }

  void _triggerSpotlightPhonics(WordModel word) {
    _speakText("${word.letterInfo} سے ${word.titleUrdu}");
    unawaited(_recordWordProgress(word, selectedIndex));
  }

  void _speakIndividualLetter(String letter) {
    final String speakName = letterPronounciation[letter] ?? letter;
    _speakText(speakName);
  }

  @override
  Widget build(BuildContext context) {
    final dataset = activeDataset;
    final safeIdx = selectedIndex.clamp(0, dataset.length - 1);
    final activeWord = dataset[safeIdx];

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
              preferredSize: const Size.fromHeight(70),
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
                        InkWell(
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0EEE8),
                              borderRadius: BorderRadius.circular(21),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.arrow_back, color: Color(0xFF004D68), size: 22),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              'الفاظ کی شناخت (Word Explorer)',
                              style: TextStyle(fontFamily: 'Amiri', fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF004D68)),
                            ),
                            Text(
                              'Visual Vocabulary & Phonics',
                              style: TextStyle(fontFamily: 'Nunito Sans', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF40484D)),
                            ),
                          ],
                        ),
                        const SizedBox(width: 42),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grade Level Tabs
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
                            onTap: () {
                              setState(() {
                                currentGrade = 'pg';
                                selectedIndex = 0;
                              });
                            },
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: currentGrade == 'pg' ? const Color(0xFF006689) : Colors.transparent,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '👶 پلے گروپ (الف تا س)',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: currentGrade == 'pg' ? Colors.white : const Color(0xFF40484D),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                currentGrade = 'kg';
                                selectedIndex = 0;
                              });
                            },
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: currentGrade == 'kg' ? const Color(0xFFFFAA1D) : Colors.transparent,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '🎒 کے جی (ش تا ے)',
                                style: TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: currentGrade == 'kg' ? const Color(0xFF6A4300) : const Color(0xFF40484D),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Explore Header & Count
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('حروف منتخب کریں (Explore Words)', style: TextStyle(fontFamily: 'Rubik', fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF004D68))),
                      Text('${dataset.length} Words', style: const TextStyle(fontFamily: 'Rubik', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF70787E))),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Horizontal Color-Coded Grid (RTL layout)
                  SizedBox(
                    height: 85,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      itemCount: dataset.length,
                      separatorBuilder: (context, idx) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final word = dataset[idx];
                        bool isSelected = safeIdx == idx;

                        return InkWell(
                          onTap: () {
                            setState(() {
                              selectedIndex = idx;
                            });
                            unawaited(_recordWordProgress(word, idx));
                          },
                          child: Container(
                            width: 75,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: word.pastelBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF004D68) : Colors.transparent,
                                width: isSelected ? 2.5 : 0,
                              ),
                              boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 2))],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      word.cardChar,
                                      style: TextStyle(fontFamily: 'Amiri', fontSize: 18, fontWeight: FontWeight.bold, color: word.pastelFg),
                                    ),
                                    const Icon(Icons.touch_app, size: 12, color: Color(0xFF70787E)),
                                  ],
                                ),
                                Align(
                                  alignment: Alignment.bottomRight,
                                  child: Text(word.emoji, style: const TextStyle(fontSize: 24)),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Spotlight Word Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [BoxShadow(color: Color(0x10006689), offset: Offset(0, 6), blurRadius: 16)],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFDDB6),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text('⭐ اسپاٹ لائٹ لفظ (Spotlight)', style: TextStyle(fontFamily: 'Rubik', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6A4300))),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC2E8FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(activeWord.letterInfo, style: const TextStyle(fontFamily: 'Rubik', fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF004D68))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Big Emoji Spotlight Area
                        Container(
                          width: double.infinity,
                          height: 160,
                          decoration: BoxDecoration(
                            color: activeWord.pastelBg.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: Text(activeWord.emoji, style: const TextStyle(fontSize: 88)),
                        ),
                        const SizedBox(height: 16),

                        // Title info
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              activeWord.titleUrdu,
                              style: TextStyle(fontFamily: 'Amiri', fontSize: 36, fontWeight: FontWeight.bold, color: activeWord.pastelFg),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(${activeWord.titleEng})',
                              style: const TextStyle(fontFamily: 'Rubik', fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF70787E)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activeWord.subtitle,
                          style: const TextStyle(fontFamily: 'Nunito Sans', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF40484D)),
                        ),
                        const SizedBox(height: 16),

                        // Tap to Hear Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF006689),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                            onPressed: () => _triggerSpotlightPhonics(activeWord),
                            icon: const Icon(Icons.volume_up, size: 20),
                            label: Text(
                              '🔊 سنیے "${activeWord.titleUrdu}"',
                              style: const TextStyle(fontFamily: 'Rubik', fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Tap blocks to spell
                        const Text(
                          'الفاظ کے توڑ جوڑ (Tap blocks to spell):',
                          style: TextStyle(fontFamily: 'Rubik', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF70787E)),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: activeWord.torrLetters.reversed.map((letter) {
                            return InkWell(
                              onTap: () => _speakIndividualLetter(letter),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFDDB6),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 4, offset: Offset(0, 2))],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  letter,
                                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF6A4300)),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Corrected RTL Urdu Buttons Layout with Fixed Arrow Directions
                  Row(
                    children: [
                      // Next Word Button (Placed on Left with Left Arrow ←)
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFAA1D),
                              foregroundColor: const Color(0xFF2A1800),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                            ),
                            onPressed: () {
                              final nextIdx = (safeIdx + 1) % dataset.length;
                              setState(() {
                                selectedIndex = nextIdx;
                              });
                              unawaited(_recordWordProgress(dataset[nextIdx], nextIdx));
                            },
                            child: Text(
                              safeIdx == dataset.length - 1 ? 'شروع سے شروع کریں ⟳' : '← اگلا لفظ (Next Word)',
                              style: const TextStyle(fontFamily: 'Rubik', fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),

                      // Previous Word Button (Placed on Right with Right Arrow →)
                      if (safeIdx > 0) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 1,
                          child: SizedBox(
                            height: 56,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEAE8E2),
                                foregroundColor: const Color(0xFF004D68),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                              ),
                              onPressed: () {
                                setState(() {
                                  selectedIndex = safeIdx - 1;
                                });
                              },
                              child: const Text(
                                'پچھلا لفظ →',
                                style: TextStyle(fontFamily: 'Rubik', fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}