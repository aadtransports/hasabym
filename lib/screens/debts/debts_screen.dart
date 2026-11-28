import 'package:flutter/material.dart';

import '../../models/debt_model.dart';
import '../../services/sync_service.dart';
import '../../services/debt_service.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/fade_slide_in.dart';
import 'add_debt_screen.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  final _service = DebtService();
  final _settings = SettingsService();
  List<DebtModel> _items = [];
  bool _loading = true;
  double _usdRate = 90;
  String _tab = 'owe'; // 'owe' | 'owed'
  bool _showHistory = true; // свернуть/развернуть историю

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final items = await _service.getAll();
    final rate = await _settings.getUsdRate();
    if (!mounted) return;
    setState(() {
      _items = items;
      _usdRate = rate;
      _loading = false;
    });

    SyncService.instance.syncAll().then((_) {
      _service.getAll().then((newItems) {
        if (!mounted) return;
        setState(() {
          _items = newItems;
        });
      });
    });
  }

  Future<void> _openAdd({DebtModel? existing}) async {
    final r = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddDebtScreen(existing: existing, defaultIOwe: _tab == 'owe'),
      ),
    );
    if (r == true) _load();
  }

  Future<void> _togglePaid(DebtModel d) async {
    final updated = DebtModel(
      id: d.id,
      person: d.person,
      amount: d.amount,
      currency: d.currency,
      dueDate: d.dueDate,
      note: d.note,
      isIOwe: d.isIOwe,
      isPaid: !d.isPaid,
      createdAt: d.createdAt,
    );
    await _service.update(updated);
    if (updated.isPaid && d.id != null) {
      await NotificationService.instance.cancel(
        20000 + DateTime.now().millisecondsSinceEpoch % 10000,
      );
    }
    _load();
  }

  Future<void> _delete(DebtModel d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pozmalymy?'),
        content: const Text('Bu bergi pozular. Dowam etmelimi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ýok'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hawa',
              style: TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );
    if (ok == true && d.id != null) {
      await NotificationService.instance.cancel(
        20000 + DateTime.now().millisecondsSinceEpoch % 10000,
      );
      await _service.delete(d.id!);
      _load();
    }
  }

  double _toTmt(DebtModel d) =>
      d.currency == 'USD' ? d.amount * _usdRate : d.amount;

  @override
  Widget build(BuildContext context) {
    // Разделяем по статусу и табу
    final active = _items
        .where((d) => !d.isPaid)
        .where((d) => _tab == 'owe' ? d.isIOwe : !d.isIOwe)
        .toList();

    final history =
        _items
            .where((d) => d.isPaid)
            .where((d) => _tab == 'owe' ? d.isIOwe : !d.isIOwe)
            .toList()
          // Свежие сверху (по updated_at, затем createdAt)
          ..sort((a, b) {
            final au = a.updatedAt ?? a.createdAt;
            final bu = b.updatedAt ?? b.createdAt;
            return bu.compareTo(au);
          });

    // Суммы по активным (для хедеров)
    double totalOwe = 0, totalOwed = 0;
    for (final d in _items) {
      if (d.isPaid) continue;
      if (d.isIOwe) {
        totalOwe += _toTmt(d);
      } else {
        totalOwed += _toTmt(d);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('BERGILER')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Хедеры-табы
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HeaderCard(
                          label: 'Men bergili',
                          value: totalOwe,
                          color: AppColors.expense,
                          active: _tab == 'owe',
                          onTap: () => setState(() => _tab = 'owe'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _HeaderCard(
                          label: 'Maňa bergili',
                          value: totalOwed,
                          color: AppColors.income,
                          active: _tab == 'owed',
                          onTap: () => setState(() => _tab = 'owed'),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // ================= АКТИВНЫЕ =================
                      if (active.isEmpty && history.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'Bergi ýok.\n+ düwmä basyp goşuň.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        )
                      else ...[
                        if (active.isNotEmpty) ...[
                          _SectionLabel(
                            _tab == 'owe'
                                ? 'Men bergili (aktual)'
                                : 'Maňa bergili (aktual)',
                          ),
                          const SizedBox(height: 8),
                          ...List.generate(active.length, (i) {
                            final d = active[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: FadeSlideIn(
                                key: ValueKey(d.id),
                                delay: Duration(
                                  milliseconds: i < 8 ? i * 40 : 0,
                                ),
                                duration: const Duration(milliseconds: 300),
                                offsetY: 12,
                                child: _DebtTile(
                                  debt: d,
                                  toTmt: _toTmt(d),
                                  isHistory: false,
                                  onEdit: () => _openAdd(existing: d),
                                  onTogglePaid: () => _togglePaid(d),
                                  onDelete: () => _delete(d),
                                ),
                              ),
                            );
                          }),
                        ],

                        // ================= ИСТОРИЯ =================
                        if (history.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: () =>
                                setState(() => _showHistory = !_showHistory),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    _showHistory
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _SectionLabel(
                                      'Tamamlanan bergiler (${history.length})',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_showHistory)
                            ...List.generate(history.length, (i) {
                              final d = history[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: FadeSlideIn(
                                  key: ValueKey('h_${d.id}'),
                                  delay: Duration(
                                    milliseconds: i < 8 ? i * 40 : 0,
                                  ),
                                  duration: const Duration(milliseconds: 300),
                                  offsetY: 12,
                                  child: _DebtTile(
                                    debt: d,
                                    toTmt: _toTmt(d),
                                    isHistory: true,
                                    onEdit: () => _openAdd(existing: d),
                                    onTogglePaid: () => _togglePaid(d),
                                    onDelete: () => _delete(d),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ],
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        letterSpacing: 1,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final bool active;
  final VoidCallback onTap;

  const _HeaderCard({
    required this.label,
    required this.value,
    required this.color,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? color.withValues(alpha: 0.12) : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? color : AppColors.divider,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: active ? color : AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${FormatUtils.money(value)} TMT',
                style: TextStyle(
                  color: active ? color : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DebtTile extends StatelessWidget {
  final DebtModel debt;
  final double toTmt;
  final bool isHistory;
  final VoidCallback onEdit;
  final VoidCallback onTogglePaid;
  final VoidCallback onDelete;

  const _DebtTile({
    required this.debt,
    required this.toTmt,
    required this.isHistory,
    required this.onEdit,
    required this.onTogglePaid,
    required this.onDelete,
  });

  String _fmtDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final color = debt.isIOwe ? AppColors.expense : AppColors.income;
    final hasNote = debt.note != null && debt.note!.isNotEmpty;
    final hasDue = debt.dueDate != null;

    // В истории слегка приглушаем карточку
    final bgColor = isHistory ? AppColors.surfaceLight : AppColors.surface;
    final titleColor = isHistory
        ? AppColors.textSecondary
        : AppColors.textPrimary;

    final amountText =
        '${debt.isIOwe ? '−' : '+'}${FormatUtils.money(debt.amount)} ${debt.currency}';

    return Opacity(
      opacity: isHistory ? 0.85 : 1.0,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onEdit,
          onLongPress: onDelete,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Чекбокс оплаты
                GestureDetector(
                  onTap: onTogglePaid,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: color, width: 2),
                    ),
                    child: debt.isPaid
                        ? Icon(Icons.check, size: 18, color: color)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // СТРОКА 1: имя + сумма
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              debt.person,
                              style: TextStyle(
                                color: titleColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                decoration: isHistory
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            fit: FlexFit.loose,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                amountText,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: isHistory
                                      ? AppColors.textSecondary
                                      : color,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (hasNote) ...[
                        const SizedBox(height: 2),
                        Text(
                          debt.note!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (hasDue) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.event_outlined,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Gaýtarmaly: ${_fmtDate(debt.dueDate!)}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      // Для истории — «Ýapyldy» с датой updated_at,
                      // для активных — «Goşulan» с createdAt
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            isHistory
                                ? Icons.check_circle_outline
                                : Icons.add_circle_outline,
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              isHistory
                                  ? 'Ýapyldy: ${_fmtDate(debt.updatedAt ?? debt.createdAt)}'
                                  : 'Goşulan: ${_fmtDate(debt.createdAt)}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (debt.currency == 'USD') ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.currency_exchange,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '≈ ${FormatUtils.money(toTmt)} TMT',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
