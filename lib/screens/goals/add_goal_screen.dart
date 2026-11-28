import 'package:flutter/material.dart';

import '../../models/goal_model.dart';
import '../../services/goal_service.dart';
import '../../theme/app_theme.dart';

class AddGoalScreen extends StatefulWidget {
  final GoalModel? existing;
  const AddGoalScreen({super.key, this.existing});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _service = GoalService();

  String _currency = 'TMT';
  DateTime? _deadline;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final g = widget.existing!;
      _titleCtrl.text = g.title;
      _targetCtrl.text = g.target.toString();
      _currency = g.currency;
      _deadline = g.deadline;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final target = double.parse(_targetCtrl.text.replaceAll(',', '.'));
    final goal = GoalModel(
      id: widget.existing?.id,
      title: _titleCtrl.text.trim(),
      target: target,
      saved: widget.existing?.saved ?? 0,
      currency: _currency,
      deadline: _deadline,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      notified: widget.existing?.notified ?? false,
    );
    if (_isEditing) {
      await _service.update(goal);
    } else {
      await _service.insert(goal);
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Üýtgetmek' : 'Maksat goşmak')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Maksadyň ady',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Ady ýazyň';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Maksat (jemi mukdar)',
                  prefixIcon: Icon(Icons.savings_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Mukdary ýazyň';
                  final n = double.tryParse(v.replaceAll(',', '.'));
                  if (n == null || n <= 0) return 'Dogry mukdar giriziň';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _CurrencyBtn(
                      label: 'TMT',
                      active: _currency == 'TMT',
                      onTap: () => setState(() => _currency = 'TMT'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CurrencyBtn(
                      label: 'USD',
                      active: _currency == 'USD',
                      onTap: () => setState(() => _currency = 'USD'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Möhleti (goşmaça)',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _deadline == null
                              ? 'Ýok'
                              : '${_deadline!.day.toString().padLeft(2, '0')}.'
                                    '${_deadline!.month.toString().padLeft(2, '0')}.'
                                    '${_deadline!.year}',
                          style: TextStyle(
                            color: _deadline == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (_deadline != null)
                        GestureDetector(
                          onTap: () => setState(() => _deadline = null),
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
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text(_isEditing ? 'SAKLAMAK' : 'GOŞMAK'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrencyBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CurrencyBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.gold.withValues(alpha: 0.18) : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? AppColors.gold : AppColors.divider,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? AppColors.gold : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}
