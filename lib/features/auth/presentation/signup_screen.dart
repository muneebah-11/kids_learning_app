import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../main.dart';
import 'login_screen.dart';
import 'welcome_children_screen.dart';

class WonderKidsSignupScreen extends StatefulWidget {
  const WonderKidsSignupScreen({Key? key}) : super(key: key);

  @override
  State<WonderKidsSignupScreen> createState() => _WonderKidsSignupScreenState();
}

class _WonderKidsSignupScreenState extends State<WonderKidsSignupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  String _selectedLang = 'en';
  bool _isMascotScaled = false;
  bool _isLoginPressed = false;
  bool _obscureConfirmPassword = true;
  bool _emailAutoValidate = false;

  String _selectedAge = '4';
  String? _selectedClass;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();

  // Strictly enforces <local-part>@gmail.com
  static final RegExp _emailRegex = RegExp(
    r'^[a-z0-9._%+-]+@gmail\.com$',
  );

  String? _classForAge(String age) {
    if (age == '3' || age == '3.5') {
      return 'Playgroup (PG)';
    }
    if (age == '4.5' || age == '5') {
      return 'Kindergarten (KG)';
    }
    return null;
  }

  void _selectAgeAndSyncClass(String age) {
    setState(() {
      _selectedAge = age;
      _selectedClass = _classForAge(age);
    });
  }

  String? _validateEmail(String? value) {
    final bool isUrdu = _selectedLang == 'ur';
    final String input = (value ?? '').trim().toLowerCase();
    if (input.isEmpty) {
      return isUrdu
          ? 'انویلڈ ای میل: پہلے ای میل مکمل کریں!'
          : 'Invalid email: please enter your email!';
    }
    if (!_emailRegex.hasMatch(input)) {
      return isUrdu
          ? 'درست ای میل درج کریں (مثال: name@gmail.com)'
          : 'Invalid email — must end with @gmail.com (e.g. name@gmail.com)';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _selectedClass = _classForAge(_selectedAge);
    _emailFocusNode.addListener(() {
      if (!_emailFocusNode.hasFocus && mounted) {
        setState(() => _emailAutoValidate = true);
        _formKey.currentState?.validate();
      }
    });
    _syncLanguageFromAppSettings();
  }

  Future<void> _syncLanguageFromAppSettings() async {
    await AppSettingsController.loadFromDatabase();
    final lang = AppSettingsController.defaultLanguage.trim().toLowerCase();
    if (mounted) {
      setState(() {
        _selectedLang = lang == 'ur' ? 'ur' : 'en';
      });
    }
  }

  Future<void> _onLanguageChanged(String langCode) async {
    setState(() => _selectedLang = langCode);
    await AppSettingsController.updateSetting(
      'default_language',
      langCode.toUpperCase(),
    );
    if (mounted) {
      _formKey.currentState?.validate();
    }
  }

  void _jiggleMascot() {
    setState(() {
      _isMascotScaled = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isMascotScaled = false;
        });
      }
    });
  }

  void _clearFields() {
    _emailController.clear();
    _passwordController.clear();
    confirmPasswordController.clear();
    _nameController.clear();
    setState(() {
      _emailAutoValidate = false;
      _selectedAge = '4';
      _selectedClass = _classForAge('4');
    });
  }

  Future<void> _persistActiveParentEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return;

    try {
      await DatabaseHelper.instance.setActiveParentEmail(normalized);
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('parent_email', normalized);
      await prefs.setString('logged_in_email', normalized);
      await prefs.setString('active_parent_email', normalized);
    } catch (_) {}
  }

  List<ChildProfileItem> _mapEnrolledChildren(
    List rawChildren,
    String fallbackName,
    String fallbackGrade,
  ) {
    final List<ChildProfileItem> mapped = [];

    for (int i = 0; i < rawChildren.length; i++) {
      final item = rawChildren[i];
      if (item is ChildProfileItem) {
        mapped.add(item);
        continue;
      }

      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final name = (map['name'] ??
                map['child_name'] ??
                map['full_name'] ??
                'Child ${i + 1}')
            .toString()
            .trim();
        final id = (map['id'] ?? map['child_id'] ?? 'child_$i').toString();
        final grade = (map['class_program'] ??
                map['grade'] ??
                map['section'] ??
                fallbackGrade)
            .toString();
        final stars = (map['stars'] as int?) ??
            (map['total_stars'] as int?) ??
            int.tryParse('${map['stars'] ?? map['total_stars'] ?? 0}') ??
            0;
        final emoji = (map['emoji'] ?? (i % 2 == 0 ? '🧒' : '🌟')).toString();

        mapped.add(
          ChildProfileItem(
            id: id,
            name: name.isEmpty ? 'Child ${i + 1}' : name,
            emoji: emoji,
            grade: grade,
            stars: stars,
          ),
        );
        continue;
      }

      try {
        final dynamic dyn = item;
        final String name = (dyn.name ?? '').toString().trim();
        final String id = (dyn.id ?? 'child_$i').toString();
        final String grade =
            (dyn.classProgram ?? dyn.grade ?? fallbackGrade).toString();
        final int stars = (dyn.stars as int?) ?? 0;

        mapped.add(
          ChildProfileItem(
            id: id,
            name: name.isEmpty ? 'Child ${i + 1}' : name,
            emoji: i % 2 == 0 ? '🧒' : '🌟',
            grade: grade,
            stars: stars,
          ),
        );
      } catch (_) {
        mapped.add(
          ChildProfileItem(
            id: 'child_$i',
            name: item.toString(),
            emoji: '🧒',
            grade: fallbackGrade,
          ),
        );
      }
    }

    if (mapped.isEmpty) {
      mapped.add(
        ChildProfileItem(
          id: 'new_child_0',
          name: fallbackName.isEmpty ? 'Little Explorer' : fallbackName,
          emoji: '🧒',
          grade: fallbackGrade,
        ),
      );
    }

    return mapped;
  }

  Future<void> _handleSignup() async {
    final bool isUrdu = _selectedLang == 'ur';
    setState(() => _emailAutoValidate = true);
    final bool isFormValid = _formKey.currentState?.validate() ?? false;

    if (!isFormValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isUrdu
                ? 'انویلڈ ای میل یا ادھوری معلومات — پہلے ای میل ٹھیک کریں!'
                : 'Invalid email or missing fields — please fix before creating account!',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isUrdu
                ? 'پاس ورڈ میل نہیں کھاتے!'
                : 'Passwords do not match! Please check.',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isLoginPressed = true;
    });

    final String email = _emailController.text.trim().toLowerCase();
    final String password = _passwordController.text.trim();
    final String childName = _nameController.text.trim();
    final String selectedClassLabel = _selectedClass ?? 'Playgroup (PG)';

    if (_selectedClass == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isUrdu
                ? 'براہ کرم عمر 4 کے لیے Playgroup یا Kindergarten میں سے ایک کلاس منتخب کریں!'
                : 'Please choose Playgroup (PG) or Kindergarten (KG) for age 4!',
          ),
        ),
      );
      setState(() {
        _isLoginPressed = false;
      });
      return;
    }

    try {
      await DatabaseHelper.instance.registerParentAndChild(
        email: email,
        password: password,
        childName: childName,
        age: _selectedAge,
        classProgram: selectedClassLabel,
        language: _selectedLang,
      );

      await _persistActiveParentEmail(email);

      List childrenProfiles = const [];
      try {
        childrenProfiles =
            await DatabaseHelper.instance.getChildrenForParent(email);
      } catch (_) {}

      final List<ChildProfileItem> mappedChildren = _mapEnrolledChildren(
        childrenProfiles,
        childName,
        selectedClassLabel,
      );

      if (!mounted) return;
      _clearFields();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => WonderKidsWelcomeScreen(
            children: mappedChildren,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isUrdu
                ? 'اکاؤنٹ محفوظ نہیں ہو سکا، براہ کرم دوبارہ کوشش کریں۔'
                : 'Could not create account right now. Please try again.',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoginPressed = false;
        });
        _jiggleMascot();
      }
    }
  }

  InputDecoration _buildFieldDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    const OutlineInputBorder normalBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFFCBD5E1)),
    );
    const OutlineInputBorder errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Colors.red, width: 2.0),
    );

    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(
        prefixIcon,
        color: const Color(0xFF94A3B8),
        size: 20,
      ),
      suffixIcon: suffixIcon,
      enabledBorder: normalBorder,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: Color(0xFF2BB0E6), width: 1.6),
      ),
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
      errorStyle: const TextStyle(color: Colors.red, fontSize: 12),
    );
  }

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isUrdu = _selectedLang == 'ur';

    return Scaffold(
      backgroundColor: const Color(0xFFFCFAF5),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -32,
              child: Container(
                width: 144,
                height: 144,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFD447).withOpacity(0.2),
                ),
              ),
            ),
            Positioned(
              bottom: 80,
              right: 0,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFEC4899).withOpacity(0.15),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    children: [
                      // Top Navigation Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.arrow_back,
                                color: Color(0xFF006689),
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              padding: EdgeInsets.zero,
                            ),
                          ),

                          // Language Selector Pill
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () => _onLanguageChanged('en'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _selectedLang == 'en'
                                          ? Colors.white
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      children: [
                                        Text(
                                          'EN',
                                          style: TextStyle(
                                            fontFamily: 'Rubik',
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Text('🇬🇧', style: TextStyle(fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _onLanguageChanged('ur'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _selectedLang == 'ur'
                                          ? Colors.white
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'اردو',
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: _selectedLang == 'ur'
                                            ? const Color(0xFF1E293B)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Mascot & Header
                      Column(
                        children: [
                          GestureDetector(
                            onTap: _jiggleMascot,
                            child: AnimatedScale(
                              scale: _isMascotScaled ? 1.1 : 1.0,
                              duration: const Duration(milliseconds: 300),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 110,
                                    height: 110,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(0xFFFFAF1A),
                                          Color(0xFFFFD447),
                                          Color(0xFF2BB0E6),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 104,
                                    height: 104,
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF2BB0E6)
                                              .withOpacity(0.25),
                                          blurRadius: 20,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: Image.asset(
                                        'assets/images/logo.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                  const Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Text('✨', style: TextStyle(fontSize: 16)),
                                  ),
                                  const Positioned(
                                    bottom: 0,
                                    left: 0,
                                    child: Text('🌟', style: TextStyle(fontSize: 16)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isUrdu ? 'نیا اکاؤنٹ بنائیں' : 'Create Account',
                                style: const TextStyle(
                                  fontFamily: 'Rubik',
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text('✨', style: TextStyle(fontSize: 20)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isUrdu
                                ? 'اس مہم میں شامل ہوں اور اپنے بچے کی نمو دیکھیں!'
                                : 'Join the adventure and watch your little one grow!',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Nunito Sans',
                              fontSize: 14,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Main Form Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFF0EEE8)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 30,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: _emailAutoValidate
                              ? AutovalidateMode.onUserInteraction
                              : AutovalidateMode.disabled,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isUrdu ? 'ای میل' : 'Email',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _emailController,
                                focusNode: _emailFocusNode,
                                keyboardType: TextInputType.emailAddress,
                                onChanged: (_) {
                                  if (!_emailAutoValidate) {
                                    setState(() => _emailAutoValidate = true);
                                  }
                                  _formKey.currentState?.validate();
                                },
                                validator: _validateEmail,
                                decoration: _buildFieldDecoration(
                                  hintText: isUrdu
                                      ? 'اپنی ای میل درج کریں'
                                      : 'Enter your email',
                                  prefixIcon: Icons.mail_outline,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isUrdu ? 'پاس ورڈ بنائیں' : 'Create Password',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                validator: (value) {
                                  if ((value ?? '').trim().isEmpty) {
                                    return isUrdu
                                        ? 'پاس ورڈ درج کریں!'
                                        : 'Please enter your password!';
                                  }
                                  return null;
                                },
                                decoration: _buildFieldDecoration(
                                  hintText: isUrdu
                                      ? 'پاس ورڈ درج کریں'
                                      : 'Enter your password',
                                  prefixIcon: Icons.lock_outline,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isUrdu
                                    ? 'پاس ورڈ کی تصدیق کریں'
                                    : 'Confirm Password',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF40484D),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: confirmPasswordController,
                                obscureText: _obscureConfirmPassword,
                                validator: (value) {
                                  if ((value ?? '').trim().isEmpty) {
                                    return isUrdu
                                        ? 'پاس ورڈ دوبارہ درج کریں!'
                                        : 'Please re-enter password!';
                                  }
                                  if (value != _passwordController.text) {
                                    return isUrdu
                                        ? 'پاس ورڈ میل نہیں کھاتے!'
                                        : 'Passwords do not match!';
                                  }
                                  return null;
                                },
                                decoration: _buildFieldDecoration(
                                  hintText: isUrdu
                                      ? 'پاس ورڈ دوبارہ درج کریں'
                                      : 'Re-enter password',
                                  prefixIcon: Icons.lock_outline,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureConfirmPassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscureConfirmPassword =
                                            !_obscureConfirmPassword;
                                      });
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isUrdu ? 'بچے کا نام' : "Child's Name",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _nameController,
                                validator: (value) {
                                  if ((value ?? '').trim().isEmpty) {
                                    return isUrdu
                                        ? 'بچے کا نام درج کریں!'
                                        : 'Please enter your child name!';
                                  }
                                  return null;
                                },
                                decoration: _buildFieldDecoration(
                                  hintText: isUrdu
                                      ? 'بچے کا نام درج کریں'
                                      : 'Enter your child name',
                                  prefixIcon: Icons.sentiment_satisfied_outlined,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isUrdu ? 'بچے کی عمر (سال)' : "Child's Age (Years)",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: ['3', '3.5', '4', '4.5', '5'].map((age) {
                                  bool isSelected = _selectedAge == age;
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => _selectAgeAndSyncClass(age),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? const Color(0xFF2BB0E6)
                                                : const Color(0xFFF8FAFC),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            age,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: isSelected
                                                  ? Colors.white
                                                  : Colors.black,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isUrdu
                                    ? 'کلاس / پروگرام منتخب کریں'
                                    : 'Select Class / Program',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedClass = 'Playgroup (PG)';
                                          if (_selectedAge == '4.5' ||
                                              _selectedAge == '5') {
                                            _selectedAge = '3';
                                          }
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _selectedClass == 'Playgroup (PG)'
                                              ? const Color(0xFF2BB0E6)
                                                  .withOpacity(0.2)
                                              : const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: _selectedClass ==
                                                    'Playgroup (PG)'
                                                ? const Color(0xFF2BB0E6)
                                                : Colors.transparent,
                                            width: 2,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text(
                                              '🎨',
                                              style: TextStyle(fontSize: 22),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              isUrdu
                                                  ? 'پلے گروپ'
                                                  : 'Playgroup (PG)',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                            Text(
                                              isUrdu ? '(عمر 3-4)' : '(Ages 3-4)',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedClass = 'Kindergarten (KG)';
                                          if (_selectedAge == '3' ||
                                              _selectedAge == '3.5') {
                                            _selectedAge = '4.5';
                                          }
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _selectedClass ==
                                                  'Kindergarten (KG)'
                                              ? const Color(0xFF2BB0E6)
                                                  .withOpacity(0.2)
                                              : const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: _selectedClass ==
                                                    'Kindergarten (KG)'
                                                ? const Color(0xFF2BB0E6)
                                                : Colors.transparent,
                                            width: 2,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text(
                                              '🚀',
                                              style: TextStyle(fontSize: 22),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              isUrdu
                                                  ? 'کنڈرگارٹن'
                                                  : 'Kindergarten (KG)',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                            Text(
                                              isUrdu ? '(عمر 4-5)' : '(Ages 4-5)',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Primary CTA Button
                      GestureDetector(
                        onTap: _isLoginPressed ? null : _handleSignup,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFB8500), Color(0xFFFFAF1A)],
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              isUrdu
                                  ? 'اکاؤنٹ بنائیں اور سیکھنا شروع کریں 🚀'
                                  : 'Create Account & Start Learning 🚀',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isUrdu
                                ? 'پہلے سے اکاؤنٹ ہے؟ '
                                : 'Already have an account? ',
                            style: const TextStyle(
                              fontFamily: 'Nunito Sans',
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const WonderKidsLoginScreen(),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                Text(
                                  isUrdu ? 'سائن ان کریں' : 'Sign In',
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF006689),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.arrow_forward,
                                  size: 14,
                                  color: Color(0xFF006689),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}