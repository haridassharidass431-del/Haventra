import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import '../../../data/services/phone_verification_service.dart';

class PhoneVerificationScreen extends StatefulWidget {
  const PhoneVerificationScreen({
    super.key,
    required this.countryCode,
    required this.phoneNumber,
    this.phoneVerificationService =
        const UnconfiguredPhoneVerificationService(),
    this.onVerified,
  });

  final String countryCode;
  final String phoneNumber;
  final PhoneVerificationService phoneVerificationService;
  final VoidCallback? onVerified;

  @override
  State<PhoneVerificationScreen> createState() =>
      _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends State<PhoneVerificationScreen> {
  final _otp = TextEditingController();
  late final TextEditingController _phoneController;
  Timer? _timer;
  PhoneVerificationChallenge? _challenge;
  String? _error;
  bool _isSending = false;
  bool _isVerifying = false;
  int _resendCount = 0;
  int _secondsRemaining = 0;
  int _resendSecondsRemaining = 0;
  String _countryCode = '+91';

  @override
  void initState() {
    super.initState();
    _countryCode = widget.countryCode;
    _phoneController = TextEditingController(text: widget.phoneNumber);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp({bool resend = false}) async {
    if (_resendCount >= 3 && resend) {
      setState(() => _error = 'Resend limit reached. Please try again later.');
      return;
    }
    final phoneNumber = _phoneController.text.trim();
    if (!RegExp(r'^[0-9]{10}$').hasMatch(phoneNumber)) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final challenge = resend
          ? await _resend()
          : await widget.phoneVerificationService.sendOtp(
              countryCode: _countryCode,
              phoneNumber: phoneNumber,
            );
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        _resendCount = resend ? _resendCount + 1 : _resendCount;
        _secondsRemaining = challenge.expiresAt
            .difference(DateTime.now())
            .inSeconds
            .clamp(0, 600);
        _resendSecondsRemaining = challenge.resendAt
            .difference(DateTime.now())
            .inSeconds
            .clamp(0, 60);
      });
      MockWeddingRepository().markPhoneOtpPending();
      _startTimer();
    } on PhoneVerificationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Network error. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<PhoneVerificationChallenge> _resend() async {
    final challenge = _challenge;
    if (challenge == null) {
      throw const PhoneVerificationException(
        'Request a new OTP before resending.',
      );
    }
    await widget.phoneVerificationService.resendOtp(
      challengeId: challenge.challengeId,
      countryCode: _countryCode,
      phoneNumber: _phoneController.text.trim(),
    );
    return PhoneVerificationChallenge(
      challengeId: challenge.challengeId,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      resendAt: DateTime.now().add(const Duration(seconds: 60)),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final challenge = _challenge;
      if (challenge == null) return;
      final remaining = challenge.expiresAt
          .difference(DateTime.now())
          .inSeconds;
      final resendRemaining = challenge.resendAt
          .difference(DateTime.now())
          .inSeconds;
      setState(() {
        _secondsRemaining = remaining.clamp(0, 600);
        _resendSecondsRemaining = resendRemaining.clamp(0, 60);
      });
      if (remaining <= 0) {
        _timer?.cancel();
        setState(() => _error = 'OTP expired. Request a new code.');
      }
    });
  }

  Future<void> _verify() async {
    final challenge = _challenge;
    final otp = _otp.text.trim();
    if (challenge == null) {
      setState(() => _error = 'Send an OTP first.');
      return;
    }
    if (otp.length != 6) {
      setState(() => _error = 'Enter the OTP received on your phone.');
      return;
    }
    setState(() {
      _isVerifying = true;
      _error = null;
    });
    try {
      final result = await widget.phoneVerificationService.verifyOtp(
        challengeId: challenge.challengeId,
        otp: otp,
      );
      if (!mounted) return;
      if (result.status != PhoneVerificationStatus.verified) {
        setState(() => _error = 'Invalid OTP. Please try again.');
        return;
      }
      MockWeddingRepository().applyPhoneVerification(result);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onVerified?.call();
    } on PhoneVerificationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Network error. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.ivoryBackground, AppColors.warmCream],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                shape: RoundedRoundedBorder(),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.phone_android_outlined,
                        size: 44,
                        color: AppColors.primaryRed,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Verify mobile number',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryRed,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'A secure OTP will be sent to your mobile number.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 96,
                            child: DropdownButtonFormField<String>(
                              initialValue: _countryCode,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Code',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: '+91',
                                  child: Text('+91'),
                                ),
                                DropdownMenuItem(
                                  value: '+1',
                                  child: Text('+1'),
                                ),
                                DropdownMenuItem(
                                  value: '+44',
                                  child: Text('+44'),
                                ),
                                DropdownMenuItem(
                                  value: '+971',
                                  child: Text('+971'),
                                ),
                              ],
                              onChanged: _challenge == null
                                  ? (value) => setState(
                                      () => _countryCode = value ?? '+91',
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              enabled: _challenge == null,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Mobile number',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_challenge == null)
                        ElevatedButton(
                          onPressed: _isSending ? null : () => _sendOtp(),
                          child: _isSending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Send OTP'),
                        )
                      else ...[
                        TextField(
                          controller: _otp,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _verify(),
                          decoration: const InputDecoration(
                            labelText: 'OTP',
                            prefixIcon: Icon(Icons.password_outlined),
                          ),
                          maxLength: 6,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _secondsRemaining > 0
                              ? 'OTP expires in ${_secondsRemaining}s'
                              : 'OTP expired',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _isVerifying ? null : _verify,
                          child: _isVerifying
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Verify OTP'),
                        ),
                        TextButton(
                          onPressed:
                              _isSending ||
                                  _resendSecondsRemaining > 0 ||
                                  _resendCount >= 3
                              ? null
                              : () => _sendOtp(resend: true),
                          child: Text(
                            _resendCount >= 3
                                ? 'Resend limit reached'
                                : _resendSecondsRemaining > 0
                                ? 'Resend in ${_resendSecondsRemaining}s'
                                : 'Resend OTP',
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RoundedRoundedBorder extends RoundedRectangleBorder {
  RoundedRoundedBorder()
    : super(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.goldBorder),
      );
}
