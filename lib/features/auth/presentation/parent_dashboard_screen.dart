import 'package:flutter/material.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import 'package:kids_learning_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'signup_screen.dart';
import 'settings/settings_models.dart';

class ParentDashboardScreen extends StatefulWidget {
  final String parentEmail;
  final List<dynamic> children;
  final VoidCallback? onBackToHome;

  const ParentDashboardScreen({
    Key? key,
    required this.parentEmail,
    required this.children,
    this.onBackToHome,
  }) : super(key: key);

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  String _selectedLang = 'en';
  String _effectiveEmail = '';

  late List<dynamic> _childrenList;
  final Set<String> _deletedChildKeys = <String>{};
  int _selectedChildIndex = 0;

  String _normalizeEmail(String raw) => raw.trim().toLowerCase();

  String _extractItemEmail(dynamic item) {
    if (item == null) return '';
    if (item is Map) {
      final map = Map<String, dynamic>.from(item);
      return (map['parent_email'] ??
              map['parentEmail'] ??
              map['email'] ??
              '')
          .toString()
          .trim();
    }
    try {
      final dynamic dyn = item;
      final val = dyn.parentEmail ?? dyn.parent_email ?? dyn.email;
      if (val != null) return val.toString().trim();
    } catch (_) {}
    return '';
  }

  /// Har card par us child ke record mein save wali enrolled email show karein
  String _resolveChildEmail(dynamic item) {
    final extracted = _extractItemEmail(item);
    if (extracted.isNotEmpty) return extracted;
    if (_effectiveEmail.trim().isNotEmpty) return _effectiveEmail.trim();
    return widget.parentEmail.trim();
  }

  int? _extractItemParentId(dynamic item) {
    if (item == null) return null;
    if (item is db_helper.ChildProfile) {
      return item.parentId;
    }
    if (item is Map) {
      final raw = item['parent_id'] ?? item['parentId'];
      if (raw is int) return raw;
      if (raw != null) return int.tryParse(raw.toString());
    }
    try {
      final dynamic dyn = item;
      final raw = dyn.parentId ?? dyn.parent_id;
      if (raw is int) return raw;
      if (raw != null) return int.tryParse(raw.toString());
    } catch (_) {}
    return null;
  }

  int? _extractChildId(dynamic item) {
    if (item == null) return null;
    if (item is db_helper.ChildProfile) {
      return item.id;
    }
    if (item is Map) {
      final raw = item['id'] ?? item['child_id'];
      if (raw is int) return raw;
      if (raw != null) return int.tryParse(raw.toString());
    }
    try {
      final dynamic dyn = item;
      final raw = dyn.id;
      if (raw is int) return raw;
      if (raw != null) return int.tryParse(raw.toString());
    } catch (_) {}
    return null;
  }

