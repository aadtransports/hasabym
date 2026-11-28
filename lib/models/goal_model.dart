class GoalModel {
  final String? id;
  final String title;
  final double target;
  final double saved;
  final String currency;
  final DateTime? deadline;
  final DateTime createdAt;
  final bool notified;
  final DateTime? updatedAt;

  GoalModel({
    this.id,
    required this.title,
    required this.target,
    this.saved = 0,
    this.currency = 'TMT',
    this.deadline,
    required this.createdAt,
    this.notified = false,
    this.updatedAt,
  });

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  bool get isDone => saved >= target;
  double get remaining => target - saved;

  factory GoalModel.fromMap(Map<String, dynamic> map) {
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

    return GoalModel(
      id: map['id']?.toString(),
      title: map['title'] as String? ?? '',
      target: (map['target'] as num?)?.toDouble() ?? 0,
      saved: (map['saved'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'TMT',
      deadline: parseDateOrNull(map['deadline']),
      createdAt: parseDate(map['created_at']),
      notified: map['notified'] == true || map['notified'] == 1,
      updatedAt: parseDateOrNull(map['updated_at']),
    );
  }

  GoalModel copyWith({
    String? id,
    String? title,
    double? target,
    double? saved,
    String? currency,
    DateTime? deadline,
    DateTime? createdAt,
    bool? notified,
    DateTime? updatedAt,
  }) {
    return GoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      target: target ?? this.target,
      saved: saved ?? this.saved,
      currency: currency ?? this.currency,
      deadline: deadline ?? this.deadline,
      createdAt: createdAt ?? this.createdAt,
      notified: notified ?? this.notified,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
