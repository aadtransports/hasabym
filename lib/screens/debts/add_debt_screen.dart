import 'package:flutter/material.dart';

import '../../models/debt_model.dart';
import '../../services/debt_service.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';

class AddDebtScreen extends StatefulWidget {
  final DebtModel? existing;
  final bool defaultIOwe;

  const AddDebtScreen({super.key, this.existing, this.defaultIOwe = true});

  @override
  State<AddDebtScreen> createState() => _AddDebtScreenState();
}

class _AddDebtScreenState extends State<AddDebtScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _service = DebtService();
  final _settings = SettingsService();

  bool _isIOwe = true;
  String _currency = 'TMT';
  DateTime? _dueDate;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _isIOwe = widget.defaultIOwe;
    if (_isEditing) {
      final d = widget.existing!;
      _personCtrl.text = d.person;
      _amountCtrl.text = d.amount.toString();
      _noteCtrl.text = d.note ?? '';
      _isIOwe = d.isIOwe;
      _currency = d.currency;
      _dueDate = d.dueDate;
    }
  }

  @override
  void dispose() {
    _personCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountCtrl.text.replaceAll(',', '.'));
    final debt = DebtModel(
      id: widget.existing?.id,
      person: _personCtrl.text.trim(),
      amount: amount,
      currency: _currency,
      dueDate: _dueDate,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      isIOwe: _isIOwe,
      isPaid: widget.existing?.isPaid ?? false,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    if (_isEditing && widget.existing!.id != null) {
      await NotificationService.instance.cancel(
        20000 + DateTime.now().millisecondsSinceEpoch % 10000,
      );
    }

    int notificationId;
    if (_isEditing) {
      await _service.update(debt);
      notificationId = 20000 + DateTime.now().millisecondsSinceEpoch % 10000;
    } else {
      await _service.insert(debt);
      notificationId = 20000 + DateTime.now().millisecondsSinceEpoch % 10000;
    }

    if (_dueDate != null) {
      final when = DateTime(
        _dueDate!.year,
        _dueDate!.month,
        _dueDate!.day,
        9,
        0,
      );
      if (when.isAfter(DateTime.now())) {
        await NotificationService.instance.scheduleAt(
          id: notificationId,
          title: 'HASABYM · Bergi',
          body:
              '${debt.person}: ${debt.amount.toStringAsFixed(0)} ${debt.currency}',
          when: when,
          match: null,
        );
      }
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Üýtgetmek' : 'Bergi goşmak')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _TypeBtn(
                      label: 'Men bergili',
                      icon: Icons.arrow_upward,
                      active: _isIOwe,
                      color: AppColors.expense,
                      onTap: () => setState(() => _isIOwe = true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TypeBtn(
                      label: 'Maňa bergili',
                      icon: Icons.arrow_downward,
                      active: !_isIOwe,
                      color: AppColors.income,
                      onTap: () => setState(() => _isIOwe = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _personCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kim bilen?',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Ady ýazyň';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Mukdary',
                  prefixIcon: Icon(Icons.payments_outlined),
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
                    labelText: 'Gaýtarmaly senesi (goşmaça)',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _dueDate == null
                              ? 'Ýok'
                              : '${_dueDate!.day.toString().padLeft(2, '0')}.'
                                    '${_dueDate!.month.toString().padLeft(2, '0')}.'
                                    '${_dueDate!.year}',
                          style: TextStyle(
                            color: _dueDate == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (_dueDate != null)
                        GestureDetector(
                          onTap: () => setState(() => _dueDate = null),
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
              TextFormField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bellik (goşmaça)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
                maxLines: 2,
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

class _TypeBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _TypeBtn({
    required this.label,
    required this.icon,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? color.withValues(alpha: 0.18) : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? color : AppColors.divider,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: active ? color : AppColors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: active ? color : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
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
      color: active
          ? AppColors.gold.withValues(alpha: 0.18)
          : AppColors.surface,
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
