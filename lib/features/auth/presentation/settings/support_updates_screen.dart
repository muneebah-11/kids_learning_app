import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../services/admin_content_sync.dart';
import 'settings_models.dart';

class SupportUpdatesController {
  SupportUpdatesController._();

  static const Color surface = Color(0xFFFBF9F3);
  static const Color cardLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFF0EEE8);
  static const Color surfaceVariant = Color(0xFFE4E2DD);
  static const Color primary = Color(0xFF004D68);
  static const Color primaryContainer = Color(0xFF006689);
  static const Color primaryFixed = Color(0xFFC2E8FF);
  static const Color onPrimaryFixed = Color(0xFF001E2C);
  static const Color secondaryContainer = Color(0xFFFFAA1D);
  static const Color onSecondaryFixed = Color(0xFF2A1800);
  static const Color onSurface = Color(0xFF1B1C19);
  static const Color onSurfaceVariant = Color(0xFF40484D);

  // ================= SEND FEEDBACK =================
  static Future<void> openFeedbackModal({
    required BuildContext context,
    required bool isUrdu,
    required String? currentUserEmail,
    required ChildProfileConfig activeProfile,
    Future<void> Function(ParentFeedbackEntry entry)? onFeedbackSubmitted,
    ValueChanged<String>? onToast,
  }) async {
    int rating = 5;
    String category = 'Sound';
    final msgCtrl = TextEditingController();
    const categories = ['Sound', 'Games', 'UI/Design', 'Bug'];

    String categoryLabel(String cat) {
      if (!isUrdu) return cat;
      switch (cat) {
        case 'Sound':
          return 'آواز';
        case 'Games':
          return 'گیمز';
        case 'UI/Design':
          return 'ڈیزائن';
        case 'Bug':
          return 'مسئلہ';
        default:
          return cat;
      }
    }

    final submitted = await showModalBottomSheet<ParentFeedbackEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: cardLowest,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: SafeArea(
                      top: false,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isUrdu ? 'فیڈ بیک بھیجیں' : 'Send Feedback',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => Navigator.pop(ctx),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close,
                                        color: onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUrdu ? 'ونڈر کڈز کو ریٹ کریں' : 'Rate WonderKids',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(5, (index) {
                                final starNum = index + 1;
                                final isFilled = starNum <= rating;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () =>
                                        setModalState(() => rating = starNum),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: const BoxDecoration(
                                        color: surfaceContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isFilled
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: secondaryContainer,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUrdu ? 'زمرہ / کیٹیگری' : 'Category',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: categories.map((cat) {
                                final selected = category == cat;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () =>
                                      setModalState(() => category = cat),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? primaryFixed
                                          : surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      categoryLabel(cat),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? onPrimaryFixed
                                            : onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUrdu ? 'آپ کا پیغام' : 'Your Message',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: msgCtrl,
                              maxLines: 3,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: isUrdu
                                    ? 'اپنی رائے یا بہتری کی تجویز لکھیں...'
                                    : 'Tell us what you love or what we can improve...',
                                filled: true,
                                fillColor: surface,
                                contentPadding: const EdgeInsets.all(12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: primaryContainer, width: 2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: secondaryContainer,
                                foregroundColor: onSecondaryFixed,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: () {
                                final entry = ParentFeedbackEntry(
                                  userEmail: currentUserEmail,
                                  rating: rating,
                                  category: category,
                                  message: msgCtrl.text.trim(),
                                  createdAt: DateTime.now(),
                                  syncedToServer: false,
                                );
                                FocusScope.of(ctx).unfocus();
                                Navigator.of(ctx).pop(entry);
                              },
                              child: Text(
                                isUrdu
                                    ? 'فیڈ بیک جمع کروائیں'
                                    : 'Submit Feedback',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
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
            );
          },
        );
      },
    );

    if (submitted != null && context.mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!context.mounted) return;

      bool uploadedToFirestore = false;
      try {
        await FirebaseFirestore.instance.collection('feedbacks').add({
          'userEmail': (submitted.userEmail ?? '').trim(),
          'rating': submitted.rating,
          'category': submitted.category,
          'message': submitted.message,
          'childName': activeProfile.name,
          'childGrade': activeProfile.grade,
          'createdAt': FieldValue.serverTimestamp(),
          'createdAtLocal': submitted.createdAt.toIso8601String(),
        });
        uploadedToFirestore = true;
      } catch (e) {
        debugPrint('Firestore feedback upload error: $e');
        uploadedToFirestore = false;
      }

      await DatabaseHelper.instance.saveFeedbackOffline(
        userEmail: submitted.userEmail,
        rating: submitted.rating,
        category: submitted.category,
        message: submitted.message,
        createdAt: submitted.createdAt,
        syncedToServer: uploadedToFirestore,
      );
      if (onFeedbackSubmitted != null) {
        await onFeedbackSubmitted(submitted);
      }
      if (!context.mounted) return;
      onToast?.call(
        uploadedToFirestore
            ? (isUrdu
                ? 'فیڈ بیک بھیج دیا گیا (${submitted.rating}★)'
                : 'Feedback sent to Admin Inbox (${submitted.rating}★)')
            : (isUrdu
                ? 'فیڈ بیک آف لائن محفوظ ہو گیا (${submitted.rating}★)'
                : 'Feedback saved offline for Admin review (${submitted.rating}★)'),
      );
    }
  }

  // ================= APP UPDATES & SYNC =================
  static Future<String> checkUpdates({
    required bool isUrdu,
    Future<String?> Function()? onSyncUpdates,
  }) async {
    String? customMsg;
    bool syncedOnline = false;

    try {
      final scanner = AdminContentScan.instance;
      final previousRevision = scanner.syncRevision.value;

      if (onSyncUpdates != null) {
        customMsg = await onSyncUpdates();
        final bumpedByCallback = scanner.syncRevision.value > previousRevision;

        if (!bumpedByCallback) {
          syncedOnline = await scanner.forceSyncFromSettings(preferServer: true);
          customMsg = scanner.lastSyncStatus.value ?? customMsg;
          if (scanner.syncRevision.value == previousRevision) {
            scanner.syncRevision.value++;
          }
        } else {
          syncedOnline = true;
        }
      } else {
        syncedOnline = await scanner.forceSyncFromSettings(preferServer: true);
        customMsg = scanner.lastSyncStatus.value;
        if (scanner.syncRevision.value == previousRevision) {
          scanner.syncRevision.value++;
        }
      }
    } catch (e) {
      debugPrint('SupportUpdatesController.checkUpdates error: $e');
      AdminContentScan.instance.syncRevision.value++;
      customMsg = null;
    }

    if (customMsg != null && customMsg.trim().isNotEmpty) {
      return customMsg;
    }

    return syncedOnline
        ? (isUrdu
            ? 'اپڈیٹڈ • آف لائن تیار (ابھی سنک ہوا)'
            : 'Up to date • Offline ready (Synced just now)')
        : (isUrdu
            ? 'آف لائن کیش فعال • محفوظ شدہ مواد تیار'
            : 'Offline cache active • Saved content ready');
  }

  static Future<void> checkUpdatesAndNotify({
    required BuildContext context,
    required bool isUrdu,
    Future<String?> Function()? onSyncUpdates,
    ValueChanged<String>? onToast,
  }) async {
    final status = await checkUpdates(
      isUrdu: isUrdu,
      onSyncUpdates: onSyncUpdates,
    );
    if (!context.mounted) return;
    onToast?.call(status);
  }
}