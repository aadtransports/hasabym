import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/goal_history_model.dart';
import 'database_helper.dart';
import 'sync_service.dart';

class GoalHistoryService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<GoalHistoryModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query('goal_history', orderBy: 'date DESC');
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      map['date'] = DateTime.fromMillisecondsSinceEpoch(map['date'] as int)
          .toIso8601String();
      if (map['updated_at'] != null) {
        map['updated_at'] = DateTime.fromMillisecondsSinceEpoch(
          map['updated_at'] as int,
        ).toIso8601String();
      }
      return GoalHistoryModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(GoalHistoryModel h) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final db = await _dbHelper.database;

    await db.insert('goal_history', {
      'id': localId,
      'goal_id': h.goalId,
      'amount': h.amount,
      'is_deposit': h.isDeposit ? 1 : 0,
      'date': h.date.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
    });

    if (await _sync.hasInternet()) {
      try {
        await _supabase
            .from('goal_history')
            .insert({
              'id': localId,
              'goal_id': h.goalId,
              'amount': h.amount,
              'is_deposit': h.isDeposit,
              'date': h.date.toIso8601String(),
              'updated_at': now.toIso8601String(),
            })
            .timeout(const Duration(seconds: 10));
        await db.update(
          'goal_history',
          {'is_synced': 1},
          where: 'id = ?',
          whereArgs: [localId],
        );
      } catch (e) {
        print('Ошибка облака (history insert): $e');
      }
    }
  }

  /// Удаление записи истории: локально + deleted_records + облако.
  /// Работает и офлайн: при появлении сети `SyncService._pushDeletions`
  /// отправит запись в облако и удалит её у других устройств.
  Future<void> delete(String id) async {
    final db = await _dbHelper.database;

    // 1. Удаляем локально
    await db.delete('goal_history', where: 'id = ?', whereArgs: [id]);

    // 2. Регистрируем факт удаления (это увидит SyncService)
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'goal_history',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    // 3. Если есть интернет — сразу удаляем из облака и чистим deleted_records
    if (await _sync.hasInternet()) {
      try {
        await _supabase.from('goal_history').delete().eq('id', id);
        await _supabase.from('deleted_records').insert({
          'table_name': 'goal_history',
          'record_id': id,
        });
        await db.delete(
          'deleted_records',
          where: 'record_id = ? AND table_name = ?',
          whereArgs: [id, 'goal_history'],
        );
      } catch (e) {
        print('Ошибка облака (history delete): $e');
        // Если не получилось — запись останется в deleted_records
        // и уйдёт при следующей синхронизации.
      }
    }
  }
}
