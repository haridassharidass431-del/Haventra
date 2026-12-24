import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import '../main_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onAuthenticated});
  final VoidCallback? onAuthenticated;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  void _login() {
    final repo = MockWeddingRepository();
    if (!repo.login(email: _email.text, password: _password.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account not found. Register first, then sign in.'),
        ),
      );
      return;
    }
    if (widget.onAuthenticated != null) {
      Navigator.of(context).pop();
      widget.onAuthenticated!.call();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 8,
                shadowColor: AppColors.primaryRed.withValues(alpha: 0.18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppColors.goldBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          AppConstants.logoAssetPath,
                          height: 72,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.favorite,
                                size: 64,
                                color: AppColors.primaryRed,
                              ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Welcome Back',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryRed,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Sign in to continue planning beautifully.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email or mobile',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _login(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showForgotPassword,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _login,
                          child: const Text('Login'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RegisterScreen(
                              onAuthenticated: widget.onAuthenticated,
                              popLoginOnSuccess: widget.onAuthenticated != null,
                            ),
                          ),
                        ),
                        child: const Text('Create account'),
                      ),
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

  void _showForgotPassword() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forgot password'),
        content: const Text(
          'Password reset requires a configured authentication backend.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.onAuthenticated,
    this.popLoginOnSuccess = false,
  });
  final VoidCallback? onAuthenticated;
  final bool popLoginOnSuccess;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _username = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController(),
      _mobile = TextEditingController(),
      _businessName = TextEditingController(),
      _businessAddress = TextEditingController(),
      _district = TextEditingController(),
      _town = TextEditingController(),
      _businessContact = TextEditingController();
  String _role = 'Customer';
  String _countryCode = '+91';
  String _businessCategory = 'Wedding Halls';
  bool _privacyAccepted = false;
  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _username,
      _password,
      _confirm,
      _mobile,
      _businessName,
      _businessAddress,
      _district,
      _town,
      _businessContact,
    ]) {
      c.dispose();
    }
    super.dispose();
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 8,
                shadowColor: AppColors.primaryRed.withValues(alpha: 0.18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppColors.goldBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Create Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryRed,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Join Haventra to plan your wedding.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _field(_name, 'Full name'),
                        _field(
                          _email,
                          'Email',
                          type: TextInputType.emailAddress,
                        ),
                        _field(_username, 'Username'),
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
                                onChanged: (value) => setState(
                                  () => _countryCode = value ?? '+91',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _field(
                                _mobile,
                                'Mobile number',
                                type: TextInputType.phone,
                              ),
                            ),
                          ],
                        ),
                        _field(_password, 'Password', obscure: true),
                        _field(_confirm, 'Confirm Password', obscure: true),
                        const SizedBox(height: 4),
                        const Text(
                          'Select Role',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'Customer',
                              label: Text('Customer'),
                              icon: Icon(Icons.favorite_outline),
                            ),
                            ButtonSegment(
                              value: 'Wedding Vendor',
                              label: Text('Vendor'),
                              icon: Icon(Icons.storefront_outlined),
                            ),
                          ],
                          selected: {_role},
                          onSelectionChanged: (selection) =>
                              setState(() => _role = selection.first),
                        ),
                        if (_role == 'Wedding Vendor') ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Vendor business and KYC information',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          _field(_businessName, 'Business name'),
                          DropdownButtonFormField<String>(
                            initialValue: _businessCategory,
                            decoration: const InputDecoration(
                              labelText: 'Business category',
                            ),
                            items: AppConstants.serviceCategories
                                .map(
                                  (category) => DropdownMenuItem(
                                    value: category,
                                    child: Text(category),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) => setState(
                              () => _businessCategory =
                                  value ?? _businessCategory,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _field(_businessAddress, 'Business address'),
                          _field(_district, 'District'),
                          _field(_town, 'Town'),
                          _field(
                            _businessContact,
                            'Business contact number',
                            type: TextInputType.phone,
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _privacyAccepted,
                            onChanged: (value) => setState(
                              () => _privacyAccepted = value ?? false,
                            ),
                            title: const Text(
                              'I accept the vendor KYC privacy notice. '
                              'Identity documents are used only for an approved '
                              'verification process and are not collected here.',
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _createAccount,
                            child: const Text('Create Account'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _field(
    TextEditingController c,
    String label, {
    bool obscure = false,
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: c,
      obscureText: obscure,
      keyboardType: type,
      decoration: InputDecoration(labelText: label),
      validator: (v) {
        if ((v ?? '').trim().isEmpty) {
          return 'Enter $label';
        }
        if (label.contains('Email') && !(v ?? '').contains('@')) {
          return 'Enter a valid email';
        }
        if (label == 'Password' && (v?.length ?? 0) < 6) {
          return 'Use at least 6 characters';
        }
        if (label == 'Confirm Password' && v != _password.text) {
          return 'Passwords do not match';
        }
        if ((label == 'Mobile number' || label == 'Business contact number') &&
            !RegExp(r'^[0-9]{10}$').hasMatch(v?.trim() ?? '')) {
          return 'Enter a 10-digit mobile number';
        }
        return null;
      },
    ),
  );

  void _createAccount() {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_role == 'Wedding Vendor' && !_privacyAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Accept the vendor KYC privacy notice to continue.'),
        ),
      );
      return;
    }
    final repository = MockWeddingRepository();
    final ok = repository.registerAccount(
      name: _name.text,
      email: _email.text,
      username: _username.text,
      password: _password.text,
      role: _role,
      countryCode: _countryCode,
      phoneNumber: _mobile.text,
    );
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An account with this email already exists.'),
        ),
      );
      return;
    }
    if (_role == 'Wedding Vendor' || widget.onAuthenticated != null) {
      repository.login(email: _email.text, password: _password.text);
    }
    if (_role == 'Wedding Vendor') {
      repository.submitVendorKycApplication(
        fullName: _name.text,
        mobileNumber: '$_countryCode${_mobile.text}',
        email: _email.text,
        businessName: _businessName.text,
        businessCategory: _businessCategory,
        businessAddress: _businessAddress.text,
        district: _district.text,
        town: _town.text,
        businessContactNumber: _businessContact.text,
        privacyAccepted: _privacyAccepted,
      );
    }
    if (widget.onAuthenticated != null) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      if (widget.popLoginOnSuccess && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      widget.onAuthenticated!.call();
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Account created. Vendor KYC application is pending admin review.',
        ),
      ),
    );
  }
}
