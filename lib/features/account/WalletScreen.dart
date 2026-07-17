// lib/features/account/WalletScreen.dart

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/model/AstrologerWalletModel.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:flutter/material.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  bool                    isLoading    = true;
  WalletData?             data;
  OnlineStatus?           onlineStatus;
  List<WalletTransaction> transactions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final walletResp = await ApiService().GetAstrologerWallet();
      final txResp     = await ApiService().GetAstrologerWalletTransaction();

      setState(() {
        data         = walletResp.data;
        onlineStatus = walletResp.onlineStatus;
        transactions = txResp.results;
        isLoading    = false;
      });
    } catch (e) {
      debugPrint('WalletScreen error: $e');
      setState(() => isLoading = false);
    }
  }

  void _showBreakup() {
    if (data == null) return;
    showModalBottomSheet(
      context           : context,
      isScrollControlled: true,
      backgroundColor   : Colors.transparent,
      builder           : (_) => _EarningBreakupSheet(data: data!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        elevation: 0,
        title: const Text('Wallet', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadData),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : RefreshIndicator(
              onRefresh: _loadData,
              color    : AppTheme.divinPurple,
              child    : ListView(
                padding: EdgeInsets.all(FigmaSize.w(16)),
                children: [

                  // ── Hero balance card ──────────────────────────────
                  _HeroBalanceCard(
                    available: data?.myWallet ?? '0',
                    payable  : data?.payableAmount ?? '0',
                    onTap    : _showBreakup,
                  ),

                  SizedBox(height: FigmaSize.h(14)),

                  _TdsCard(
                    tds       : data?.tds        ?? '0',
                    percentage: data?.percentage ?? '0',
                    wallet    : data?.myWallet   ?? '0',
                    c: c, isDark: isDark,
                  ),

                  SizedBox(height: FigmaSize.h(12)),

                  if (onlineStatus != null)
                    _OnlineStatusCard(status: onlineStatus!, c: c, isDark: isDark),

                  SizedBox(height: FigmaSize.h(16)),

                  _BalanceCard(
                    title  : "Today's Earning",
                    icon   : Icons.today_rounded,
                    balance: '₹ ${data?.todayAvailableBalance ?? '0'}',
                    payable: '₹ ${data?.todayPayableAmount    ?? '0'}',
                    c: c, isDark: isDark, onTap: _showBreakup,
                  ),

                  SizedBox(height: FigmaSize.h(12)),

                  _BalanceCard(
                    title  : "Today's Astromall",
                    icon   : Icons.storefront_rounded,
                    balance: '₹ ${data?.todayAstromallAvailableBalance ?? '0'}',
                    payable: '₹ ${data?.todayAstromallPayableAmount    ?? '0'}',
                    c: c, isDark: isDark, onTap: _showBreakup,
                  ),

                  SizedBox(height: FigmaSize.h(22)),

                  Row(
                    children: [
                      Container(
                        width: 4, height: 16,
                        decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
                      ),
                      SizedBox(width: FigmaSize.w(8)),
                      Text(
                        'Recent Transactions',
                        style: TextStyle(fontSize: FigmaSize.w(15), fontWeight: FontWeight.w800, color: c.text),
                      ),
                    ],
                  ),
                  SizedBox(height: FigmaSize.h(10)),

                  if (transactions.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: FigmaSize.h(30)),
                        child: Column(
                          children: [
                            Container(
                              width: 64, height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                                ),
                              ),
                              child: Icon(Icons.receipt_long_rounded, size: 28, color: AppTheme.divinPurple),
                            ),
                            SizedBox(height: FigmaSize.h(10)),
                            Text('No Transactions Available',
                                style: TextStyle(color: c.subText, fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.border),
                        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: transactions.map((t) => _TransactionCard(item: t, c: c, isDark: isDark)).toList(),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// HERO BALANCE CARD — gold→orange gradient, replaces the two flat
// amber-tinted EarningCards
// ─────────────────────────────────────────────────────────────────
class _HeroBalanceCard extends StatelessWidget {
  final String available;
  final String payable;
  final VoidCallback onTap;
  const _HeroBalanceCard({required this.available, required this.payable, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(FigmaSize.w(18)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [AppTheme.divinGolden, AppTheme.divinOrange],
          ),
          boxShadow: [
            BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle),
                  child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Text('Available Balance',
                    style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: FigmaSize.w(12.5), fontWeight: FontWeight.w600)),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.85)),
              ],
            ),
            SizedBox(height: FigmaSize.h(6)),
            Text('₹ $available',
                style: TextStyle(color: Colors.white, fontSize: FigmaSize.w(30), fontWeight: FontWeight.w900)),
            SizedBox(height: FigmaSize.h(14)),
            Container(height: 1, color: Colors.white.withOpacity(0.25)),
            SizedBox(height: FigmaSize.h(12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Payable Amount', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: FigmaSize.w(12), fontWeight: FontWeight.w500)),
                Text('₹ $payable', style: TextStyle(color: Colors.white, fontSize: FigmaSize.w(16), fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// TRANSACTION CARD
// ─────────────────────────────────────────────────────────────────
class _TransactionCard extends StatelessWidget {
  final WalletTransaction item;
  final AppColors         c;
  final bool              isDark;

  const _TransactionCard({required this.item, required this.c, required this.isDark});

  bool get _isCredit => item.type.toLowerCase() == 'credit';

  String get _typeLabel {
    final n = item.note.trim().toLowerCase();
    if (n == 'chat')  return 'Chat';
    if (n == 'video') return 'Video Call';
    if (n == 'audio') return 'Voice Call';
    if (n == 'admin') return 'Admin';
    if (n == 'bank')  return 'Bank Transfer';
    if (n == 'refer') return 'Referral';
    return item.note.isNotEmpty ? item.note : 'Transaction';
  }

  List<Color> get _typeGradient {
    final n = item.note.trim().toLowerCase();
    if (n == 'chat')  return [AppTheme.divinPurple, const Color(0xFF5B2569)];
    if (n == 'video') return [AppTheme.divinOrange, AppTheme.divinGolden];
    if (n == 'audio') return [AppTheme.divinMagenta, AppTheme.divinPurple];
    return [AppTheme.divinGolden, AppTheme.divinOrange];
  }

  IconData get _typeIcon {
    final n = item.note.trim().toLowerCase();
    if (n == 'chat')  return Icons.chat_bubble_rounded;
    if (n == 'video') return Icons.videocam_rounded;
    if (n == 'audio') return Icons.call_rounded;
    if (n == 'bank')  return Icons.account_balance_rounded;
    if (n == 'refer') return Icons.card_giftcard_rounded;
    return Icons.admin_panel_settings_rounded;
  }

  String get _description {
    final n        = item.note.trim().toLowerCase();
    final name     = item.userName.isNotEmpty ? item.userName : 'User';
    final duration = item.callDuration > 0 ? ' for ${item.callDuration} minutes' : '';

    if (n == 'chat')  return 'Chat with $name$duration';
    if (n == 'video') return 'Video with $name$duration';
    if (n == 'audio') return 'Call with $name$duration';
    if (n == 'admin') return 'Admin Credit';
    if (n == 'bank')  return 'Bank Transfer';
    if (n == 'refer') return 'Referral Bonus';
    return name;
  }

  String get _formattedDate {
    try {
      final dt = DateTime.parse(item.createdDate).toLocal();
      const months = ['Jan','Feb','Mar','Apr','May','Jun',
                      'Jul','Aug','Sep','Oct','Nov','Dec'];
      final h   = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final min = dt.minute.toString().padLeft(2, '0');
      final p   = dt.hour >= 12 ? 'PM' : 'AM';
      return '${dt.day} ${months[dt.month - 1]} ${dt.year.toString().substring(2)}, '
             '${h.toString().padLeft(2,'0')}:$min $p';
    } catch (_) {
      return item.createdDate;
    }
  }

  String get _shortId {
    final id = item.id.isNotEmpty ? item.id : item.channelId;
    if (id.isEmpty) return '';
    final short = id.length > 9 ? id.substring(id.length - 9) : id;
    return '#$short';
  }

  @override
  Widget build(BuildContext context) {
    final amountColor = _isCredit ? const Color(0xFF2E9E5B) : AppTheme.divinMagenta;
    final hasUserId   = item.userId.isNotEmpty;
    final gradient    = _typeGradient;

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.divider)),
      ),
      padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: gradient),
            ),
            child: Icon(_typeIcon, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(_typeLabel,
                        style: TextStyle(fontSize: FigmaSize.w(12.5), fontWeight: FontWeight.w800, color: c.text)),
                    if (_shortId.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(color: c.toggleBg, borderRadius: BorderRadius.circular(6)),
                        child: Text(_shortId, style: TextStyle(fontSize: FigmaSize.w(9.5), color: c.subText, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: FigmaSize.h(3)),
                Text(_description,
                    style: TextStyle(fontSize: FigmaSize.w(11.5), color: c.subText)),
                SizedBox(height: FigmaSize.h(4)),
                Row(
                  children: [
                    if (hasUserId) ...[
                      Text('UserId: ${item.userId}', style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText.withOpacity(0.7))),
                      const SizedBox(width: 8),
                    ],
                    Text(_formattedDate, style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText.withOpacity(0.7))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${_isCredit ? '+' : '-'}₹${item.amount}',
            style: TextStyle(fontSize: FigmaSize.w(14), fontWeight: FontWeight.w800, color: amountColor),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// EARNING BREAKUP SHEET
// ─────────────────────────────────────────────────────────────────
class _EarningBreakupSheet extends StatelessWidget {
  final WalletData data;
  const _EarningBreakupSheet({required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark     = Theme.of(context).brightness == Brightness.dark;
    final wallet     = double.tryParse(data.myWallet)      ?? 0;
    final tds        = double.tryParse(data.tds)           ?? 0;
    final payable    = double.tryParse(data.payableAmount) ?? 0;
    final percentage = data.percentage;
    final pgCharge   = wallet * 0.025;
    final subTotal   = wallet - pgCharge;
    final bg         = isDark ? const Color(0xFF231B29) : Colors.white;
    final textCol    = isDark ? Colors.white            : const Color(0xFF1A1A1A);
    final subCol     = isDark ? Colors.white60          : Colors.black54;
    final green      = const Color(0xFF2E9E5B);
    final red        = AppTheme.divinMagenta;

    return Container(
      margin    : const EdgeInsets.fromLTRB(0, 60, 0, 0),
      decoration: BoxDecoration(color: bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Gradient header
            Container(
              margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [AppTheme.divinGolden, AppTheme.divinOrange],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Earning Breakup',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetRow(label: 'Available Balance:', value: '₹${wallet.toStringAsFixed(0)}',
                      labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textCol),
                      valueColor: green, valueFontSize: 18),
                  const SizedBox(height: 12),
                  _SheetDetailRow(label: 'PG Charge:',
                      subtitle: '2.5% charge deducted by Payment Gateways for\naccepting online payments',
                      value: '- ₹${pgCharge.toStringAsFixed(0)}',
                      valueColor: red, textCol: textCol, subCol: subCol),
                  Divider(color: isDark ? Colors.white12 : Colors.black12, height: 24),
                  _SheetRow(label: 'Sub Total:', value: '₹${subTotal.toStringAsFixed(0)}',
                      labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textCol),
                      valueColor: green, valueFontSize: 18),
                  const SizedBox(height: 12),
                  _SheetDetailRow(label: 'Maintenance Fee:',
                      subtitle: '$percentage% of subtotal. Platform maintenance fee\ndeducted as per service agreement',
                      value: '- ₹${tds.toStringAsFixed(0)}',
                      valueColor: red, textCol: textCol, subCol: subCol),
                  const SizedBox(height: 10),
                  _SheetDetailRow(label: 'GST:',
                      subtitle: 'GST certificate mandatory for astrologers who\nearn more than INR 20 lacs per year',
                      value: '₹0',
                      valueColor: green, textCol: textCol, subCol: subCol),
                  Divider(color: isDark ? Colors.white12 : Colors.black12, height: 24),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: green.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: green.withOpacity(0.25)),
                    ),
                    child: _SheetRow(label: 'Payable Amount:', value: '₹${payable.toStringAsFixed(0)}',
                        labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: green),
                        valueColor: green, valueFontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  Text('Final Amount that gets transferred to your bank\naccount on payout date',
                      style: TextStyle(fontSize: 12, color: subCol)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  final String label, value;
  final TextStyle labelStyle;
  final Color valueColor;
  final double valueFontSize;
  const _SheetRow({required this.label, required this.value, required this.labelStyle,
      required this.valueColor, required this.valueFontSize});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: labelStyle),
      Text(value, style: TextStyle(fontSize: valueFontSize, fontWeight: FontWeight.w700, color: valueColor)),
    ],
  );
}

class _SheetDetailRow extends StatelessWidget {
  final String label, subtitle, value;
  final Color  valueColor, textCol, subCol;
  const _SheetDetailRow({required this.label, required this.subtitle, required this.value,
      required this.valueColor, required this.textCol, required this.subCol});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textCol)),
            const SizedBox(height: 3),
            Text(subtitle, style: TextStyle(fontSize: 11, color: subCol, height: 1.4)),
          ],
        ),
      ),
      const SizedBox(width: 12),
      Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: valueColor)),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────
// TDS CARD
// ─────────────────────────────────────────────────────────────────
class _TdsCard extends StatelessWidget {
  final String tds, percentage, wallet;
  final AppColors c;
  final bool isDark;
  const _TdsCard({required this.tds, required this.percentage, required this.wallet,
      required this.c, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final net = (double.tryParse(wallet) ?? 0) - (double.tryParse(tds) ?? 0);
    return Container(
      padding: EdgeInsets.all(FigmaSize.w(14)),
      decoration: BoxDecoration(
        color       : c.surface,
        border      : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_rounded, size: 15, color: AppTheme.divinPurple),
              SizedBox(width: FigmaSize.w(6)),
              Text('Maintenance Breakdown',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: FigmaSize.w(13), color: c.text)),
            ],
          ),
          SizedBox(height: FigmaSize.h(12)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TdsItem(label: 'Gross Wallet',               value: '₹ $wallet', c: c),
              _TdsItem(label: 'Maintenance ($percentage%)', value: '- ₹ $tds', valueColor: AppTheme.divinMagenta, c: c),
              _TdsItem(label: 'Net Payable',                value: '₹ ${net.toStringAsFixed(2)}', valueColor: const Color(0xFF2E9E5B), c: c),
            ],
          ),
        ],
      ),
    );
  }
}

