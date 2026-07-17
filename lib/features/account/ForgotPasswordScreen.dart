// lib/features/account/ForgotPasswordScreen.dart

import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/app_text_form_field.dart';
import 'package:astrologer_app/core/widgets/footer_widget_login.dart';
import 'package:astrologer_app/features/account/ForgotVerificationndPasswordChangeScreen.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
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

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient().post(
        'astrologer_api/forgot_password_otp',
        {'email': _emailController.text.trim()},
        isAuthRequired: false,
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (data['result'] == true) {
        final String otp = data['otp'].toString();

        _showSnack('OTP sent successfully', success: true);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangePasswordScreen(
              email: _emailController.text.trim(),
              otp: otp,
            ),
          ),
        );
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
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: FigmaSize.w(20).clamp(18, 24),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: FigmaSize.h(4)),
                      Text(
                        "Enter your email and we'll send you an OTP",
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
                                  'Enter Email',
                                  style: TextStyle(
                                    fontSize: FigmaSize.w(15).clamp(14, 17),
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: FigmaSize.h(20)),

                            AppTextFormField(
                              controller: _emailController,
                              hintText: "Email",
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icon(Icons.email_outlined, color: AppTheme.divinPurple, size: 20),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Email is required";
                                }
                                return null;
                              },
                            ),

                            SizedBox(height: FigmaSize.h(24)),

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
                                  onPressed: _isLoading ? null : _sendOtp,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey))
                                      : Text('Send OTP', style: TextStyle(fontSize: FigmaSize.w(16).clamp(14, 18), fontWeight: FontWeight.w800)),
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