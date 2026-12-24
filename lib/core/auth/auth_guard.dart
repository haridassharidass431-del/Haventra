import 'package:flutter/material.dart';
import '../../data/repositories/mock_wedding_repository.dart';
import '../../data/services/phone_verification_service.dart';
import '../../ui/screens/auth/login_screen.dart';
import '../../ui/screens/auth/phone_verification_screen.dart';

class AuthGuard {
  const AuthGuard._();

  static Future<void> requireCustomerAccess(
    BuildContext context, {
    required VoidCallback onAuthorized,
  }) async {
    final repository = MockWeddingRepository();
    if (!repository.isAuthenticated) {
      final shouldSignIn = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Sign in to continue'),
          content: const Text(
            'Create an account or sign in to complete this protected action.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Login'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RegisterScreen(
                      onAuthenticated: () =>
                          _continueAfterAuthentication(context, onAuthorized),
                    ),
                  ),
                );
              },
              child: const Text('Create account'),
            ),
          ],
        ),
      );
      if (shouldSignIn != true || !context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            onAuthenticated: () =>
                _continueAfterAuthentication(context, onAuthorized),
          ),
        ),
      );
      return;
    }
    _continueAfterAuthentication(context, onAuthorized);
  }

  static void _continueAfterAuthentication(
    BuildContext context,
    VoidCallback onAuthorized,
  ) {
    final repository = MockWeddingRepository();
    if (!repository.isAuthenticated) return;
    if (!repository.isCustomerPhoneVerified) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PhoneVerificationScreen(
            countryCode: repository.customerCountryCode,
            phoneNumber: repository.customerPhoneNumber,
            phoneVerificationService: PhoneVerificationServiceProvider.current,
            onVerified: onAuthorized,
          ),
        ),
      );
      return;
    }
    onAuthorized();
  }
}