class _TdsItem extends StatelessWidget {
  final String label, value;
  final Color? valueColor;
  final AppColors c;
  const _TdsItem({required this.label, required this.value, required this.c, this.valueColor});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText), textAlign: TextAlign.center),
      SizedBox(height: FigmaSize.h(4)),
      Text(value, style: TextStyle(fontSize: FigmaSize.w(13), fontWeight: FontWeight.w800, color: valueColor ?? c.text)),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────
// ONLINE STATUS CARD
// ─────────────────────────────────────────────────────────────────
class _OnlineStatusCard extends StatelessWidget {
  final OnlineStatus status;
  final AppColors c;
  final bool isDark;
  const _OnlineStatusCard({required this.status, required this.c, required this.isDark});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(FigmaSize.w(14)),
    decoration: BoxDecoration(
      color       : c.surface,
      border      : Border.all(color: c.border),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _StatusDot(label: 'Chat',  isOn: status.isChatOnline  == 'on', c: c),
        _StatusDot(label: 'Voice', isOn: status.isCallOnline  == 'on', c: c),
        _StatusDot(label: 'Video', isOn: status.isVideoOnline == 'on', c: c),
      ],
    ),
  );
}

class _StatusDot extends StatelessWidget {
  final String label;
  final bool isOn;
  final AppColors c;
  const _StatusDot({required this.label, required this.isOn, required this.c});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: isOn ? const Color(0xFF2E9E5B).withOpacity(0.12) : c.toggleBg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8, height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isOn ? const Color(0xFF2E9E5B) : c.subText,
            boxShadow: isOn ? [BoxShadow(color: const Color(0xFF2E9E5B).withOpacity(0.5), blurRadius: 5, spreadRadius: 1)] : null,
          ),
        ),
        SizedBox(width: FigmaSize.w(5)),
        Text(label, style: TextStyle(fontSize: FigmaSize.w(12), fontWeight: FontWeight.w700,
            color: isOn ? const Color(0xFF2E9E5B) : c.subText)),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
