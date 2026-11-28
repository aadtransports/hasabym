import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/transaction_model.dart';
import '../../services/settings_service.dart';
import '../../services/transaction_service.dart';
import '../../theme/app_theme.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _service = TransactionService();
  final _settings = SettingsService();

  bool _loading = true;
  double _usdRate = 90;
  List<TransactionModel> _items = [];

  DateTime _viewMonth = DateTime.now();

  static const _categoryColors = [
    Color(0xFFC9A24B),
    Color(0xFF7C5CBF),
    Color(0xFF4CAF88),
    Color(0xFFCC5C5C),
    Color(0xFF5C8DC9),
    Color(0xFFC97C5C),
    Color(0xFF9E9E9E),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rate = await _settings.getUsdRate();
    final items = await _service.getByMonth(_viewMonth.year, _viewMonth.month);
    if (!mounted) return;
    setState(() {
      _usdRate = rate;
      _items = items.where((t) => t.type == TxType.expense).toList();
      _loading = false;
    });
  }

  double _toTmt(TransactionModel t) => t.amountInTmt(usdRate: _usdRate);

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'ru');
    final now = DateTime.now();

    final totalExpense = _items.fold<double>(0, (sum, t) => sum + _toTmt(t));

    final Map<String, double> byCategory = {};
    for (final t in _items) {
      byCategory[t.category] = (byCategory[t.category] ?? 0) + _toTmt(t);
    }
    final sortedCategories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final List<double> byDay = List.filled(daysInMonth, 0);
    for (final t in _items) {
      final d = t.date.day - 1;
      if (d >= 0 && d < daysInMonth) {
        byDay[d] += _toTmt(t);
      }
    }
    final maxDay = byDay.fold<double>(0, (m, v) => v > m ? v : m);

    return Scaffold(
      // AppBar чистая, кнопка Назад на месте
      appBar: AppBar(title: const Text('STATISTIKA')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // КРАСИВЫЙ ПЕРЕКЛЮЧАТЕЛЬ МЕСЯЦЕВ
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
                            setState(() {
                              _viewMonth = DateTime(
                                _viewMonth.year,
                                _viewMonth.month - 1,
                              );
                            });
                            _load();
                          },
                        ),
                        Text(
                          '${_monthName(_viewMonth.month)} ${_viewMonth.year}',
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
                            color:
                                (_viewMonth.year < now.year ||
                                    (_viewMonth.year == now.year &&
                                        _viewMonth.month < now.month))
                                ? AppColors.gold
                                : AppColors.divider,
                          ),
                          onPressed:
                              _viewMonth.year < now.year ||
                                  (_viewMonth.year == now.year &&
                                      _viewMonth.month < now.month)
                              ? () {
                                  setState(() {
                                    _viewMonth = DateTime(
                                      _viewMonth.year,
                                      _viewMonth.month + 1,
                                    );
                                  });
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
                  child: _items.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'Bu aýda çykdajy ýok.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _SectionTitle(
                              title: 'Jemi çykdajy',
                              subtitle:
                                  '${_monthName(_viewMonth.month)} ${_viewMonth.year}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${fmt.format(totalExpense)} TMT',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const _SectionTitle(title: 'Kategoriýa boýunça'),
                            const SizedBox(height: 12),
                            Container(
                              height: 260,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: PieChart(
                                      PieChartData(
                                        sectionsSpace: 2,
                                        centerSpaceRadius: 40,
                                        startDegreeOffset: -90,
                                        sections: _buildPieSections(
                                          sortedCategories,
                                          totalExpense,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: ListView.builder(
                                      itemCount: sortedCategories.length,
                                      itemBuilder: (_, i) {
                                        final e = sortedCategories[i];
                                        final color =
                                            _categoryColors[i %
                                                _categoryColors.length];
                                        final pct = totalExpense > 0
                                            ? (e.value / totalExpense * 100)
                                            : 0;
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 10,
                                                height: 10,
                                                decoration: BoxDecoration(
                                                  color: color,
                                                  borderRadius:
                                                      BorderRadius.circular(2),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  e.key,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontSize: 12,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Text(
                                                '${pct.toStringAsFixed(0)}%',
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            const _SectionTitle(title: 'Günler boýunça'),
                            const SizedBox(height: 12),
                            Container(
                              height: 220,
                              padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: BarChart(
                                BarChartData(
                                  alignment: BarChartAlignment.spaceAround,
                                  maxY: maxDay == 0 ? 100 : maxDay * 1.2,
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
                                        reservedSize: 20,
                                        interval: 5,
                                        getTitlesWidget: (value, meta) {
                                          final d = value.toInt();
                                          if (d < 1 || d > daysInMonth) {
                                            return const SizedBox.shrink();
                                          }
                                          if (d % 5 != 0 &&
                                              d != 1 &&
                                              d != daysInMonth) {
                                            return const SizedBox.shrink();
                                          }
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 4,
                                            ),
                                            child: Text(
                                              '$d',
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
                                  barTouchData: BarTouchData(
                                    enabled: true,
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipColor: (_) =>
                                          AppColors.surfaceLight,
                                      getTooltipItem:
                                          (group, groupIndex, rod, rodIndex) {
                                            return BarTooltipItem(
                                              '${group.x + 1}-nji gün\n${fmt.format(rod.toY)} TMT',
                                              const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 12,
                                              ),
                                            );
                                          },
                                    ),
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
                                          color: AppColors.gold,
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
                            const SizedBox(height: 24),
                          ],
                        ),
                ),
              ],
            ),
    );
  }

  List<PieChartSectionData> _buildPieSections(
    List<MapEntry<String, double>> sortedCategories,
    double total,
  ) {
    if (sortedCategories.isEmpty || total <= 0) return [];
    final top = sortedCategories.take(6).toList();
    final rest = sortedCategories.skip(6).toList();
    final List<MapEntry<String, double>> display = [...top];
    if (rest.isNotEmpty) {
      final restSum = rest.fold<double>(0, (s, e) => s + e.value);
      display.add(MapEntry('Başga', restSum));
    }
    return List.generate(display.length, (i) {
      final e = display[i];
      final pct = total > 0 ? (e.value / total * 100) : 0;
      final color = _categoryColors[i % _categoryColors.length];
      return PieChartSectionData(
        value: e.value,
        color: color,
        radius: 60,
        title: pct >= 5 ? '${pct.toStringAsFixed(0)}%' : '',
        titleStyle: const TextStyle(
          color: AppColors.background,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );
    });
  }

  String _monthName(int m) {
    const names = [
      'Ýanwar',
      'Fewral',
      'Mart',
      'Aprel',
      'Maý',
      'Iýun',
      'Iýul',
      'Awgust',
      'Sentýabr',
      'Oktýabr',
      'Noýabr',
      'Dekabr',
    ];
    return names[m - 1];
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _SectionTitle({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}
