import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/database/database_helper.dart';

class AdminSyncedItem {
  final String id;
  final String moduleId;
  final String ageGroup;
  final String subModule;
  final String itemType; // 'quiz' or 'lesson'
  final int starsReward;
  final int order;
  final String questionEn;
  final String questionUr;
  final String correctAnswer;
  final List<String> options;
  final String category;
  final String arabic;
  final String titleEn;
  final String titleUr;
  final String imagePath;
  final bool isAdminItem;
  final bool isDeleted;

  const AdminSyncedItem({
    required this.id,
    required this.moduleId,
    required this.ageGroup,
    required this.subModule,
    required this.itemType,
    required this.starsReward,
    required this.order,
    required this.questionEn,
    required this.questionUr,
    required this.correctAnswer,
    required this.options,
    required this.category,
    required this.arabic,
    required this.titleEn,
    required this.titleUr,
    required this.imagePath,
    required this.isAdminItem,
    this.isDeleted = false,
  });

  static String normalizeAgeGroupFilter(String? rawAge) {
    final value = (rawAge ?? '').trim().toLowerCase();
    if (value.contains('4-5') ||
        value.contains('kg') ||
        value.contains('kinder')) {
      return '4-5';
    }
    if (value.contains('3-4') ||
        value.contains('pg') ||
        value.contains('play')) {
      return '3-4';
    }
    final stage = DatabaseHelper.normalizeSectionStage(rawAge);
    return stage == 'kg' ? '4-5' : '3-4';
  }

  static String normalizeModuleKey(String raw) {
    final key = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '_');

