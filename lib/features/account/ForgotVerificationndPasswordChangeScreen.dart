// lib/features/account/ForgotVerificationndPasswordChangeScreen.dart

import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/app_gradient_button.dart';
import 'package:astrologer_app/core/widgets/app_text_form_field.dart';
import 'package:astrologer_app/core/widgets/footer_widget_login.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';

class ChangePasswordScreen extends StatefulWidget {
  final String email;
  final String otp;

  const ChangePasswordScreen({
    super.key,
    required this.email,
    required this.otp,
  });

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isOtpVerified = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? const Color(0xFF2E9E5B) : AppTheme.divinMagenta,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ── Step 1: Verify OTP locally ────────────────────────────────────────────
  void _verifyOtp() {
    if (!_formKey.currentState!.validate()) return;

    final enteredOtp = _otpController.text.trim();

    if (enteredOtp != widget.otp) {
      _showSnack('Incorrect OTP. Please check and try again.');
      return;
    }

    setState(() => _isOtpVerified = true);
  }

  // ── Step 2: Change password via API ──────────────────────────────────────
  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient().post(
        'astrologer_api/verify_otp_change_password',
        {
          'email': widget.email,
          'otp': widget.otp,
          'new_password': _newPasswordController.text.trim(),
        },
        isAuthRequired: false,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (data['result'] == true) {
        _showSnack('Password changed successfully! Please login.', success: true);
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        _showSnack(data['message'] ?? 'Something went wrong');
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.divinPurple,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            /// LOGO SECTION
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: FigmaSize.h(24)),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [AppTheme.divinPurple, Color(0xFF3D1548)],
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: -30, right: -30,
                    child: Icon(Icons.auto_awesome_rounded, size: 160, color: Colors.white.withOpacity(0.06)),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: FigmaSize.h(120).clamp(96, 150),
                        width: FigmaSize.w(120).clamp(96, 150),
                        padding: EdgeInsets.all(FigmaSize.w(14)),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(FigmaSize.w(28)),
                          boxShadow: [
                            BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 30, spreadRadius: 2, offset: const Offset(0, 10)),
                            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 8)),
                          ],
                        ),
                        child: Image.asset(
                          "assets/images/logo1.png",
                          fit: BoxFit.contain,
                        ),
                      ),
                      SizedBox(height: FigmaSize.h(16)),
                      Text(
                        _isOtpVerified ? 'Set New Password' : 'Verify OTP',
                        style: TextStyle(
                          fontSize: FigmaSize.w(20).clamp(18, 24),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: FigmaSize.h(4)),
                      Text(
                        _isOtpVerified
                            ? 'Choose a new password for your account'
                            : 'Enter the OTP sent to ${widget.email}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: FigmaSize.w(12.5).clamp(11, 14),
                          color: Colors.white.withOpacity(0.75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            /// FORM SECTION — fills remaining space, footer stays pinned below
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.black26, blurRadius: 30, offset: Offset(0, -8)),
                  ],
                ),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    vertical: FigmaSize.h(32),
                    horizontal: FigmaSize.w(24),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 4, height: 16,
                                  decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
                                ),
                                SizedBox(width: FigmaSize.w(8)),
                                Text(
                                  _isOtpVerified ? 'New Password' : 'Enter OTP',
                                  style: TextStyle(
                                    fontSize: FigmaSize.w(15).clamp(14, 17),
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: FigmaSize.h(20)),

                            /// OTP FIELD (ONLY BEFORE VERIFIED)
                            if (!_isOtpVerified)
                              AppTextFormField(
                                controller: _otpController,
                                hintText: "Enter OTP",
                                keyboardType: TextInputType.number,
                                prefixIcon: Icon(Icons.sms_outlined, color: AppTheme.divinPurple, size: 20),
                                validator: (value) =>
                                    value!.length < 4 ? "Invalid OTP" : null,
                              ),

                            /// PASSWORD FIELDS (AFTER OTP VERIFIED)
                            if (_isOtpVerified) ...[
                              AppTextFormField(
                                controller: _newPasswordController,
                                hintText: "New Password",
                                isPassword: true,
                                prefixIcon: Icon(Icons.lock_outline_rounded, color: AppTheme.divinPurple, size: 20),
                                validator: (value) =>
                                    value!.length < 6 ? "Min 6 characters" : null,
                              ),
                              SizedBox(height: FigmaSize.h(16)),
                              AppTextFormField(
                                controller: _confirmPasswordController,
                                hintText: "Confirm Password",
                                isPassword: true,
                                prefixIcon: Icon(Icons.lock_outline_rounded, color: AppTheme.divinPurple, size: 20),
                                validator: (value) =>
                                    value != _newPasswordController.text
                                        ? "Passwords do not match"
                                        : null,
                              ),
                            ],

                            SizedBox(height: FigmaSize.h(24)),

                            /// ACTION BUTTON
                            SizedBox(
                              width: double.infinity,
                              height: FigmaSize.h(52).clamp(48, 58),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: _isLoading ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                                  color: _isLoading ? Colors.grey.shade200 : null,
                                  boxShadow: _isLoading
                                      ? null
                                      : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
                                ),
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : (_isOtpVerified ? _changePassword : _verifyOtp),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey))
                                      : Text(
                                          _isOtpVerified ? "Change Password" : "Verify OTP",
                                          style: TextStyle(fontSize: FigmaSize.w(16).clamp(14, 18), fontWeight: FontWeight.w800),
                                        ),
                                ),
                              ),
                            ),

                            SizedBox(height: FigmaSize.h(32)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            /// FOOTER STATS — pinned at absolute bottom of screen
            const DarkStatsHeader(),
          ],
        ),
      ),
    );
  }
}