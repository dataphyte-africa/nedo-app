import '../../../core/utils/app_date_time.dart';

class BankAccountDetails {
  const BankAccountDetails({
    required this.bankCode,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    this.status,
    this.verifiedAt,
  });

  final String bankCode;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final String? status;
  final DateTime? verifiedAt;

  String get maskedAccountNumber {
    final value = accountNumber.trim();
    if (value.length <= 4) return value;
    return '${'*' * (value.length - 4)}${value.substring(value.length - 4)}';
  }

  factory BankAccountDetails.fromJson(Map<String, dynamic> json) {
    return BankAccountDetails(
      bankCode: json['bank_code']?.toString() ?? '',
      bankName: json['bank_name']?.toString() ?? '',
      accountNumber: json['account_number']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      status: json['status']?.toString(),
      verifiedAt: parseApiDateTime(json['verified_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'bank_code': bankCode,
    'bank_name': bankName,
    'account_number': accountNumber,
    'account_name': accountName,
    'status': status,
    'verified_at': verifiedAt?.toIso8601String(),
  };
}
