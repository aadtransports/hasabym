import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/ticket_model.dart';
import '../../services/ticket_service.dart';
import '../../theme/app_theme.dart';

class TicketsStatsScreen extends StatefulWidget {
  const TicketsStatsScreen({super.key});

  @override
  State<TicketsStatsScreen> createState() => _TicketsStatsScreenState();
}

class _TicketsStatsScreenState extends State<TicketsStatsScreen> {
  final _service = TicketService();
  bool _loading = true;
  List<TicketModel> _all = [];
  int _viewYear = DateTime.now().year;
  bool _showOld = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await _service.getAll();
    if (!mounted) return;
    setState(() {
      _all = items;
      _loading = false;
    });
  }

  String _fmt(num v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  String _monthName(int m) {
    const names = [
      'Ýan',
      'Few',
      'Mar',
      'Apr',
      'Maý',
      'Iýun',
      'Iýul',
      'Awg',
      'Sen',
      'Okt',
      'Noý',
      'Dek',
    ];
    return names[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    final fmtN = NumberFormat('#,##0', 'ru');
    final now = DateTime.now();

    // ---- Текущий месяц: по дням (только если смотрим текущий год) ----
    final showMonthChart = _viewYear == now.year;
    final monthItems = showMonthChart
        ? _all
              .where(
                (t) => t.date.year == _viewYear && t.date.month == now.month,
              )
              .toList()
        : <TicketModel>[];
    final daysInMonth = DateTime(_viewYear, now.month + 1, 0).day;
    final byDay = List<double>.filled(daysInMonth, 0);
    int monthQty = 0;
    double monthProfit = 0;
    for (final t in monthItems) {
      final d = t.date.day - 1;
      if (d >= 0 && d < daysInMonth) byDay[d] += t.totalProfit;
      monthQty += t.quantity;
      monthProfit += t.totalProfit;
    }
    final maxDay = byDay.fold<double>(0, (m, v) => v > m ? v : m);

    // ---- Текущий год: по месяцам ----
    final yearItems = _all.where((t) => t.date.year == _viewYear).toList();
    final byMonth = List<double>.filled(12, 0);
    final qtyByMonth = List<int>.filled(12, 0);
    for (final t in yearItems) {
      byMonth[t.date.month - 1] += t.totalProfit;
      qtyByMonth[t.date.month - 1] += t.quantity;
    }
    final maxMonth = byMonth.fold<double>(0, (m, v) => v > m ? v : m);

    return Scaffold(
      // AppBar чистая, кнопка Назад на месте
      appBar: AppBar(
        title: const Text('STATISTIKA'),
        actions: [
          IconButton(
            icon: Icon(_showOld ? Icons.history : Icons.payments_outlined),
            tooltip: _showOld ? 'Täze manatda' : 'Köne manatda',
            onPressed: () => setState(() => _showOld = !_showOld),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // КРАСИВЫЙ ПЕРЕКЛЮЧАТЕЛЬ ГОДОВ
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.chevron_left,
                            color: AppColors.gold,
                          ),
                          onPressed: () {
                            setState(() => _viewYear--);
                            _load();
                          },
                        ),
                        Text(
                          '$_viewYear ýyl',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.chevron_right,
                            color: _viewYear < now.year
                                ? AppColors.gold
                                : AppColors.divider,
                          ),
                          onPressed: _viewYear < now.year
                              ? () {
                                  setState(() => _viewYear++);
                                  _load();
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),

                // ОСНОВНОЙ КОНТЕНТ
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // ---- Итог за месяц ----
                      _BigCard(
                        title: 'Şu aý · ${_monthName(now.month)} $_viewYear',
                        mainValue: _showOld
                            ? _fmt(monthProfit * TicketModel.oldMultiplier)
                            : '${fmtN.format(monthProfit)} TMT',
                        subtitle: 'Jemi putýowkalar: $monthQty sany',
                      ),
                      const SizedBox(height: 20),

                      // ---- График по дням (только для текущего года) ----
                      if (showMonthChart) ...[
                        const _Title('Şu aýyň günleri boýunça'),
                        const SizedBox(height: 12),
                        _ChartCard(
                          height: 220,
                          child: monthQty == 0
                              ? const Center(
                                  child: Text(
                                    'Bu aýda putýowka ýok.',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                )
                              : BarChart(
                                  BarChartData(
                                    alignment: BarChartAlignment.spaceAround,
                                    maxY: maxDay == 0 ? 100 : maxDay * 1.2,
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    titlesData: _bottomTitles(
                                      daysInMonth,
                                      5,
                                      (v) => '$v',
                                    ),
                                    barTouchData: _tooltip(
                                      (x, y) =>
                                          '${x + 1}-nji gün\n${_showOld ? _fmt(y * TicketModel.oldMultiplier) : fmtN.format(y)} ${_showOld ? "" : "TMT"}',
                                    ),
                                    barGroups: List.generate(daysInMonth, (i) {
                                      return BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: byDay[i],
                                            width: 6,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                            color: AppColors.purple,
                                            backDrawRodData:
                                                BackgroundBarChartRodData(
                                                  show: true,
                                                  toY: maxDay == 0
                                                      ? 100
                                                      : maxDay * 1.2,
                                                  color: AppColors.surfaceLight,
                                                ),
                                          ),
                                        ],
                                      );
                                    }),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // ---- График по месяцам ----
                      _Title('Aýlar boýunça ($_viewYear)'),
                      const SizedBox(height: 12),
                      _ChartCard(
                        height: 220,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: maxMonth == 0 ? 100 : maxMonth * 1.2,
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 22,
                                  getTitlesWidget: (v, meta) {
                                    final m = v.toInt();
                                    if (m < 1 || m > 12) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        _monthName(m),
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 10,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barTouchData: _tooltip(
                              (x, y) =>
                                  '${_monthName(x + 1)}: ${_showOld ? _fmt(y * TicketModel.oldMultiplier) : fmtN.format(y)}${_showOld ? "" : " TMT"}\nJemi: ${qtyByMonth[x]} sany',
                            ),
                            barGroups: List.generate(12, (i) {
                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: byMonth[i],
                                    width: 12,
                                    borderRadius: BorderRadius.circular(3),
                                    color: AppColors.gold,
                                    backDrawRodData: BackgroundBarChartRodData(
                                      show: true,
                                      toY: maxMonth == 0 ? 100 : maxMonth * 1.2,
                                      color: AppColors.surfaceLight,
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  FlTitlesData _bottomTitles(
    int count,
    int interval,
    String Function(int) label,
  ) {
    return FlTitlesData(
      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 20,
          interval: interval.toDouble(),
          getTitlesWidget: (v, meta) {
            final d = v.toInt();
            if (d < 1 || d > count) return const SizedBox.shrink();
            if (d % interval != 0 && d != 1 && d != count) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                label(d),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  BarTouchData _tooltip(String Function(int x, double y) build) {
    return BarTouchData(
      enabled: true,
      touchTooltipData: BarTouchTooltipData(
        getTooltipColor: (_) => AppColors.surfaceLight,
        getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
          build(group.x, rod.toY),
          const TextStyle(color: AppColors.textPrimary, fontSize: 12),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String text;
  const _Title(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _BigCard extends StatelessWidget {
  final String title;
  final String mainValue;
  final String subtitle;

  const _BigCard({
    required this.title,
    required this.mainValue,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            mainValue,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.income,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final double height;
  final Widget child;

  const _ChartCard({required this.height, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );
  }
}
