import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../models/todo_model.dart';
import '../../services/notification_service.dart';
import '../../services/todo_service.dart';
import '../../theme/app_theme.dart';

class AddTodoScreen extends StatefulWidget {
  final TodoModel? existing;
  const AddTodoScreen({super.key, this.existing});

  @override
  State<AddTodoScreen> createState() => _AddTodoScreenState();
}

class _AddTodoScreenState extends State<AddTodoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _service = TodoService();

  DateTime? _remindAt;
  String _repeat = 'none';

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final t = widget.existing!;
      _titleCtrl.text = t.title;
      _remindAt = t.remindAt;
      _repeat = t.repeatRule ?? 'none';
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _remindAt ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null) return;

    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _remindAt ?? DateTime.now().add(const Duration(hours: 1)),
      ),
    );
    if (time == null) return;

    setState(() {
      _remindAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final todo = TodoModel(
      id: widget.existing?.id,
      title: _titleCtrl.text.trim(),
      remindAt: _remindAt,
      done: widget.existing?.done ?? false,
      repeatRule: _repeat,
    );

    if (_isEditing && widget.existing!.id != null) {
      await NotificationService.instance.cancel(
        10000 + DateTime.now().millisecondsSinceEpoch % 10000,
      );
    }

    int notificationId;
    if (_isEditing) {
      await _service.update(todo);
      notificationId = 10000 + DateTime.now().millisecondsSinceEpoch % 10000;
    } else {
      await _service.insert(todo);
      notificationId = 10000 + DateTime.now().millisecondsSinceEpoch % 10000;
    }

    if (_remindAt != null && _remindAt!.isAfter(DateTime.now())) {
      DateTimeComponents? match;
      switch (_repeat) {
        case 'daily':
          match = DateTimeComponents.time;
          break;
        case 'weekly_on_day':
          match = DateTimeComponents.dayOfWeekAndTime;
          break;
        case 'monthly_on_day':
          match = DateTimeComponents.dayOfMonthAndTime;
          break;
        default:
          match = null;
      }

      await NotificationService.instance.scheduleAt(
        id: notificationId,
        title: 'Etmeli iş Ýatlatma',
        body: todo.title,
        when: _remindAt!,
        match: match,
      );
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  String _fmtDateTime(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Üýtgetmek' : 'Iş goşmak')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Etmeli işiň ady',
                  prefixIcon: Icon(Icons.task_alt_outlined),
                ),
                maxLines: 2,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Adyny ýazyň' : null,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDateTime,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Ýatlatma wagty (goşmaça)',
                    prefixIcon: Icon(Icons.alarm_outlined),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _remindAt == null
                              ? 'Wagty goş'
                              : _fmtDateTime(_remindAt!),
                          style: TextStyle(
                            color: _remindAt == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (_remindAt != null)
                        GestureDetector(
                          onTap: () => setState(() => _remindAt = null),
                          child: const Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_remindAt != null) ...[
                DropdownButtonFormField<String>(
                  initialValue: _repeat,
                  decoration: const InputDecoration(
                    labelText: 'Gaýtalap ýatlatmalymy?',
                    prefixIcon: Icon(Icons.repeat),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('Ýok')),
                    DropdownMenuItem(value: 'daily', child: Text('Her gün')),
                    DropdownMenuItem(
                      value: 'weekly_on_day',
                      child: Text('Her hepde şu günde'),
                    ),
                    DropdownMenuItem(
                      value: 'monthly_on_day',
                      child: Text('Her aý şu günde'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _repeat = v!),
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text(_isEditing ? 'ÝATDA SAKLA' : 'GOŞMAK'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
