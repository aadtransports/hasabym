import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class FilterResult {
  final String filter;
  final String sort;
  FilterResult(this.filter, this.sort);
}

Future<FilterResult?> showFilterDialog(
  BuildContext context,
  String currentFilter,
  String currentSort,
) {
  String filter = currentFilter;
  String sort = currentSort;

  return showModalBottomSheet<FilterResult>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled:
        true, // Позволяет меню занимать больше места при необходимости
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) => ConstrainedBox(
          // Ограничиваем максимальную высоту, чтобы не перекрывать весь экран
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            // Позволяет скроллить, если не помещается
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              // Добавляем отступ снизу, чтобы учесть системные кнопки навигации
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Görkeziş',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      'Ählisi',
                      'all',
                      filter == 'all',
                      (v) => setState(() => filter = v),
                    ),
                    _chip(
                      'Girdeji',
                      'income',
                      filter == 'income',
                      (v) => setState(() => filter = v),
                    ),
                    _chip(
                      'Çykdajy',
                      'expense',
                      filter == 'expense',
                      (v) => setState(() => filter = v),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Tertip',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      'Täze öň',
                      'date_desc',
                      sort == 'date_desc',
                      (v) => setState(() => sort = v),
                    ),
                    _chip(
                      'Köne öň',
                      'date_asc',
                      sort == 'date_asc',
                      (v) => setState(() => sort = v),
                    ),
                    _chip(
                      'Uly mukdar',
                      'amount_desc',
                      sort == 'amount_desc',
                      (v) => setState(() => sort = v),
                    ),
                    _chip(
                      'Kiçi mukdar',
                      'amount_asc',
                      sort == 'amount_asc',
                      (v) => setState(() => sort = v),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(ctx, FilterResult(filter, sort)),
                    child: const Text('ULANMAK'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _chip(String label, String value, bool active, Function(String) onTap) {
  return ChoiceChip(
    label: Text(label),
    selected: active,
    onSelected: (_) => onTap(value),
    labelStyle: TextStyle(
      color: active ? Colors.black : AppColors.textPrimary,
      fontWeight: FontWeight.w600,
    ),
    selectedColor: AppColors.gold,
    backgroundColor: AppColors.surfaceLight,
    side: BorderSide(color: active ? AppColors.gold : AppColors.divider),
  );
}
