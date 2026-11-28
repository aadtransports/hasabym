class DebtModel {
  final String? id;
  final String person;
  final double amount;
  final String currency;
  final DateTime? dueDate;
  final String? note;
  final bool isIOwe;
  final bool isPaid;
  final DateTime createdAt;
  final DateTime? updatedAt;

  DebtModel({
    this.id,
    required this.person,
    required this.amount,
    this.currency = 'TMT',
    this.dueDate,
    this.note,
    this.isIOwe = true,
    this.isPaid = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory DebtModel.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    DateTime? parseDateOrNull(dynamic val) {
      if (val == null) return null;
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return DebtModel(
      id: map['id']?.toString(),
      person: map['person'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'TMT',
      dueDate: parseDateOrNull(map['due_date']),
      note: map['note'] as String?,
      isIOwe: map['is_i_owe'] == true || map['is_i_owe'] == 1,
      isPaid: map['is_paid'] == true || map['is_paid'] == 1,
      createdAt: parseDate(map['created_at']),
      updatedAt: parseDateOrNull(map['updated_at']),
    );
  }
}
