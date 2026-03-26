import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;
  final String verificationId;

  /// Called with (UserModel?, uid) — UserModel is null for new users
  final Function(dynamic userModel, String uid)? onVerified;

  const OtpScreen({
    super.key,
    required this.phoneNumber,
    required this.verificationId,
    this.onVerified,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen>
    with SingleTickerProviderStateMixin {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focuses = List.generate(6, (_) => FocusNode());
  late AnimationController _shakeCtrl;
  late Animation<double> _shake;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    // Set verificationId into auth state so notifier can use it
    Future.microtask(() {
      ref.read(authProvider.notifier).state = ref
          .read(authProvider)
          .copyWith(verificationId: widget.verificationId);
    });

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shake = Tween<double>(begin: 0, end: 12).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focuses) {
      f.dispose();
    }
    _shakeCtrl.dispose();
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _onDigitInput(int index, String value) {
    if (value.isNotEmpty && index < 5) {
      _focuses[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focuses[index - 1].requestFocus();
    }
    setState(() {});
  }

  Future<void> _verify() async {
    if (_otp.length < 6) return;
    setState(() => _isVerifying = true);

    final user = await ref.read(authProvider.notifier).verifyOtp(_otp);
    if (!mounted) return;
    setState(() => _isVerifying = false);

    final state = ref.read(authProvider);

    if (state.status == AuthStatus.error) {
      _shakeCtrl.forward(from: 0);
      showErrorSnack(context, state.error ?? 'Invalid OTP');
      for (final c in _controllers) {
        c.clear();
      }
      _focuses[0].requestFocus();
      return;
    }

    final uid = ref.read(authProvider).user?.id ?? '';
    // Invoke the callback with result
    widget.onVerified?.call(user, uid);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    final isLoading = state.status == AuthStatus.loading || _isVerifying;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Verify OTP',
          style: AppTextStyles.headlineMedium
              .copyWith(color: AppColors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              // Icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.shield_rounded,
                    color: AppColors.primary, size: 36),
              ),
              const SizedBox(height: 24),

              Text(
                'Enter Verification Code',
                style: AppTextStyles.headlineLarge
                    .copyWith(color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'We sent a 6-digit OTP to\n+91 ${widget.phoneNumber}',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // OTP digit boxes with shake on error
              AnimatedBuilder(
                animation: _shake,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                      _shake.value *
                          (_shakeCtrl.status == AnimationStatus.forward
                              ? 1
                              : -1),
                      0),
                  child: child,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (i) => _buildDigitBox(i)),
                ),
              ),
              const SizedBox(height: 36),

              AppButton(
                label: 'Verify & Continue',
                isLoading: isLoading,
                onPressed: (_otp.length == 6 && !isLoading) ? _verify : null,
                icon: Icons.check_circle_rounded,
              ),
              const SizedBox(height: 24),

              TextButton.icon(
                onPressed: isLoading
                    ? null
                    : () {
                        ref
                            .read(authProvider.notifier)
                            .sendOtp(widget.phoneNumber);
                        showSuccessSnack(context, 'New OTP sent');
                      },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Resend OTP'),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDigitBox(int index) {
    return Container(
      width: 46,
      height: 54,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _controls(index),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 8,
          ),
        ],
      ),
      child: Center(
        child: TextField(
          controller: _controllers[index],
          focusNode: _focuses[index],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppTextStyles.headlineLarge
              .copyWith(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            border: InputBorder.none,
            counterText: '',
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (v) => _onDigitInput(index, v),
        ),
      ),
    );
  }

  Color _controls(int index) {
    if (_focuses[index].hasFocus) return AppColors.primary;
    if (_controllers[index].text.isNotEmpty) return AppColors.primaryLight;
    return AppColors.border;
  }
}
