import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import '../../modules/english/english_sub_modules_screen.dart';
import '../../modules/body_parts/body_parts_screen.dart';
import '../../modules/shapes_and_colors/shapes_and_colors_screen.dart';
import '../../modules/moral_stories/moral_stories_screen.dart';
import '../../modules/maths/numbers_math_screen.dart';
import '../../modules/islamic/islamic_learning_screen.dart';
import '../../modules/urdu/urdu_submodules_screen.dart';
import 'child_report_view.dart';
import 'parent_dashboard_screen.dart';
import 'settings_screen.dart';

class LearnScreen extends StatefulWidget {
  final int? childId;
  final String? childName;
  final String? childAge;
  final String? childClass;
  final String? parentEmail;

  const LearnScreen({
    Key? key,
    this.childId,
    this.childName,
    this.childAge,
    this.childClass,
    this.parentEmail,
  }) : super(key: key);

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  static const Color _navyBlue = Color(0xFF004D68);
  static const Color _navyBlueSoft = Color(0xFFD6EEF8);

  int _selectedTabIndex = 0; // 0 = Home, 1 = Progress, 2 = Settings, 3 = Parent
  int? _activeChildId;
  String? _resolvedChildName;
  String? _resolvedChildAge;
  String? _resolvedChildClass;
  String? _resolvedParentEmail;
  List<dynamic> _parentChildren = const [];
  bool _isNavigatingTab = false;

  @override
  void initState() {
    super.initState();
    _resolvedChildName = widget.childName;
    _resolvedChildAge = widget.childAge;
    _resolvedChildClass = widget.childClass;
    _resolvedParentEmail = widget.parentEmail;
    _initActiveChild();
  }

  Future<String> _resolveActiveParentEmail() async {
    String email = (_resolvedParentEmail ?? widget.parentEmail ?? '')
        .trim()
        .toLowerCase();
    if (email.isNotEmpty) return email;

    try {
      final dbEmail =
          await db_helper.DatabaseHelper.instance.getActiveParentEmail();
      if (dbEmail != null && dbEmail.trim().isNotEmpty) {
        return dbEmail.trim().toLowerCase();
      }
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in const [
        'active_parent_email',
        'parent_email',
        'logged_in_email',
      ]) {
        final v = (prefs.getString(key) ?? '').trim().toLowerCase();
        if (v.isNotEmpty) return v;
      }
    } catch (_) {}

