import 'dart:async';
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
  });

  static String _normalizeAgeGroupFilter(String? rawAge) {
    final stage = DatabaseHelper.normalizeSectionStage(rawAge);
    return stage == 'kg' ? '4-5' : '3-4';
  }

  factory AdminSyncedItem.fromMap(Map<String, dynamic> map, {String? fallbackId}) {
    final id = (map['id'] ?? fallbackId ?? '').toString().trim();
    final modId = (map['moduleId'] ?? map['module_id'] ?? 'english_abc')
        .toString()
        .trim()
        .toLowerCase();
    final rawAge =
        (map['ageGroup'] ?? map['age_group'] ?? map['section'] ?? '3-4')
            .toString()
            .trim();
    final ageGroup = _normalizeAgeGroupFilter(rawAge);
    final subModule =
        (map['subModule'] ?? map['sub_module'] ?? '').toString().trim();
    final rawType =
        (map['itemType'] ?? map['item_type'] ?? 'quiz').toString().trim().toLowerCase();
    final itemType = rawType == 'lesson' ? 'lesson' : 'quiz';
    final starsReward = int.tryParse(
          (map['starsReward'] ?? map['stars_reward'] ?? (itemType == 'lesson' ? 10 : 5))
              .toString(),
        ) ??
        (itemType == 'lesson' ? 10 : 5);
    final order = int.tryParse((map['order'] ?? 999).toString()) ?? 999;

    final rawOpts = map['options'];
    final List<String> options = rawOpts is List
        ? rawOpts.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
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
      correctAnswer: (map['correctAnswer'] ?? map['correct_answer'] ?? '').toString().trim(),
      options: options,
      category: (map['category'] ?? 'Basic Duas').toString().trim(),
      arabic: (map['arabic'] ?? '').toString().trim(),
      titleEn: (map['titleEn'] ?? map['questionEn'] ?? '').toString().trim(),
      titleUr: (map['titleUr'] ?? map['questionUr'] ?? '').toString().trim(),
      imagePath: (map['imagePath'] ?? map['image'] ?? '').toString().trim(),
      isAdminItem: map['isAdminItem'] == true || map['is_admin_item'] == true,
    );
  }
}

class AdminContentScan {
  AdminContentScan._();
  static final AdminContentScan instance = AdminContentScan._();

  static const String _trackedQuizKey = 'admin_tracked_quiz_ids_v1';
  static const String _trackedIslamicKey = 'admin_tracked_islamic_ids_v1';
  static final Set<String> _recentSyncKeys = <String>{};

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<AdminSyncedItem>> fetchFilteredQuizItems({
    required String moduleId,
    String? ageGroup,
    String? subModule,
    String? itemType,
  }) async {
    try {
      final snap = await _firestore.collection('quiz_items').get();
      final prefs = await SharedPreferences.getInstance();
      final previousIds =
          (prefs.getStringList(_trackedQuizKey) ?? const <String>[]).toSet();

      final currentIds = <String>{};
      final items = <AdminSyncedItem>[];
      final normalizedAgeFilter =
          (ageGroup != null && ageGroup.trim().isNotEmpty)
              ? AdminSyncedItem._normalizeAgeGroupFilter(ageGroup)
              : null;

      for (final doc in snap.docs) {
        final data = doc.data();
        final item = AdminSyncedItem.fromMap(data, fallbackId: doc.id);
        if (item.id.isEmpty) continue;
        currentIds.add(item.id);

        if (item.moduleId != moduleId.trim().toLowerCase()) continue;
        if (normalizedAgeFilter != null && item.ageGroup != normalizedAgeFilter) {
          continue;
        }
        if (subModule != null &&
            subModule.isNotEmpty &&
            item.subModule.isNotEmpty &&
            item.subModule != subModule.trim()) {
          continue;
        }
        if (itemType != null &&
            itemType.isNotEmpty &&
            item.itemType != itemType.trim().toLowerCase()) {
          continue;
        }
        items.add(item);
      }

      // Track admin IDs so deleted/restored items get cleaned up cleanly
      await prefs.setStringList(_trackedQuizKey, currentIds.toList());
      final removedIds = previousIds.difference(currentIds);
      if (removedIds.isNotEmpty) {
        debugPrint('AdminContentScan removed quiz items: $removedIds');
      }

      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    } catch (e) {
      debugPrint('AdminContentScan.fetchFilteredQuizItems error: $e');
      return const [];
    }
  }

