import 'dart:convert';
import 'package:flutter/material.dart';
import 'core/database/database_helper.dart';
import 'features/auth/presentation/welcome_screen.dart';

class AppSettingsController {
  AppSettingsController._();

  static final ValueNotifier settingsNotifier =
      ValueNotifier({
    'default_language': 'EN',
    'sound_enabled': true,
    'notifications_enabled': true,
    'large_text': false,
  });

  static double get textScale {
    final largeText = (settingsNotifier.value['large_text'] as bool?) ?? false;
    return largeText ? 1.18 : 1.0;
  }

  static bool get soundEnabled {
    return (settingsNotifier.value['sound_enabled'] as bool?) ?? true;
  }

  static bool get notificationsEnabled {
    return (settingsNotifier.value['notifications_enabled'] as bool?) ?? true;
  }

  static String get defaultLanguage {
    return (settingsNotifier.value['default_language'] ?? 'EN').toString();
  }

  static T? getValue<T>(String key) {
    final val = settingsNotifier.value[key];
    if (val is T) return val;
    return null;
  }

  static Future<void> loadFromDatabase() async {
    final dbSettings = await DatabaseHelper.instance.getAppSettings();
    final merged = <String, dynamic>{
      'default_language': 'EN',
      'sound_enabled': true,
      'notifications_enabled': true,
      'large_text': false,
    };

    if (dbSettings['extra_json'] is String &&
        (dbSettings['extra_json'] as String).trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(dbSettings['extra_json'] as String);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            merged[k.toString()] = v;
          });
        }
      } catch (_) {}
    }

    dbSettings.forEach((k, v) {
      if (k != 'extra_json') {
        merged[k] = v;
      }
    });

    settingsNotifier.value = merged;
  }

  static Future<void> updateSetting(String key, dynamic value) async {
    final updated = Map<String, dynamic>.from(settingsNotifier.value);
    updated[key] = value;

    await DatabaseHelper.instance.saveAppSettings(
      defaultLanguage: updated['default_language']?.toString(),
      soundEnabled: updated['sound_enabled'] == true,
      notificationsEnabled: updated['notifications_enabled'] == true,
      largeText: updated['large_text'] == true,
    );

    settingsNotifier.value = updated;
  }

  static Future<void> saveAllSettings(Map<String, dynamic> newSettings) async {
    final updated = Map<String, dynamic>.from(settingsNotifier.value)
      ..addAll(newSettings);

    await DatabaseHelper.instance.saveAppSettings(
      defaultLanguage: updated['default_language']?.toString(),
      soundEnabled: updated['sound_enabled'] == true,
      notificationsEnabled: updated['notifications_enabled'] == true,
      largeText: updated['large_text'] == true,
    );

    settingsNotifier.value = updated;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettingsController.loadFromDatabase();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AppSettingsController.settingsNotifier,
      builder: (context, settings, _) {
        final largeText = (settings['large_text'] as bool?) ?? false;
        final textScale = largeText ? 1.18 : 1.0;

        return MaterialApp(
          title: 'WonderKids App',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            scaffoldBackgroundColor: const Color(0xFFFBF9F3),
            fontFamily: 'Rubik',
          ),
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const WonderKidsWelcomeScreen(),
        );
      },
    );
  }
}