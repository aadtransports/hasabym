class GoalHistoryModel {
  final String? id;
  final String goalId;
  final double amount;
  final bool isDeposit;
  final DateTime date;
  final DateTime? updatedAt;

  GoalHistoryModel({
    this.id,
    required this.goalId,
    required this.amount,
    required this.isDeposit,
    required this.date,
    this.updatedAt,
  });

  factory GoalHistoryModel.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return GoalHistoryModel(
      id: map['id']?.toString(),
      goalId: map['goal_id'].toString(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      isDeposit: map['is_deposit'] == true || map['is_deposit'] == 1,
      date: parseDate(map['date']),
      updatedAt: map['updated_at'] != null
          ? parseDate(map['updated_at'])
          : null,
    );
  }
}
