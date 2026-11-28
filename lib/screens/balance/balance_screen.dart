import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/transaction_model.dart';
import '../../services/limit_checker.dart';
import '../../services/settings_service.dart';
import '../../services/sync_service.dart';
import '../../services/transaction_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fade_slide_in.dart';
import 'add_transaction_screen.dart';
import 'filter_dialog.dart';
import 'limit_dialog.dart';
import 'stats_screen.dart';

class BalanceScreen extends StatefulWidget {
  const BalanceScreen({super.key});

  @override
  State<BalanceScreen> createState() => _BalanceScreenState();
}

class _BalanceScreenState extends State<BalanceScreen> {
  final _service = TransactionService();
  final _settings = SettingsService();
  List<TransactionModel> _items = [];
  bool _loading = true;

  double _usdRate = 90;
  double _monthlyLimit = 0;
  String _filter = 'all';
  String _sort = 'date_desc';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final items = await _service.getAll();
    final rate = await _settings.getUsdRate();
    final limit = await _settings.getMonthlyLimit();
    final filter = await _settings.getBalansFilter();
    final sort = await _settings.getBalansSort();
    if (!mounted) return;
    setState(() {
      _items = items;
      _usdRate = rate;
      _monthlyLimit = limit;
      _filter = filter;
      _sort = sort;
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

    await LimitChecker.check(notify: true);
  }

  Future<void> _openAdd({TransactionModel? existing}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(existing: existing),
      ),
    );
    if (result == true) _load();
  }

  Future<void> _openFilter() async {
    final result = await showFilterDialog(context, _filter, _sort);
    if (result == null) return;
    await _settings.setBalansFilter(result.filter);
    await _settings.setBalansSort(result.sort);
    setState(() {
      _filter = result.filter;
      _sort = result.sort;
    });
  }

  Future<void> _delete(TransactionModel t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pozmalymy?'),
        content: const Text('Bu ýazgy pozular. Dowam etmelimi?'),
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
    if (ok == true && t.id != null) {
      await _service.delete(t.id!);
      _load();
    }
  }

  Future<void> _editLimit() async {
    final v = await showLimitDialog(context, _monthlyLimit);
    if (v == null) return;
    await _settings.setMonthlyLimit(v);
    setState(() => _monthlyLimit = v);
  }

  double _toTmt(TransactionModel t) => t.amountInTmt(usdRate: _usdRate);

  List<TransactionModel> get _filteredSorted {
    final list = _items.where((t) {
      if (_filter == 'income') return t.type == TxType.income;
      if (_filter == 'expense') return t.type == TxType.expense;
      return true;
    }).toList();

    switch (_sort) {
      case 'date_asc':
        list.sort((a, b) => a.date.compareTo(b.date));
        break;
      case 'amount_desc':
        list.sort(
          (a, b) => b
              .amountInTmt(usdRate: _usdRate)
              .compareTo(a.amountInTmt(usdRate: _usdRate)),
        );
        break;
      case 'amount_asc':
        list.sort(
          (a, b) => a
              .amountInTmt(usdRate: _usdRate)
              .compareTo(b.amountInTmt(usdRate: _usdRate)),
        );
        break;
      case 'date_desc':
      default:
        list.sort((a, b) => b.date.compareTo(a.date));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    double income = 0;
    double expense = 0;
    for (final t in _items) {
      if (t.type == TxType.income) {
        income += _toTmt(t);
      } else {
        expense += _toTmt(t);
      }
    }
    final balance = income - expense;

    final now = DateTime.now();
    double monthExpense = 0;
    for (final t in _items) {
      if (t.type == TxType.expense &&
          t.date.year == now.year &&
          t.date.month == now.month) {
        monthExpense += _toTmt(t);
      }
    }
    final limitLeft = _monthlyLimit - monthExpense;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day + 1;
    final perDay = limitLeft > 0 ? limitLeft / daysLeft : 0.0;

    final fmt = NumberFormat('#,##0', 'ru');
    final list = _filteredSorted;
    final hasActiveFilter = _filter != 'all' || _sort != 'date_desc';

    return Scaffold(
      appBar: AppBar(
        title: const Text('BALANS'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color: hasActiveFilter ? AppColors.gold : null,
            ),
            tooltip: 'Filter',
            onPressed: _openFilter,
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Statistika',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StatsScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                        border: Border.all(color: AppColors.divider),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.shadow,
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Umumy hasabym',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${fmt.format(balance)} TMT',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: balance >= 0
                                  ? AppColors.textPrimary
                                  : AppColors.expense,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _MiniStat(
                                  label: 'Girdeji',
                                  value: fmt.format(income),
                                  color: AppColors.income,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MiniStat(
                                  label: 'Çykdajy',
                                  value: fmt.format(expense),
                                  color: AppColors.expense,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _LimitCard(
                      limit: _monthlyLimit,
                      spent: monthExpense,
                      left: limitLeft,
                      perDay: perDay,
                      daysLeft: daysLeft,
                      fmt: fmt,
                      onEdit: _editLimit,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: Divider(height: 1, color: AppColors.divider),
                ),
                if (list.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Ýazgy ýok.\n+ düwmä basyp goşuň.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final t = list[i];
                        final delayMs = (i < 8 ? i * 40 : 0);
                        return FadeSlideIn(
                          key: ValueKey(t.id),
                          delay: Duration(milliseconds: delayMs),
                          duration: const Duration(milliseconds: 300),
                          offsetY: 12,
                          child: Dismissible(
                            key: ValueKey('tx_${t.id}'),
                            direction: DismissDirection.horizontal,
                            background: _SwipeBg(
                              color: AppColors.income,
                              icon: Icons.edit_outlined,
                              label: 'Üýtget',
                              align: Alignment.centerLeft,
                            ),
                            secondaryBackground: _SwipeBg(
                              color: AppColors.expense,
                              icon: Icons.delete_outline,
                              label: 'Poz',
                              align: Alignment.centerRight,
                            ),
                            confirmDismiss: (direction) async {
                              if (direction == DismissDirection.startToEnd) {
                                await _openAdd(existing: t);
                                return false;
                              } else {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    backgroundColor: AppColors.surface,
                                    title: const Text('Pozmalymy?'),
                                    content: const Text(
                                      'Bu ýazgy pozular. Dowam etmelimi?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Ýok'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text(
                                          'Hawa',
                                          style: TextStyle(
                                            color: AppColors.expense,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true) {
                                  if (t.id != null) {
                                    await _service.delete(t.id!);
                                  }
                                  return true;
                                }
                                return false;
                              }
                            },
                            onDismissed: (_) => _load(),
                            child: _TxTile(
                              tx: t,
                              toTmt: _toTmt(t),
                              onEdit: () => _openAdd(existing: t),
                              onDelete: () => _delete(t),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SwipeBg extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final Alignment align;

  const _SwipeBg({
    required this.color,
    required this.icon,
    required this.label,
    required this.align,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: align,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12, letterSpacing: 1),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  final TransactionModel tx;
  final double toTmt;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TxTile({
    required this.tx,
    required this.toTmt,
    required this.onEdit,
    required this.onDelete,
  });

  String _fmtDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == TxType.income;
    final color = isIncome ? AppColors.income : AppColors.expense;
    final dateStr = _fmtDate(tx.date);
    final hasNote = tx.note != null && tx.note!.isNotEmpty;

    final amountText =
        '${isIncome ? '+' : '−'}${NumberFormat('#,##0', 'ru').format(tx.amount)} ${tx.currency}';

    return Material(
      color: AppColors.surface,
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
              // Иконка
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              // Правая часть — колонка с 3 строками
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // СТРОКА 1: категория (слева, может сжиматься) + сумма (справа, всегда полностью видна)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Категория — Expanded, чтобы уступать место сумме
                        Expanded(
                          child: Text(
                            tx.category,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Сумма — не Expanded, не ellipsis:
                        // если не влезает — FittedBox уменьшит шрифт, но покажет полностью
                        Flexible(
                          fit: FlexFit.loose,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              amountText,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // СТРОКА 2: заметка (если есть)
                    if (hasNote) ...[
                      const SizedBox(height: 2),
                      Text(
                        tx.note!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    // СТРОКА 3: дата слева + ≈ TMT справа (если USD)
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            dateStr,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (tx.currency == 'USD') ...[
                          const SizedBox(width: 8),
                          Flexible(
                            fit: FlexFit.loose,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                '≈ ${toTmt.toStringAsFixed(0)} TMT',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LimitCard extends StatelessWidget {
  final double limit;
  final double spent;
  final double left;
  final double perDay;
  final int daysLeft;
  final NumberFormat fmt;
  final VoidCallback onEdit;

  const _LimitCard({
    required this.limit,
    required this.spent,
    required this.left,
    required this.perDay,
    required this.daysLeft,
    required this.fmt,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    if (limit <= 0) {
      return Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: AppColors.divider),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.savings_outlined,
                  color: AppColors.gold,
                  size: 22,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Aýlyk limit goýmak',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
    }

    final progress = (spent / limit).clamp(0.0, 1.0);
    final isOver = left < 0;
    final isLow = !isOver && left < limit * 0.2;
    final barColor = isOver
        ? AppColors.expense
        : (isLow ? const Color(0xFFD9A441) : AppColors.income);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.divider),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.savings_outlined, color: barColor, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Aýlyk limit',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        letterSpacing: 1,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${fmt.format(left)} / ${fmt.format(limit)} TMT',
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: barColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceLight,
                  valueColor: AlwaysStoppedAnimation(barColor),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    'Çykdajy: ${fmt.format(spent)} TMT',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (isOver)
                    Text(
                      'Limitden geçdi!',
                      style: TextStyle(
                        color: AppColors.expense,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    )
                  else
                    Text(
                      'Günde sowarlyk ≈ ${fmt.format(perDay)} TMT · $daysLeft gün',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
