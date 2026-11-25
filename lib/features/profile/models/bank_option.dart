class BankOption {
  const BankOption({required this.code, required this.name});

  final String code;
  final String name;

  factory BankOption.fromJson(Map<String, dynamic> json) {
    return BankOption(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

const supportedBanks = [
  BankOption(code: '033', name: 'United Bank Of Africa (UBA)'),
  BankOption(code: '50515', name: 'Moniepoint Microfinance bank'),
  BankOption(code: '999992', name: 'Opay Digital Service Limited (Opay)'),
  BankOption(code: '058', name: 'Guarantee Trust bank (GTB)'),
  BankOption(code: '044', name: 'Access Bank'),
  BankOption(code: '057', name: 'Zenith Bank'),
  BankOption(code: '011', name: 'First Bank of Nigeria'),
  BankOption(code: '50211', name: 'Kuda Microfinance Bank'),
  BankOption(code: '221', name: 'Stanbic IBTC Bank'),
  BankOption(code: '070', name: 'Fidelity Bank'),
  BankOption(code: '214', name: 'First City Monument Bank (FCMB)'),
  BankOption(code: '076', name: 'Polaris Bank'),
  BankOption(code: '232', name: 'Sterling Bank'),
  BankOption(code: '035', name: 'Wema Bank'),
  BankOption(code: '032', name: 'Union Bank'),
  BankOption(code: '215', name: 'Unity Bank'),
  BankOption(code: '050', name: 'Ecobank Nigeria'),
  BankOption(code: '101', name: 'Providus Bank'),
  BankOption(code: '301', name: 'Jaiz Bank'),
];