    if (key.isEmpty) return 'english_abc';
    if (key == 'shapes_colors' ||
        key == 'shapes_and_colors' ||
        key == 'shapes' ||
        key == 'colors') {
      return 'shapes_colors';
    }
    if (key == 'english' || key == 'english_abc' || key == 'alphabets') {
      return 'english_abc';
    }
    if (key == 'body_parts' ||
        key == 'body_parts_recognition' ||
        key == 'bodyparts') {
      return 'body_parts';
    }
    if (key == 'math' || key == 'mathematics' || key == 'numbers') {
      return 'math';
    }
    if (key == 'urdu' || key == 'urdu_haroof' || key == 'haroof') {
      return 'urdu';
    }
    if (key == 'stories' || key == 'story') {
      return 'stories';
    }
    if (key == 'islamic' || key == 'islamic_content' || key == 'islam') {
      return 'islamic_content';
    }
    return key;
  }

  static String normalizeSubModuleKey(String? raw) {
    final key = (raw ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s\-&]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    if (key == 'fun_activities_puzzles' ||
        key == 'fun_and_puzzles' ||
        key == 'fun_puzzles' ||
        key == 'puzzles') {
      return 'fun_puzzles';
    }
    if (key == 'word_assoc' || key == 'vocabulary') {
      return 'word_association';
    }
    if (key == 'body_parts_main' || key == 'body_parts_parts') {
      return 'parts';
    }
    return key;
  }

  static String normalizeItemType(String? rawType) {
    final t = (rawType ?? 'quiz').trim().toLowerCase();
    if (t.contains('lesson') ||
        t.contains('content') ||
        t.contains('rhyme') ||
        t.contains('song')) {
      return 'lesson';
    }
    return 'quiz';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'moduleId': moduleId,
        'ageGroup': ageGroup,
        'subModule': subModule,
        'itemType': itemType,
        'starsReward': starsReward,
        'order': order,
        'questionEn': questionEn,
        'questionUr': questionUr,
        'correctAnswer': correctAnswer,
        'options': options,
        'category': category,
        'arabic': arabic,
        'titleEn': titleEn,
        'titleUr': titleUr,
        'imagePath': imagePath,
        'isAdminItem': isAdminItem,
        'deleted': isDeleted,
      };

  factory AdminSyncedItem.fromMap(Map<String, dynamic> map,
      {String? fallbackId}) {
    final id = (map['id'] ?? fallbackId ?? '').toString().trim();
    final rawMod = (map['moduleId'] ??
            map['module_id'] ??
            map['module'] ??
            map['section'] ??
            'english_abc')
        .toString()
        .trim();
    final modId = normalizeModuleKey(rawMod);

    final rawAge =
        (map['ageGroup'] ?? map['age_group'] ?? map['section'] ?? '3-4')
            .toString()
            .trim();
    final ageGroup = normalizeAgeGroupFilter(rawAge);

    final subModule = normalizeSubModuleKey(
      (map['subModule'] ?? map['sub_module'] ?? map['screenTag'] ?? '')
          .toString(),
    );

    final itemType = normalizeItemType(
      (map['itemType'] ?? map['item_type'] ?? map['type'] ?? 'quiz').toString(),
    );

    final starsReward = int.tryParse(
          (map['starsReward'] ??
                  map['stars_reward'] ??
                  (itemType == 'lesson' ? 10 : 5))
              .toString(),
        ) ??
        (itemType == 'lesson' ? 10 : 5);
    final order = int.tryParse((map['order'] ?? 999).toString()) ?? 999;

    final rawOpts = map['options'];
    final List<String> options = rawOpts is List
        ? rawOpts
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : rawOpts
                ?.toString()
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList() ??
            const [];

    return AdminSyncedItem(
      id: id,
      moduleId: modId,
      ageGroup: ageGroup,
      subModule: subModule,
      itemType: itemType,
      starsReward: starsReward > 0 ? starsReward : 0,
      order: order,
      questionEn: (map['questionEn'] ?? map['titleEn'] ?? '').toString().trim(),
      questionUr: (map['questionUr'] ?? map['titleUr'] ?? '').toString().trim(),
      correctAnswer:
          (map['correctAnswer'] ?? map['correct_answer'] ?? '').toString().trim(),
      options: options,
      category: (map['category'] ?? 'Basic Duas').toString().trim(),
      arabic: (map['arabic'] ?? '').toString().trim(),
      titleEn: (map['titleEn'] ?? map['questionEn'] ?? '').toString().trim(),
      titleUr: (map['titleUr'] ?? map['questionUr'] ?? '').toString().trim(),
      imagePath: (map['imagePath'] ?? map['image'] ?? '').toString().trim(),
      isAdminItem: map['isAdminItem'] == true || map['is_admin_item'] == true,
      isDeleted: map['deleted'] == true || map['isDeleted'] == true,
    );
  }
}

class AdminContentScan {
  AdminContentScan._();
  static final AdminContentScan instance = AdminContentScan._();

  static const String _trackedQuizKey = 'admin_tracked_quiz_ids_v1';
  static const String _trackedIslamicKey = 'admin_tracked_islamic_ids_v1';
  static const String _cachedQuizJsonKey = 'admin_cached_quiz_items_v1';
  static const String _cachedIslamicJsonKey = 'admin_cached_islamic_items_v1';
  static const String _lastSyncAtKey = 'admin_last_sync_at_v1';
  static final Set<String> _recentSyncKeys = <String>{};

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final ValueNotifier<int> syncRevision = ValueNotifier<int>(0);
  final ValueNotifier<bool> isSyncing = ValueNotifier<bool>(false);
  final ValueNotifier<String?> lastSyncStatus = ValueNotifier<String?>(null);
  final ValueNotifier<Set<String>> lastRemovedQuizIds =
      ValueNotifier<Set<String>>(<String>{});
  final ValueNotifier<Set<String>> lastRemovedIslamicIds =
      ValueNotifier<Set<String>>(<String>{});

  Map<String, dynamic>? _safeDocMap(dynamic rawData) {
    if (rawData == null) return null;
    if (rawData is Map<String, dynamic>) return rawData;
    if (rawData is Map) return Map<String, dynamic>.from(rawData);
    return null;
  }

