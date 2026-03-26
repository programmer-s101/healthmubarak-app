import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_text_field.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  final String? phone;
  final String? uid;

  const SignUpScreen({super.key, this.phone, this.uid});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.phone != null) _phoneCtrl.text = widget.phone!;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = widget.uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      // OTP not yet verified — send OTP first then come back
      await ref.read(authProvider.notifier).sendOtp(_phoneCtrl.text.trim());
      final s = ref.read(authProvider);
      if (!mounted) return;
      if (s.status == AuthStatus.otpSent) {
        context.push(AppRoutes.otp, extra: {
          'phone': _phoneCtrl.text.trim(),
          'verificationId': s.verificationId,
          'onVerified': (_, newUid) async {
            await _completeSignUp(newUid);
          },
        });
      }
      return;
    }
    await _completeSignUp(uid);
  }

  Future<void> _completeSignUp(String uid) async {
    setState(() => _isLoading = true);
    final user = await ref.read(authProvider.notifier).signUp(
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          uid: uid,
        );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (user != null) {
      showSuccessSnack(context, 'Account created! Welcome 🎉');
      context.go(AppRoutes.userItems);
    } else {
      showErrorSnack(context, 'Registration failed. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = _isLoading || authState.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Create Account',
          style: AppTextStyles.headlineMedium
              .copyWith(color: AppColors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Branding
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryLight, AppColors.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.person_rounded,
                        color: Colors.white, size: 36),
                  ),
                ),
                const SizedBox(height: 28),

                Text(
                  'Join HealthMubarak 🥗',
                  style: AppTextStyles.headlineLarge
                      .copyWith(color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Fill in your details to get started.',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),

                AppTextField(
                  controller: _nameCtrl,
                  label: 'Full Name',
                  hint: 'eg. Ahmed Khan',
                  prefixIcon: Icons.badge_rounded,
                  textInputAction: TextInputAction.next,
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter your full name'
                      : null,
                ),
                const SizedBox(height: 16),

                AppTextField(
                  controller: _phoneCtrl,
                  label: 'Mobile Number',
                  hint: '9XXXXXXXXX',
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_android_rounded,
                  maxLength: 10,
                  readOnly: widget.phone != null,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter mobile number';
                    if (v.length < 10) return 'Enter valid 10-digit number';
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                AppButton(
                  label: 'Register & Verify OTP',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _register,
                  icon: Icons.verified_user_rounded,
                ),

                const SizedBox(height: 20),

                Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: Text(
                      'Already have an account? Sign In',
                      style: AppTextStyles.labelLarge
                          .copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
