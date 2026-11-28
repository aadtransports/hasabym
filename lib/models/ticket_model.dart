class TicketModel {
  static const double price = 300;
  static const double tax = 100;
  static const double profitPerTicket = price - tax;
  static const int oldMultiplier = 5000;

  final String? id;
  final DateTime date;
  final int quantity;
  final DateTime? updatedAt;

  TicketModel({
    this.id,
    required this.date,
    required this.quantity,
    this.updatedAt,
  });

  double get totalRevenue => price * quantity;
  double get totalTax => tax * quantity;
  double get totalProfit => profitPerTicket * quantity;

  int get totalRevenueOld => (totalRevenue * oldMultiplier).round();
  int get totalTaxOld => (totalTax * oldMultiplier).round();
  int get totalProfitOld => (totalProfit * oldMultiplier).round();

  factory TicketModel.fromMap(Map<String, dynamic> map) {
    // Безопасный парсинг даты
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return TicketModel(
      id: map['id']?.toString(),
      // Поддерживаем и 'voucher_date' (облако), и 'date' (локально)
      date: parseDate(map['voucher_date'] ?? map['date']),
      quantity: map['quantity'] as int? ?? 0,
      updatedAt: map['updated_at'] != null
          ? parseDate(map['updated_at'])
          : null,
    );
  }
}
