// lib/features/Settings/FeedbackCeoScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';

class FeedbackCeoScreen extends StatefulWidget {
  const FeedbackCeoScreen({super.key});

  @override
  State<FeedbackCeoScreen> createState() => _FeedbackCeoScreenState();
}

class _FeedbackCeoScreenState extends State<FeedbackCeoScreen> {
  final _msgCtrl = TextEditingController();
  final _client  = ApiClient();
  bool  _sending = false;
  bool  _sent    = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg),
      backgroundColor: AppTheme.divinMagenta,
      behavior       : SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  Future<void> _submit() async {
    final msg = _msgCtrl.text.trim();
    if (msg.isEmpty) {
      _showSnack('Please write your feedback');
      return;
    }

    setState(() => _sending = true);
    try {
      final res  = await _client.post(
        'astrologer_api/feedback_ceo',
        {'message': msg},
        isAuthRequired: true,
      );
      final json = jsonDecode(res.body);
      if (!mounted) return;

      if (res.statusCode == 200 && json['result'] == true) {
        setState(() { _sent = true; _sending = false; });
        _msgCtrl.clear();
      } else {
        setState(() => _sending = false);
        _showSnack(json['message'] ?? 'Submission failed');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Feedback to CEO Office', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: FigmaSize.w(24),
          vertical  : FigmaSize.h(24),
        ),
        child: _sent ? _successView(c) : _formView(c),
      ),
    );
  }

  // ── Success view — gradient hero card ───────────────────────────────────
  Widget _successView(AppColors c) {
    return Column(
      children: [
        SizedBox(height: FigmaSize.h(40)),
        Container(
          width: 110, height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Color(0xFF2E9E5B), Color(0xFF1F7A44)]),
            boxShadow: [
              BoxShadow(color: const Color(0xFF2E9E5B).withOpacity(0.4), blurRadius: 30, spreadRadius: 2),
            ],
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 56),
        ),
        SizedBox(height: FigmaSize.h(24)),
        Text(
          'Thank you!',
          style: TextStyle(
            fontSize  : FigmaSize.w(22),
            fontWeight: FontWeight.w900,
            color     : c.text,
          ),
        ),
        SizedBox(height: FigmaSize.h(10)),
        Text(
          'Your feedback has been submitted to the CEO office.\n'
          'We value your thoughts and will review them carefully.',
          textAlign: TextAlign.center,
          style    : TextStyle(
              fontSize: FigmaSize.w(14), color: c.subText, height: 1.5),
        ),
        SizedBox(height: FigmaSize.h(40)),
        SizedBox(
          width : double.infinity,
          height: FigmaSize.h(52),
          child : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
              boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: ElevatedButton(
              onPressed: () => setState(() => _sent = false),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation      : 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                'Submit Another',
                style: TextStyle(
                    fontSize  : FigmaSize.w(15),
                    fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Form view ─────────────────────────────────────────────────────────────
  Widget _formView(AppColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // ── Header card — gradient with icon badge ───────────────────────
        Container(
          width    : double.infinity,
          padding  : EdgeInsets.all(FigmaSize.w(16)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.12)],
            ),
            border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                    ),
                    child: const Icon(Icons.business_center_rounded, color: Colors.white, size: 17),
                  ),
                  SizedBox(width: FigmaSize.w(10)),
                  Text(
                    'Direct to CEO',
                    style: TextStyle(
                      fontSize  : FigmaSize.w(15),
                      fontWeight: FontWeight.w800,
                      color     : c.text,
                    ),
                  ),
                ],
              ),
              SizedBox(height: FigmaSize.h(10)),
              Text(
                'Your feedback goes directly to the CEO office. '
                'Share suggestions, concerns, or ideas openly. '
                'All submissions are confidential.',
                style: TextStyle(
                    fontSize: FigmaSize.w(12), color: c.subText, height: 1.5),
              ),
            ],
          ),
        ),

        SizedBox(height: FigmaSize.h(28)),

        // ── Label ──────────────────────────────────────────────────────────
        Row(
          children: [
            Container(
              width: 4, height: 15,
              decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
            ),
            SizedBox(width: FigmaSize.w(8)),
            Text(
              'Your Message',
              style: TextStyle(
                fontSize  : FigmaSize.w(13.5),
                fontWeight: FontWeight.w700,
                color     : c.text,
              ),
            ),
          ],
        ),
        SizedBox(height: FigmaSize.h(10)),

        // ── Message field — pill style, gold focus ring ──────────────────
        Container(
          decoration: BoxDecoration(
            color: c.toggleBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: TextField(
            controller     : _msgCtrl,
            maxLines       : 8,
            maxLength      : 1000,
            textInputAction: TextInputAction.newline,
            style          : TextStyle(color: c.text, fontSize: FigmaSize.w(13.5)),
            decoration: InputDecoration(
              hintText      : 'Write your feedback, suggestion or concern...',
              hintStyle     : TextStyle(
                  color: c.subText, fontSize: FigmaSize.w(13)),
              border        : OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide  : BorderSide.none,
              ),
              enabledBorder : OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide  : BorderSide.none,
              ),
              focusedBorder : OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide  : const BorderSide(
                    color: AppTheme.divinGolden, width: 1.8),
              ),
              contentPadding: EdgeInsets.all(FigmaSize.w(14)),
              counterStyle  : TextStyle(color: c.subText, fontSize: FigmaSize.w(10.5)),
            ),
          ),
        ),

        SizedBox(height: FigmaSize.h(8)),
        Row(children: [
          Icon(Icons.lock_outline_rounded, size: 12, color: c.subText),
          SizedBox(width: FigmaSize.w(5)),
          Expanded(
            child: Text(
              'Your feedback is anonymous and goes directly to leadership.',
              style: TextStyle(
                  fontSize: FigmaSize.w(11), color: c.subText),
            ),
          ),
        ]),

        SizedBox(height: FigmaSize.h(32)),

        // ── Submit button — gradient ──────────────────────────────────────
        SizedBox(
          width : double.infinity,
          height: FigmaSize.h(52),
          child : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: _sending ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
              color: _sending ? c.toggleBg : null,
              boxShadow: _sending
                  ? null
                  : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: ElevatedButton(
              onPressed: _sending ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation      : 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _sending
                  ? SizedBox(
                      width : 22, height: 22,
                      child : CircularProgressIndicator(
                          strokeWidth: 2, color: c.subText),
                    )
                  : Text(
                      'Submit Feedback',
                      style: TextStyle(
                        fontSize  : FigmaSize.w(16),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}