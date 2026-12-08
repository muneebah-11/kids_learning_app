import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';
import '../../../main.dart';

class ChildProfileConfig {
  final String id;
  final String name;
  final int age;
  final String grade; // 'Play Group 3-4 Years' | 'Kindergarten 4-5 Years'

  const ChildProfileConfig({
    required this.id,
    required this.name,
    required this.age,
    required this.grade,
  });

  String get shortGrade =>
      grade.contains('Kindergarten') ? 'Kindergarten (KG)' : 'Play Group';

  String shortGradeLocalized(bool isUrdu) {
    if (!isUrdu) return shortGrade;
    return grade.contains('Kindergarten') ? 'کنڈرگارٹن (KG)' : 'پلے گروپ';
  }

  String get subtitle => '$name • Age $age • $shortGrade';

  String subtitleLocalized(bool isUrdu) {
    if (!isUrdu) return subtitle;
    return '$name • عمر $age • ${shortGradeLocalized(true)}';
  }

  ChildProfileConfig copyWith({
    String? id,
    String? name,
    int? age,
    String? grade,
  }) {
    return ChildProfileConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      grade: grade ?? this.grade,
    );
  }

  static String normalizeGrade(String? rawGrade) {
    final g = (rawGrade ?? '').toLowerCase();
    if (g.contains('kindergarten') || g.contains('kg')) {
      return 'Kindergarten 4-5 Years';
    }
    return 'Play Group 3-4 Years';
  }

  static int parseAge(dynamic rawAge) {
    if (rawAge is int) return rawAge.clamp(2, 10);
    if (rawAge is double) return rawAge.round().clamp(2, 10);
    final parsedDouble = double.tryParse((rawAge ?? '').toString().trim());
    if (parsedDouble != null) return parsedDouble.round().clamp(2, 10);
    return (int.tryParse((rawAge ?? '').toString().trim()) ?? 4).clamp(2, 10);
  }

  factory ChildProfileConfig.fromMap(Map<String, dynamic> map, int index) {
    final rawName = (map['name'] ??
            map['child_name'] ??
            map['childName'] ??
            'Child ${index + 1}')
        .toString()
        .trim();
    final safeName = rawName.isEmpty ? 'Child ${index + 1}' : rawName;
    final rawId =
        (map['id'] ?? map['child_id'] ?? '${safeName.toLowerCase()}_$index')
            .toString();
    final rawGrade = (map['grade'] ??
            map['class_program'] ??
            map['classProgram'] ??
            map['class_name'] ??
            '')
        .toString();

    return ChildProfileConfig(
      id: rawId,
      name: safeName,
      age: parseAge(map['age']),
      grade: normalizeGrade(rawGrade),
    );
  }
}

class ParentFeedbackEntry {
  final String? userEmail;
  final int rating;
  final String category;
  final String message;
  final DateTime createdAt;
  final bool syncedToServer;

  const ParentFeedbackEntry({
    this.userEmail,
    required this.rating,
    required this.category,
    required this.message,
    required this.createdAt,
    this.syncedToServer = false,
  });
}

class ParentSettingsState {
  final ChildProfileConfig activeProfile;
  final List<ChildProfileConfig> availableProfiles;
  final String defaultLanguage; // 'EN' | 'UR'
  final bool soundEnabled;
  final bool notificationsEnabled;
  final bool largeText;
  final String syncStatusText;

  const ParentSettingsState({
    required this.activeProfile,
    this.availableProfiles = const [],
    this.defaultLanguage = 'EN',
    this.soundEnabled = true,
    this.notificationsEnabled = true,
    this.largeText = false,
    this.syncStatusText = 'Offline ready • Tap to check for content updates',
  });

  ParentSettingsState copyWith({
    ChildProfileConfig? activeProfile,
    List<ChildProfileConfig>? availableProfiles,
    String? defaultLanguage,
    bool? soundEnabled,
    bool? notificationsEnabled,
    bool? largeText,
    String? syncStatusText,
  }) {
    return ParentSettingsState(
      activeProfile: activeProfile ?? this.activeProfile,
      availableProfiles: availableProfiles ?? this.availableProfiles,
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      largeText: largeText ?? this.largeText,
      syncStatusText: syncStatusText ?? this.syncStatusText,
    );
  }
}

