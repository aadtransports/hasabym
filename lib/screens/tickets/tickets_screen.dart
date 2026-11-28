import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/ticket_model.dart';
import '../../services/sync_service.dart';
import '../../services/ticket_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fade_slide_in.dart';
import 'add_ticket_screen.dart';
import 'tickets_stats_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  final _service = TicketService();
  List<TicketModel> _items = [];
  bool _loading = true;
  bool _showOld = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    // Локальные данные сразу
    final items = await _service.getAll();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });

    // Синхронизация в фоне
    SyncService.instance.syncAll().then((_) {
      _service.getAll().then((newItems) {
        if (!mounted) return;
        setState(() {
          _items = newItems;
        });
      });
    });
  }

  Future<void> _openAdd({TicketModel? existing}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTicketScreen(existing: existing)),
    );
    if (result == true) _load();
  }

  Future<void> _delete(TicketModel t) async {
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
    int totalQty = 0;
    double totalProfit = 0;
    for (final t in _items) {
      totalQty += t.quantity;
      totalProfit += t.totalProfit;
    }
    final fmt = NumberFormat('#,##0', 'ru');
    final profitOld = (totalProfit * TicketModel.oldMultiplier).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('PUTÝOWKA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Statistika',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TicketsStatsScreen()),
              );
              _load();
            },
          ),
          IconButton(
            icon: Icon(_showOld ? Icons.history : Icons.payments_outlined),
            tooltip: _showOld ? 'Täze manatda' : 'Köne manatda',
            onPressed: () => setState(() => _showOld = !_showOld),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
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
                          'Arassa girdeji',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _showOld
                              ? _fmt(profitOld)
                              : '${fmt.format(totalProfit)} TMT',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: AppColors.income,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Jemi putýowkalar: $totalQty sany',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),
                Expanded(
                  child: _items.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'Putýowka ýok.\n+ düwmä basyp goşuň.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final t = _items[i];
                            final delayMs = (i < 8 ? i * 40 : 0);
                            return FadeSlideIn(
                              key: ValueKey(t.id),
                              delay: Duration(milliseconds: delayMs),
                              duration: const Duration(milliseconds: 300),
                              offsetY: 12,
                              child: _TicketTile(
                                ticket: t,
                                showOld: _showOld,
                                fmt: _fmt,
                                onEdit: () => _openAdd(existing: t),
                                onDelete: () => _delete(t),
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

class _TicketTile extends StatelessWidget {
  final TicketModel ticket;
  final bool showOld;
  final String Function(int) fmt;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TicketTile({
    required this.ticket,
    required this.showOld,
    required this.fmt,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr =
        '${ticket.date.day.toString().padLeft(2, '0')}.${ticket.date.month.toString().padLeft(2, '0')}.${ticket.date.year}';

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
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.purple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.purple,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ticket.quantity} putýowka · $dateStr',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jemi: ${showOld ? fmt(ticket.totalRevenueOld) : '${fmt(ticket.totalRevenue.toInt())} TMT'}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    showOld
                        ? '+${fmt(ticket.totalProfitOld)}'
                        : '+${fmt(ticket.totalProfit.toInt())} TMT',
                    style: const TextStyle(
                      color: AppColors.income,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const Text(
                    'girdeji',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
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
