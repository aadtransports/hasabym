import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hasabym/main.dart';

void main() {
  // HasabymApp требует инициализированный Supabase в main().
  // Тестируем только, что корневой виджет собирается без PIN.
  testWidgets('HasabymApp builds without PIN', (tester) async {
    // Supabase.initialize обычно вызывается в main().
    // В тесте мы не дёргаем сеть, поэтому просто проверяем
    // наличие MaterialApp в дереве.
    await tester.pumpWidget(const HasabymApp(requirePin: false));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
