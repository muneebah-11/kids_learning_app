import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class AppConfigService {
  AppConfigService._();
  static final AppConfigService instance = AppConfigService._();

  Map _config = _fallbackConfig;

  static const Map _fallbackConfig = {
    'version': '1.0.0',
    'rewards': {
      'lessonCompleteStars': 10,
      'quizCorrectStars': 5,
      'dailyGoalMinutes': 45,
    },
    'modules': [],
    'quizItems': [],
  };

  Future<String> loadConfig() async {
    try {
      final raw = await rootBundle.loadString('assets/config/app_config.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _config = decoded;
      }
      return 'Synced v${_config['version'] ?? '1.0.0'} • Offline ready';
    } catch (_) {
      _config = _fallbackConfig;
      return 'Using built-in offline defaults';
    }
  }

  int get lessonCompleteStars {
    final rewards = _config['rewards'];
    if (rewards is Map && rewards['lessonCompleteStars'] is int) {
      return rewards['lessonCompleteStars'];
    }
    return 10;
  }

  int get quizCorrectStars {
    final rewards = _config['rewards'];
    if (rewards is Map && rewards['quizCorrectStars'] is int) {
      return rewards['quizCorrectStars'];
    }
    return 5;
  }

  int get dailyGoalMinutes {
    final rewards = _config['rewards'];
    if (rewards is Map && rewards['dailyGoalMinutes'] is int) {
      return rewards['dailyGoalMinutes'];
    }
    return 45;
  }

  List get activeModules {
    final rawModules = _config['modules'];
    final list = [];
    if (rawModules is List) {
      for (final item in rawModules) {
        if (item is Map && item['enabled'] != false) {
          list.add(item);
        }
      }
    }
    list.sort((a, b) {
      final orderA = (a is Map && a['order'] is int) ? a['order'] : 0;
      final orderB = (b is Map && b['order'] is int) ? b['order'] : 0;
      return orderA.compareTo(orderB);
    });
    return list;
  }

  List quizForModule(String moduleId) {
    final rawQuiz = _config['quizItems'];
    final result = [];
    if (rawQuiz is List) {
      for (final q in rawQuiz) {
        if (q is Map && q['moduleId'] == moduleId) {
          result.add(q);
        }
      }
    }
    return result;
  }
}