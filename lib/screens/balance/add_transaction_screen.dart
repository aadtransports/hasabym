import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // <-- Добавлен импорт для NumberFormat

import '../../models/transaction_model.dart';
import '../../services/transaction_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/number_input_formatter.dart'; // <-- Импорт форматтера

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? existing;

  const AddTransactionScreen({super.key, this.existing});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _service = TransactionService();

  TxType _type = TxType.expense;
  String _currency = 'TMT';
  String _category = 'Başgalar';
  DateTime _date = DateTime.now();

  final List<String> _expenseCategories = const [
    'Iýmit',
    'Ulag',
    'Öý çykdajy',
    'Saglyk',
    'Egin-eşik',
    'Kärhana çykdajy',
    'Başgalar',
  ];

  final List<String> _incomeCategories = const [
    'Iş aýlyk',
    'Söwda',
    'Kärhana girdeji',
    'Başgalar',
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final t = widget.existing!;
      _amountCtrl.text = NumberFormat('#,##0', 'ru').format(t.amount);
      _noteCtrl.text = t.note ?? '';
      _type = t.type;
      _currency = t.currency;
      _category = t.category;
      _date = t.date;
    }
    if (!_currentCategories.contains(_category)) {
      _category = _currentCategories.first;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  List<String> get _currentCategories =>
      _type == TxType.income ? _incomeCategories : _expenseCategories;

  String get _safeCategory {
    if (_currentCategories.contains(_category)) return _category;
    return _currentCategories.first;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final cleanAmount = _amountCtrl.text.replaceAll(RegExp(r'[^\d]'), '');
    final amount = double.parse(cleanAmount);

    final tx = TransactionModel(
      id: widget.existing?.id,
      amount: amount,
      type: _type,
      category: _safeCategory,
      currency: _currency,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      date: _date,
    );

    if (_isEditing) {
      await _service.update(tx);
    } else {
      await _service.insert(tx);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Üýtgetmek' : 'Goşmak')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _TypeButton(
                      label: 'Girdeji',
                      icon: Icons.arrow_downward,
                      active: _type == TxType.income,
                      color: AppColors.income,
                      onTap: () => setState(() {
                        _type = TxType.income;
                        _category = _incomeCategories.first;
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TypeButton(
                      label: 'Çykdajy',
                      icon: Icons.arrow_upward,
                      active: _type == TxType.expense,
                      color: AppColors.expense,
                      onTap: () => setState(() {
                        _type = TxType.expense;
                        _category = _expenseCategories.first;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [NumberInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Mukdar',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Mukdary ýazyň';
                  final clean = v.replaceAll(RegExp(r'[^\d]'), '');
                  final n = double.tryParse(clean);
                  if (n == null || n <= 0) return 'Dogry mukdar giriziň';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _CurrencyChip(
                      label: 'TMT',
                      active: _currency == 'TMT',
                      onTap: () => setState(() => _currency = 'TMT'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CurrencyChip(
                      label: 'USD',
                      active: _currency == 'USD',
                      onTap: () => setState(() => _currency = 'USD'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _safeCategory,
                decoration: const InputDecoration(
                  labelText: 'Bölümi',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _currentCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 12),

              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Senesi',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(
                    '${_date.day.toString().padLeft(2, '0')}.'
                    '${_date.month.toString().padLeft(2, '0')}.'
                    '${_date.year}',
                    style: const TextStyle(color: AppColors.textPrimary),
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

// --- Классы, которые потерялись ---

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _TypeButton({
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

class _CurrencyChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CurrencyChip({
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