  Stream<List<AdminSyncedItem>> streamFilteredQuizItems({
    required String moduleId,
    String? ageGroup,
    String? subModule,
    String? itemType,
  }) {
    final normalizedAgeFilter = (ageGroup != null && ageGroup.trim().isNotEmpty)
        ? AdminSyncedItem._normalizeAgeGroupFilter(ageGroup)
        : null;

    return _firestore.collection('quiz_items').snapshots().asyncMap((snap) async {
      final prefs = await SharedPreferences.getInstance();
      final currentIds = snap.docs.map((d) => d.id.trim()).where((id) => id.isNotEmpty).toList();
      await prefs.setStringList(_trackedQuizKey, currentIds);

      final items = <AdminSyncedItem>[];
      for (final doc in snap.docs) {
        final item = AdminSyncedItem.fromMap(doc.data(), fallbackId: doc.id);
        if (item.id.isEmpty) continue;
        if (item.moduleId != moduleId.trim().toLowerCase()) continue;
        if (normalizedAgeFilter != null && item.ageGroup != normalizedAgeFilter) {
          continue;
        }
        if (subModule != null &&
            subModule.isNotEmpty &&
            item.subModule.isNotEmpty &&
            item.subModule != subModule.trim()) {
          continue;
        }
        if (itemType != null &&
            itemType.isNotEmpty &&
            item.itemType != itemType.trim().toLowerCase()) {
          continue;
        }
        items.add(item);
      }
      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    });
  }

  Future<List<AdminSyncedItem>> fetchIslamicItems({
    String? ageGroup,
    String? category,
  }) async {
    try {
      final snap = await _firestore.collection('islamic_content').get();
      final prefs = await SharedPreferences.getInstance();
      final currentIds = snap.docs.map((d) => d.id.trim()).where((id) => id.isNotEmpty).toList();
      await prefs.setStringList(_trackedIslamicKey, currentIds);

      final items = <AdminSyncedItem>[];
      final normalizedAgeFilter = (ageGroup != null && ageGroup.trim().isNotEmpty)
          ? AdminSyncedItem._normalizeAgeGroupFilter(ageGroup)
          : null;

      for (final doc in snap.docs) {
        final item = AdminSyncedItem.fromMap(doc.data(), fallbackId: doc.id);
        if (item.id.isEmpty) continue;
        if (normalizedAgeFilter != null && item.ageGroup != normalizedAgeFilter) {
          continue;
        }
        if (category != null &&
            category.isNotEmpty &&
            item.category.toLowerCase() != category.trim().toLowerCase()) {
          continue;
        }
        items.add(item);
      }
      items.sort((a, b) => a.order.compareTo(b.order));
      return items;
    } catch (e) {
      debugPrint('AdminContentScan.fetchIslamicItems error: $e');
      return const [];
    }
  }

  /// Merges admin items into existing screen list without disturbing base items:
  /// - Same ID -> updates existing item
  /// - New ID -> appends item to list
  List<T> mergeWithBaseList<T>({
    required List<T> baseItems,
    required List<AdminSyncedItem> adminItems,
    required String Function(T item) getId,
    required T Function(AdminSyncedItem adminItem, T? existingMatch) convertItem,
  }) {
    final result = List<T>.from(baseItems);
    final indexById = <String, int>{};
    for (var i = 0; i < result.length; i++) {
      indexById[getId(result[i]).trim()] = i;
    }

    for (final adminItem in adminItems) {
      final existingIdx = indexById[adminItem.id.trim()];
      if (existingIdx != null && existingIdx >= 0) {
        result[existingIdx] = convertItem(adminItem, result[existingIdx]);
      } else {
        result.add(convertItem(adminItem, null));
      }
    }
    return result;
  }

  /// Mirrors progress to Firestore `user_progress` without interfering with
  /// existing screen-level SQLite `saveChildProgress` calls.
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
        'lastModule': moduleId,
        'subjectKey': subjectKey ?? '',
        'subModule': subModule ?? '',
        'itemType': itemType,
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