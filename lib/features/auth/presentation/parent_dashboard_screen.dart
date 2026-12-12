import 'package:flutter/material.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import 'package:kids_learning_app/main.dart';
import 'signup_screen.dart';
import 'kids_home_screen.dart';
import 'child_report_view.dart';
import 'settings_screen.dart';
import 'settings/settings_models.dart';

class ParentDashboardScreen extends StatefulWidget {
  final String parentEmail;
  final List<dynamic> children;

  const ParentDashboardScreen({
    Key? key,
    required this.parentEmail,
    required this.children,
  }) : super(key: key);

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  int _currentIndex = 0;
  String _selectedLang = 'en';

  late List<dynamic> _childrenList;
  int _selectedChildIndex = 0;

  @override
  void initState() {
    super.initState();
    _childrenList = List.from(widget.children);
    _syncLanguageFromGlobal();
    AppSettingsController.settingsNotifier.addListener(_syncLanguageFromGlobal);
    _syncActiveChildFromSelection();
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
    final int? childId = child is Map ? child['id'] as int? : null;
    if (childId != null && childId > 0) {
      await db_helper.DatabaseHelper.instance.setActiveChildId(childId);
    }
  }

  Future<void> _refreshChildrenList() async {
    final updatedList = await db_helper.DatabaseHelper.instance
        .getChildrenForParent(widget.parentEmail);
    if (!mounted) return;
    setState(() {
      _childrenList = List.from(updatedList);
      if (_childrenList.isEmpty) {
        _selectedChildIndex = 0;
      } else if (_selectedChildIndex >= _childrenList.length) {
        _selectedChildIndex = _childrenList.length - 1;
      }
    });
    await _syncActiveChildFromSelection();
  }

  void _applyUpdatedChildProfile(ChildProfileConfig updated) {
    setState(() {
      for (int i = 0; i < _childrenList.length; i++) {
        final rawItem = _childrenList[i];
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final itemId = (item['id'] ?? item['child_id'] ?? '').toString();
        final itemName =
            (item['name'] ?? item['child_name'] ?? '').toString().toLowerCase();

        if (itemId == updated.id || itemName == updated.name.toLowerCase()) {
          item['name'] = updated.name;
          item['child_name'] = updated.name;
          item['age'] = updated.age;
          item['grade'] = updated.grade;
          item['class_program'] = updated.grade;
          _childrenList[i] = item;
        }
      }
    });
  }

