// lib/services/debt_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/debt_model.dart';
import 'database_helper.dart';
import 'sync_service.dart';

class DebtService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<DebtModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'debts',
      orderBy: 'is_paid ASC, due_date ASC, created_at DESC',
    );
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      if (map['due_date'] != null) {
        map['due_date'] = DateTime.fromMillisecondsSinceEpoch(
          map['due_date'] as int,
        ).toIso8601String();
      }
      map['created_at'] = DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int,
      ).toIso8601String();
      return DebtModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(DebtModel d) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final db = await _dbHelper.database;

    await db.insert('debts', {
      'id': localId,
      'person': d.person,
      'amount': d.amount,
      'currency': d.currency,
      'due_date': d.dueDate?.millisecondsSinceEpoch,
      'note': d.note,
      'is_i_owe': d.isIOwe ? 1 : 0,
      'is_paid': d.isPaid ? 1 : 0,
      'created_at': d.createdAt.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('debts')
          .insert({
            'id': localId,
            'person': d.person,
            'amount': d.amount,
            'currency': d.currency,
            'due_date': d.dueDate?.toIso8601String().split('T')[0],
            'note': d.note,
            'is_i_owe': d.isIOwe,
            'is_paid': d.isPaid,
            'created_at': d.createdAt.toIso8601String(),
            'updated_at': now.toIso8601String(),
          })
          .then((_) {
            db.update(
              'debts',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [localId],
            );
          })
          .catchError((e) {
            print('Ошибка облака (insert): $e');
          });
    }
  }

  Future<void> update(DebtModel d) async {
    if (d.id == null) return;
    final now = DateTime.now();
    final db = await _dbHelper.database;

    await db.update(
      'debts',
      {
        'person': d.person,
        'amount': d.amount,
        'currency': d.currency,
        'due_date': d.dueDate?.millisecondsSinceEpoch,
        'note': d.note,
        'is_i_owe': d.isIOwe ? 1 : 0,
        'is_paid': d.isPaid ? 1 : 0,
        'updated_at': now.millisecondsSinceEpoch,
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [d.id],
    );

    if (await _sync.hasInternet()) {
      _supabase
          .from('debts')
          .update({
            'person': d.person,
            'amount': d.amount,
            'currency': d.currency,
            'due_date': d.dueDate?.toIso8601String().split('T')[0],
            'note': d.note,
            'is_i_owe': d.isIOwe,
            'is_paid': d.isPaid,
            'updated_at': now.toIso8601String(),
          })
          .eq('id', d.id!)
          .then((_) {
            db.update(
              'debts',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [d.id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (update): $e');
          });
    }
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('debts', where: 'id = ?', whereArgs: [id]);
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'debts',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('debts')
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
            print('Ошибка облака (delete): $e');
          });
    }
  }
}
