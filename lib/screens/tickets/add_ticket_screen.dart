import 'package:flutter/material.dart';

import '../../models/ticket_model.dart';
import '../../services/ticket_service.dart';
import '../../theme/app_theme.dart';

class AddTicketScreen extends StatefulWidget {
  final TicketModel? existing;

  const AddTicketScreen({super.key, this.existing});

  @override
  State<AddTicketScreen> createState() => _AddTicketScreenState();
}

class _AddTicketScreenState extends State<AddTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _service = TicketService();

  DateTime _date = DateTime.now();
  bool _showOld = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _qtyCtrl.text = widget.existing!.quantity.toString();
      _date = widget.existing!.date;
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final qty = int.parse(_qtyCtrl.text);
    final t = TicketModel(id: widget.existing?.id, date: _date, quantity: qty);
    if (_isEditing) {
      await _service.update(t);
    } else {
      await _service.insert(t);
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  int get _qty => int.tryParse(_qtyCtrl.text) ?? 0;

  String _fmt(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final preview = TicketModel(date: _date, quantity: _qty);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Üýtgetmek' : 'Putýowka goşmak')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Дата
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

              // Количество
              TextFormField(
                controller: _qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Putýowka sany',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Sany ýazyň';
                  final n = int.tryParse(v);
                  if (n == null || n <= 0) return 'Dogry san giriziň';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Превью расчёта
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Hasap',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        // Переключатель TMT / старые
                        GestureDetector(
                          onTap: () => setState(() => _showOld = !_showOld),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _showOld ? 'Köne manat' : 'TMT',
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Line(
                      label: 'Jemi bahasy ($_qty × 300)',
                      value: _showOld
                          ? _fmt(preview.totalRevenueOld)
                          : '${_fmt(preview.totalRevenue.toInt())} TMT',
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(height: 6),
                    _Line(
                      label: 'Salgyt ($_qty × 100)',
                      value: _showOld
                          ? _fmt(preview.totalTaxOld)
                          : '${_fmt(preview.totalTax.toInt())} TMT',
                      color: AppColors.expense,
                    ),
                    const Divider(height: 20, color: AppColors.divider),
                    _Line(
                      label: 'Arassa girdeji ($_qty × 200)',
                      value: _showOld
                          ? _fmt(preview.totalProfitOld)
                          : '${_fmt(preview.totalProfit.toInt())} TMT',
                      color: AppColors.income,
                      bold: true,
                    ),
                  ],
                ),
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

class _Line extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool bold;

  const _Line({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: bold ? 15 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