  Future<void> _confirmDeleteChild(int childId, String childName) async {
    bool isUrdu = _selectedLang == 'ur';

    showDialog(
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
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isUrdu ? 'منسوخ کریں' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFBA1A1A)),
            onPressed: () async {
              await db_helper.DatabaseHelper.instance.deleteChild(childId);
              if (!mounted) return;
              Navigator.pop(dialogContext);
              await _refreshChildrenList();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isUrdu ? 'پروفائل کامیابی سے حذف کر دی گئی!' : 'Profile deleted successfully!',
                  ),
                ),
              );
            },
            child: Text(isUrdu ? 'حذف کریں' : 'Delete', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isUrdu = _selectedLang == 'ur';

    Map<String, dynamic>? activeChild =
        _childrenList.isNotEmpty && _selectedChildIndex < _childrenList.length
            ? Map<String, dynamic>.from(_childrenList[_selectedChildIndex] as Map)
            : null;

    String activeName = (activeChild?['name'] ?? (isUrdu ? 'کوئی بچہ نہیں' : 'No Child')).toString();
    String activeAge = (activeChild?['age'] ?? '0').toString();
    String activeClass = (activeChild?['class_program'] ?? 'N/A').toString();
    int? activeChildId = activeChild?['id'] as int?;

    String appBarTitle = '';
    if (_currentIndex == 0) {
      appBarTitle = isUrdu ? 'ڈیش بورڈ' : 'Dashboard';
    } else if (_currentIndex == 1) {
      appBarTitle = isUrdu ? 'بچوں کی فہرست' : 'Children Management';
    } else {
      appBarTitle = isUrdu ? 'تعلیمی رپورٹس' : 'Learning Reports';
    }

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Scaffold(
            backgroundColor: const Color(0xFFFBF9F3),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: AppBar(
                backgroundColor: const Color(0xFFFBF9F3).withOpacity(0.85),
                elevation: 0,
                titleSpacing: 16,
                title: Row(
                  children: [
                    Container(
                      height: 32,
                      width: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2BB0E6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.star, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'WonderKids  Hub',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF006689),
                            ),
                          ),
                          Text(
                            appBarTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B1C19),
                            ),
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
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _selectedLang == 'en' ? const Color(0xFF2BB0E6) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'EN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _selectedLang == 'en' ? Colors.white : const Color(0xFF3E484F),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        GestureDetector(
                          onTap: () => _setAppLanguage('ur'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _selectedLang == 'ur' ? const Color(0xFF2BB0E6) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'اردو',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _selectedLang == 'ur' ? Colors.white : const Color(0xFF3E484F),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined, color: Color(0xFF3E484F)),
                    onPressed: () {},
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF006689),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            body: _currentIndex == 0
                ? _buildDashboardContent(isUrdu, activeName, activeAge, activeClass, activeChildId)
                : _currentIndex == 1
                    ? _buildChildrenManagementTab(isUrdu)
                    : _buildReportsTab(
                        isUrdu,
                        activeName,
                        activeAge,
                        activeClass,
                        activeChildId: activeChildId,
                      ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: _currentIndex > 3 ? 0 : _currentIndex,
              onTap: (index) async {
                if (index == 3) {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ParentSettingsScreen(
                        currentUserEmail: widget.parentEmail,
                        onProfileSaved: (updated) => _applyUpdatedChildProfile(updated),
                        initialState: ParentSettingsState(
                          activeProfile: ChildProfileConfig(
                            id: (activeChildId ?? 0).toString(),
                            name: activeName,
                            age: int.tryParse(activeAge) ?? 4,
                            grade: activeClass.contains('Kindergarten')
                                ? 'Kindergarten 4-5 Years'
                                : 'Play Group 3-4 Years',
                          ),
                          defaultLanguage: isUrdu ? 'UR' : 'EN',
                        ),
                      ),
                    ),
                  );
                  if (!mounted) return;
                  _syncLanguageFromGlobal();
                  await _refreshChildrenList();
                  return;
                }
                await _syncActiveChildFromSelection();
                if (!mounted) return;
                setState(() {
                  _currentIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white.withOpacity(0.9),
              selectedItemColor: const Color(0xFF006689),
              unselectedItemColor: const Color(0xFF6E7980),
              selectedFontSize: 12,
              unselectedFontSize: 12,
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.dashboard_outlined),
                  label: isUrdu ? 'ڈیش بورڈ' : 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.face),
                  label: isUrdu ? 'بچے' : 'Children',
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.insights),
                  label: isUrdu ? 'رپورٹس' : 'Reports',
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.settings_outlined),
                  label: isUrdu ? 'سیٹنگز' : 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- 1. Dashboard Tab ---
  Widget _buildDashboardContent(
    bool isUrdu,
    String activeName,
    String activeAge,
    String activeClass,
    int? activeChildId,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isUrdu
                                ? 'خوش آمدید، ${widget.parentEmail.split('@')[0]}!'
                                : 'Welcome back, ${widget.parentEmail.split('@')[0]}!',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('✨', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isUrdu ? 'پری اسکول سیکھنے کا سفر اور خاندانی مینیجر' : 'Preschool learning journey & family manager',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF3E484F)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF73FDA3).withOpacity(0.4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sync, size: 14, color: Color(0xFF006D39)),
                    const SizedBox(width: 4),
                    Text(
                      '${_childrenList.length} ${isUrdu ? 'منسلک' : 'Synced'}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00210D)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Enrolled Children Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.family_restroom, color: Color(0xFF006689), size: 20),
                  const SizedBox(width: 6),
                  Text(
                    isUrdu ? 'رجسٹرڈ بچے' : 'Enrolled Children',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const WonderKidsSignupScreen()),
                  );
                  await _refreshChildrenList();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEAE8E2),
                  foregroundColor: const Color(0xFF006689),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: Text(
                  isUrdu ? 'بچہ شامل کریں' : 'Add Child',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Children Slider
          SizedBox(
            height: 115,
            child: _childrenList.isEmpty
                ? Center(
                    child: Text(
                      isUrdu ? 'کوئی بچہ رجسٹرڈ نہیں ہے۔' : 'No children enrolled yet.',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _childrenList.length,
                    itemBuilder: (context, index) {
                      var child = _childrenList[index];
                      bool isActive = _selectedChildIndex == index;
                      final int? cid = child is Map ? child['id'] as int? : null;

                      return GestureDetector(
                        onTap: () async {
                          setState(() => _selectedChildIndex = index);
                          if (cid != null && cid > 0) {
                            await db_helper.DatabaseHelper.instance.setActiveChildId(cid);
                          }
                        },
                        child: Container(
                          width: 230,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.white : const Color(0xFFF5F3EE),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isActive ? const Color(0xFF2BB0E6) : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  if (isActive)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2BB0E6),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isUrdu ? 'فعال' : 'Active',
                                        style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () => _confirmDeleteChild(cid ?? 0, (child['name'] ?? '').toString()),
                                    child: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                  ),
                                ],
                              ),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: isActive ? const Color(0xFFC2E8FF) : const Color(0xFFFFDDB6),
                                      child: Icon(
                                        Icons.person,
                                        size: 20,
                                        color: isActive ? const Color(0xFF006689) : const Color(0xFF845400),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (child['name'] ?? '').toString(),
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '${child['age']} yrs • ${child['class_program']}',
                                            style: const TextStyle(fontSize: 11, color: Color(0xFF3E484F)),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),

          // Active Child Spotlight Card with Launch Button
          if (_childrenList.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 28,
                            backgroundColor: Color(0xFFC2E8FF),
                            child: Icon(Icons.person, size: 32, color: Color(0xFF006689)),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    activeName,
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.verified, size: 16, color: Color(0xFF2BB0E6)),
                                ],
                              ),
                              Text(
                                '${isUrdu ? 'عمر' : 'Ages'} $activeAge • $activeClass',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF3E484F)),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAE8E2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  isUrdu ? 'دو زبانیں (انگریزی اور اردو)' : 'Bilingual (English & اردو)',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF3E484F)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (activeChildId != null)
                        IconButton(
                          onPressed: () => _confirmDeleteChild(activeChildId, activeName),
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Launch Kids Home Screen Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2BB0E6),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        final int targetChildId = await db_helper.DatabaseHelper.instance
                            .resolveTargetChildId(activeChildId);
                        await db_helper.DatabaseHelper.instance
                            .setActiveChildId(targetChildId);
                        if (!mounted) return;
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => KidsHomeScreen(
                              childName: activeName,
                              childClass: activeClass,
                              parentEmail: widget.parentEmail,
                            ),
                          ),
                        );
                        if (!mounted) return;
                        await _refreshChildrenList();
                      },
                      icon: const Icon(Icons.rocket_launch, size: 20),
                      label: Text(
                        isUrdu
                            ? '$activeName کے لیے ہوم اسکرین کھولیں 🚀'
                            : 'Launch Learning Portal for $activeName 🚀',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- 2. Children Management Tab ---
  Widget _buildChildrenManagementTab(bool isUrdu) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isUrdu ? 'آپ کے رجسٹرڈ بچے' : 'Your Enrolled Children',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const WonderKidsSignupScreen()),
                  );
                  await _refreshChildrenList();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2BB0E6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: Text(isUrdu ? 'نیا بچہ جوڑیں' : 'Add Child'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _childrenList.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Text(
                      isUrdu ? 'اس اکاؤنٹ میں کوئی بچہ رجسٹرڈ نہیں ہے۔' : 'No children registered under this account.',
                      style: const TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _childrenList.length,
                  itemBuilder: (context, index) {
                    var child = _childrenList[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 26,
                            backgroundColor: Color(0xFFC2E8FF),
                            child: Icon(Icons.person, color: Color(0xFF006689), size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (child['name'] ?? '').toString(),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B1C19)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${isUrdu ? 'عمر' : 'Age'}: ${child['age']} yrs • ${child['class_program']}',
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF3E484F)),
                                ),
                                Text(
                                  '${isUrdu ? 'والدین کی ای میل' : 'Parent'}: ${widget.parentEmail}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _confirmDeleteChild(child['id'] as int, (child['name'] ?? '').toString()),
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  // --- 3. Reports Tab ---
  Widget _buildReportsTab(
    bool isUrdu,
    String activeName,
    String activeAge,
    String activeClass, {
    int? activeChildId,
  }) {
    return ChildReportView(
      key: ValueKey('report_${activeChildId ?? 0}_$_currentIndex'),
      isUrdu: isUrdu,
      activeName: activeName,
      activeAge: activeAge,
      activeClass: activeClass,
      activeChildId: activeChildId,
    );
  }
}