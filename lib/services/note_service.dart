// lib/services/note_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/note_model.dart';
import 'database_helper.dart';
import 'sync_service.dart';

class NoteService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SyncService _sync = SyncService.instance;

  Future<List<NoteModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'notes',
      orderBy: 'pinned DESC, updated_at DESC',
    );
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row);
      map['updated_at'] = DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int,
      ).toIso8601String();
      return NoteModel.fromMap(map);
    }).toList();
  }

  Future<void> insert(NoteModel n) async {
    final now = DateTime.now();
    final localId = const Uuid().v4();
    final db = await _dbHelper.database;

    await db.insert('notes', {
      'id': localId,
      'title': n.title,
      'body': n.serializedBody, // <-- Сериализуем блоки в JSON-строку
      'pinned': n.pinned ? 1 : 0,
      'updated_at': now.millisecondsSinceEpoch,
      'is_synced': 0,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('notes')
          .insert({
            'id': localId,
            'title': n.title,
            'body': n.serializedBody, // <-- Отправляем JSON-строку
            'pinned': n.pinned,
            'updated_at': now.toIso8601String(),
          })
          .then((_) {
            db.update(
              'notes',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [localId],
            );
          })
          .catchError((e) {
            print('Ошибка облака (note insert): $e');
          });
    }
  }

  Future<void> update(NoteModel n) async {
    if (n.id == null) return;
    final now = DateTime.now();
    final db = await _dbHelper.database;

    await db.update(
      'notes',
      {
        'title': n.title,
        'body': n.serializedBody, // <-- Сериализуем блоки в JSON-строку
        'pinned': n.pinned ? 1 : 0,
        'updated_at': now.millisecondsSinceEpoch,
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [n.id],
    );

    if (await _sync.hasInternet()) {
      _supabase
          .from('notes')
          .update({
            'title': n.title,
            'body': n.serializedBody, // <-- Отправляем JSON-строку
            'pinned': n.pinned,
            'updated_at': now.toIso8601String(),
          })
          .eq('id', n.id!)
          .then((_) {
            db.update(
              'notes',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [n.id],
            );
          })
          .catchError((e) {
            print('Ошибка облака (note update): $e');
          });
    }
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
    await db.insert('deleted_records', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'table_name': 'notes',
      'record_id': id,
      'deleted_at': DateTime.now().millisecondsSinceEpoch,
    });

    if (await _sync.hasInternet()) {
      _supabase
          .from('notes')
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
            print('Ошибка облака (note delete): $e');
          });
    }
  }
}
