import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/otp_input_row.dart';
import '../../core/widgets/swasthya_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  bool _otpSent = false;
  String _otp = '';

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _sendOtp() {
    if (_phoneController.text.length == 10) {
      setState(() => _otpSent = true);
    }
  }

  void _verify() {
    if (_otp.length == 6) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              Text(
                _otpSent ? 'Enter OTP' : 'Sign In',
                style: AppTypography.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                _otpSent
                    ? 'We sent a 6-digit code to +91 ${_phoneController.text}'
                    : 'Enter your mobile number to continue',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.secondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              if (!_otpSent) ...[
                SwasthyaTextField(
                  controller: _phoneController,
                  hint: 'Mobile number',
                  keyboardType: TextInputType.phone,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('+91', style: TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'We\'ll send an OTP to verify your number',
                  style: AppTypography.labelSmall,
                ),
              ] else ...[
                OtpInputRow(
                  onCompleted: (code) => setState(() => _otp = code),
                  onChanged: (code) => setState(() => _otp = code),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => setState(() => _otpSent = false),
                  child: Text(
                    'Resend OTP',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              GradientButton(
                label: _otpSent ? 'Verify & Continue' : 'Send OTP',
                onPressed: _otpSent ? _verify : _sendOtp,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
