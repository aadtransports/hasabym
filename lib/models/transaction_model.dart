enum TxType { income, expense }

class TransactionModel {
  final String? id;
  final double amount;
  final TxType type;
  final String category;
  final String currency;
  final String? note;
  final DateTime date;
  final DateTime? updatedAt;

  TransactionModel({
    this.id,
    required this.amount,
    required this.type,
    required this.category,
    this.currency = 'TMT',
    this.note,
    required this.date,
    this.updatedAt,
  });

  double amountInTmt({double usdRate = 90}) {
    return currency == 'USD' ? amount * usdRate : amount;
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    // Безопасный парсинг даты
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return TransactionModel(
      id: map['id']?.toString(),
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] == 'income' ? TxType.income : TxType.expense,
      category: map['category'] as String? ?? 'Başgalar',
      currency: (map['currency'] as String?) ?? 'TMT',
      note: map['note'] as String?,
      date: parseDate(map['date']),
      updatedAt: map['updated_at'] != null
          ? parseDate(map['updated_at'])
          : null,
    );
  }
}
