// lib/features/Settings/PaySlipScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'dart:io';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/ThemeGradientButton.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class Payslipscreen extends StatefulWidget {
  const Payslipscreen({super.key});

  @override
  State<Payslipscreen> createState() => _PayslipscreenState();
}

class _PayslipscreenState extends State<Payslipscreen> {
  DateTime? _startMonth;
  DateTime? _endMonth;
  bool      _isLoading = false;

  final _client = ApiClient();

  String _formatMonth(DateTime? dt) {
    if (dt == null) return '';
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  Future<void> _pickMonth({required bool isStart}) async {
    final now     = DateTime.now();
    final initial = isStart
        ? (_startMonth ?? DateTime(now.year, now.month))
        : (_endMonth   ?? DateTime(now.year, now.month));

    final picked = await showDatePicker(
      context         : context,
      initialDate     : initial,
      firstDate       : DateTime(2022, 1),
      lastDate        : now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText        : isStart ? 'Select Start Month' : 'Select End Month',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary  : AppTheme.divinPurple,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );

    if (picked == null) return;
    final snapped = DateTime(picked.year, picked.month);

    setState(() {
      if (isStart) {
        _startMonth = snapped;
        if (_endMonth != null && _endMonth!.isBefore(snapped)) {
          _endMonth = null;
        }
      } else {
        _endMonth = snapped;
      }
    });
  }

  Future<void> _onSendEmail() async {
    if (_startMonth == null) {
      _showSnack('Please select a start month');
      return;
    }
    if (_endMonth == null) {
      _showSnack('Please select an end month');
      return;
    }
    if (_endMonth!.isBefore(_startMonth!)) {
      _showSnack('End month must be after start month');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await _client.post(
        'astrologer_api/salary_slip_download',
        {'month': _startMonth!.month, 'year': _startMonth!.year},
        isAuthRequired: true,
      );

      if (response.statusCode == 200 &&
          (response.headers['content-type'] ?? '').contains('pdf')) {
        final dir  = await getApplicationDocumentsDirectory();
        final name = 'SalarySlip_${_formatMonth(_startMonth)}.pdf'.replaceAll(' ', '_');
        final file = File('${dir.path}/$name');
        await file.writeAsBytes(response.bodyBytes);

        final result = await OpenFile.open(file.path);
        if (result.type != ResultType.done && mounted) {
          _showSnack('Saved: ${file.path}', success: true);
        }
      } else {
        _showSnack('Failed to download salary slip');
      }
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg),
      backgroundColor: success ? const Color(0xFF2E9E5B) : AppTheme.divinMagenta,
      behavior       : SnackBarBehavior.floating,
      margin         : const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;
    final bothSelected = _startMonth != null && _endMonth != null;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Pay Slip', style: TextStyle(fontWeight: FontWeight.w800)),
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
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(20), vertical: FigmaSize.h(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Row(
              children: [
                Icon(Icons.date_range_rounded, size: 15, color: AppTheme.divinPurple),
                const SizedBox(width: 6),
                Text(
                  'Choose the range for your pay slip',
                  style: TextStyle(fontSize: FigmaSize.w(12.5), fontWeight: FontWeight.w600, color: c.subText),
                ),
              ],
            ),

            SizedBox(height: FigmaSize.h(16)),

            _MonthPickerField(
              label    : 'Select Start Month',
              icon     : Icons.event_rounded,
              selected : _startMonth,
              formatter: _formatMonth,
              onTap    : () => _pickMonth(isStart: true),
              c        : c,
              gradientColors: const [AppTheme.divinGolden, AppTheme.divinPurple],
            ),

            SizedBox(height: FigmaSize.h(14)),

            _MonthPickerField(
              label    : 'Select End Month',
              icon     : Icons.event_available_rounded,
              selected : _endMonth,
              formatter: _formatMonth,
              onTap    : () => _pickMonth(isStart: false),
              c        : c,
              gradientColors: const [AppTheme.divinOrange, AppTheme.divinGolden],
            ),

            if (bothSelected) ...[
              SizedBox(height: FigmaSize.h(18)),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(FigmaSize.w(13)),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [AppTheme.divinGolden.withOpacity(0.14), AppTheme.divinPurple.withOpacity(0.12)],
                  ),
                  border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_rounded, size: 15, color: AppTheme.divinPurple),
                    SizedBox(width: FigmaSize.w(8)),
                    Expanded(
                      child: Text(
                        'Pay slip will be generated for ${_formatMonth(_startMonth)} → ${_formatMonth(_endMonth)}',
                        style: TextStyle(fontSize: FigmaSize.w(12), color: c.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: FigmaSize.h(50)),

            _isLoading
                ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
                : GradientButton(
                    title: 'Send on Email',
                    onTap: _onSendEmail,
                    borderRadius: BorderRadius.circular(14),
                  ),
          ],
        ),
      ),
    );
  }
}

// ── Month picker field — card style with gradient icon badge ─────────────────
class _MonthPickerField extends StatelessWidget {
  final String       label;
  final IconData      icon;
  final DateTime?    selected;
  final String Function(DateTime?) formatter;
  final VoidCallback onTap;
  final AppColors    c;
  final List<Color>  gradientColors;

  const _MonthPickerField({
    required this.label,
    required this.icon,
    required this.selected,
    required this.formatter,
    required this.onTap,
    required this.c,
    required this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = selected != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(13)),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: hasValue ? gradientColors.last.withOpacity(0.3) : c.border, width: hasValue ? 1.3 : 1),
          boxShadow: [
            BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: gradientColors),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            SizedBox(width: FigmaSize.w(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasValue ? formatter(selected) : 'Tap to select',
                    style: TextStyle(
                      fontSize  : FigmaSize.w(15),
                      fontWeight: FontWeight.w700,
                      color     : hasValue ? c.text : c.subText.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.subText),
          ],
        ),
      ),
    );
  }
}