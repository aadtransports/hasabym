import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'database_helper.dart';

class BackupService {
  /// Экспорт всех таблиц в JSON-файл и шаринг через системное меню.
  static Future<void> exportAndShare() async {
    final db = await DatabaseHelper.instance.database;
    final tx = await db.query('transactions');
    final tickets = await db.query('tickets');
    final todos = await db.query('todos');

    final payload = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'transactions': tx,
      'tickets': tickets,
      'todos': todos,
    };

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/hasabym_backup.json');
    await file.writeAsString(jsonEncode(payload));

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        text: 'HASABYM backup',
      ),
    );
  }

  /// Импорт JSON-файла (заменяет все данные).
  static Future<int> importFromFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    // result — это List<PlatformFile>, а не FilePickerResult
    if (result.isEmpty || result.single.path == null) return 0;

    final content = await File(result.single.path!).readAsString();
    final data = jsonDecode(content) as Map<String, dynamic>;
    if (data['version'] != 1) {
      throw Exception('Näsaz format');
    }

    final db = await DatabaseHelper.instance.database;
    final batch = db.batch();

    // Очищаем старые данные
    batch.delete('transactions');
    batch.delete('tickets');
    batch.delete('todos');

    // Вставляем новые
    for (final row in (data['transactions'] as List)) {
      batch.insert('transactions', Map<String, dynamic>.from(row));
    }
    for (final row in (data['tickets'] as List)) {
      batch.insert('tickets', Map<String, dynamic>.from(row));
    }
    for (final row in (data['todos'] as List)) {
      batch.insert('todos', Map<String, dynamic>.from(row));
    }

    await batch.commit(noResult: true);

    final total =
        (data['transactions'] as List).length +
        (data['tickets'] as List).length +
        (data['todos'] as List).length;
    return total;
  }
}
