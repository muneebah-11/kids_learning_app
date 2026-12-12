import 'package:flutter/material.dart';
import '../../../../core/database/database_helper.dart';

class SessionController {
  SessionController._();

  static const Color cardLowest = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFBF9F3);
  static const Color surfaceContainer = Color(0xFFF0EEE8);
  static const Color surfaceVariant = Color(0xFFE4E2DD);
  static const Color primaryContainer = Color(0xFF006689);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  static const Color onSurface = Color(0xFF1B1C19);
  static const Color onSurfaceVariant = Color(0xFF40484D);

  static Future<void> openLogoutConfirmModal({
    required BuildContext context,
    required bool isUrdu,
    required String? currentUserEmail,
    required String? currentUserPassword,
    Future<bool> Function(String email, String password)? onVerifyCredentials,
    VoidCallback? onLogoutSuccess,
    ValueChanged<String>? onToast,
  }) async {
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
                  errorText = isUrdu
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
                  (currentUserEmail ?? '').trim().toLowerCase();

              if (expectedEmail.isNotEmpty && inputEmail != expectedEmail) {
                isValid = false;
              } else {
                final dbVerified = await DatabaseHelper.instance
                    .verifyParentCredentials(inputEmail, inputPass);
                if (dbVerified) {
                  isValid = true;
                } else if (onVerifyCredentials != null) {
                  isValid = await onVerifyCredentials(inputEmail, inputPass);
                } else if (currentUserPassword != null &&
                    currentUserPassword.isNotEmpty) {
                  isValid = inputPass == currentUserPassword;
                }
              }

              if (!ctx.mounted) return;
              if (!isValid) {
                setModalState(() {
                  isVerifying = false;
                  errorText = isUrdu
                      ? 'ای میل یا پاسورڈ موجودہ اکاؤنٹ سے مطابقت نہیں رکھتا۔'
                      : 'Email or password does not match the logged-in account.';
                });
                return;
              }

              Navigator.pop(ctx);
              if (onLogoutSuccess != null) {
                onLogoutSuccess();
              } else {
                onToast?.call(
                  isUrdu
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
                      color: cardLowest,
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
                                  isUrdu ? 'لاگ آؤٹ کی تصدیق' : 'Confirm Logout',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: onErrorContainer,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => Navigator.pop(ctx),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close,
                                        color: onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isUrdu
                                  ? 'لاگ ان کے لیے استعمال ہونے والی درست ای میل اور پاسورڈ درج کریں۔'
                                  : 'Enter the exact email and password used to log in.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isUrdu ? 'اکاؤنٹ ای میل' : 'Account Email',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: isUrdu
                                    ? 'لاگ ان ای میل درج کریں'
                                    : 'Enter logged-in email',
                                filled: true,
                                fillColor: surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: primaryContainer, width: 2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              isUrdu ? 'پاسورڈ' : 'Password',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: passCtrl,
                              obscureText: true,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: isUrdu
                                    ? 'اکاؤنٹ پاسورڈ درج کریں'
                                    : 'Enter account password',
                                filled: true,
                                fillColor: surface,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: surfaceVariant, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                      color: primaryContainer, width: 2),
                                ),
                              ),
                            ),
                            if (errorText != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  errorText!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: errorContainer,
                                foregroundColor: onErrorContainer,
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
                                    ? (isUrdu
                                        ? 'تصدیق ہو رہی ہے...'
                                        : 'Verifying...')
                                    : (isUrdu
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
}