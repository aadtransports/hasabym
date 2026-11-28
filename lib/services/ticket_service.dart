// lib/services/ticket_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/ticket_model.dart';
import 'database_helper.dart';
import 'sync_service.dart';

class TicketService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<TicketModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query('tickets', orderBy: 'date DESC');
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      map['date'] = DateTime.fromMillisecondsSinceEpoch(map['date'] as int)
          .toIso8601String();
      return TicketModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(TicketModel t) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final db = await _dbHelper.database;

    await db.insert('tickets', {
      'id': localId,
      'quantity': t.quantity,
      'price': 300,
      'tax': 100,
      'date': t.date.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('vouchers')
          .insert({
            'id': localId,
            'quantity': t.quantity,
            'price_per_unit': 300,
            'tax_per_unit': 100,
            'voucher_date': t.date.toIso8601String().split('T')[0],
            'updated_at': now.toIso8601String(),
          })
          .then((_) {
            db.update(
              'tickets',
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

  Future<void> update(TicketModel t) async {
    if (t.id == null) return;
    final now = DateTime.now();
    final db = await _dbHelper.database;

    await db.update(
      'tickets',
      {
        'quantity': t.quantity,
        'date': t.date.millisecondsSinceEpoch,
        'updated_at': now.millisecondsSinceEpoch,
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [t.id],
    );

    if (await _sync.hasInternet()) {
      _supabase
          .from('vouchers')
          .update({
            'quantity': t.quantity,
            'voucher_date': t.date.toIso8601String().split('T')[0],
            'updated_at': now.toIso8601String(),
          })
          .eq('id', t.id!)
          .then((_) {
            db.update(
              'tickets',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [t.id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (update): $e');
          });
    }
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('tickets', where: 'id = ?', whereArgs: [id]);
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'vouchers',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('vouchers')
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

  Future<List<TicketModel>> getByMonth(int year, int month) async {
    final db = await _dbHelper.database;
    final start = DateTime(year, month, 1).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;
    final rows = await db.query(
      'tickets',
      where: 'date >= ? AND date < ?',
      whereArgs: [start, end],
      orderBy: 'date DESC',
    );
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      map['date'] = DateTime.fromMillisecondsSinceEpoch(map['date'] as int)
          .toIso8601String();
      return TicketModel.fromMap(map);
    }).toList();
  }
}
