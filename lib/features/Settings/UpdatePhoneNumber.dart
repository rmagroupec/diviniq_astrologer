// lib/features/Settings/UpdatePhoneNumber.dart

import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Updatephonenumber extends StatefulWidget {
  const Updatephonenumber({super.key});

  @override
  State<Updatephonenumber> createState() => _UpdatephonenumberState();
}

class _UpdatephonenumberState extends State<Updatephonenumber> {
  final _registeredCtrl = TextEditingController();
  final _primaryCtrl    = TextEditingController();
  final _secondaryCtrl  = TextEditingController();

  final _sending = <String, bool>{
    'registered': false,
    'primary'   : false,
    'secondary' : false,
  };

  final _verified = <String, bool>{
    'registered': false,
    'primary'   : false,
    'secondary' : false,
  };

  @override
  void dispose() {
    _registeredCtrl.dispose();
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp(String fieldKey, TextEditingController ctrl) async {
    final number = ctrl.text.trim();

    if (number.isEmpty) {
      _showSnack('Please enter a phone number', error: true);
      return;
    }
    if (number.length != 10 || !RegExp(r'^\d{10}$').hasMatch(number)) {
      _showSnack('Enter a valid 10-digit number', error: true);
      return;
    }

    setState(() => _sending[fieldKey] = true);

    try {
      final res  = await ApiService().UpdatePhoneNumberFunc({'number': number});
      final body = jsonDecode(res.body) as Map<String, dynamic>;

      if (!mounted) return;
      setState(() => _sending[fieldKey] = false);

      if (body['result'] == true) {
        _showOtpSheet(number: number, fieldKey: fieldKey, ctrl: ctrl);
      } else {
        _showSnack(body['message']?.toString() ?? 'Failed to send OTP', error: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending[fieldKey] = false);
      _showSnack('Network error. Please try again.', error: true);
    }
  }

  void _showOtpSheet({
    required String             number,
    required String             fieldKey,
    required TextEditingController ctrl,
  }) {
    final otpCtrl = TextEditingController();

    showModalBottomSheet(
      context           : context,
      isScrollControlled: true,
      backgroundColor   : Colors.transparent,
      builder: (_) => _OtpSheet(
        number  : number,
        otpCtrl : otpCtrl,
        onVerify: (otp) async {
          final res  = await ApiService().UpdatePhoneNumberFunc({'number': number, 'otp': otp});
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          return body;
        },
        onResend: () async {
          final res  = await ApiService().UpdatePhoneNumberFunc({'number': number});
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          return body['result'] == true;
        },
        onSuccess: () {
          setState(() {
            ctrl.text = number;
            _verified[fieldKey] = true;
          });
          _showSnack('✅ Phone number updated successfully!');
        },
        onError: (msg) => _showSnack(msg, error: true),
      ),
    );
  }

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content        : Text(msg),
        backgroundColor: error ? AppTheme.divinMagenta : const Color(0xFF2E9E5B),
        behavior       : SnackBarBehavior.floating,
        duration       : const Duration(seconds: 3),
        shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: c.bg,
        body: CustomScrollView(
          slivers: [
            // ── Collapsing gradient hero ─────────────────────────
            SliverAppBar(
              pinned: true,
              elevation: 0,
              backgroundColor: AppTheme.divinPurple,
              foregroundColor: Colors.white,
              expandedHeight: 160,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                title: const Text('Phone Numbers', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -16, top: 24,
                        child: Icon(Icons.contact_phone_rounded, size: 120, color: Colors.white.withOpacity(0.08)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 50, 20, 60),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                                boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                              ),
                              child: const Icon(Icons.phone_iphone_rounded, color: Colors.white, size: 18),
                            ),
                            const SizedBox(height: 10),
                            const Text('Manage Your Numbers', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text('Keep your contact details up to date', style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(FigmaSize.w(20), FigmaSize.h(18), FigmaSize.w(20), FigmaSize.h(30)),
              sliver: SliverList(
                delegate: SliverChildListDelegate([

                  // Info banner
                  Container(
                    padding   : const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: [AppTheme.divinGolden.withOpacity(0.14), AppTheme.divinPurple.withOpacity(0.12)],
                      ),
                      border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_rounded, size: 16, color: AppTheme.divinPurple),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Registered number is only for logging into the app. '
                            'You will receive calls and chat alerts on your '
                            'primary and secondary number only.',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.text, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: FigmaSize.h(24)),

                  _PhoneField(
                    label     : 'Registered Phone Number',
                    icon      : Icons.badge_rounded,
                    controller: _registeredCtrl,
                    sending   : _sending['registered']!,
                    verified  : _verified['registered']!,
                    c         : c,
                    onVerify  : () => _sendOtp('registered', _registeredCtrl),
                  ),

                  SizedBox(height: FigmaSize.h(16)),

                  _PhoneField(
                    label     : 'Primary Phone Number',
                    icon      : Icons.phone_rounded,
                    controller: _primaryCtrl,
                    sending   : _sending['primary']!,
                    verified  : _verified['primary']!,
                    c         : c,
                    onVerify  : () => _sendOtp('primary', _primaryCtrl),
                  ),

                  SizedBox(height: FigmaSize.h(16)),

                  _PhoneField(
                    label     : 'Secondary Phone Number',
                    icon      : Icons.phone_forwarded_rounded,
                    controller: _secondaryCtrl,
                    sending   : _sending['secondary']!,
                    verified  : _verified['secondary']!,
                    c         : c,
                    onVerify  : () => _sendOtp('secondary', _secondaryCtrl),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Phone field card — elevated, icon badge, verified checkmark
// ─────────────────────────────────────────────────────────────────────────────
class _PhoneField extends StatelessWidget {
  final String                label;
  final IconData               icon;
  final TextEditingController controller;
  final bool                  sending;
  final bool                  verified;
  final AppColors             c;
  final VoidCallback          onVerify;

  const _PhoneField({
    required this.label,
    required this.icon,
    required this.controller,
    required this.sending,
    required this.verified,
    required this.c,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: verified ? const Color(0xFF2E9E5B).withOpacity(0.3) : c.border, width: verified ? 1.3 : 1),
        boxShadow: [
          BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                ),
                child: Icon(icon, size: 13, color: Colors.white),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.text)),
              ),
              if (verified)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF2E9E5B), Color(0xFF1F7A44)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_rounded, size: 11, color: Colors.white),
                      SizedBox(width: 2),
                      Text('Verified', style: TextStyle(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color       : c.toggleBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text('+91', style: TextStyle(color: c.text, fontSize: 15.5, fontWeight: FontWeight.w700)),
                const SizedBox(width: 6),
                Container(width: 1, height: 20, color: c.divider),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller  : controller,
                    keyboardType: TextInputType.phone,
                    maxLength   : 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(color: c.text, fontSize: 15.5, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText      : 'Enter 10-digit number',
                      hintStyle     : TextStyle(color: c.subText, fontSize: 13.5),
                      border        : InputBorder.none,
                      isDense       : true,
                      counterText   : '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: sending ? null : onVerify,
                  child: AnimatedContainer(
                    duration  : const Duration(milliseconds: 200),
                    padding   : const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: sending ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                      color       : sending ? c.surface : null,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: sending
                          ? null
                          : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: sending
                        ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                        : const Text('Verify', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OTP bottom sheet
// ─────────────────────────────────────────────────────────────────────────────
class _OtpSheet extends StatefulWidget {
  final String                              number;
  final TextEditingController               otpCtrl;
  final Future<Map<String, dynamic>> Function(String otp) onVerify;
  final Future<bool>                        Function()     onResend;
  final VoidCallback                        onSuccess;
  final void Function(String)               onError;

  const _OtpSheet({
    required this.number,
    required this.otpCtrl,
    required this.onVerify,
    required this.onResend,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<_OtpSheet> createState() => _OtpSheetState();
}

class _OtpSheetState extends State<_OtpSheet> {
  bool    _verifying = false;
  bool    _resending = false;
  String? _error;

  Future<void> _submit() async {
    final otp = widget.otpCtrl.text.trim();
    if (otp.isEmpty || otp.length < 4) {
      setState(() => _error = 'Please enter the OTP sent to +91 ${widget.number}');
      return;
    }

    setState(() { _verifying = true; _error = null; });

    try {
      final body = await widget.onVerify(otp);
      if (!mounted) return;
      setState(() => _verifying = false);

      final ok = body['result'] == true;
      Navigator.of(context).pop();

      if (ok) {
        widget.onSuccess();
      } else {
        widget.onError(body['message']?.toString() ?? 'OTP verification failed');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error     = 'Network error. Please try again.';
      });
    }
  }

  Future<void> _resend() async {
    setState(() { _resending = true; _error = null; });
    final ok = await widget.onResend();
    if (!mounted) return;
    setState(() => _resending = false);
    if (ok) {
      widget.otpCtrl.clear();
      setState(() => _error = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content        : Text('OTP resent to +91 ${widget.number}'),
          behavior       : SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF2E9E5B),
          shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } else {
      setState(() => _error = 'Failed to resend OTP. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color       : c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left  : 22,
        right : 22,
        top   : 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize      : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width : 40, height: 4,
              decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                  ),
                  child: const Icon(Icons.sms_rounded, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Verify OTP', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 3),
                      Text('4-digit code sent to +91 ${widget.number}',
                          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          TextFormField(
            controller       : widget.otpCtrl,
            keyboardType     : TextInputType.number,
            maxLength        : 6,
            autofocus        : true,
            inputFormatters  : [FilteringTextInputFormatter.digitsOnly],
            textAlign        : TextAlign.center,
            style            : TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 8, color: c.text),
            onChanged: (_) { if (_error != null) setState(() => _error = null); },
            decoration: InputDecoration(
              hintText     : '— — — —',
              hintStyle    : TextStyle(color: c.subText.withOpacity(0.5), fontSize: 22, letterSpacing: 8),
              counterText  : '',
              filled       : true,
              fillColor    : c.toggleBg,
              border       : OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide  : BorderSide(color: AppTheme.divinGolden, width: 1.8),
              ),
              errorBorder  : OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide  : const BorderSide(color: AppTheme.divinMagenta),
              ),
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.error_rounded, size: 14, color: AppTheme.divinMagenta),
                const SizedBox(width: 4),
                Expanded(child: Text(_error!, style: TextStyle(fontSize: 12, color: AppTheme.divinMagenta))),
              ],
            ),
          ],

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: _verifying ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                color: _verifying ? c.toggleBg : null,
                boxShadow: _verifying
                    ? null
                    : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: ElevatedButton(
                onPressed: _verifying ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _verifying
                    ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                    : const Text('Verify & Update', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Center(
            child: GestureDetector(
              onTap: _resending ? null : _resend,
              child: _resending
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinPurple))
                  : RichText(
                      text: TextSpan(
                        text : "Didn't receive OTP? ",
                        style: TextStyle(fontSize: 13, color: c.subText),
                        children: [
                          TextSpan(
                            text : 'Resend',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.divinPurple, decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}