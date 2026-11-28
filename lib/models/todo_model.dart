class TodoModel {
  final String? id;
  final String title;
  final DateTime? remindAt;
  final bool done;
  final String? repeatRule;
  final DateTime? updatedAt;
  final int? notificationId;

  TodoModel({
    this.id,
    required this.title,
    this.remindAt,
    this.done = false,
    this.repeatRule = 'none',
    this.updatedAt,
    this.notificationId,
  });

  factory TodoModel.fromMap(Map<String, dynamic> map) {
    return TodoModel(
      id: map['id']?.toString(),
      title: map['title'] as String? ?? '',
      remindAt: map['remind_at'] != null
          ? (map['remind_at'] is int
                ? DateTime.fromMillisecondsSinceEpoch(map['remind_at'] as int)
                : DateTime.tryParse(map['remind_at'] as String))
          : null,
      done: map['done'] == true || map['done'] == 1,
      repeatRule: map['repeat_rule'] as String? ?? 'none',
      updatedAt: map['updated_at'] != null
          ? (map['updated_at'] is int
                ? DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int)
                : DateTime.tryParse(map['updated_at'] as String))
          : null,
      notificationId: map['notification_id'] as int?,
    );
  }

  TodoModel copyWith({
    String? id,
    String? title,
    DateTime? remindAt,
    bool? done,
    String? repeatRule,
    bool clearRemind = false,
    DateTime? updatedAt,
    int? notificationId,
  }) {
    return TodoModel(
      id: id ?? this.id,
      title: title ?? this.title,
      remindAt: clearRemind ? null : (remindAt ?? this.remindAt),
      done: done ?? this.done,
      repeatRule: repeatRule ?? this.repeatRule,
      updatedAt: updatedAt ?? this.updatedAt,
      notificationId: notificationId ?? this.notificationId,
    );
  }
}
