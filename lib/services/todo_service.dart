import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/todo_model.dart';
import 'database_helper.dart';
import 'notification_service.dart';
import 'sync_service.dart';

class TodoService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<TodoModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query('todos', orderBy: 'done ASC, remind_at ASC');
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      if (map['remind_at'] != null) {
        map['remind_at'] = DateTime.fromMillisecondsSinceEpoch(
          map['remind_at'] as int,
        ).toIso8601String();
      }
      if (map['updated_at'] != null) {
        map['updated_at'] = DateTime.fromMillisecondsSinceEpoch(
          map['updated_at'] as int,
        ).toIso8601String();
      }
      return TodoModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(TodoModel t) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final int? notifId = t.remindAt != null
        ? (10000 + (now.millisecondsSinceEpoch % 100000)).toInt()
        : null;

    final db = await _dbHelper.database;

    await db.insert('todos', {
      'id': localId,
      'title': t.title,
      'remind_at': t.remindAt?.millisecondsSinceEpoch,
      'done': t.done ? 1 : 0,
      'repeat_rule': t.repeatRule,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
      'notification_id': notifId,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('tasks')
          .insert({
            'id': localId,
            'title': t.title,
            'due_date': t.remindAt?.toUtc().toIso8601String(),
            'is_completed': t.done,
            'repeat_rule': t.repeatRule,
            'updated_at': now.toIso8601String(),
            'notification_id': notifId,
          })
          .then((_) {
            db.update(
              'todos',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [localId],
            );
          })
          .catchError((e) {
            print('Ошибка облака (todo insert): $e');
          });
    }
  }

  Future<void> update(TodoModel t) async {
    if (t.id == null) return;
    final now = DateTime.now();
    final db = await _dbHelper.database;

    await db.update(
      'todos',
      {
        'title': t.title,
        'remind_at': t.remindAt?.millisecondsSinceEpoch,
        'done': t.done ? 1 : 0,
        'repeat_rule': t.repeatRule,
        'updated_at': now.millisecondsSinceEpoch,
        'is_synced': 0,
        'notification_id': t.notificationId,
      },
      where: 'id = ?',
      whereArgs: [t.id],
    );

    // Отмена уведомления при завершении задачи
    if (t.done && t.notificationId != null) {
      try {
        await NotificationService.instance.cancel(t.notificationId!);
      } catch (e) {
        print('Ошибка отмены уведомления (done): $e');
      }
    }

    if (await _sync.hasInternet()) {
      _supabase
          .from('tasks')
          .update({
            'title': t.title,
            'due_date': t.remindAt?.toUtc().toIso8601String(),
            'is_completed': t.done,
            'repeat_rule': t.repeatRule,
            'updated_at': now.toIso8601String(),
            'notification_id': t.notificationId,
          })
          .eq('id', t.id!)
          .then((_) {
            db.update(
              'todos',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [t.id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (todo update): $e');
          });
    }
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;

    // 1. Достаём notification_id ДО удаления записи
    final rows = await db.query(
      'todos',
      columns: ['notification_id'],
      where: 'id = ?',
      whereArgs: [id],
    );
    final notifId = rows.isNotEmpty
        ? rows.first['notification_id'] as int?
        : null;

    // 2. Отменяем локальное уведомление
    if (notifId != null) {
      try {
        await NotificationService.instance.cancel(notifId);
      } catch (e) {
        print('Ошибка отмены уведомления (delete): $e');
      }
    }

    // 3. Удаляем из локальной БД
    await db.delete('todos', where: 'id = ?', whereArgs: [id]);
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'tasks',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    // 4. Удаляем из облака
    if (await _sync.hasInternet()) {
      _supabase
          .from('tasks')
          .delete()
          .eq('id', id)
          .then((_) {
            db.delete(
              'deleted_records',
              where: 'record_id = ?',
              whereArgs: [id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (todo delete): $e');
          });
    }
  }
}