  bool _matchesQuizFilters(
    AdminSyncedItem item, {
    required String moduleId,
    String? normalizedAgeFilter,
    String? subModule,
    String? itemType,
    bool strictSubModule = false,
    bool strictItemType = false,
  }) {
    if (item.id.isEmpty || item.isDeleted) return false;

    final targetModule = AdminSyncedItem.normalizeModuleKey(moduleId);
    if (item.moduleId != targetModule) return false;

    if (normalizedAgeFilter != null && item.ageGroup != normalizedAgeFilter) {
      return false;
    }

    if (subModule != null && subModule.trim().isNotEmpty) {
      final wanted = AdminSyncedItem.normalizeSubModuleKey(subModule);
      final actual = AdminSyncedItem.normalizeSubModuleKey(item.subModule);
      if (strictSubModule) {
        if (actual != wanted) return false;
      } else if (actual.isNotEmpty && actual != wanted) {
        final idLower = item.id.toLowerCase();
        final looksLikeFindQuiz =
            wanted == 'find_numbers_quiz' && idLower.contains('find_');
        if (!looksLikeFindQuiz) return false;
      }
    }

    if (itemType != null && itemType.trim().isNotEmpty) {
      final normalizedWanted = AdminSyncedItem.normalizeItemType(itemType);
      if (strictItemType && item.itemType != normalizedWanted) {
        return false;
      }
    }
    return true;
  }

