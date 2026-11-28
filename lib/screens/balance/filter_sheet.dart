import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Результат выбора фильтра и сортировки.
class BalansFilterResult {
  final String filter; // 'all' | 'income' | 'expense'
  final String sort; // 'new' | 'old' | 'big' | 'small'

  const BalansFilterResult({required this.filter, required this.sort});
}

/// Нижняя панель с выбором фильтра и сортировки.
Future<BalansFilterResult?> showFilterSheet(
  BuildContext context, {
  required String currentFilter,
  required String currentSort,
}) {
  String filter = currentFilter;
  String sort = currentSort;

  return showModalBottomSheet<BalansFilterResult>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Görkez',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    _Chip(
                      label: 'Ähli',
                      active: filter == 'all',
                      onTap: () => setState(() => filter = 'all'),
                    ),
                    _Chip(
                      label: 'Diňe girdeji',
                      active: filter == 'income',
                      color: AppColors.income,
                      onTap: () => setState(() => filter = 'income'),
                    ),
                    _Chip(
                      label: 'Diňe çykdajy',
                      active: filter == 'expense',
                      color: AppColors.expense,
                      onTap: () => setState(() => filter = 'expense'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Tertiple',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Chip(
                      label: 'Iň täze',
                      active: sort == 'new',
                      onTap: () => setState(() => sort = 'new'),
                    ),
                    _Chip(
                      label: 'Iň köne',
                      active: sort == 'old',
                      onTap: () => setState(() => sort = 'old'),
                    ),
                    _Chip(
                      label: 'Iň uly',
                      active: sort == 'big',
                      onTap: () => setState(() => sort = 'big'),
                    ),
                    _Chip(
                      label: 'Iň kiçi',
                      active: sort == 'small',
                      onTap: () => setState(() => sort = 'small'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(
                      ctx,
                      BalansFilterResult(filter: filter, sort: sort),
                    ),
                    child: const Text('Ýatda sakla'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      );
    },
  );
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final Color? color;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.active,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.gold;
    return Material(
      color: active ? c.withValues(alpha: 0.18) : AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active ? c : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? c : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
