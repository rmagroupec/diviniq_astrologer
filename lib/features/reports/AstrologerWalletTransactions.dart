import 'package:astrologer_app/model/WalletTransactionModal.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/service/apiService.dart';


/// =======================
/// SCREEN
/// =======================
class AstrologerWalletScreen extends StatefulWidget {
  const AstrologerWalletScreen({super.key});

  @override
  State<AstrologerWalletScreen> createState() =>
      _AstrologerWalletScreenState();
}

class _AstrologerWalletScreenState extends State<AstrologerWalletScreen> {
  bool isLoading = true;
  List<WalletTransaction> transactions = [];

  DateTime startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    fetchTransactions();
  }

  /// =======================
  /// API CALL
  /// =======================
  Future<void> fetchTransactions() async {
    setState(() => isLoading = true);
    dynamic data = {
          "from_date": _formatDate(startDate),
          "to_date": _formatDate(endDate),
        };

    try {
      final res = await ApiService().TransactionlHistoryList(data);

      if(res.result){
        setState(() {
          transactions = res.transactionList;
          isLoading = false;
        });
      }
      else{
        setState(() {
          
           transactions = [];
        });
      }
    } catch (e) {
      transactions = [];
    }

    setState(() => isLoading = false);
  }

  String _formatDate(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  /// =======================
  /// DATE PICKER
  /// =======================
  Future<void> pickDate(bool isStart) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart ? startDate : endDate,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        isStart ? startDate = picked : endDate = picked;
      });
      fetchTransactions();
    }
  }

  /// =======================
  /// UI
  /// =======================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: const Text("Wallet Transactions"),
        backgroundColor: AppTheme.divinGolden,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          _dateFilter(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _dateFilter() {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _dateBox("Start Date", startDate, () => pickDate(true)),
          const SizedBox(width: 12),
          _dateBox("End Date", endDate, () => pickDate(false)),
        ],
      ),
    );
  }

  Widget _dateBox(String label, DateTime date, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.divinPurple),
            color: Colors.white,
          ),
          child: Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                _formatDate(date),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.divinPurple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (transactions.isEmpty) {
      return const Center(
        child: Text(
          "No transactions found",
          style: TextStyle(fontSize: 14),
        ),
      );
    }

    return ListView.builder(
      itemCount: transactions.length,
      itemBuilder: (_, i) => _transactionCard(transactions[i]),
    );
  }

  Widget _transactionCard(WalletTransaction t) {
    IconData icon;
    Color color;

    switch (t.payFor) {
      case 'chat':
        icon = Icons.chat;
        color = AppTheme.divinPurple;
        break;
      case 'video':
        icon = Icons.videocam;
        color = AppTheme.divinGolden;
        break;
      default:
        icon = Icons.call;
        color = Colors.green;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(.15),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${t.payFor.toUpperCase()} • ${t.duration} min",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  t.userName,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  t.date,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Text(
            "+ ₹${t.amount}",
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}
