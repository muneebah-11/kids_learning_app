import 'package:flutter/material.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../main.dart';
import 'settings_models.dart';

class AccountLanguageController {
  AccountLanguageController._();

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
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  static const Color onSurface = Color(0xFF1B1C19);
  static const Color onSurfaceVariant = Color(0xFF40484D);

  static Future<List<ChildProfileConfig>> loadChildrenFromDatabase({
    required String? currentUserEmail,
    required List<ChildProfileConfig> fallbackProfiles,
  }) async {
    final email = (currentUserEmail ?? '').trim();
    if (email.isEmpty) return fallbackProfiles;

    try {
      final rows = await DatabaseHelper.instance.getChildrenForParent(email);
      if (rows.isEmpty) return fallbackProfiles;

      return List<ChildProfileConfig>.generate(
        rows.length,
        (i) => ChildProfileConfig.fromMap(rows[i], i),
      );
    } catch (_) {
      return fallbackProfiles;
    }
  }

  static Future<void> persistChildProfileOffline({
    required String? currentUserEmail,
    required ChildProfileConfig previous,
    required ChildProfileConfig updated,
  }) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final tablesInfo = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'",
      );
      final tableNames =
          tablesInfo.map((r) => (r['name'] ?? '').toString()).toSet();

      final targetTable = tableNames.contains('children')
          ? 'children'
          : (tableNames.contains('child_profiles') ? 'child_profiles' : null);

      if (targetTable != null) {
        final colsInfo = await db.rawQuery('PRAGMA table_info($targetTable)');
        final cols =
            colsInfo.map((c) => (c['name'] ?? '').toString()).toSet();

        final values = <String, Object?>{};
        if (cols.contains('name')) values['name'] = updated.name;
        if (cols.contains('child_name')) values['child_name'] = updated.name;
        if (cols.contains('childName')) values['childName'] = updated.name;
        if (cols.contains('age')) values['age'] = updated.age;
        if (cols.contains('grade')) values['grade'] = updated.grade;
        if (cols.contains('class_program')) {
          values['class_program'] = updated.grade;
        }
        if (cols.contains('classProgram')) {
          values['classProgram'] = updated.grade;
        }
        if (cols.contains('class_name')) values['class_name'] = updated.grade;

        if (values.isNotEmpty) {
          int rowsUpdated = 0;
          final parsedId = int.tryParse(previous.id);
          if (parsedId != null && cols.contains('id')) {
            rowsUpdated = await db.update(
              targetTable,
              values,
              where: 'id = ?',
              whereArgs: [parsedId],
            );
          }
          if (rowsUpdated == 0 && cols.contains('id')) {
            rowsUpdated = await db.update(
              targetTable,
              values,
              where: 'id = ?',
              whereArgs: [previous.id],
            );
          }
          if (rowsUpdated == 0) {
            final nameCol = cols.contains('name')
                ? 'name'
                : (cols.contains('child_name') ? 'child_name' : null);
            if (nameCol != null) {
              final emailCol = cols.contains('parent_email')
                  ? 'parent_email'
                  : (cols.contains('email') ? 'email' : null);
              final userEmail = (currentUserEmail ?? '').trim();
              if (emailCol != null && userEmail.isNotEmpty) {
                rowsUpdated = await db.update(
                  targetTable,
                  values,
                  where: 'LOWER($emailCol) = ? AND LOWER($nameCol) = ?',
                  whereArgs: [
                    userEmail.toLowerCase(),
                    previous.name.toLowerCase(),
                  ],
                );
              }
              if (rowsUpdated == 0) {
                await db.update(
                  targetTable,
                  values,
                  where: 'LOWER($nameCol) = ?',
                  whereArgs: [previous.name.toLowerCase()],
                );
              }
            }
          }
        }
      }
    } catch (_) {
      // Fallback to in-state & callback update
    }
  }

  static Future<void> resetChildProgressOffline(ChildProfileConfig child) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final tablesInfo = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'",
      );
      final tableNames =
          tablesInfo.map((r) => (r['name'] ?? '').toString()).toList();

      for (final tbl in tableNames) {
        final lowerTbl = tbl.toLowerCase();
        if (!lowerTbl.contains('progress') &&
            !lowerTbl.contains('lesson') &&
            !lowerTbl.contains('score') &&
            !lowerTbl.contains('activity')) {
          continue;
        }
        final colsInfo = await db.rawQuery('PRAGMA table_info($tbl)');
        final cols =
            colsInfo.map((c) => (c['name'] ?? '').toString()).toSet();

        if (cols.contains('child_id')) {
          await db.delete(tbl, where: 'child_id = ?', whereArgs: [child.id]);
        } else if (cols.contains('childId')) {
          await db.delete(tbl, where: 'childId = ?', whereArgs: [child.id]);
        } else if (cols.contains('child_name')) {
          await db.delete(
            tbl,
            where: 'LOWER(child_name) = ?',
            whereArgs: [child.name.toLowerCase()],
          );
        }
      }
    } catch (_) {
      // Ignore if progress table schema differs
    }
  }

  static Future<String> toggleLanguage({
    required bool isUrdu,
    ValueChanged<String>? onLanguageChanged,
  }) async {
    final nextLang = isUrdu ? 'EN' : 'UR';
    await AppSettingsController.updateSetting('default_language', nextLang);
    onLanguageChanged?.call(nextLang);
    return nextLang;
  }

  static Future<ChildProfileConfig?> openProfileModal({
    required BuildContext context,
    required bool isUrdu,
    required ChildProfileConfig activeProfile,
    required List<ChildProfileConfig> profiles,
    required String? currentUserEmail,
    VoidCallback? onResetProgress,
    ValueChanged<String>? onToast,
  }) async {
    final refreshedProfiles = await loadChildrenFromDatabase(
      currentUserEmail: currentUserEmail,
      fallbackProfiles: profiles,
    );
    if (!context.mounted) return null;

    bool resetConfirmPending = false;
    final List<ChildProfileConfig> modalProfiles =
        List<ChildProfileConfig>.from(refreshedProfiles);
    ChildProfileConfig editingProfile = activeProfile;

    final nameCtrl = TextEditingController(text: editingProfile.name);
    final ageCtrl = TextEditingController(text: editingProfile.age.toString());
    String selectedGrade =
        ChildProfileConfig.normalizeGrade(editingProfile.grade);

    final savedProfile = await showModalBottomSheet<ChildProfileConfig>(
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
                                  isUrdu ? 'پروفائل سیٹنگز' : 'Profile Settings',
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
                              isUrdu
                                  ? 'رجسٹرڈ بچوں کی پروفائلز'
                                  : 'Enrolled Child Profiles',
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
                              children: modalProfiles.map((p) {
                                final isSelected = p.id == editingProfile.id &&
                                    p.name == editingProfile.name;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () {
                                    setModalState(() {
                                      editingProfile = p;
                                      resetConfirmPending = false;
                                      nameCtrl.text = p.name;
                                      ageCtrl.text = p.age.toString();
                                      selectedGrade =
                                          ChildProfileConfig.normalizeGrade(
                                              p.grade);
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10, horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? primaryFixed
                                          : surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isSelected
                                            ? primaryContainer
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      p.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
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
                              isUrdu ? 'بچے کا نام' : 'Child Name',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: nameCtrl,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: onSurface,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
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
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isUrdu ? 'عمر' : 'Age',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        controller: ageCtrl,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: onSurface,
                                        ),
                                        decoration: InputDecoration(
                                          filled: true,
                                          fillColor: surface,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 12),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            borderSide: const BorderSide(
                                                color: surfaceVariant,
                                                width: 2),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            borderSide: const BorderSide(
                                                color: primaryContainer,
                                                width: 2),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isUrdu ? 'کلاس / گریڈ' : 'Grade',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        decoration: BoxDecoration(
                                          color: surface,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: surfaceVariant, width: 2),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: selectedGrade,
                                            isExpanded: true,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              color: onSurface,
                                            ),
                                            items: [
                                              DropdownMenuItem(
                                                value: 'Play Group 3-4 Years',
                                                child: Text(
                                                  isUrdu
                                                      ? 'پلے گروپ (3-4 سال)'
                                                      : 'Play Group 3-4 Years',
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value:
                                                    'Kindergarten 4-5 Years',
                                                child: Text(
                                                  isUrdu
                                                      ? 'کنڈرگارٹن (4-5 سال)'
                                                      : 'Kindergarten 4-5 Years',
                                                ),
                                              ),
                                            ],
                                            onChanged: (val) {
                                              if (val != null) {
                                                setModalState(
                                                    () => selectedGrade = val);
                                              }
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () async {
                                if (!resetConfirmPending) {
                                  setModalState(
                                      () => resetConfirmPending = true);
                                } else {
                                  await resetChildProgressOffline(
                                      editingProfile);
                                  onResetProgress?.call();
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  onToast?.call(
                                    isUrdu
                                        ? '${editingProfile.name} کی پروگریس ری سیٹ کر دی گئی'
                                        : 'Learning progress reset for ${editingProfile.name}',
                                  );
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 11, horizontal: 16),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: errorContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  resetConfirmPending
                                      ? (isUrdu
                                          ? 'تصدیق کے لیے دوبارہ ٹیپ کریں'
                                          : 'Tap again to confirm reset')
                                      : (isUrdu
                                          ? 'سیکھنے کی پروگریس ری سیٹ کریں'
                                          : 'Reset Learning Progress'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: onErrorContainer,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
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
                                final cleanName = nameCtrl.text.trim().isEmpty
                                    ? editingProfile.name
                                    : nameCtrl.text.trim();
                                final parsedAge = ChildProfileConfig.parseAge(
                                  ageCtrl.text.trim().isEmpty
                                      ? editingProfile.age
                                      : ageCtrl.text.trim(),
                                );
                                final updated = editingProfile.copyWith(
                                  name: cleanName,
                                  age: parsedAge,
                                  grade: selectedGrade,
                                );
                                Navigator.pop(ctx, updated);
                              },
                              child: Text(
                                isUrdu ? 'پروفائل محفوظ کریں' : 'Save Profile',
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

    final previousProfile = editingProfile;
    nameCtrl.dispose();
    ageCtrl.dispose();

    if (savedProfile != null) {
      await persistChildProfileOffline(
        currentUserEmail: currentUserEmail,
        previous: previousProfile,
        updated: savedProfile,
      );
      onToast?.call(
        isUrdu
            ? '${savedProfile.name} کی پروفائل اپڈیٹ ہو گئی'
            : 'Profile updated for ${savedProfile.name}',
      );
    }

    return savedProfile;
  }
}