  Future<void> _saveCachedItems(String key, List<AdminSyncedItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode(items.map((e) => e.toMap()).toList()),
      );
    } catch (e) {
      debugPrint('AdminContentScan cache save error ($key): $e');
    }
  }

  Future<List<AdminSyncedItem>> _loadCachedItems(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType()
          .map((m) => AdminSyncedItem.fromMap(Map<String, dynamic>.from(m)))
          .where((item) => item.id.isNotEmpty && !item.isDeleted)
          .toList();
    } catch (e) {
      debugPrint('AdminContentScan cache load error ($key): $e');
      return const [];
    }
  }

  Future<String?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastSyncAtKey);
  }

  Future<bool> forceSyncFromSettings({bool preferServer = true}) async {
    if (isSyncing.value) return false;
    isSyncing.value = true;
    try {
      QuerySnapshot quizSnap;
      try {
        quizSnap = await _firestore.collection('quiz_items').get(
            GetOptions(source: preferServer ? Source.server : Source.cache));
      } catch (_) {
        quizSnap = await _firestore.collection('quiz_items').get();
      }

      final prefs = await SharedPreferences.getInstance();
      final previousIds = (prefs.getStringList(_trackedQuizKey) ?? const <String>[])
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toSet();

      final allActive = <AdminSyncedItem>[];
      final currentIds = <String>{};
      final currentLower = <String>{};

      for (final doc in quizSnap.docs) {
        final docMap = _safeDocMap(doc.data());
        if (docMap == null) continue;
        final item = AdminSyncedItem.fromMap(docMap, fallbackId: doc.id);
        if (item.id.isEmpty || item.isDeleted) continue;
        currentIds.add(item.id);
        currentLower.add(item.id.trim().toLowerCase());
        allActive.add(item);
      }

      final removedQuiz = previousIds.difference(currentLower);
      lastRemovedQuizIds.value = removedQuiz;
      await prefs.setStringList(_trackedQuizKey, currentIds.toList());
      await _saveCachedItems(_cachedQuizJsonKey, allActive);

      try {
        QuerySnapshot islamicSnap;
        try {
          islamicSnap = await _firestore.collection('islamic_content').get(
              GetOptions(source: preferServer ? Source.server : Source.cache));
        } catch (_) {
          islamicSnap = await _firestore.collection('islamic_content').get();
        }
        final prevIslamicIds =
            (prefs.getStringList(_trackedIslamicKey) ?? const <String>[])
                .map((e) => e.trim().toLowerCase())
                .toSet();
        final islamicActive = <AdminSyncedItem>[];
        final islamicIds = <String>[];
        final islamicIdSetLower = <String>{};
        for (final doc in islamicSnap.docs) {
          final docMap = _safeDocMap(doc.data());
          if (docMap == null) continue;
          final item = AdminSyncedItem.fromMap(docMap, fallbackId: doc.id);
          if (item.id.isEmpty || item.isDeleted) continue;
          islamicIds.add(item.id);
          islamicIdSetLower.add(item.id.trim().toLowerCase());
          islamicActive.add(item);
        }
        final removedIslamic = prevIslamicIds.difference(islamicIdSetLower);
        lastRemovedIslamicIds.value = removedIslamic;
        await prefs.setStringList(_trackedIslamicKey, islamicIds);
        await _saveCachedItems(_cachedIslamicJsonKey, islamicActive);
      } catch (_) {}

      final nowIso = DateTime.now().toIso8601String();
      await prefs.setString(_lastSyncAtKey, nowIso);

      lastSyncStatus.value =
          'Synced ${allActive.length} items (removed ${removedQuiz.length})';
      syncRevision.value++;
      return true;
    } catch (e) {
      debugPrint('AdminContentScan.forceSyncFromSettings offline/error: $e');
      final cached = await _loadCachedItems(_cachedQuizJsonKey);
      lastSyncStatus.value = 'Offline cache active (${cached.length} items)';
      syncRevision.value++;
      return false;
    } finally {
      isSyncing.value = false;
    }
  }

  Future<int> importConfigJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    final List<dynamic> rawList;
    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map<String, dynamic>) {
      final candidate = decoded['quiz_items'] ??
          decoded['items'] ??
          decoded['content'] ??
          const [];
      rawList = candidate is List ? candidate : const [];
    } else {
      return 0;
    }

    int count = 0;
    final batch = _firestore.batch();
    final importedItems = <AdminSyncedItem>[];
    final deletedIds = <String>{};

    for (final entry in rawList) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final item = AdminSyncedItem.fromMap(map);
      if (item.id.isEmpty) continue;

      final docRef = _firestore.collection('quiz_items').doc(item.id);
      if (item.isDeleted) {
        batch.delete(docRef);
        deletedIds.add(item.id.trim().toLowerCase());
      } else {
        batch.set(docRef, item.toMap(), SetOptions(merge: true));
        importedItems.add(item);
      }
      count++;
    }

    if (count > 0) {
      try {
        await batch.commit();
      } catch (e) {
        debugPrint(
            'importConfigJson firestore commit failed (cached locally): $e');
      }
      if (deletedIds.isNotEmpty) {
        lastRemovedQuizIds.value = {
          ...lastRemovedQuizIds.value,
          ...deletedIds,
        };
      }
      final existing = (await _loadCachedItems(_cachedQuizJsonKey))
          .where((e) => !deletedIds.contains(e.id.trim().toLowerCase()))
          .toList();
      final merged = mergeWithBaseList<AdminSyncedItem>(
        baseItems: existing,
        adminItems: importedItems,
        getId: (e) => e.id.trim().toLowerCase(),
        convertItem: (admin, _) => admin,
        removedAdminIds: lastRemovedQuizIds.value,
      );
      await _saveCachedItems(_cachedQuizJsonKey, merged);
      syncRevision.value++;
    }
    return count;
  }

  Future<List<AdminSyncedItem>> fetchFilteredQuizItems({
    required String moduleId,
    String? ageGroup,
    String? subModule,
    String? itemType,
    bool strictSubModule = false,
    bool strictItemType = false,
  }) async {
    final normalizedAgeFilter =
        (ageGroup != null && ageGroup.trim().isNotEmpty)
            ? AdminSyncedItem.normalizeAgeGroupFilter(ageGroup)
            : null;
    final targetModule = AdminSyncedItem.normalizeModuleKey(moduleId);

    try {
      QuerySnapshot snap;
      try {
        snap = await _firestore
            .collection('quiz_items')
            .get(const GetOptions(source: Source.server));
      } catch (_) {
        snap = await _firestore.collection('quiz_items').get();
      }
      final prefs = await SharedPreferences.getInstance();
      final previousIds = (prefs.getStringList(_trackedQuizKey) ?? const <String>[])
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toSet();

      final allActive = <AdminSyncedItem>[];
      final currentIds = <String>{};
      final currentLower = <String>{};
      final items = <AdminSyncedItem>[];

      for (final doc in snap.docs) {
        final docMap = _safeDocMap(doc.data());
        if (docMap == null) continue;
        final item = AdminSyncedItem.fromMap(docMap, fallbackId: doc.id);
        if (item.id.isEmpty || item.isDeleted) continue;
        currentIds.add(item.id);
        currentLower.add(item.id.trim().toLowerCase());
        allActive.add(item);

        if (_matchesQuizFilters(
          item,
          moduleId: targetModule,
          normalizedAgeFilter: normalizedAgeFilter,
          subModule: subModule,
          itemType: itemType,
          strictSubModule: strictSubModule,
          strictItemType: strictItemType,
        )) {
          items.add(item);
        }
      }

      await prefs.setStringList(_trackedQuizKey, currentIds.toList());
      await _saveCachedItems(_cachedQuizJsonKey, allActive);

      final removedIds = previousIds.difference(currentLower);
      lastRemovedQuizIds.value = removedIds;
      if (removedIds.isNotEmpty) {
        debugPrint('AdminContentScan removed quiz items: $removedIds');
      }

      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    } catch (e) {
      debugPrint(
          'AdminContentScan.fetchFilteredQuizItems fallback to cache: $e');
      final cached = await _loadCachedItems(_cachedQuizJsonKey);
      return cached
          .where((item) => _matchesQuizFilters(
                item,
                moduleId: targetModule,
                normalizedAgeFilter: normalizedAgeFilter,
                subModule: subModule,
                itemType: itemType,
                strictSubModule: strictSubModule,
                strictItemType: strictItemType,
              ))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
    }
  }

  Stream<List<AdminSyncedItem>> streamFilteredQuizItems({
    required String moduleId,
    String? ageGroup,
    String? subModule,
    String? itemType,
    bool strictSubModule = false,
    bool strictItemType = false,
  }) {
    final normalizedAgeFilter =
        (ageGroup != null && ageGroup.trim().isNotEmpty)
            ? AdminSyncedItem.normalizeAgeGroupFilter(ageGroup)
            : null;
    final targetModule = AdminSyncedItem.normalizeModuleKey(moduleId);

    return _firestore
        .collection('quiz_items')
        .snapshots()
        .asyncMap((snap) async {
      final prefs = await SharedPreferences.getInstance();
      final prevIds = (prefs.getStringList(_trackedQuizKey) ?? const <String>[])
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toSet();

      final allActive = <AdminSyncedItem>[];
      final currentIds = <String>[];
      final currentLower = <String>{};
      final items = <AdminSyncedItem>[];

      for (final doc in snap.docs) {
        final docMap = _safeDocMap(doc.data());
        if (docMap == null) continue;
        final item = AdminSyncedItem.fromMap(docMap, fallbackId: doc.id);
        if (item.id.isEmpty || item.isDeleted) continue;
        currentIds.add(item.id);
        currentLower.add(item.id.trim().toLowerCase());
        allActive.add(item);

        if (_matchesQuizFilters(
          item,
          moduleId: targetModule,
          normalizedAgeFilter: normalizedAgeFilter,
          subModule: subModule,
          itemType: itemType,
          strictSubModule: strictSubModule,
          strictItemType: strictItemType,
        )) {
          items.add(item);
        }
      }

      lastRemovedQuizIds.value = prevIds.difference(currentLower);
      await prefs.setStringList(_trackedQuizKey, currentIds);
      await _saveCachedItems(_cachedQuizJsonKey, allActive);

      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    });
  }

  bool _matchesIslamicFilters(
    AdminSyncedItem item, {
    String? normalizedAgeFilter,
    String? category,
  }) {
    if (item.id.isEmpty || item.isDeleted) return false;
    if (normalizedAgeFilter != null && item.ageGroup != normalizedAgeFilter) {
      return false;
    }
    if (category != null &&
        category.trim().isNotEmpty &&
        item.category.toLowerCase() != category.trim().toLowerCase()) {
      return false;
    }
    return true;
  }

  Stream<List<AdminSyncedItem>> streamIslamicItems({
    String? ageGroup,
    String? category,
  }) {
    final normalizedAgeFilter =
        (ageGroup != null && ageGroup.trim().isNotEmpty)
            ? AdminSyncedItem.normalizeAgeGroupFilter(ageGroup)
            : null;

    return _firestore
        .collection('islamic_content')
        .snapshots()
        .asyncMap((snap) async {
      final prefs = await SharedPreferences.getInstance();
      final prevIds = (prefs.getStringList(_trackedIslamicKey) ?? const <String>[])
          .map((e) => e.trim().toLowerCase())
          .toSet();

      final allActive = <AdminSyncedItem>[];
      final currentIds = <String>[];
      final currentLower = <String>{};
      final items = <AdminSyncedItem>[];

      for (final doc in snap.docs) {
        final docMap = _safeDocMap(doc.data());
        if (docMap == null) continue;
        final item = AdminSyncedItem.fromMap(docMap, fallbackId: doc.id);
        if (item.id.isEmpty || item.isDeleted) continue;
        currentIds.add(item.id);
        currentLower.add(item.id.trim().toLowerCase());
        allActive.add(item);

        if (_matchesIslamicFilters(
          item,
          normalizedAgeFilter: normalizedAgeFilter,
          category: category,
        )) {
          items.add(item);
        }
      }

      lastRemovedIslamicIds.value = prevIds.difference(currentLower);
      await prefs.setStringList(_trackedIslamicKey, currentIds);
      await _saveCachedItems(_cachedIslamicJsonKey, allActive);

      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    });
  }

  Future<List<AdminSyncedItem>> fetchIslamicItems({
    String? ageGroup,
    String? category,
  }) async {
    final normalizedAgeFilter =
        (ageGroup != null && ageGroup.trim().isNotEmpty)
            ? AdminSyncedItem.normalizeAgeGroupFilter(ageGroup)
            : null;

    try {
      QuerySnapshot snap;
      try {
        snap = await _firestore
            .collection('islamic_content')
            .get(const GetOptions(source: Source.server));
      } catch (_) {
        snap = await _firestore.collection('islamic_content').get();
      }
      final prefs = await SharedPreferences.getInstance();
      final prevIds = (prefs.getStringList(_trackedIslamicKey) ?? const <String>[])
          .map((e) => e.trim().toLowerCase())
          .toSet();

      final allActive = <AdminSyncedItem>[];
      final currentIds = <String>[];
      final currentLower = <String>{};
      final items = <AdminSyncedItem>[];

      for (final doc in snap.docs) {
        final docMap = _safeDocMap(doc.data());
        if (docMap == null) continue;
        final item = AdminSyncedItem.fromMap(docMap, fallbackId: doc.id);
        if (item.id.isEmpty || item.isDeleted) continue;
        currentIds.add(item.id);
        currentLower.add(item.id.trim().toLowerCase());
        allActive.add(item);

        if (_matchesIslamicFilters(
          item,
          normalizedAgeFilter: normalizedAgeFilter,
          category: category,
        )) {
          items.add(item);
        }
      }

      lastRemovedIslamicIds.value = prevIds.difference(currentLower);
      await prefs.setStringList(_trackedIslamicKey, currentIds);
      await _saveCachedItems(_cachedIslamicJsonKey, allActive);

      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    } catch (e) {
      debugPrint('AdminContentScan.fetchIslamicItems fallback to cache: $e');
      final cached = await _loadCachedItems(_cachedIslamicJsonKey);
      return cached
          .where((item) => _matchesIslamicFilters(
                item,
                normalizedAgeFilter: normalizedAgeFilter,
                category: category,
              ))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
    }
  }

  List<T> mergeWithBaseList<T>({
    required List<T> baseItems,
    required List<AdminSyncedItem> adminItems,
    required String Function(T item) getId,
    required T Function(AdminSyncedItem adminItem, T? existingMatch) convertItem,
    String Function(AdminSyncedItem adminItem)? getMatchKey,
    Set<String>? removedAdminIds,
  }) {
    final removedSet = (removedAdminIds ?? lastRemovedIslamicIds.value)
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    final result = <T>[];
    final indexByKey = <String, int>{};
    for (final base in baseItems) {
      final k = getId(base).trim().toLowerCase();
      if (k.isNotEmpty && removedSet.contains(k)) {
        continue; // Sirf woh deleted admin item hato, baqi base items safe rahein
      }
      indexByKey[k] = result.length;
      result.add(base);
    }

    for (final adminItem in adminItems) {
      if (adminItem.isDeleted) continue;
      final candidateKey = (getMatchKey?.call(adminItem) ?? adminItem.id)
          .trim()
          .toLowerCase();
      final existingIdx = indexByKey[candidateKey];
      if (existingIdx != null && existingIdx >= 0) {
        result[existingIdx] = convertItem(adminItem, result[existingIdx]);
      } else {
        result.add(convertItem(adminItem, null));
      }
    }
    return result;
  }

  Future<void> recordProgressAndSync({
    required int childId,
    required String childName,
    required String ageGroup,
    required String moduleId,
    required String itemId,
    required int stars,
    String? subjectKey,
    String? subModule,
    String itemType = 'quiz',
    int completedLessonsDelta = 1,
  }) async {
    if (stars <= 0 && completedLessonsDelta <= 0) return;

    final safeStars = stars < 0 ? 0 : stars;
    final safeLessons = completedLessonsDelta < 0 ? 0 : completedLessonsDelta;
    final dedupeKey =
        '$childId|$moduleId|$itemId|$safeStars|$safeLessons|${DatabaseHelper.todayDateKey()}';
    if (_recentSyncKeys.contains(dedupeKey)) {
      return;
    }
    _recentSyncKeys.add(dedupeKey);
    Timer(const Duration(seconds: 3), () {
      _recentSyncKeys.remove(dedupeKey);
    });

    try {
      final cleanName = childName.trim().isEmpty ? 'Child' : childName.trim();
      final safeLabel = '${cleanName}_id_$childId'
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      final normalizedStage = DatabaseHelper.normalizeSectionStage(ageGroup);
      final formattedAgeGroup =
          normalizedStage == 'kg' ? '4-5 Years' : '3-4 Years';

      await _firestore.collection('user_progress').doc(safeLabel).set({
        'child_id': childId,
        'child_name': cleanName,
        'name': '$cleanName (ID #$childId)',
        'sectionGrade': normalizedStage,
        'ageGroup': formattedAgeGroup,
        'lastModule': AdminSyncedItem.normalizeModuleKey(moduleId),
        'subjectKey': subjectKey ?? '',
        'subModule': subModule ?? '',
        'itemType': AdminSyncedItem.normalizeItemType(itemType),
        'lastItemId': itemId,
        'stars': FieldValue.increment(safeStars),
        'lessons': FieldValue.increment(safeLessons),
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore user_progress sync error: $e');
    }
  }
}