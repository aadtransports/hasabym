import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/goal_model.dart';
import '../../models/goal_history_model.dart';
import '../../services/sync_service.dart';
import '../../services/goal_service.dart';
import '../../services/goal_history_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/fade_slide_in.dart';
import 'add_goal_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final _service = GoalService();
  final _historyService = GoalHistoryService();

  List<GoalModel> _items = [];
  List<GoalHistoryModel> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final items = await _service.getAll();
    final history = await _historyService.getAll();
    if (!mounted) return;
    setState(() {
      _items = items;
      _history = history;
      _loading = false;
    });

    SyncService.instance.syncAll().then((_) {
      _service.getAll().then((newItems) {
        _historyService.getAll().then((newHistory) {
          if (!mounted) return;
          setState(() {
            _items = newItems;
            _history = newHistory;
          });
        });
      });
    });
  }

  Future<void> _openAdd({GoalModel? existing}) async {
    final r = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddGoalScreen(existing: existing)),
    );
    if (r == true) _load();
  }

  Future<void> _delete(GoalModel g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pozmalymy?'),
        content: const Text('Bu maksat pozular. Dowam etmelimi?'),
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
    if (ok == true && g.id != null) {
      await _service.delete(g.id!);
      _load();
    }
  }

  /// Удаляет запись истории (Goşulan & aýrylan pullar).
  /// Возвращает true, если удалено — чтобы Dismissible убрал строку.
  Future<bool> _deleteHistory(GoalHistoryModel h) async {
    if (h.id == null) {
      // Запись без id (старые данные) — удаляем только из UI.
      if (!mounted) return false;
      setState(() {
        _history = _history.where((x) => x.id != h.id).toList();
      });
      return true;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pozmalymy?'),
        content: const Text(
          'Bu taryhy ýazgy pozular. Maksadyň jemi üýtgemeýär, '
          'diňe taryhdan aýrylýar. Dowam etmelimi?',
        ),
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
    if (ok != true) return false;
    await _historyService.delete(h.id!);
    if (!mounted) return false;
    setState(() {
      _history = _history.where((x) => x.id != h.id).toList();
    });
    return true;
  }

  Future<void> _deposit(GoalModel g) async {
    final result = await showDialog<double>(
      context: context,
      builder: (_) => const _AmountDialog(title: 'Pul goşmak'),
    );
    if (result == null) return;

    final newSaved = g.saved + result;
    final updated = g.copyWith(saved: newSaved);
    final reachedGoal = !g.isDone && updated.isDone && !g.notified;

    if (reachedGoal) {
      await _service.update(updated.copyWith(notified: true));
    } else {
      await _service.update(updated);
    }

    if (g.id != null) {
      await _historyService.insert(
        GoalHistoryModel(
          goalId: g.id!,
          amount: result,
          isDeposit: true,
          date: DateTime.now(),
        ),
      );
    }

    await _load();

    if (reachedGoal && mounted) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        final notifId = 30000 + DateTime.now().millisecondsSinceEpoch % 10000;
        await NotificationService.instance.showNow(
          id: notifId,
          title: 'Maksada ýetdiňiz! 🎉',
          body: g.title,
        );
      }
    }
  }

  Future<void> _withdraw(GoalModel g) async {
    final result = await showDialog<double>(
      context: context,
      builder: (_) => const _AmountDialog(title: 'Pul çykarmak'),
    );
    if (result == null) return;

    final newSaved = (g.saved - result).clamp(0.0, double.infinity);
    final updated = g.copyWith(saved: newSaved);
    await _service.update(updated);

    if (g.id != null) {
      await _historyService.insert(
        GoalHistoryModel(
          goalId: g.id!,
          amount: result,
          isDeposit: false,
          date: DateTime.now(),
        ),
      );
    }

    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MAKSATLAR')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_items.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Maksat ýok.\n+ düwmä basyp goşuň.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  )
                else
                  ...List.generate(_items.length, (i) {
                    final g = _items[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FadeSlideIn(
                        key: ValueKey(g.id),
                        delay: Duration(milliseconds: i < 8 ? i * 60 : 0),
                        duration: const Duration(milliseconds: 320),
                        offsetY: 16,
                        child: _GoalCard(
                          goal: g,
                          onEdit: () => _openAdd(existing: g),
                          onDelete: () => _delete(g),
                          onDeposit: () => _deposit(g),
                          onWithdraw: () => _withdraw(g),
                        ),
                      ),
                    );
                  }),

                if (_history.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Goşulan & aýrylan pullar',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(_history.length, (i) {
                    final h = _history[i];
                    final goalTitle = _items
                        .firstWhere(
                          (g) => g.id == h.goalId,
                          orElse: () => GoalModel(
                            title: 'Pozulan maksatlar',
                            target: 0,
                            createdAt: DateTime.now(),
                          ),
                        )
                        .title;

                    // Уникальный ключ: если id null, используем комбинацию
                    final key =
                        h.id ??
                        '${h.goalId}_${h.date.millisecondsSinceEpoch}_$i';

                    return Dismissible(
                      key: ValueKey('hist_$key'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          color: AppColors.expense,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              'Poz',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      confirmDismiss: (_) => _deleteHistory(h),
                      child: _HistoryTile(
                        history: h,
                        goalTitle: goalTitle,
                        onLongPress: () => _deleteHistory(h),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }
}

class _AmountDialog extends StatefulWidget {
  final String title;
  const _AmountDialog({required this.title});

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(_ctrl.text.replaceAll(',', '.'));
    if (v != null && v > 0) {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Mukdar'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Ýok'),
        ),
        TextButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  final GoalModel goal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;

  const _GoalCard({
    required this.goal,
    required this.onEdit,
    required this.onDelete,
    required this.onDeposit,
    required this.onWithdraw,
  });

  @override
  Widget build(BuildContext context) {
    final done = goal.isDone;
    final color = done ? AppColors.income : AppColors.gold;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onEdit,
        onLongPress: onDelete,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: done ? AppColors.income : AppColors.divider,
              width: done ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    done ? Icons.check_circle : Icons.flag,
                    color: color,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      goal.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${(goal.progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: goal.progress,
                  minHeight: 10,
                  backgroundColor: AppColors.surfaceLight,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${FormatUtils.money(goal.saved)} / ${FormatUtils.money(goal.target)} ${goal.currency}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (!done)
                    Text(
                      'galdy: ${FormatUtils.money(goal.remaining)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Girdeji Goşmak'),
                      onPressed: onDeposit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.income,
                        side: const BorderSide(color: AppColors.income),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.remove, size: 18),
                      label: const Text('Çykdajy goşmak'),
                      onPressed: onWithdraw,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.expense,
                        side: const BorderSide(color: AppColors.expense),
                      ),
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

class _HistoryTile extends StatelessWidget {
  final GoalHistoryModel history;
  final String goalTitle;
  final VoidCallback onLongPress;

  const _HistoryTile({
    required this.history,
    required this.goalTitle,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDep = history.isDeposit;
    final color = isDep ? AppColors.income : AppColors.expense;
    final fmt = DateFormat('dd.MM.yyyy HH:mm');

    // Material + InkWell: onLongPress срабатывает, но не блокирует свайп Dismissible
    return Material(
      color: AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                isDep ? Icons.add_circle_outline : Icons.remove_circle_outline,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goalTitle,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      fmt.format(history.date),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${isDep ? '+' : '−'}${FormatUtils.money(history.amount)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
