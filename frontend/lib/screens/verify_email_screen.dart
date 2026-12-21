import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';
import 'register_business_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.isBusinessSignup = false,
  });

  final String email;

  /// Sends new business accounts to organization setup after verification.
  final bool isBusinessSignup;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _verifying = false;
  bool _resending = false;
  String? _error;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsLeft = _secondsLeft > 0 ? _secondsLeft - 1 : 0;
      });
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    if (_verifying || _resending) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _verifying = true;
    });
    try {
      final user = await context.read<AuthProvider>().verifyEmail(
        email: widget.email,
        code: _codeController.text.trim(),
      );
      if (!mounted) return;
      if (widget.isBusinessSignup && user.organization == null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const RegisterBusinessScreen(isOnboarding: true),
          ),
        );
        return;
      }
      // AuthGate beneath already shows the user's home; clear pushed routes.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _resend() async {
    if (_resending || _verifying || _secondsLeft > 0) return;
    setState(() {
      _error = null;
      _resending = true;
    });
    try {
      await context.read<AuthProvider>().resendOtp(email: widget.email);
      if (!mounted) return;
      setState(() {
        _resending = false;
        _secondsLeft = 60;
      });
      _startCountdown();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Verification code resent.')),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final timerActive = _secondsLeft > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Verify email')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Icon(
                          Icons.mark_email_read_outlined,
                          size: 28,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Verify your email', style: textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Enter the 6-digit code we sent to',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(widget.email, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.lg),
                    if (_error != null) ...[
                      ErrorBanner(message: _error!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    Text(
                      'Verification code',
                      style: textTheme.titleMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _codeController,
                      enabled: !_verifying,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onFieldSubmitted: (_) => _verify(),
                      decoration: const InputDecoration(
                        hintText: '123456',
                        counterText: '',
                        prefixIcon: Icon(Icons.password_outlined),
                      ),
                      validator: (value) {
                        final code = value?.trim() ?? '';
                        if (code.isEmpty) {
                          return 'Verification code is required';
                        }
                        if (code.length != 6) {
                          return 'Enter the 6-digit code';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: _verifying || _resending ? null : _verify,
                      child: _verifying
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Text('Verifying…'),
                              ],
                            )
                          : const Text('Verify & Continue'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: timerActive || _resending || _verifying
                          ? null
                          : _resend,
                      child: Text(
                        _resending
                            ? 'Sending code…'
                            : timerActive
                            ? 'Resend code in ${_secondsLeft}s'
                            : 'Resend code',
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
  }
}