    return '';
  }

  Future<void> _initActiveChild() async {
    try {
      final targetId = await db_helper.DatabaseHelper.instance
          .resolveTargetChildId(widget.childId);
      await db_helper.DatabaseHelper.instance.setActiveChildId(targetId);

      db_helper.ChildProfile? activeChild =
          await db_helper.DatabaseHelper.instance.getActiveChildProfile();
      if (activeChild == null || activeChild.id != targetId) {
        final children =
            await db_helper.DatabaseHelper.instance.getChildrenList();
        for (final child in children) {
          if (child.id == targetId) {
            activeChild = child;
            break;
          }
        }
      }

      final resolvedEmail = await _resolveActiveParentEmail();
      List<dynamic> enrolled = _parentChildren;
      if (resolvedEmail.isNotEmpty) {
        enrolled = await db_helper.DatabaseHelper.instance
            .getChildrenForParent(resolvedEmail);
        await db_helper.DatabaseHelper.instance
            .setActiveParentEmail(resolvedEmail);
      }

      if (!mounted) return;
      setState(() {
        _activeChildId = targetId;
        if (resolvedEmail.isNotEmpty) {
          _resolvedParentEmail = resolvedEmail;
          _parentChildren = enrolled;
        }
        if (activeChild != null) {
          if ((_resolvedChildName ?? '').trim().isEmpty &&
              activeChild.name.trim().isNotEmpty) {
            _resolvedChildName = activeChild.name;
          }
          if ((_resolvedChildAge ?? '').trim().isEmpty &&
              activeChild.age.trim().isNotEmpty) {
            _resolvedChildAge = activeChild.age;
          }
          if ((_resolvedChildClass ?? '').trim().isEmpty &&
              activeChild.classProgram.trim().isNotEmpty) {
            _resolvedChildClass = activeChild.classProgram;
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _activeChildId ??= widget.childId;
      });
    }
  }

  Future<void> _openModule(Widget screen) async {
    try {
      final targetId = await db_helper.DatabaseHelper.instance
          .resolveTargetChildId(_activeChildId ?? widget.childId);
      await db_helper.DatabaseHelper.instance.setActiveChildId(targetId);
    } catch (_) {}
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    await _initActiveChild();
  }

  Future<void> _openProgressTab() async {
    if (_isNavigatingTab) return;
    setState(() => _isNavigatingTab = true);

    try {
      final int resolvedId = await db_helper.DatabaseHelper.instance
          .resolveTargetChildId(_activeChildId ?? widget.childId);
      await db_helper.DatabaseHelper.instance.setActiveChildId(resolvedId);

      String childName = (_resolvedChildName ?? widget.childName ?? '').trim();
      String childAge = (_resolvedChildAge ?? widget.childAge ?? '').trim();
      String childClass =
          (_resolvedChildClass ?? widget.childClass ?? '').trim();

      if (childName.isEmpty || childAge.isEmpty || childClass.isEmpty) {
        final children =
            await db_helper.DatabaseHelper.instance.getChildrenList();
        for (final c in children) {
          if (c.id == resolvedId) {
            if (childName.isEmpty) childName = c.name;
            if (childAge.isEmpty) childAge = c.age;
            if (childClass.isEmpty) childClass = c.classProgram;
            break;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _activeChildId = resolvedId;
        _resolvedChildName = childName.isEmpty ? 'Child' : childName;
        _resolvedChildAge = childAge.isEmpty ? '4' : childAge;
        _resolvedChildClass =
            childClass.isEmpty ? 'Playgroup (PG)' : childClass;
        _selectedTabIndex = 1;
      });
    } finally {
      if (mounted) {
        setState(() => _isNavigatingTab = false);
      }
    }
  }

  Future<void> _openSettingsTab() async {
    if (_isNavigatingTab) return;
    setState(() => _isNavigatingTab = true);

    try {
      await _initActiveChild();
      if (!mounted) return;
      setState(() {
        _selectedTabIndex = 2;
      });
    } finally {
      if (mounted) {
        setState(() => _isNavigatingTab = false);
      }
    }
  }

  Future<void> _openParentTab() async {
    if (_isNavigatingTab) return;
    setState(() => _isNavigatingTab = true);

    try {
      String email = await _resolveActiveParentEmail();
      List<dynamic> enrolledChildren = const [];

      if (email.isNotEmpty) {
        await db_helper.DatabaseHelper.instance.setActiveParentEmail(email);
        enrolledChildren = await db_helper.DatabaseHelper.instance
            .getChildrenForParent(email);
      } else {
        enrolledChildren = const [];
      }

      if (!mounted) return;
      setState(() {
        _resolvedParentEmail = email;
        _parentChildren = enrolledChildren;
        _selectedTabIndex = 3;
      });
    } finally {
      if (mounted) {
        setState(() => _isNavigatingTab = false);
      }
    }
  }

  Widget _buildHomeBody() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Title Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Row(
                        children: [
                          Text(
                            'Explore & Play!',
                            style: TextStyle(
                              fontFamily: 'Rubik',
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: _navyBlue,
                            ),
                          ),
                          SizedBox(width: 4),
                          Text('✨', style: TextStyle(fontSize: 20)),
                        ],
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tap any world to begin 🎈',
                        style: TextStyle(
                          fontFamily: 'Nunito Sans',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF3E484F),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Modules Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.68,
                children: [
                  // 1. English ABC (Clickable to open sub-modules)
                  GestureDetector(
                    onTap: () => _openModule(const EnglishLearningDashboard()),
                    child: _buildModuleCard(
                      bgColor: const Color(0xFFC2E8FF).withOpacity(0.45),
                      shadowColor: const Color(0xFF2BB0E6),
                      topBadgeText: 'Aa',
                      title: 'English ABC',
                      subtitle: 'A-Z Sounds & Words',
                      imagePath: 'assets/images/abc_mod.jpg',
                      iconColor: const Color(0xFF006689),
                    ),
                  ),

                  // 2. Urdu Haroof
                  _buildModuleCard(
                    bgColor: const Color(0xFF73FDA3).withOpacity(0.35),
                    shadowColor: const Color(0xFF24BC6B),
                    topBadgeText: 'ا ب',
                    title: 'اردو حروف',
                    subtitle: 'الف ب پ Tracing',
                    imagePath: 'assets/images/urdu_mod.jpg',
                    iconColor: const Color(0xFF006D39),
                    isRtl: true,
                    onTap: () => _openModule(const UrduSubmodulesScreen()),
                  ),

                  // 3. Numbers
                  GestureDetector(
                    onTap: () => _openModule(const NumbersMathScreen()),
                    child: _buildModuleCard(
                      bgColor: const Color(0xFFFFDDB6).withOpacity(0.6),
                      shadowColor: const Color(0xFFFFAA1D),
                      topBadgeText: '123',
                      title: 'Numbers',
                      subtitle: 'Math & Counting',
                      imagePath: 'assets/images/numbers_mod.jpg',
                      iconColor: const Color(0xFF845400),
                    ),
                  ),

                  // 4. Body Parts
                  GestureDetector(
                    onTap: () =>
                        _openModule(const BodyPartsRecognitionScreen()),
                    child: _buildModuleCard(
                      bgColor: const Color(0xFF78D1FF).withOpacity(0.35),
                      shadowColor: const Color(0xFF2BB0E6),
                      topBadgeWidget: const Icon(
                        Icons.mood,
                        color: Color(0xFF006689),
                        size: 24,
                      ),
                      title: 'Body Parts',
                      subtitle: 'Learn Anatomy',
                      imagePath: 'assets/images/body_mod.jpg',
                      iconColor: const Color(0xFF006689),
                    ),
                  ),

                  // 5. Shapes & Colors
                  _buildModuleCard(
                    bgColor: const Color(0xFFFFDAD6).withOpacity(0.5),
                    shadowColor: const Color(0xFFBA1A1A),
                    topBadgeWidget: const Icon(
                      Icons.category,
                      color: Color(0xFFBA1A1A),
                      size: 22,
                    ),
                    title: 'Shapes & Colors',
                    subtitle: 'Rainbow Palette',
                    imagePath: 'assets/images/shapes_mod.jpg',
                    iconColor: const Color(0xFFBA1A1A),
                    onTap: () => _openModule(const ShapesAndColorsScreen()),
                  ),

                  // 6. Islamic Learning
                  _buildModuleCard(
                    bgColor: const Color(0xFF53DF8A).withOpacity(0.25),
                    shadowColor: const Color(0xFF006D39),
                    topBadgeWidget: const Icon(
                      Icons.nightlight,
                      color: Color(0xFF006D39),
                      size: 22,
                    ),
                    title: 'Islamic Learning',
                    subtitle: 'Bismillah, Duas & Kalma',
                    imagePath: 'assets/images/islamic_mod.jpg',
                    iconColor: const Color(0xFF006D39),
                    onTap: () => _openModule(const IslamicLearningScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 7. Stories & Rhymes Banner Card
              GestureDetector(
                onTap: () => _openModule(MoralStoriesScreen()),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB958).withOpacity(0.35),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF845400),
                        offset: Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/kids_playroom_bg.jpg',
                          width: 60,
                          height: 55,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Moral Stories',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1B1C19),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Magical Tales & Audio',
                              style: TextStyle(
                                fontFamily: 'Nunito Sans',
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF845400),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBody() {
    final childName = (_resolvedChildName ?? widget.childName ?? '').trim();
    final childAge = (_resolvedChildAge ?? widget.childAge ?? '').trim();
    final childClass = (_resolvedChildClass ?? widget.childClass ?? '').trim();

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ChildReportView(
          isUrdu: false,
          activeName: childName.isEmpty ? 'Child' : childName,
          activeAge: childAge.isEmpty ? '4' : childAge,
          activeClass: childClass.isEmpty ? 'Playgroup (PG)' : childClass,
          activeChildId: _activeChildId ?? widget.childId,
          onBackToHome: () {
            if (mounted) {
              setState(() => _selectedTabIndex = 0);
            }
          },
        ),
      ),
    );
  }

  Widget _buildSettingsBody() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        child: const ParentSettingsScreen(),
      ),
    );
  }

  Widget _buildParentBody() {
    final email = (_resolvedParentEmail ?? widget.parentEmail ?? '').trim();

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ParentDashboardScreen(
          parentEmail: email,
          children: _parentChildren,
        ),
      ),
    );
  }

  Widget _buildCurrentTabBody() {
    switch (_selectedTabIndex) {
      case 1:
        return _buildProgressBody();
      case 2:
        return _buildSettingsBody();
      case 3:
        return _buildParentBody();
      case 0:
      default:
        return _buildHomeBody();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isHomeActive = _selectedTabIndex == 0;
    final bool isProgressActive = _selectedTabIndex == 1;
    final bool isSettingsActive = _selectedTabIndex == 2;
    final bool isParentActive = _selectedTabIndex == 3;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F3),
      appBar: !isHomeActive
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(70),
              child: AppBar(
                backgroundColor: const Color(0xFFFBF9F3),
                elevation: 0,
                automaticallyImplyLeading: false,
                flexibleSpace: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFB800).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFB800),
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'WonderKids',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: _navyBlue,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      body: SafeArea(
        child: _buildCurrentTabBody(),
      ),
      // Bottom Navigation Bar: Home, Progress, Settings, Parent
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.98),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  Icons.cottage,
                  'Home',
                  isHomeActive,
                  () {
                    if (_selectedTabIndex != 0) {
                      setState(() => _selectedTabIndex = 0);
                    }
                  },
                ),
                _buildNavItem(
                  Icons.bar_chart_rounded,
                  'Progress',
                  isProgressActive,
                  _openProgressTab,
                ),
                _buildNavItem(
                  Icons.settings_rounded,
                  'Settings',
                  isSettingsActive,
                  _openSettingsTab,
                ),
                _buildNavItem(
                  Icons.supervisor_account_rounded,
                  'Parent',
                  isParentActive,
                  _openParentTab,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModuleCard({
    required Color bgColor,
    required Color shadowColor,
    String? topBadgeText,
    Widget? topBadgeWidget,
    required String title,
    required String subtitle,
    required String imagePath,
    required Color iconColor,
    bool isRtl = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: topBadgeWidget ??
                            Text(
                              topBadgeText ?? '',
                              style: TextStyle(
                                fontFamily: 'Rubik',
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: iconColor,
                              ),
                            ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Center(
                        child: Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              imagepath_or_placeholder(imagePath),
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Directionality(
                    textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1B1C19),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontFamily: 'Nunito Sans',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: iconColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
    );
  }

  String imagepath_or_placeholder(String path) => path;

  Widget _buildNavItem(
      IconData icon, String label, bool isActive, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: isActive
            ? BoxDecoration(
                color: _navyBlueSoft,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: _navyBlue,
                    offset: Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isActive ? _navyBlue : const Color(0xFF3E484F),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Rubik',
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                color: isActive ? _navyBlue : const Color(0xFF3E484F),
              ),
            ),
          ],
        ),
      ),
    );
  }
}