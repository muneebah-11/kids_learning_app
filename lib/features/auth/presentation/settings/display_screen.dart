import 'package:flutter/material.dart';
import '../../../../main.dart';

class DisplaySettingsController {
  DisplaySettingsController._();

  static const Color primaryContainer = Color(0xFF006689);
  static const Color onSurfaceVariant = Color(0xFF40484D);

  static Future<bool> setTextSize({
    required bool large,
    required bool currentLargeText,
    ValueChanged<bool>? onTextSizeChanged,
  }) async {
    if (currentLargeText == large) return currentLargeText;
    await AppSettingsController.updateSetting('large_text', large);
    onTextSizeChanged?.call(large);
    return large;
  }
}

class DisplayTextSizePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const DisplayTextSizePill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? DisplaySettingsController.primaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : DisplaySettingsController.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}