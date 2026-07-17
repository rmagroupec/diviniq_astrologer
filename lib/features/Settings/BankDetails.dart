// lib/features/Settings/BankDetails.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/ThemeGradientButton.dart';
import 'package:astrologer_app/features/Settings/ChangeBankDetailsScreen.dart';
import 'package:astrologer_app/model/BankAccountRequestModel.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:flutter/material.dart';

class Bankdetails extends StatefulWidget {
  const Bankdetails({super.key});

  @override
  State<Bankdetails> createState() => _BankdetailsState();
}

class _BankdetailsState extends State<Bankdetails> {
  bool                 isLoading = true;
  List<BankAccRequest>? data;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService().AstroBankAccountList();
      setState(() {
        data      = response.bankAccRequest ?? [];
        isLoading = false;
      });
    } catch (e) {
      setState(() { data = []; isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Bank Details', style: TextStyle(fontWeight: FontWeight.w800)),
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
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : ListView(
              padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(16)),
              children: [

                // ── Info banner ──────────────────────────────────────────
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
                          'Admin will take upto 7 days to complete this request. '
                          'Kindly do not follow up with customer support before 7 days.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.text, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: FigmaSize.h(20)),

                // ── Empty state ────────────────────────────────────────
                if (data == null || data!.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: FigmaSize.h(50)),
                    child: Center(
                      child: Column(
                        children: [
                          Container(
                            width: 84, height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                              ),
                            ),
                            child: Icon(Icons.account_balance_rounded, size: 34, color: AppTheme.divinPurple),
                          ),
                          SizedBox(height: FigmaSize.h(16)),
                          Text('No bank details found', style: TextStyle(fontWeight: FontWeight.w700, fontSize: FigmaSize.w(14), color: c.text)),
                          SizedBox(height: FigmaSize.h(4)),
                          Text('Add your bank account to receive payouts', style: TextStyle(fontSize: FigmaSize.w(12.5), color: c.subText)),
                        ],
                      ),
                    ),
                  )
                else
                  // ── Bank details cards ────────────────────────────────
                  ListView.builder(
                    shrinkWrap: true,
                    physics   : const NeverScrollableScrollPhysics(),
                    itemCount : data!.length,
                    itemBuilder: (context, index) {
                      final item = data![index];
                      return _BankCard(item: item, c: c);
                    },
                  ),
              ],
            ),

      // ── Bottom button ───────────────────────────────────────────────────
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(FigmaSize.w(16)),
          child: 
          
        GradientButton(
  title: '+ Change bank details',
  onTap : () async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChangeBankDetailsScreen()),
    );
    _loadData();
  },
  borderRadius: BorderRadius.circular(14),
),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// BANK CARD
// ─────────────────────────────────────────────────────────────────
class _BankCard extends StatelessWidget {
  final BankAccRequest item;
  final AppColors      c;

  const _BankCard({required this.item, required this.c});

  List<Color> get _statusGradient {
    switch (item.status.toString().toLowerCase()) {
      case 'approved':
      case 'success':
        return [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)];
      case 'pending':
        return [AppTheme.divinOrange, AppTheme.divinGolden];
      case 'rejected':
        return [AppTheme.divinMagenta, AppTheme.divinPurple];
      default:
        return [Colors.grey.shade500, Colors.grey.shade600];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: FigmaSize.h(14)),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
        boxShadow: [
          BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: EdgeInsets.fromLTRB(FigmaSize.w(14), FigmaSize.h(14), FigmaSize.w(14), FigmaSize.h(10)),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                  ),
                  child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 17),
                ),
                SizedBox(width: FigmaSize.w(10)),
                Expanded(
                  child: Text(
                    item.bank.toString(),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: FigmaSize.w(14.5), color: c.text),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(10), vertical: FigmaSize.h(4)),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: _statusGradient),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.status.toString(),
                    style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),

          Divider(color: c.divider, height: 1),

          // Info rows
          Padding(
            padding: EdgeInsets.fromLTRB(FigmaSize.w(14), FigmaSize.h(12), FigmaSize.w(14), FigmaSize.h(14)),
            child: Column(
              children: [
                _InfoRow(label: 'Account Holder', value: item.accountHolderName.toString(), c: c),
                _InfoRow(label: 'Account Number', value: item.accountNo.toString(), c: c),
                _InfoRow(label: 'IFSC Code', value: item.ifsc.toString(), c: c),
                _InfoRow(label: 'Created On', value: item.createdAt.toString(), c: c, isLast: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Info row ──────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final String    label;
  final String    value;
  final AppColors c;
  final bool      isLast;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.c,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : FigmaSize.h(9)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: FigmaSize.w(120),
            child: Text(
              label,
              style: TextStyle(fontSize: FigmaSize.w(12.5), fontWeight: FontWeight.w600, color: c.subText),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: FigmaSize.w(13), fontWeight: FontWeight.w700, color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}