// BALANCE CARD
// ─────────────────────────────────────────────────────────────────
class _BalanceCard extends StatelessWidget {
  final String title, balance, payable;
  final IconData icon;
  final AppColors c;
  final bool isDark;
  final VoidCallback onTap;
  const _BalanceCard({required this.title, required this.balance, required this.payable, required this.icon,
      required this.c, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.all(FigmaSize.w(14)),
      decoration: BoxDecoration(
        color       : c.surface,
        border      : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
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
              SizedBox(width: FigmaSize.w(8)),
              Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: FigmaSize.w(13), color: c.text)),
            ],
          ),
          SizedBox(height: FigmaSize.h(12)),
          Row(
            children: [
              Expanded(child: _BalanceItem(label: 'Available Balance', value: balance, c: c)),
              Expanded(child: _BalanceItem(label: 'Payable Amount',    value: payable, c: c)),
              Icon(Icons.chevron_right_rounded, color: c.subText),
            ],
          ),
        ],
      ),
    ),
  );
}

class _BalanceItem extends StatelessWidget {
  final String label, value;
  final AppColors c;
  const _BalanceItem({required this.label, required this.value, required this.c});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText, fontWeight: FontWeight.w500)),
      SizedBox(height: FigmaSize.h(4)),
      Text(value, style: TextStyle(color: const Color(0xFF2E9E5B), fontWeight: FontWeight.w800, fontSize: FigmaSize.w(15))),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────
// MODELS  (in AstrologerWalletModel.dart — shown here for reference)
// ─────────────────────────────────────────────────────────────────
// TransactionListResponse1 and WalletTransaction must be in
// lib/model/AstrologerWalletModel.dart — NOT here.