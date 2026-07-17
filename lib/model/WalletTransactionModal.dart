import 'dart:convert';

/// ===============================
/// JSON HELPERS
/// ===============================
WalletTransactionResponse walletTransactionResponseFromJson(String str) =>
    WalletTransactionResponse.fromJson(json.decode(str));

String walletTransactionResponseToJson(WalletTransactionResponse data) =>
    json.encode(data.toJson());

/// ===============================
/// TOP LEVEL RESPONSE
/// ===============================
class WalletTransactionResponse {
  final bool result;
  final String message;
  final List<WalletTransaction> transactionList;

  WalletTransactionResponse({
    required this.result,
    required this.message,
    required this.transactionList,
  });

  factory WalletTransactionResponse.fromJson(Map<String, dynamic> json) {
    return WalletTransactionResponse(
      result: json['result'] == true,
      message: json['message']?.toString() ?? '',
      transactionList: (json['transaction_list'] as List?)
              ?.map((e) => WalletTransaction.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'result': result,
        'message': message,
        'transaction_list':
            transactionList.map((e) => e.toJson()).toList(),
      };
}

/// ===============================
/// TRANSACTION MODEL
/// ===============================
class WalletTransaction {
  final String id;
  final String payFor;
  final double amount;
  final String date;
  final String userName;
  final String duration;

  WalletTransaction({
    required this.id,
    required this.payFor,
    required this.amount,
    required this.date,
    required this.userName,
    required this.duration,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['transactionID']?.toString() ?? '',
      payFor: json['pay_for']?.toString() ?? '',
      amount: _parseDouble(json['amount']),
      date: json['transaction_date']?.toString() ?? '',
      userName: _parseUserName(json['user_name']),
      duration: json['call_duracation']?.toString() ?? '0',
    );
  }

  Map<String, dynamic> toJson() => {
        'transactionID': id,
        'pay_for': payFor,
        'amount': amount,
        'transaction_date': date,
        'user_name': userName,
        'call_duracation': duration,
      };

  /// ===============================
  /// HELPERS
  /// ===============================
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  static String _parseUserName(dynamic value) {
    if (value == null) return 'Anonymous';
    final name = value.toString().trim();
    return name.isEmpty ? 'Anonymous' : name;
  }
}
