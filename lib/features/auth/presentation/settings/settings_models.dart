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