class ParentSettingsScreen extends StatefulWidget {
  final String? currentUserEmail;
  final String? currentUserPassword;
  final Future<bool> Function(String email, String password)? onVerifyCredentials;
  final VoidCallback? onLogoutSuccess;
  final ParentSettingsState? initialState;
  final ValueChanged<ChildProfileConfig>? onProfileSaved;
  final VoidCallback? onResetProgress;
  final ValueChanged<String>? onLanguageChanged;
  final ValueChanged<bool>? onSoundChanged;
  final ValueChanged<bool>? onNotificationsChanged;
  final ValueChanged<bool>? onTextSizeChanged;
  final Future<void> Function(ParentFeedbackEntry entry)? onFeedbackSubmitted;
  final Future<String?> Function()? onSyncUpdates;

  const ParentSettingsScreen({
    super.key,
    this.currentUserEmail,
    this.currentUserPassword,
    this.onVerifyCredentials,
    this.onLogoutSuccess,
    this.initialState,
    this.onProfileSaved,
    this.onResetProgress,
    this.onLanguageChanged,
    this.onSoundChanged,
    this.onNotificationsChanged,
    this.onTextSizeChanged,
    this.onFeedbackSubmitted,
    this.onSyncUpdates,
  });

  @override
  State<ParentSettingsScreen> createState() => _ParentSettingsScreenState();
}

