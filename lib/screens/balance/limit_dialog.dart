import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Диалог ввода/изменения месячного лимита.
/// Возвращает введённое значение или null при отмене.
Future<double?> showLimitDialog(BuildContext context, double current) {
  final ctrl = TextEditingController(
    text: current > 0 ? current.toStringAsFixed(0) : '',
  );

  return showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Aýlyk limit'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Her aý üçin çykdajy limiti (TMT). 0 — limit ýok.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Limit (TMT)',
              prefixIcon: Icon(Icons.savings_outlined),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Poz'),
        ),
        TextButton(
          onPressed: () {
            final v = double.tryParse(ctrl.text.replaceAll(',', '.')) ?? 0;
            Navigator.pop(ctx, v);
          },
          child: const Text('Ýatda sakla'),
        ),
      ],
    ),
  );
}
