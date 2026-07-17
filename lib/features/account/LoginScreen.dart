// lib/features/account/LoginScreen.dart

import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/app_gradient_button.dart';
import 'package:astrologer_app/core/widgets/app_text_form_field.dart';
import 'package:astrologer_app/core/widgets/footer_widget_login.dart';
import 'package:astrologer_app/features/Settings/TermsAndConditions.dart';
import 'package:astrologer_app/features/account/ForgotPasswordScreen.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:astrologer_app/service/localStorageService.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/MainNavScreen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppTheme.divinMagenta,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _openTerms() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TermsAndConditionScreen()),
    );
  }

  void _openDpa() => _openTerms();

  Future<void> _login() async {
    if (_formKey.currentState?.validate() != true) return;

    setState(() => _loading = true);
    try {
      final response = await ApiService().login(
        _emailController.text,
        _passwordController.text,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          await LocalStorageService().saveLoginData(data);
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => MainNavScreen()),
            (route) => false,
          );
          return;
        } else {
          _showSnack(data['message']?.toString() ?? 'Login failed. Please check your credentials.');
        }
      } else {
        _showSnack('Login failed (${response.statusCode}). Please try again.');
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Something went wrong. Please check your connection.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.divinPurple,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Hero logo section ────────────────────────────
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
                    Positioned(
                      bottom: 10, left: -20,
                      child: Icon(Icons.auto_awesome_rounded, size: 100, color: Colors.white.withOpacity(0.05)),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: FigmaSize.h(220).clamp(96, 220),
                          width: FigmaSize.w(220).clamp(96, 220),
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
                          'Welcome Back',
                          style: TextStyle(
                            fontSize: FigmaSize.w(20).clamp(18, 24),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: FigmaSize.h(4)),
                        Text(
                          'Sign in to continue as an astrologer',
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

              // ── Form sheet ────────────────────────────────────
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  vertical: FigmaSize.h(32),
                  horizontal: FigmaSize.w(24),
                ),
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black26, blurRadius: 30, offset: Offset(0, -8)),
                  ],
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
                                'Login to your account',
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

                          SizedBox(height: FigmaSize.h(16)),

                          AppTextFormField(
                            controller: _passwordController,
                            hintText: "Password",
                            obscureText: true,
                            isPassword: true,
                            prefixIcon: Icon(Icons.lock_outline_rounded, color: AppTheme.divinPurple, size: 20),
                            validator: (value) {
                              if (value == null || value.length < 6) {
                                return "Minimum 6 characters";
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: FigmaSize.h(16)),
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ForgotPasswordScreen(),
                                  ),
                                );
                              },
                              child: Text(
                                "Forget Password?",
                                style: TextStyle(
                                  fontSize: FigmaSize.w(13).clamp(12, 15),
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.divinPurple,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: FigmaSize.h(20)),
                          SizedBox(
                            width: double.infinity,
                            height: FigmaSize.h(52).clamp(48, 58),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: _loading ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                                color: _loading ? Colors.grey.shade200 : null,
                                boxShadow: _loading
                                    ? null
                                    : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
                              ),
                              child: ElevatedButton(
                                onPressed: _loading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                child: _loading
                                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey))
                                    : Text('Login', style: TextStyle(fontSize: FigmaSize.w(16).clamp(14, 18), fontWeight: FontWeight.w800)),
                              ),
                            ),
                          ),
                          SizedBox(height: FigmaSize.h(28)),
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: TextStyle(fontSize: FigmaSize.w(11.5).clamp(10.5, 13), color: const Color(0xFF6C7278)),
                              children: [
                                const TextSpan(text: "By Login, you agree to the "),
                                TextSpan(
                                  text: "Terms of Service",
                                  style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.divinPurple),
                                  recognizer: TapGestureRecognizer()..onTap = _openTerms,
                                ),
                                const TextSpan(text: " and "),
                                TextSpan(
                                  text: "Data Processing Agreement",
                                  style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.divinPurple),
                                  recognizer: TapGestureRecognizer()..onTap = _openDpa,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const DarkStatsHeader(),
            ],
          ),
        ),
      ),
    );
  }
}