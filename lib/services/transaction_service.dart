// lib/services/transaction_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction_model.dart';
import 'database_helper.dart';
import 'sync_service.dart';
import 'widget_service.dart';

class TransactionService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<TransactionModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query('transactions', orderBy: 'date DESC');
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      map['date'] = DateTime.fromMillisecondsSinceEpoch(map['date'] as int)
          .toIso8601String();
      return TransactionModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(TransactionModel tx) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final db = await _dbHelper.database;

    await db.insert('transactions', {
      'id': localId,
      'type': tx.type == TxType.income ? 'income' : 'expense',
      'amount': tx.amount,
      'category': tx.category,
      'currency': tx.currency,
      'note': tx.note,
      'date': tx.date.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('transactions')
          .insert({
            'id': localId,
            'type': tx.type == TxType.income ? 'income' : 'expense',
            'amount': tx.amount,
            'category': tx.category,
            'currency': tx.currency,
            'note': tx.note,
            'date': tx.date.toIso8601String().split('T')[0],
            'updated_at': now.toIso8601String(),
          })
          .then((_) {
            db.update(
              'transactions',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [localId],
            );
          })
          .catchError((e) {
            print('Ошибка облака (insert): $e');
          });
    }

    // Виджет обновляем в фоне (без await)
    WidgetService.updateWidgetData();
  }

  Future<void> update(TransactionModel tx) async {
    if (tx.id == null) return;
    final now = DateTime.now();
    final db = await _dbHelper.database;

    await db.update(
      'transactions',
      {
        'type': tx.type == TxType.income ? 'income' : 'expense',
        'amount': tx.amount,
        'category': tx.category,
        'currency': tx.currency,
        'note': tx.note,
        'date': tx.date.millisecondsSinceEpoch,
        'updated_at': now.millisecondsSinceEpoch,
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [tx.id],
    );

    if (await _sync.hasInternet()) {
      _supabase
          .from('transactions')
          .update({
            'type': tx.type == TxType.income ? 'income' : 'expense',
            'amount': tx.amount,
            'category': tx.category,
            'currency': tx.currency,
            'note': tx.note,
            'date': tx.date.toIso8601String().split('T')[0],
            'updated_at': now.toIso8601String(),
          })
          .eq('id', tx.id!)
          .then((_) {
            db.update(
              'transactions',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [tx.id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (update): $e');
          });
    }

    WidgetService.updateWidgetData();
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'transactions',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('transactions')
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

    WidgetService.updateWidgetData();
  }

  Future<List<TransactionModel>> getByMonth(int year, int month) async {
    final db = await _dbHelper.database;
    final start = DateTime(year, month, 1).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;
    final rows = await db.query(
      'transactions',
      where: 'date >= ? AND date < ?',
      whereArgs: [start, end],
      orderBy: 'date DESC',
    );
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      map['date'] = DateTime.fromMillisecondsSinceEpoch(map['date'] as int)
          .toIso8601String();
      return TransactionModel.fromMap(map);
    }).toList();
  }
}
