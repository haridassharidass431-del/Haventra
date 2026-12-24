import 'package:supabase_flutter/supabase_flutter.dart';

enum PhoneVerificationStatus { notVerified, otpPending, verified }

class PhoneVerificationChallenge {
  const PhoneVerificationChallenge({
    required this.challengeId,
    required this.expiresAt,
    required this.resendAt,
  });

  final String challengeId;
  final DateTime expiresAt;
  final DateTime resendAt;
}

class PhoneVerificationResult {
  const PhoneVerificationResult({
    required this.status,
    required this.verifiedPhoneNumber,
  });

  final PhoneVerificationStatus status;
  final String verifiedPhoneNumber;
}

class PhoneVerificationException implements Exception {
  const PhoneVerificationException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract interface class PhoneVerificationService {
  Future<PhoneVerificationChallenge> sendOtp({
    required String countryCode,
    required String phoneNumber,
  });

  Future<PhoneVerificationResult> verifyOtp({
    required String challengeId,
    required String otp,
  });

  Future<void> resendOtp({
    required String challengeId,
    required String countryCode,
    required String phoneNumber,
  });
}

class PhoneVerificationServiceProvider {
  PhoneVerificationServiceProvider._();

  static PhoneVerificationService _service =
      const UnconfiguredPhoneVerificationService();

  static PhoneVerificationService get current => _service;

  static void configure(PhoneVerificationService service) {
    _service = service;
  }

  static void configureSupabase(SupabaseClient client) {
    configure(SupabasePhoneVerificationService(client));
  }
}

class UnconfiguredPhoneVerificationService implements PhoneVerificationService {
  const UnconfiguredPhoneVerificationService();

  @override
  Future<PhoneVerificationChallenge> sendOtp({
    required String countryCode,
    required String phoneNumber,
  }) async {
    throw const PhoneVerificationException(
      'Phone authentication is not configured. Configure a trusted provider.',
    );
  }

  @override
  Future<PhoneVerificationResult> verifyOtp({
    required String challengeId,
    required String otp,
  }) async {
    throw const PhoneVerificationException(
      'Phone authentication is not configured. Configure a trusted provider.',
    );
  }

  @override
  Future<void> resendOtp({
    required String challengeId,
    required String countryCode,
    required String phoneNumber,
  }) async {
    throw const PhoneVerificationException(
      'Phone authentication is not configured. Configure a trusted provider.',
    );
  }
}

class SupabasePhoneVerificationService implements PhoneVerificationService {
  const SupabasePhoneVerificationService(this.client);

  final SupabaseClient client;

  @override
  Future<PhoneVerificationChallenge> sendOtp({
    required String countryCode,
    required String phoneNumber,
  }) async {
    final phone = _normalizePhone(countryCode, phoneNumber);
    try {
      await client.auth.signInWithOtp(phone: phone);
      return PhoneVerificationChallenge(
        challengeId: phone,
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
        resendAt: DateTime.now().add(const Duration(seconds: 60)),
      );
    } on AuthException catch (error) {
      throw PhoneVerificationException(_authError(error));
    } catch (_) {
      throw const PhoneVerificationException(
        'Network error. Check your connection and try again.',
      );
    }
  }

  @override
  Future<PhoneVerificationResult> verifyOtp({
    required String challengeId,
    required String otp,
  }) async {
    try {
      final response = await client.auth.verifyOTP(
        phone: challengeId,
        token: otp,
        type: OtpType.sms,
      );
      final verifiedPhone = response.user?.phone ?? challengeId;
      return PhoneVerificationResult(
        status: PhoneVerificationStatus.verified,
        verifiedPhoneNumber: verifiedPhone,
      );
    } on AuthException catch (error) {
      throw PhoneVerificationException(_authError(error));
    } catch (_) {
      throw const PhoneVerificationException(
        'Network error. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> resendOtp({
    required String challengeId,
    required String countryCode,
    required String phoneNumber,
  }) async {
    final phone = challengeId.isNotEmpty
        ? challengeId
        : _normalizePhone(countryCode, phoneNumber);
    try {
      await client.auth.signInWithOtp(phone: phone);
    } on AuthException catch (error) {
      throw PhoneVerificationException(_authError(error));
    } catch (_) {
      throw const PhoneVerificationException(
        'Network error. Check your connection and try again.',
      );
    }
  }

  String _normalizePhone(String countryCode, String phoneNumber) {
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    final code = countryCode.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith(code)) return '+$digits';
    return '+$code$digits';
  }

  String _authError(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('expired')) {
      return 'OTP expired. Request a new code.';
    }
    if (message.contains('invalid') ||
        message.contains('token') ||
        message.contains('otp')) {
      return 'Invalid OTP. Please try again.';
    }
    if (message.contains('rate') ||
        message.contains('too many') ||
        message.contains('limit')) {
      return 'Too many attempts. Please wait before trying again.';
    }
    return 'Unable to verify the phone. Please try again.';
  }
}