class _ParentSettingsScreenState extends State<ParentSettingsScreen>
    with SingleTickerProviderStateMixin {
  static const Color _surface = Color(0xFFFBF9F3);
  static const Color _cardLowest = Color(0xFFFFFFFF);
  static const Color _surfaceContainer = Color(0xFFF0EEE8);
  static const Color _surfaceVariant = Color(0xFFE4E2DD);
  static const Color _primary = Color(0xFF004D68);
  static const Color _primaryContainer = Color(0xFF006689);
  static const Color _primaryFixed = Color(0xFFC2E8FF);
  static const Color _onPrimaryFixed = Color(0xFF001E2C);
  static const Color _secondaryContainer = Color(0xFFFFAA1D);
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
  static const Color _onSecondaryFixed = Color(0xFF2A1800);
  static const Color _onSecondaryFixedVariant = Color(0xFF643F00);
  static const Color _tertiaryFixed = Color(0xFF73FDA3);
  static const Color _onTertiaryFixedVariant = Color(0xFF005229);
  static const Color _errorContainer = Color(0xFFFFDAD6);
  static const Color _onErrorContainer = Color(0xFF93000A);
  static const Color _onSurface = Color(0xFF1B1C19);
  static const Color _onSurfaceVariant = Color(0xFF40484D);

  late ChildProfileConfig _activeProfile;
  late List<ChildProfileConfig> _profiles;
  late String _currentLang; // 'EN' | 'UR'
  late bool _soundEnabled;
  late bool _notificationsEnabled;
  late bool _largeText;
  late String _syncSubtitle;
  bool _isSyncing = false;

  late final AnimationController _syncSpinCtrl;
  Timer? _toastTimer;
  String? _toastMessage;

  bool get _isUrdu =>
      _currentLang.toUpperCase() == 'UR' ||
      (AppSettingsController.settingsNotifier.value['default_language'] ?? 'EN')
              .toString()
              .toUpperCase() ==
          'UR';

  @override
  void initState() {
    super.initState();
    final init = widget.initialState;
    final fallbackActive = init?.activeProfile ??
        const ChildProfileConfig(
          id: 'child_0',
          name: 'Student',
          age: 4,
          grade: 'Kindergarten 4-5 Years',
        );
    final fallbackList =
        (init?.availableProfiles != null && init!.availableProfiles.isNotEmpty)
            ? List<ChildProfileConfig>.from(init.availableProfiles)
            : <ChildProfileConfig>[fallbackActive];

    _activeProfile = fallbackActive;
    _profiles = fallbackList;
    _currentLang = init?.defaultLanguage == 'UR' ? 'UR' : 'EN';
    _soundEnabled = init?.soundEnabled ?? true;
    _notificationsEnabled = init?.notificationsEnabled ?? true;
    _largeText = init?.largeText ?? false;
    _syncSubtitle =
        init?.syncStatusText ?? 'Offline ready • Tap to check for content updates';

    _syncSpinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _loadSavedOfflineSettings();
    _loadAccountChildrenFromDatabase();
  }

  Future<void> _loadAccountChildrenFromDatabase() async {
    final email = (widget.currentUserEmail ?? '').trim();
    if (email.isEmpty) return;

    try {
      final rows = await DatabaseHelper.instance.getChildrenForParent(email);
      if (!mounted || rows.isEmpty) return;

      final loaded = List<ChildProfileConfig>.generate(
        rows.length,
        (i) => ChildProfileConfig.fromMap(rows[i], i),
      );

      final matchedActive = loaded.firstWhere(
        (p) => p.id == _activeProfile.id || p.name == _activeProfile.name,
        orElse: () => loaded.first,
      );

      setState(() {
        _profiles = loaded;
        _activeProfile = matchedActive;
      });
    } catch (_) {
      // Keep current profiles if query fails
    }
  }

  Future<void> _persistChildProfileOffline(
    ChildProfileConfig previous,
    ChildProfileConfig updated,
  ) async {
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
              final userEmail = (widget.currentUserEmail ?? '').trim();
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

  Future<void> _resetChildProgressOffline(ChildProfileConfig child) async {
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

  Future<void> _loadSavedOfflineSettings() async {
    await AppSettingsController.loadFromDatabase();
    final map = AppSettingsController.settingsNotifier.value;
    if (!mounted) return;
    setState(() {
      final lang =
          (map['default_language'] ?? _currentLang).toString().toUpperCase();
      _currentLang = lang == 'UR' ? 'UR' : 'EN';
      _soundEnabled = (map['sound_enabled'] as bool?) ?? _soundEnabled;
      _notificationsEnabled =
          (map['notifications_enabled'] as bool?) ?? _notificationsEnabled;
      _largeText = (map['large_text'] as bool?) ?? _largeText;
    });
  }

  @override
  void dispose() {
    _syncSpinCtrl.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _showToast(String msg) {
    _toastTimer?.cancel();
    setState(() {
      _toastMessage = msg;
    });
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      setState(() {
        _toastMessage = null;
      });
    });
  }

  Future<void> _toggleLanguage() async {
    final nextLang = _isUrdu ? 'EN' : 'UR';
    setState(() {
      _currentLang = nextLang;
    });
    await AppSettingsController.updateSetting('default_language', nextLang);
    widget.onLanguageChanged?.call(nextLang);
    if (!mounted) return;
    _showToast(
      nextLang == 'UR'
          ? 'ڈیفالٹ زبان اردو (UR) مقرر کر دی گئی'
          : 'Default language set to English (EN)',
    );
  }

  Future<void> _toggleSound() async {
    final isUr = _isUrdu;
    final next = !_soundEnabled;
    setState(() {
      _soundEnabled = next;
    });
    await AppSettingsController.updateSetting('sound_enabled', next);
    widget.onSoundChanged?.call(next);
    if (!mounted) return;
    _showToast(
      isUr
          ? (next
              ? 'آواز اور صوتی اثرات آن کر دیے گئے'
       
       
              : 'آواز اور صوتی اثرات آف کر دیے گئے')
          : (next
              ? 'Voice & Sound Effects turned ON'
              : 'Voice & Sound Effects turned OFF'),
    );
  }

  Future<void> _toggleNotifications() async {
    final isUr = _isUrdu;
    final next = !_notificationsEnabled;
    setState(() {
      _notificationsEnabled = next;
    });
    await AppSettingsController.updateSetting('notifications_enabled', next);
    widget.onNotificationsChanged?.call(next);
    if (!mounted) return;
    _showToast(
      isUr
          ? (next
              ? 'روزانہ پریکٹس نوٹیفکیشن آن کر دیے گئے'
              : 'روزانہ پریکٹس نوٹیفکیشن آف کر دیے گئے')
          : (next
              ? 'Daily Practice Notifications turned ON'
              : 'Daily Practice Notifications turned OFF'),
    );
  }

  Future<void> _setTextSize(bool large) async {
    if (_largeText == large) return;
    final isUr = _isUrdu;
    setState(() {
      _largeText = large;
    });
    await AppSettingsController.updateSetting('large_text', large);
    widget.onTextSizeChanged?.call(large);
    if (!mounted) return;
    _showToast(
      isUr
          ? (large ? 'ٹیکسٹ سائز بڑا کر دیا گیا' : 'ٹیکسٹ سائز نارمل کر دیا گیا')
          : (large ? 'Text size set to Large' : 'Text size set to Normal'),
    );
  }

  Future<void> _openProfileModal() async {
    await _loadAccountChildrenFromDatabase();
    if (!mounted) return;

    final isUr = _isUrdu;
    bool resetConfirmPending = false;
    final List<ChildProfileConfig> modalProfiles =
        List<ChildProfileConfig>.from(_profiles);
    ChildProfileConfig editingProfile = _activeProfile;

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
                      color: _cardLowest,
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
                                  isUr ? 'پروفائل سیٹنگز' : 'Profile Settings',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: _primary,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => Navigator.pop(ctx),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: _surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close,
                                        color: _onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUr
                                  ? 'رجسٹرڈ بچوں کی پروفائلز'
                                  : 'Enrolled Child Profiles',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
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
                                          ? _primaryFixed
                                          : _surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isSelected
                                            ? _primaryContainer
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
                                            ? _onPrimaryFixed
                                            : _onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUr ? 'بچے کا نام' : 'Child Name',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: nameCtrl,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: _onSurface,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: _surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _primaryContainer, width: 2),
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
                                        isUr ? 'عمر' : 'Age',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        controller: ageCtrl,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: _onSurface,
                                        ),
                                        decoration: InputDecoration(
                                          filled: true,
                                          fillColor: _surface,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 12),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            borderSide: const BorderSide(
                                                color: _surfaceVariant,
                                                width: 2),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            borderSide: const BorderSide(
                                                color: _primaryContainer,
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
                                        isUr ? 'کلاس / گریڈ' : 'Grade',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        decoration: BoxDecoration(
                                          color: _surface,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: _surfaceVariant, width: 2),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: selectedGrade,
                                            isExpanded: true,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              color: _onSurface,
                                            ),
                                            items: [
                                              DropdownMenuItem(
                                                value: 'Play Group 3-4 Years',
                                                child: Text(
                                                  isUr
                                                      ? 'پلے گروپ (3-4 سال)'
                                                      : 'Play Group 3-4 Years',
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value:
                                                    'Kindergarten 4-5 Years',
                                                child: Text(
                                                  isUr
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
                                  await _resetChildProgressOffline(
                                      editingProfile);
                                  widget.onResetProgress?.call();
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  if (mounted) {
                                    _showToast(
                                      isUr
                                          ? '${editingProfile.name} کی پروگریس ری سیٹ کر دی گئی'
                                          : 'Learning progress reset for ${editingProfile.name}',
                                    );
                                  }
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 11, horizontal: 16),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _errorContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  resetConfirmPending
                                      ? (isUr
                                          ? 'تصدیق کے لیے دوبارہ ٹیپ کریں'
                                          : 'Tap again to confirm reset')
                                      : (isUr
                                          ? 'سیکھنے کی پروگریس ری سیٹ کریں'
                                          : 'Reset Learning Progress'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _onErrorContainer,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _secondaryContainer,
                                foregroundColor: _onSecondaryFixed,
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
                                isUr ? 'پروفائل محفوظ کریں' : 'Save Profile',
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

    if (savedProfile != null && mounted) {
      await _persistChildProfileOffline(previousProfile, savedProfile);
      widget.onProfileSaved?.call(savedProfile);
      if (!mounted) return;
      setState(() {
        _activeProfile = savedProfile;
        final idx = _profiles.indexWhere(
          (p) => p.id == previousProfile.id || p.name == previousProfile.name,
        );
        if (idx >= 0) {
          _profiles[idx] = savedProfile;
        } else {
          _profiles.add(savedProfile);
        }
      });
      _showToast(
        isUr
            ? '${savedProfile.name} کی پروفائل اپڈیٹ ہو گئی'
            : 'Profile updated for ${savedProfile.name}',
      );
    }
  }

  Future<void> _openFeedbackModal() async {
    final isUr = _isUrdu;
    int rating = 5;
    String category = 'Sound';
    final msgCtrl = TextEditingController();
    const categories = ['Sound', 'Games', 'UI/Design', 'Bug'];

    String categoryLabel(String cat) {
      if (!isUr) return cat;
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
                      color: _cardLowest,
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
                                  isUr ? 'فیڈ بیک بھیجیں' : 'Send Feedback',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: _primary,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => Navigator.pop(ctx),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: _surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close,
                                        color: _onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUr ? 'ونڈر کڈز کو ریٹ کریں' : 'Rate WonderKids',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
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
                                        color: _surfaceContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isFilled
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: _secondaryContainer,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUr ? 'زمرہ / کیٹیگری' : 'Category',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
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
                                          ? _primaryFixed
                                          : _surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      categoryLabel(cat),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? _onPrimaryFixed
                                            : _onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUr ? 'آپ کا پیغام' : 'Your Message',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: msgCtrl,
                              maxLines: 3,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: _onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: isUr
                                    ? 'اپنی رائے یا بہتری کی تجویز لکھیں...'
                                    : 'Tell us what you love or what we can improve...',
                                filled: true,
                                fillColor: _surface,
                                contentPadding: const EdgeInsets.all(12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _primaryContainer, width: 2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _secondaryContainer,
                                foregroundColor: _onSecondaryFixed,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: () {
                                final entry = ParentFeedbackEntry(
                                  userEmail: widget.currentUserEmail,
                                  rating: rating,
                                  category: category,
                                  message: msgCtrl.text.trim(),
                                  createdAt: DateTime.now(),
                                  syncedToServer: false,
                                );
                                Navigator.pop(ctx, entry);
                              },
                              child: Text(
                                isUr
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

    msgCtrl.dispose();

    if (submitted != null && mounted) {
      await DatabaseHelper.instance.saveFeedbackOffline(
        userEmail: submitted.userEmail,
        rating: submitted.rating,
        category: submitted.category,
        message: submitted.message,
        createdAt: submitted.createdAt,
        syncedToServer: submitted.syncedToServer,
      );
      if (widget.onFeedbackSubmitted != null) {
        await widget.onFeedbackSubmitted!(submitted);
      }
      if (!mounted) return;
      _showToast(
        isUr
            ? 'فیڈ بیک آف لائن محفوظ ہو گیا (${submitted.rating}★)'
            : 'Feedback saved offline for Admin review (${submitted.rating}★)',
      );
    }
  }

  Future<void> _openLogoutConfirmModal() async {
    final isUr = _isUrdu;
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? errorText;
    bool isVerifying = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> handleLogoutConfirm() async {
              final inputEmail = emailCtrl.text.trim().toLowerCase();
              final inputPass = passCtrl.text.trim();

              if (inputEmail.isEmpty || inputPass.isEmpty) {
                setModalState(() {
                  errorText = isUr
                      ? 'براہ کرم ای میل اور پاسورڈ دونوں درج کریں۔'
                      : 'Please enter both email and password.';
                });
                return;
              }

              setModalState(() {
                isVerifying = true;
                errorText = null;
              });

              bool isValid = false;
              final expectedEmail =
                  (widget.currentUserEmail ?? '').trim().toLowerCase();

              if (expectedEmail.isNotEmpty && inputEmail != expectedEmail) {
                isValid = false;
              } else {
                final dbVerified = await DatabaseHelper.instance
                    .verifyParentCredentials(inputEmail, inputPass);
                if (dbVerified) {
                  isValid = true;
                } else if (widget.onVerifyCredentials != null) {
                  isValid =
                      await widget.onVerifyCredentials!(inputEmail, inputPass);
                } else if (widget.currentUserPassword != null &&
                    widget.currentUserPassword!.isNotEmpty) {
                  isValid = inputPass == widget.currentUserPassword;
                }
              }

              if (!ctx.mounted) return;
              if (!isValid) {
                setModalState(() {
                  isVerifying = false;
                  errorText = isUr
                      ? 'ای میل یا پاسورڈ موجودہ اکاؤنٹ سے مطابقت نہیں رکھتا۔'
                      : 'Email or password does not match the logged-in account.';
                });
                return;
              }

              Navigator.pop(ctx);
              if (widget.onLogoutSuccess != null) {
                widget.onLogoutSuccess!();
              } else if (mounted) {
                _showToast(
                  isUr
                      ? 'تصدیق مکمل — لاگ آؤٹ ہو گئے'
                      : 'Credentials verified — logged out',
                );
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: _cardLowest,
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
                                  isUr ? 'لاگ آؤٹ کی تصدیق' : 'Confirm Logout',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: _onErrorContainer,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => Navigator.pop(ctx),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: _surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close,
                                        color: _onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isUr
                                  ? 'لاگ ان کے لیے استعمال ہونے والی درست ای میل اور پاسورڈ درج کریں۔'
                                  : 'Enter the exact email and password used to log in.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: _onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUr ? 'اکاؤنٹ ای میل' : 'Account Email',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: _onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: isUr
                                    ? 'لاگ ان ای میل درج کریں'
                                    : 'Enter logged-in email',
                                filled: true,
                                fillColor: _surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _primaryContainer, width: 2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              isUr ? 'پاسورڈ' : 'Password',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: passCtrl,
                              obscureText: true,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: _onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: isUr
                                    ? 'اکاؤنٹ پاسورڈ درج کریں'
                                    : 'Enter account password',
                                filled: true,
                                fillColor: _surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: _primaryContainer, width: 2),
                                ),
                              ),
                            ),
                            if (errorText != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  errorText!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _errorContainer,
                                foregroundColor: _onErrorContainer,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed:
                                  isVerifying ? null : handleLogoutConfirm,
                              child: Text(
                                isVerifying
                                    ? (isUr
                                        ? 'تصدیق ہو رہی ہے...'
                                        : 'Verifying...')
                                    : (isUr
                                        ? 'تصدیق اور لاگ آؤٹ'
                                        : 'Verify & Logout'),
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

    emailCtrl.dispose();
    passCtrl.dispose();
  }

  Future<void> _checkUpdates() async {
    if (_isSyncing) return;
    final isUr = _isUrdu;
    setState(() {
      _isSyncing = true;
      _syncSubtitle = isUr
          ? 'اپڈیٹس چیک کی جا رہی ہیں...'
          : 'Checking for content updates...';
    });
    _syncSpinCtrl.repeat();

    String? customMsg;
    try {
      if (widget.onSyncUpdates != null) {
        customMsg = await widget.onSyncUpdates!();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 900));
      }
    } catch (_) {
      customMsg = null;
    }

    if (!mounted) return;
    _syncSpinCtrl.stop();
    _syncSpinCtrl.reset();

    setState(() {
      _isSyncing = false;
      _syncSubtitle = customMsg ??
          (isUr
              ? 'اپڈیٹڈ • آف لائن تیار (ابھی سنک ہوا)'
              : 'Up to date • Offline ready (Synced just now)');
    });
    _showToast(
      isUr
          ? 'تمام اسباق اور آڈیو اپڈیٹ ہیں'
          : 'All lessons & audio are up to date',
    );
  }

  Widget _buildMobileTopHeader(bool isUrdu) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => Navigator.maybePop(context),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(Icons.arrow_back, color: _primary),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isUrdu ? 'ونڈر کڈز ہب' : 'WonderKids Hub',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _primaryContainer,
                  ),
                ),
                Text(
                  isUrdu ? 'سیٹنگز' : 'Settings',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: _primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double titleSize = _largeText ? 18.0 : 16.0;
    final double subtitleSize = _largeText ? 16.0 : 14.0;
    final rawLang =
        (AppSettingsController.settingsNotifier.value['default_language'] ??
                _currentLang)
            .toString()
            .toUpperCase();
    final bool isUrdu = rawLang == 'UR';

    return Scaffold(
      backgroundColor: _surface,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 48),
                  children: [
                    _buildMobileTopHeader(isUrdu),
                    _buildSectionHeader(
                      isUrdu ? 'اکاؤنٹ اور زبان' : 'ACCOUNT & LANGUAGE',
                      topPadding: 12,
                    ),
                    _buildGroupedList([
                      _buildActionRow(
                        icon: Icons.face,
                        iconBg: _primaryFixed,
                        iconFg: _primary,
                        title: isUrdu ? 'پروفائل سیٹنگز' : 'Profile Settings',
                        subtitle: _activeProfile.subtitleLocalized(isUrdu),
                        titleSize: titleSize,
                        subtitleSize: subtitleSize,
                        trailing: const Icon(Icons.chevron_right,
                            color: _onSurfaceVariant),
                        onTap: _openProfileModal,
                      ),
                      _buildActionRow(
                        icon: Icons.translate,
                        iconBg: _secondaryFixed,
                        iconFg: _onSecondaryFixedVariant,
                        title: isUrdu ? 'ڈیفالٹ زبان' : 'Default Language',
                        subtitle: isUrdu ? 'اردو (UR)' : 'English (EN)',
                        titleSize: titleSize,
                        subtitleSize: subtitleSize,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: _surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isUrdu ? 'بدلیں' : 'Switch',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _primary,
                            ),
                          ),
                        ),
                        onTap: _toggleLanguage,
                      ),
                    ]),
                    _buildSectionHeader(
                      isUrdu
                          ? 'آواز اور نوٹیفکیشنز'
                          : 'SOUND & NOTIFICATIONS',
                      topPadding: 28,
                    ),
                    _buildGroupedList([
                     
                      _buildSwitchRow(
                        icon: Icons.notifications,
                        iconBg: _secondaryFixed,
                        iconFg: _onSecondaryFixedVariant,
                        title: isUrdu
                            ? 'روزانہ پریکٹس نوٹیفکیشنز'
                            : 'Daily Practice Notifications',
                        subtitle: isUrdu
                            ? 'یاد دہانی اور سنگ میل الرٹس'
                            : 'Gentle reminders & milestone alerts',
                        titleSize: titleSize,
                        subtitleSize: subtitleSize,
                        value: _notificationsEnabled,
                        onChanged: (_) => _toggleNotifications(),
                      ),
                    ]),
                    _buildSectionHeader(
                      isUrdu ? 'ڈسپلے' : 'DISPLAY',
                      topPadding: 28,
                    ),
                    _buildGroupedList([
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: _primaryFixed,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.text_fields,
                                  color: _primary),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isUrdu ? 'ٹیکسٹ سائز' : 'Text Size',
                                    style: TextStyle(
                                      fontSize: titleSize,
                                      fontWeight: FontWeight.w700,
                                      color: _onSurface,
                                    ),
                                  ),
                                  Text(
                                    isUrdu
                                        ? 'لکھائی پڑھنے کی آسانی ایڈجسٹ کریں'
                                        : 'Adjust label readability',
                                    style: TextStyle(
                                      fontSize: subtitleSize,
                                      fontWeight: FontWeight.w500,
                                      color: _onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: _surfaceContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildSizePill(
                                    label: isUrdu ? 'نارمل' : 'Normal',
                                    active: !_largeText,
                                    onTap: () => _setTextSize(false),
                                  ),
                                  _buildSizePill(
                                    label: isUrdu ? 'بڑا' : 'Large',
                                    active: _largeText,
                                    onTap: () => _setTextSize(true),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    _buildSectionHeader(
                      isUrdu ? 'سپورٹ اور اپڈیٹس' : 'SUPPORT & UPDATES',
                      topPadding: 28,
                    ),
                    _buildGroupedList([
                      _buildActionRow(
                        icon: Icons.rate_review,
                        iconBg: _secondaryFixed,
                        iconFg: _onSecondaryFixedVariant,
                        title: isUrdu ? 'فیڈ بیک بھیجیں' : 'Send Feedback',
                        subtitle: isUrdu
                            ? 'تجاویز دیں، ایپ ریٹ کریں یا مسئلہ رپورٹ کریں'
                            : 'Share suggestions, rate app, or report an issue',
                        titleSize: titleSize,
                        subtitleSize: subtitleSize,
                        trailing: const Icon(Icons.chevron_right,
                            color: _onSurfaceVariant),
                        onTap: _openFeedbackModal,
                      ),
                      _buildActionRow(
                        icon: Icons.sync,
                        iconBg: _tertiaryFixed,
                        iconFg: _onTertiaryFixedVariant,
                        title: isUrdu
                            ? 'ایپ اپڈیٹس اور سنک'
                            : 'App Updates & Sync',
                        subtitle: _syncSubtitle,
                        titleSize: titleSize,
                        subtitleSize: subtitleSize,
                        rotateIcon: _isSyncing,
                        trailing: const Icon(Icons.chevron_right,
                            color: _onSurfaceVariant),
                        onTap: _checkUpdates,
                      ),
                    ]),
                    _buildSectionHeader(
                      isUrdu ? 'سیشن' : 'SESSION',
                      topPadding: 28,
                    ),
                    _buildGroupedList([
                      _buildActionRow(
                        icon: Icons.logout,
                        iconBg: _errorContainer,
                        iconFg: _onErrorContainer,
                        title: isUrdu ? 'لاگ آؤٹ' : 'Logout',
                        subtitle: isUrdu
                            ? 'سائن آؤٹ کرنے کے لیے اکاؤنٹ ای میل اور پاسورڈ کی تصدیق کریں'
                            : 'Confirm account email & password to sign out',
                        titleSize: titleSize,
                        subtitleSize: subtitleSize,
                        trailing: const Icon(Icons.chevron_right,
                            color: _onErrorContainer),
                        onTap: _openLogoutConfirmModal,
                      ),
                    ]),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 40, 20, 16),
                      child: Text(
                        isUrdu ? '♡ نیک تمنائیں' : '♡Best Wishes',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_toastMessage != null)
              Positioned(
                bottom: 24,
                left: 20,
                right: 20,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: _primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _toastMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {required double topPadding}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPadding, 20, 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: _onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildGroupedList(List<Widget> rows) {
    final childrenWithDividers = <Widget>[];
    for (int i = 0; i < rows.length; i++) {
      childrenWithDividers.add(rows[i]);
      if (i < rows.length - 1) {
        childrenWithDividers.add(
          const Divider(
            height: 1,
            thickness: 1,
            color: _surfaceVariant,
          ),
        );
      }
    }
    return Container(
      color: _cardLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: childrenWithDividers,
      ),
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required String title,
    required String subtitle,
    required double titleSize,
    required double subtitleSize,
    required Widget trailing,
    required VoidCallback onTap,
    bool rotateIcon = false,
  }) {
    final iconWidget = Icon(icon, color: iconFg);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: rotateIcon
                  ? RotationTransition(
                      turns: _syncSpinCtrl,
                      child: iconWidget,
                    )
                  : iconWidget,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.w700,
                      color: _onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w500,
                      color: _onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow({
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required String title,
    required String subtitle,
    required double titleSize,
    required double subtitleSize,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconFg),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w700,
                    color: _onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: subtitleSize,
                    fontWeight: FontWeight.w500,
                    color: _onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              height: 32,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: value ? _primaryContainer : _surfaceVariant,
                borderRadius: BorderRadius.circular(999),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment:
                    value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSizePill({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? _primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : _onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}