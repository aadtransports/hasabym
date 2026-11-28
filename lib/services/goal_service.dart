// lib/services/goal_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/goal_model.dart';
import 'database_helper.dart';
import 'sync_service.dart';

class GoalService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<GoalModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query('goals', orderBy: 'created_at DESC');
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      if (map['deadline'] != null) {
        map['deadline'] = DateTime.fromMillisecondsSinceEpoch(
          map['deadline'] as int,
        ).toIso8601String();
      }
      map['created_at'] = DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int,
      ).toIso8601String();
      if (map['updated_at'] != null) {
        map['updated_at'] = DateTime.fromMillisecondsSinceEpoch(
          map['updated_at'] as int,
        ).toIso8601String();
      }
      return GoalModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(GoalModel g) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final db = await _dbHelper.database;

    await db.insert('goals', {
      'id': localId,
      'title': g.title,
      'target': g.target,
      'saved': g.saved,
      'currency': g.currency,
      'deadline': g.deadline?.millisecondsSinceEpoch,
      'created_at': g.createdAt.millisecondsSinceEpoch,
      'notified': g.notified ? 1 : 0,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('goals')
          .insert({
            'id': localId,
            'title': g.title,
            'target': g.target,
            'saved': g.saved,
            'currency': g.currency,
            'deadline': g.deadline?.toIso8601String().split('T')[0],
            'created_at': g.createdAt.toIso8601String(),
            'notified': g.notified,
            'updated_at': now.toIso8601String(),
          })
          .then((_) {
            db.update(
              'goals',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [localId],
            );
          })
          .catchError((e) {
            print('Ошибка облака (goal insert): $e');
          });
    }
  }

  Future<void> update(GoalModel g) async {
    if (g.id == null) return;
    final now = DateTime.now();
    final db = await _dbHelper.database;

    await db.update(
      'goals',
      {
        'title': g.title,
        'target': g.target,
        'saved': g.saved,
        'currency': g.currency,
        'deadline': g.deadline?.millisecondsSinceEpoch,
        'created_at': g.createdAt.millisecondsSinceEpoch,
        'notified': g.notified ? 1 : 0,
        'updated_at': now.millisecondsSinceEpoch,
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [g.id],
    );

    if (await _sync.hasInternet()) {
      _supabase
          .from('goals')
          .update({
            'title': g.title,
            'target': g.target,
            'saved': g.saved,
            'currency': g.currency,
            'deadline': g.deadline?.toIso8601String().split('T')[0],
            'notified': g.notified,
            'updated_at': now.toIso8601String(),
          })
          .eq('id', g.id!)
          .then((_) {
            db.update(
              'goals',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [g.id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (goal update): $e');
          });
    }
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'goals',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('goals')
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
            print('Ошибка облака (goal delete): $e');
          });
    }
  }
}
