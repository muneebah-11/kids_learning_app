import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';
import '../../../main.dart';
import '../../../services/admin_content_sync.dart';
import 'settings/account_language_screen.dart';
import 'settings/display_screen.dart';
import 'settings/session_screen.dart';
import 'settings/settings_models.dart';
import 'settings/support_updates_screen.dart';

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
  static const Color _secondaryFixed = Color(0xFFFFDDB6);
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
    final loaded = await AccountLanguageController.loadChildrenFromDatabase(
      currentUserEmail: widget.currentUserEmail,
      fallbackProfiles: _profiles,
    );
    if (!mounted || loaded.isEmpty) return;

    final matchedActive = loaded.firstWhere(
      (p) => p.id == _activeProfile.id || p.name == _activeProfile.name,
      orElse: () => loaded.first,
    );

    setState(() {
      _profiles = loaded;
      _activeProfile = matchedActive;
    });
  }

  Future<void> _loadSavedOfflineSettings() async {
    await AppSettingsController.loadFromDatabase();
    final map = AppSettingsController.settingsNotifier.value;
    if (!mounted) return;
    setState(() {
      final lang =
          (map['default_language'] ?? _currentLang).toString().toUpperCase();
      _currentLang = lang == 'UR' ? 'UR' : 'EN';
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
    final nextLang = await AccountLanguageController.toggleLanguage(
      isUrdu: _isUrdu,
      onLanguageChanged: widget.onLanguageChanged,
    );
    if (!mounted) return;
    setState(() {
      _currentLang = nextLang;
    });
    _showToast(
      nextLang == 'UR'
          ? 'ڈیفالٹ زبان اردو (UR) مقرر کر دی گئی'
          : 'Default language set to English (EN)',
    );
  }

  Future<void> _setTextSize(bool large) async {
    final isUr = _isUrdu;
    final updatedLarge = await DisplaySettingsController.setTextSize(
      large: large,
      currentLargeText: _largeText,
      onTextSizeChanged: widget.onTextSizeChanged,
    );
    if (!mounted || updatedLarge == _largeText) return;
    setState(() {
      _largeText = updatedLarge;
    });
    _showToast(
      isUr
          ? (updatedLarge
              ? 'ٹیکسٹ سائز بڑا کر دیا گیا'
              : 'ٹیکسٹ سائز نارمل کر دیا گیا')
          : (updatedLarge
              ? 'Text size set to Large'
              : 'Text size set to Normal'),
    );
  }

  Future<void> _openProfileModal() async {
    final savedProfile = await AccountLanguageController.openProfileModal(
      context: context,
      isUrdu: _isUrdu,
      activeProfile: _activeProfile,
      profiles: _profiles,
      currentUserEmail: widget.currentUserEmail,
      onResetProgress: widget.onResetProgress,
      onToast: _showToast,
    );

    if (savedProfile != null && mounted) {
      widget.onProfileSaved?.call(savedProfile);
      if (!mounted) return;
      setState(() {
        _activeProfile = savedProfile;
        final idx = _profiles.indexWhere(
          (p) => p.id == savedProfile.id || p.name == savedProfile.name,
        );
        if (idx >= 0) {
          _profiles[idx] = savedProfile;
        } else {
          _profiles.add(savedProfile);
        }
      });
    }
  }

  Future<void> _openFeedbackModal() async {
    await SupportUpdatesController.openFeedbackModal(
      context: context,
      isUrdu: _isUrdu,
      currentUserEmail: widget.currentUserEmail,
      activeProfile: _activeProfile,
      onFeedbackSubmitted: widget.onFeedbackSubmitted,
      onToast: _showToast,
    );
  }

  Future<void> _openLogoutConfirmModal() async {
    await SessionController.openLogoutConfirmModal(
      context: context,
      isUrdu: _isUrdu,
      currentUserEmail: widget.currentUserEmail,
      currentUserPassword: widget.currentUserPassword,
      onVerifyCredentials: widget.onVerifyCredentials,
      onLogoutSuccess: widget.onLogoutSuccess,
      onToast: _showToast,
    );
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

    Future<String?> combinedSync() async {
      final syncedOnline = await AdminContentScan.instance.forceSyncFromSettings(
        preferServer: true,
      );
      String? customMsg;
      if (widget.onSyncUpdates != null) {
        try {
          customMsg = await widget.onSyncUpdates!.call();
        } catch (_) {
          customMsg = null;
        }
      }
      final scanStatus = AdminContentScan.instance.lastSyncStatus.value;
      if (customMsg != null && customMsg.trim().isNotEmpty) {
        return customMsg.trim();
      }
      if (scanStatus != null && scanStatus.trim().isNotEmpty) {
        return scanStatus.trim();
      }
      return syncedOnline
          ? (isUr
              ? 'اپڈیٹڈ • آف لائن تیار (ابھی سنک ہوا)'
              : 'Up to date • Offline ready (Synced just now)')
          : (isUr
              ? 'آف لائن کیش فعال • محفوظ شدہ مواد تیار'
              : 'Offline cache active • Saved content ready');
    }

    final statusText = await SupportUpdatesController.checkUpdates(
      isUrdu: isUr,
      onSyncUpdates: combinedSync,
    );

    if (!mounted) return;
    _syncSpinCtrl.stop();
    _syncSpinCtrl.reset();

    setState(() {
      _isSyncing = false;
      _syncSubtitle = statusText;
    });
    _showToast(statusText);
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
                  isUrdu ? 'ونڈر کڈز ہب' : 'WonderKids',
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
                    color: Color.fromARGB(255, 18, 20, 21),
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
                                  DisplayTextSizePill(
                                    label: isUrdu ? 'نارمل' : 'Normal',
                                    active: !_largeText,
                                    onTap: () => _setTextSize(false),
                                  ),
                                  DisplayTextSizePill(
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
}