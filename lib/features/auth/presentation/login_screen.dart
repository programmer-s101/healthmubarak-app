import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_text_field.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final AnimationController _aCtrl;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _aCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
        .animate(CurvedAnimation(parent: _aCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _aCtrl, curve: Curves.easeIn);
    _aCtrl.forward();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _aCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    final phone = _phoneCtrl.text.trim();
    await ref.read(authProvider.notifier).sendOtp(phone);
    final state = ref.read(authProvider);
    if (!mounted) return;
    if (state.status == AuthStatus.otpSent) {
      context.push(AppRoutes.otp, extra: {
        'phone': phone,
        'verificationId': state.verificationId,
        'onVerified': (userModel, uid) async {
          if (userModel != null) {
            // Existing user — redirect to role home
            _redirectByRole(userModel.role);
          } else {
            // New user — go to sign up
            context.push(AppRoutes.signup, extra: {'phone': phone, 'uid': uid});
          }
        },
      });
    } else if (state.status == AuthStatus.error) {
      showErrorSnack(context, state.error ?? 'Failed to send OTP');
    }
  }

  void _redirectByRole(String role) {
    switch (role) {
      case 'admin':
        context.go(AppRoutes.adminUsers);
        break;
      case 'delivery':
        context.go(AppRoutes.deliverySubs);
        break;
      default:
        context.go(AppRoutes.userItems);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    final isLoading = state.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),

                    // Header illustration / branding
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(
                          Icons.local_dining_rounded,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    Text(
                      'Welcome Back 👋',
                      style: AppTextStyles.displayMedium
                          .copyWith(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your registered mobile number to continue.',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 36),

                    // Phone field
                    AppTextField(
                      controller: _phoneCtrl,
                      label: 'Mobile Number',
                      hint: '9XXXXXXXXX',
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone_android_rounded,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      validator: (v) {
                        if (v == null || v.isEmpty)
                          return 'Enter mobile number';
                        if (v.length < 10) return 'Enter valid 10-digit number';
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 28),

                    AppButton(
                      label: 'Send OTP',
                      isLoading: isLoading,
                      onPressed: isLoading ? null : _sendOtp,
                      icon: Icons.send_rounded,
                    ),
                    const SizedBox(height: 24),

                    // Divider
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "New user?",
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 20),

                    AppButton(
                      label: 'Create Account',
                      isOutlined: true,
                      onPressed: () => context.push(AppRoutes.signup),
                      icon: Icons.person_add_rounded,
                    ),

                    const SizedBox(height: 32),
                    Center(
                      child: Text(
                        '🔒 Secured with Firebase OTP Authentication',
                        style: AppTextStyles.caption
                            .copyWith(color: AppColors.textHint),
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