  String _extractChildField(dynamic item, String key, {String fallback = ''}) {
    if (item == null) return fallback;
    if (item is db_helper.ChildProfile) {
      switch (key) {
        case 'name':
        case 'child_name':
          return item.name;
        case 'age':
          return item.age;
        case 'class_program':
        case 'grade':
          return item.classProgram;
        case 'id':
        case 'child_id':
          return item.id.toString();
      }
    }
    if (item is Map) {
      final map = Map<String, dynamic>.from(item);
      final val = map[key] ??
          (key == 'name'
              ? map['child_name']
              : key == 'class_program'
                  ? map['grade']
                  : null);
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString();
      }
      return fallback;
    }
    try {
      final dynamic dyn = item;
      if (key == 'name' || key == 'child_name') {
        final v = dyn.name;
        if (v != null && v.toString().trim().isNotEmpty) return v.toString();
      } else if (key == 'age') {
        final v = dyn.age;
        if (v != null && v.toString().trim().isNotEmpty) return v.toString();
      } else if (key == 'class_program' || key == 'grade') {
        final v = dyn.classProgram ?? dyn.grade;
        if (v != null && v.toString().trim().isNotEmpty) return v.toString();
      }
    } catch (_) {}
    return fallback;
  }

  String _childUniqueKey(dynamic item, int fallbackIndex) {
    final int? id = _extractChildId(item);
    final String name = _extractChildField(item, 'name').trim().toLowerCase();
    final String age = _extractChildField(item, 'age').trim().toLowerCase();
    final String cls =
        _extractChildField(item, 'class_program').trim().toLowerCase();
    final String email = _normalizeEmail(_resolveChildEmail(item));
    if (id != null && id > 0) return 'id_$id';
    if (name.isNotEmpty || email.isNotEmpty) {
      return 'info_${name}_${age}_${cls}_$email';
    }
    return 'idx_$fallbackIndex';
  }

  bool _isChildMarkedDeleted(dynamic item, int index) {
    final int? id = _extractChildId(item);
    if (id != null && id > 0 && _deletedChildKeys.contains('id_$id')) {
      return true;
    }
    return _deletedChildKeys.contains(_childUniqueKey(item, index));
  }

  List<dynamic> _deduplicateChildren(List<dynamic> items) {
    final List<dynamic> result = [];
    final Set<String> seenKeys = {};

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      if (_isChildMarkedDeleted(item, i)) continue;
      final String key = _childUniqueKey(item, i);
      if (!seenKeys.contains(key)) {
        seenKeys.add(key);
        result.add(item);
      }
    }
    return result;
  }

  Future<String> _resolveEffectiveParentEmail() async {
    if (widget.parentEmail.trim().isNotEmpty) {
      return widget.parentEmail.trim();
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in const [
        'parent_email',
        'logged_in_email',
        'user_email',
        'active_parent_email',
        'current_parent_email',
      ]) {
        final val = (prefs.getString(key) ?? '').trim();
        if (val.isNotEmpty) return val;
      }
    } catch (_) {}

    try {
      final dynamic dbInst = db_helper.DatabaseHelper.instance;
      final activeEmail = await dbInst.getActiveParentEmail();
      if (activeEmail != null && activeEmail.toString().trim().isNotEmpty) {
        return activeEmail.toString().trim();
      }
    } catch (_) {}

    for (final item in widget.children) {
      final e = _extractItemEmail(item);
      if (e.isNotEmpty) return e;
    }

    return '';
  }

  Future<int?> _resolveParentId(String email) async {
    final normalized = _normalizeEmail(email);
    if (normalized.isEmpty) return null;
    try {
      final dynamic dbInst = db_helper.DatabaseHelper.instance;
      final parentRecord = await dbInst.getParentByEmail(normalized);
      if (parentRecord == null) return null;
      if (parentRecord is Map) {
        final rawId = parentRecord['id'] ?? parentRecord['parent_id'];
        if (rawId is int) return rawId;
        if (rawId != null) return int.tryParse(rawId.toString());
      }
      try {
        final dynamic dyn = parentRecord;
        final rawId = dyn.id;
        if (rawId is int) return rawId;
        if (rawId != null) return int.tryParse(rawId.toString());
      } catch (_) {}
    } catch (_) {}
    return null;
  }

  @override
  void initState() {
    super.initState();
    _effectiveEmail = widget.parentEmail.trim();
    _childrenList = _deduplicateChildren(List.from(widget.children));
    _syncLanguageFromGlobal();
    AppSettingsController.settingsNotifier.addListener(_syncLanguageFromGlobal);
    _refreshChildrenList();
  }

  @override
  void didUpdateWidget(covariant ParentDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.parentEmail != widget.parentEmail ||
        oldWidget.children != widget.children) {
      _effectiveEmail = widget.parentEmail.trim();
      _selectedChildIndex = 0;
      _refreshChildrenList();
    }
  }

  @override
  void dispose() {
    AppSettingsController.settingsNotifier.removeListener(_syncLanguageFromGlobal);
    super.dispose();
  }

  void _syncLanguageFromGlobal() {
    final rawLang =
        (AppSettingsController.settingsNotifier.value['default_language'] ?? 'EN')
            .toString()
            .toUpperCase();
    final nextLang = rawLang == 'UR' ? 'ur' : 'en';
    if (mounted && _selectedLang != nextLang) {
      setState(() {
        _selectedLang = nextLang;
      });
    }
  }

  Future<void> _setAppLanguage(String langCode) async {
    final normalized = langCode.toLowerCase() == 'ur' ? 'ur' : 'en';
    setState(() {
      _selectedLang = normalized;
    });
    await AppSettingsController.updateSetting(
      'default_language',
      normalized == 'ur' ? 'UR' : 'EN',
    );
  }

  Future<void> _syncActiveChildFromSelection() async {
    if (_childrenList.isEmpty) return;
    if (_selectedChildIndex < 0 || _selectedChildIndex >= _childrenList.length) {
      _selectedChildIndex = 0;
    }
    final child = _childrenList[_selectedChildIndex];
    final int? childId = _extractChildId(child);
    if (childId != null && childId > 0) {
      try {
        await db_helper.DatabaseHelper.instance.setActiveChildId(childId);
      } catch (_) {}
    }
  }

  Future<void> _refreshChildrenList() async {
    final String email = await _resolveEffectiveParentEmail();
    final String normalizedEmail = _normalizeEmail(email);
    final int? parentId = await _resolveParentId(email);

    List<dynamic> resolved = [];

    if (normalizedEmail.isNotEmpty) {
      try {
        final byParent = await db_helper.DatabaseHelper.instance
            .getChildrenForParent(normalizedEmail);
        resolved.addAll(byParent);
      } catch (_) {}

      if (resolved.isEmpty) {
        try {
          final dynamic dbInst = db_helper.DatabaseHelper.instance;
          final List<dynamic> all = await dbInst.getAllChildren();
          resolved.addAll(
            all.where((item) {
              final itemEmail = _normalizeEmail(_extractItemEmail(item));
              if (itemEmail.isNotEmpty) {
                return itemEmail == normalizedEmail;
              }
              final int? itemParentId = _extractItemParentId(item);
              return parentId != null && itemParentId == parentId;
            }),
          );
        } catch (_) {}
      }

      if (resolved.isEmpty && widget.children.isNotEmpty) {
        resolved.addAll(
          widget.children.where((item) {
            final itemEmail = _normalizeEmail(_extractItemEmail(item));
            return itemEmail == normalizedEmail;
          }),
        );
      }
    }

    // IMPORTANT: getChildrenList() fallback hata diya gaya hai taake
    // doosri emails ke children Parent Dashboard par leak na hon.
    final finalList = _deduplicateChildren(resolved);

    if (!mounted) return;
    setState(() {
      _effectiveEmail = email;
      _childrenList = finalList;
      if (_childrenList.isEmpty) {
        _selectedChildIndex = 0;
      } else if (_selectedChildIndex >= _childrenList.length) {
        _selectedChildIndex = _childrenList.length - 1;
      }
    });
    await _syncActiveChildFromSelection();
  }

  Future<void> _confirmDeleteChild(dynamic child, int index) async {
    final bool isUrdu = _selectedLang == 'ur';
    final int? childId = _extractChildId(child);
    final String childName =
        _extractChildField(child, 'name', fallback: 'Child');
    final String childEmail = _resolveChildEmail(child);
    final String targetKey = _childUniqueKey(child, index);

    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isUrdu ? 'پروفائل حذف کریں؟' : 'Delete Profile?',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          isUrdu
              ? 'کیا آپ واقعی $childName کی پروفائل کو حذف کرنا چاہتے ہیں؟'
              : 'Are you sure you want to delete the profile for $childName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(isUrdu ? 'منسوخ کریں' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              isUrdu ? 'حذف کریں' : 'Delete',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;

    final dynamic dbInst = db_helper.DatabaseHelper.instance;
    if (childId != null && childId > 0) {
      try {
        await dbInst.deleteChild(childId);
      } catch (_) {}
    }
    try {
      await dbInst.deleteChildByName(childName, childEmail);
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _deletedChildKeys.add(targetKey);
      if (childId != null && childId > 0) {
        _deletedChildKeys.add('id_$childId');
      }
      _childrenList.removeWhere((item) {
        if (identical(item, child)) return true;
        final int? itemId = _extractChildId(item);
        if (childId != null && childId > 0 && itemId == childId) return true;
        return _childUniqueKey(item, -1) == targetKey;
      });
      if (_selectedChildIndex >= _childrenList.length) {
        _selectedChildIndex =
            _childrenList.isEmpty ? 0 : _childrenList.length - 1;
      }
    });

    await _syncActiveChildFromSelection();

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            isUrdu
                ? 'پروفائل کامیابی سے حذف کر دی گئی!'
                : 'Profile deleted successfully!',
          ),
        ),
      );
  }

  void _handleBackNavigation() {
    if (widget.onBackToHome != null) {
      widget.onBackToHome!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildChildVerticalCard(dynamic child, int index, bool isUrdu) {
    final bool isActive = _selectedChildIndex == index;
    final int? cid = _extractChildId(child);
    final String childName = _extractChildField(child, 'name');
    final String childAge = _extractChildField(child, 'age');
    final String childClass = _extractChildField(child, 'class_program');
    final String childEmail = _resolveChildEmail(child);

    return GestureDetector(
      onTap: () async {
        setState(() => _selectedChildIndex = index);
        if (cid != null && cid > 0) {
          try {
            await db_helper.DatabaseHelper.instance.setActiveChildId(cid);
          } catch (_) {}
        }
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : const Color(0xFFF5F3EE),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? const Color(0xFF2BB0E6) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isActive)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2BB0E6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isUrdu ? 'فعال' : 'Active',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                IconButton(
                  onPressed: () => _confirmDeleteChild(child, index),
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  tooltip: isUrdu ? 'حذف کریں' : 'Delete',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: isActive
                      ? const Color(0xFFC2E8FF)
                      : const Color(0xFFFFDDB6),
                  child: Icon(
                    Icons.person,
                    size: 22,
                    color: isActive
                        ? const Color(0xFF006689)
                        : const Color(0xFF845400),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        childName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B1C19),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$childAge yrs • $childClass',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF3E484F),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (childEmail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          childEmail,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF006689),
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isUrdu = _selectedLang == 'ur';

    final String headingText = isUrdu
        ? 'خوش آمدید، والدین اور اساتذہ!'
        : 'Welcome back, Parents & Teachers!';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Scaffold(
            backgroundColor: const Color(0xFFFBF9F3),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: AppBar(
                backgroundColor: const Color(0xFFFBF9F3).withValues(alpha: 0.85),
                elevation: 0,
                automaticallyImplyLeading: false,
                titleSpacing: 8,
                title: Row(
                  children: [
                    IconButton(
                      onPressed: _handleBackNavigation,
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Color(0xFF1B1C19),
                        size: 22,
                      ),
                      tooltip: isUrdu ? 'واپس' : 'Back',
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'WonderKids Hub',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF006689),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            isUrdu ? 'ڈیش بورڈ' : 'Dashboard',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B1C19),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAE8E2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => _setAppLanguage('en'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedLang == 'en'
                                  ? const Color(0xFF2BB0E6)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'EN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _selectedLang == 'en'
                                    ? Colors.white
                                    : const Color(0xFF3E484F),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        GestureDetector(
                          onTap: () => _setAppLanguage('ur'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedLang == 'ur'
                                  ? const Color(0xFF2BB0E6)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'اردو',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _selectedLang == 'ur'
                                    ? Colors.white
                                    : const Color(0xFF3E484F),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          headingText,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1B1C19),
                          ),
                          softWrap: true,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('✨', style: TextStyle(fontSize: 18)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isUrdu
                        ? 'پری اسکول سیکھنے کا سفر اور خاندانی مینیجر'
                        : 'Preschool learning journey & family manager',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF3E484F),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF73FDA3).withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.sync,
                              size: 14,
                              color: Color(0xFF006D39),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_childrenList.length} ${isUrdu ? 'منسلک' : 'Synced'}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00210D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.family_restroom,
                            color: Color(0xFF006689),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isUrdu ? 'رجسٹرڈ بچے' : 'Enrolled Children',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B1C19),
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const WonderKidsSignupScreen(),
                            ),
                          );
                          _syncLanguageFromGlobal();
                          await _refreshChildrenList();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAE8E2),
                          foregroundColor: const Color(0xFF006689),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 16),
                        label: Text(
                          isUrdu ? 'بچہ شامل کریں' : 'Add Child',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _childrenList.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              isUrdu
                                  ? 'اس ای میل کے تحت کوئی بچہ رجسٹرڈ نہیں ہے۔'
                                  : 'No children enrolled under this email yet.',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _childrenList.length,
                          itemBuilder: (context, index) {
                            return _buildChildVerticalCard(
                              _childrenList[index],
                              index,
                              isUrdu,
                            );
                          },
                        ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}