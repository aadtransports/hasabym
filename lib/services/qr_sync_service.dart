import 'dart:convert';

import 'database_helper.dart';

class QrSyncService {
  /// Собирает все данные в строку (JSON → Base64)
  static Future<String> exportToQrString() async {
    final db = await DatabaseHelper.instance.database;
    final tx = await db.query('transactions');
    final tickets = await db.query('tickets');
    final todos = await db.query('todos');
    final notes = await db.query('notes');
    final debts = await db.query('debts');
    final goals = await db.query('goals');

    final payload = {
      'v': 1,
      'tx': tx,
      'tk': tickets,
      'td': todos,
      'nt': notes,
      'db': debts,
      'gl': goals,
    };

    final jsonStr = jsonEncode(payload);
    // Кодируем в Base64, чтобы не было проблем со спецсимволами в QR
    return base64Encode(utf8.encode(jsonStr));
  }

  /// Читает строку из QR и перезаписывает базу
  static Future<int> importFromQrString(String qrString) async {
    final jsonStr = utf8.decode(base64Decode(qrString));
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;

    final db = await DatabaseHelper.instance.database;
    final batch = db.batch();

    // Очищаем всё
    batch.delete('transactions');
    batch.delete('tickets');
    batch.delete('todos');
    batch.delete('notes');
    batch.delete('debts');
    batch.delete('goals');

    // Вставляем
    int count = 0;
    for (final row in (data['tx'] as List? ?? [])) {
      batch.insert('transactions', Map<String, dynamic>.from(row));
      count++;
    }
    for (final row in (data['tk'] as List? ?? [])) {
      batch.insert('tickets', Map<String, dynamic>.from(row));
      count++;
    }
    for (final row in (data['td'] as List? ?? [])) {
      batch.insert('todos', Map<String, dynamic>.from(row));
      count++;
    }
    for (final row in (data['nt'] as List? ?? [])) {
      batch.insert('notes', Map<String, dynamic>.from(row));
      count++;
    }
    for (final row in (data['db'] as List? ?? [])) {
      batch.insert('debts', Map<String, dynamic>.from(row));
      count++;
    }
    for (final row in (data['gl'] as List? ?? [])) {
      batch.insert('goals', Map<String, dynamic>.from(row));
      count++;
    }

    await batch.commit(noResult: true);
    return count;
  }
}
