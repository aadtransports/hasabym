// lib/services/sync_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sqflite/sqflite.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'database_helper.dart';
import 'widget_service.dart';

class SyncService {
  static final SyncService instance = SyncService._();
  SyncService._();

  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isSyncing = false;

  Future<bool> hasInternet() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      return connectivityResult != ConnectivityResult.none;
    } catch (e) {
      debugPrint('hasInternet: $e');
      return false;
    }
  }

  Future<void> syncAll() async {
    if (_isSyncing) return;
    if (!await hasInternet()) {
      debugPrint('Синхронизация: нет интернета');
      return;
    }

    _isSyncing = true;
    try {
      final dbHelper = DatabaseHelper.instance;
      final db = await dbHelper.database;
      debugPrint('Синхронизация: начало');

      // 1. Отправляем локальные удаления в облако
      try {
        final deletedLocal = await db.query('deleted_records');
        for (var row in deletedLocal) {
          try {
            final tableName = row['table_name'] as String;
            final recordId = row['record_id'] as String;

            await _supabase.from(tableName).delete().eq('id', recordId);
            await _supabase.from('deleted_records').insert({
              'table_name': tableName,
              'record_id': recordId,
            });
            await db.delete(
              'deleted_records',
              where: 'id = ?',
              whereArgs: [row['id']],
            );
            debugPrint('Удалено в облаке: $tableName -> $recordId');
          } catch (e) {
            debugPrint('Ошибка отправки удаления: $e');
          }
        }
      } catch (e) {
        debugPrint('Ошибка при отправке удалений: $e');
      }

      // 2. Отправляем локальные записи (is_synced = 0)
      try {
        await _pushLocalToCloud(db);
      } catch (e) {
        debugPrint('Ошибка в _pushLocalToCloud: $e');
      }

      // 3. Применяем удаления из облака к локальной базе
      try {
        await _applyCloudDeletions(db);
      } catch (e) {
        debugPrint('Ошибка в _applyCloudDeletions: $e');
      }

      // 4. Скачиваем данные из облака и обновляем локальные записи
      try {
        await _pullFromCloudAndUpdate(db);
      } catch (e) {
        debugPrint('Ошибка в _pullFromCloudAndUpdate: $e');
      }

      debugPrint('Синхронизация: завершена');

      // Обновляем виджет после синхронизации
      try {
        await WidgetService.updateWidgetData();
      } catch (e) {
        debugPrint('Ошибка обновления виджета: $e');
      }
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _applyCloudDeletions(Database db) async {
    final cloudDeleted = await _supabase.from('deleted_records').select();
    for (var row in cloudDeleted) {
      final table = row['table_name'] as String;
      final recordId = row['record_id'] as String;

      String? localTable;
      switch (table) {
        case 'transactions':
          localTable = 'transactions';
          break;
        case 'vouchers':
          localTable = 'tickets';
          break;
        case 'tasks':
          localTable = 'todos';
          break;
        case 'debts':
          localTable = 'debts';
          break;
        case 'goals':
          localTable = 'goals';
          break;
        case 'goal_history':
          localTable = 'goal_history';
          break;
        case 'notes':
          localTable = 'notes';
          break;
      }

      if (localTable != null) {
        await db.delete(localTable, where: 'id = ?', whereArgs: [recordId]);
        debugPrint('Удалено локально: $localTable -> $recordId');
      }
    }
  }

  Future<void> _pullFromCloudAndUpdate(Database db) async {
    // Получаем все удалённые ID из облака
    final deletedCloud = await _supabase.from('deleted_records').select();
    final deletedIds = <String>{};
    for (var row in deletedCloud) {
      deletedIds.add('${row['table_name']}:${row['record_id']}');
    }

    // Транзакции
    await _syncTable(
      db: db,
      cloudTable: 'transactions',
      localTable: 'transactions',
      deletedIds: deletedIds,
      cloudFields: [
        'type',
        'amount',
        'category',
        'currency',
        'note',
        'date',
        'updated_at',
      ],
      localFields: [
        'type',
        'amount',
        'category',
        'currency',
        'note',
        'date',
        'updated_at',
      ],
      dateFields: ['date', 'updated_at'],
    );

    // Путевки (cloud: vouchers, local: tickets)
    await _syncTable(
      db: db,
      cloudTable: 'vouchers',
      localTable: 'tickets',
      deletedIds: deletedIds,
      cloudFields: [
        'quantity',
        'price_per_unit',
        'tax_per_unit',
        'voucher_date',
        'updated_at',
      ],
      localFields: ['quantity', 'price', 'tax', 'date', 'updated_at'],
      dateFields: ['voucher_date', 'updated_at'],
      transformCloud: (cloud) {
        return {
          'quantity': cloud['quantity'],
          'price': cloud['price_per_unit'] ?? 300,
          'tax': cloud['tax_per_unit'] ?? 100,
          'date': cloud['voucher_date'] != null
              ? DateTime.parse(cloud['voucher_date']).millisecondsSinceEpoch
              : DateTime.now().millisecondsSinceEpoch,
          'updated_at': cloud['updated_at'] != null
              ? DateTime.parse(cloud['updated_at']).millisecondsSinceEpoch
              : DateTime.now().millisecondsSinceEpoch,
        };
      },
    );

    // Задачи (cloud: tasks, local: todos)
    await _syncTable(
      db: db,
      cloudTable: 'tasks',
      localTable: 'todos',
      deletedIds: deletedIds,
      cloudFields: [
        'title',
        'due_date',
        'is_completed',
        'repeat_rule',
        'updated_at',
        'notification_id',
      ],
      localFields: [
        'title',
        'remind_at',
        'done',
        'repeat_rule',
        'updated_at',
        'notification_id',
      ],
      dateFields: ['due_date', 'updated_at'],
      transformCloud: (cloud) {
        return {
          'title': cloud['title'],
          'remind_at': cloud['due_date'] != null
              ? DateTime.parse(cloud['due_date'])
                    .toLocal()
                    .millisecondsSinceEpoch
              : null,
          'done': cloud['is_completed'] == true ? 1 : 0,
          'repeat_rule': cloud['repeat_rule'],
          'updated_at': cloud['updated_at'] != null
              ? DateTime.parse(cloud['updated_at']).millisecondsSinceEpoch
              : DateTime.now().millisecondsSinceEpoch,
          'notification_id': cloud['notification_id'],
        };
      },
    );

    // Долги
    await _syncTable(
      db: db,
      cloudTable: 'debts',
      localTable: 'debts',
      deletedIds: deletedIds,
      cloudFields: [
        'person',
        'amount',
        'currency',
        'due_date',
        'note',
        'is_i_owe',
        'is_paid',
        'created_at',
        'updated_at',
      ],
      localFields: [
        'person',
        'amount',
        'currency',
        'due_date',
        'note',
        'is_i_owe',
        'is_paid',
        'created_at',
        'updated_at',
      ],
      dateFields: ['due_date', 'created_at', 'updated_at'],
    );

    // Цели
    await _syncTable(
      db: db,
      cloudTable: 'goals',
      localTable: 'goals',
      deletedIds: deletedIds,
      cloudFields: [
        'title',
        'target',
        'saved',
        'currency',
        'deadline',
        'created_at',
        'notified',
        'updated_at',
      ],
      localFields: [
        'title',
        'target',
        'saved',
        'currency',
        'deadline',
        'created_at',
        'notified',
        'updated_at',
      ],
      dateFields: ['deadline', 'created_at', 'updated_at'],
    );

    // Заметки
    await _syncTable(
      db: db,
      cloudTable: 'notes',
      localTable: 'notes',
      deletedIds: deletedIds,
      cloudFields: ['title', 'body', 'pinned', 'updated_at'],
      localFields: ['title', 'body', 'pinned', 'updated_at'],
      dateFields: ['updated_at'],
    );
  }

  Future<void> _syncTable({
    required Database db,
    required String cloudTable,
    required String localTable,
    required Set<String> deletedIds,
    required List<String> cloudFields,
    required List<String> localFields,
    required List<String> dateFields,
    Map<String, dynamic> Function(Map<String, dynamic>)? transformCloud,
  }) async {
    try {
      final cloudRows = await _supabase.from(cloudTable).select();
      final localRows = await db.query(localTable);
      final localMap = {for (var row in localRows) row['id'].toString(): row};

      for (var cloud in cloudRows) {
        final id = cloud['id'].toString();

        if (deletedIds.contains('$cloudTable:$id')) continue;

        final cloudUpdated = cloud['updated_at'] != null
            ? DateTime.parse(cloud['updated_at'] as String)
                  .millisecondsSinceEpoch
            : 0;

        final localRow = localMap[id];
        final localUpdated = localRow != null
            ? (localRow['updated_at'] as int? ?? 0)
            : 0;

        if (localRow == null) {
          final data = transformCloud != null
              ? transformCloud(cloud)
              : _extractFields(cloud, cloudFields, localFields, dateFields);
          data['id'] = id;
          data['is_synced'] = 1;
          await db.insert(localTable, data);
          debugPrint('Добавлено локально: $localTable -> $id');
        } else if (cloudUpdated > localUpdated) {
          final data = transformCloud != null
              ? transformCloud(cloud)
              : _extractFields(cloud, cloudFields, localFields, dateFields);
          data['is_synced'] = 1;
          await db.update(localTable, data, where: 'id = ?', whereArgs: [id]);
          debugPrint('Обновлено локально: $localTable -> $id');
        }
      }
    } catch (e) {
      debugPrint('Ошибка синхронизации $localTable: $e');
    }
  }

  Map<String, dynamic> _extractFields(
    Map<String, dynamic> cloud,
    List<String> cloudFields,
    List<String> localFields,
    List<String> dateFields,
  ) {
    final result = <String, dynamic>{};
    for (int i = 0; i < cloudFields.length; i++) {
      final cloudKey = cloudFields[i];
      final localKey = localFields[i];
      var value = cloud[cloudKey];

      if (dateFields.contains(cloudKey) && value != null) {
        if (value is String) {
          value = DateTime.tryParse(value)?.millisecondsSinceEpoch;
        } else if (value is int) {
          // уже миллисекунды
        } else {
          value = DateTime.now().millisecondsSinceEpoch;
        }
      }

      if (value is bool) {
        value = value ? 1 : 0;
      }

      result[localKey] = value;
    }
    return result;
  }

  Future<void> _pushLocalToCloud(Database db) async {
    // Транзакции
    await _pushTable(
      db: db,
      localTable: 'transactions',
      cloudTable: 'transactions',
      toCloud: (row) => {
        'id': row['id'],
        'type': row['type'],
        'amount': row['amount'],
        'category': row['category'],
        'currency': row['currency'] ?? 'TMT',
        'note': row['note'],
        'date': DateTime.fromMillisecondsSinceEpoch(row['date'] as int)
            .toIso8601String()
            .split('T')[0],
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
      },
    );

    // Путевки
    await _pushTable(
      db: db,
      localTable: 'tickets',
      cloudTable: 'vouchers',
      toCloud: (row) => {
        'id': row['id'],
        'quantity': row['quantity'],
        'price_per_unit': row['price'] ?? 300,
        'tax_per_unit': row['tax'] ?? 100,
        'voucher_date': DateTime.fromMillisecondsSinceEpoch(row['date'] as int)
            .toIso8601String()
            .split('T')[0],
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
      },
    );

    // Задачи
    await _pushTable(
      db: db,
      localTable: 'todos',
      cloudTable: 'tasks',
      toCloud: (row) => {
        'id': row['id'],
        'title': row['title'],
        'due_date': row['remind_at'] != null
            ? DateTime.fromMillisecondsSinceEpoch(row['remind_at'] as int)
                  .toUtc()
                  .toIso8601String()
            : null,
        'is_completed': row['done'] == 1,
        'repeat_rule': row['repeat_rule'],
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
        'notification_id': row['notification_id'],
      },
    );

    // Долги
    await _pushTable(
      db: db,
      localTable: 'debts',
      cloudTable: 'debts',
      toCloud: (row) => {
        'id': row['id'],
        'person': row['person'],
        'amount': row['amount'],
        'currency': row['currency'] ?? 'TMT',
        'due_date': row['due_date'] != null
            ? DateTime.fromMillisecondsSinceEpoch(row['due_date'] as int)
                  .toIso8601String()
                  .split('T')[0]
            : null,
        'note': row['note'],
        'is_i_owe': row['is_i_owe'] == 1,
        'is_paid': row['is_paid'] == 1,
        'created_at': DateTime.fromMillisecondsSinceEpoch(
          row['created_at'] as int,
        ).toIso8601String(),
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
      },
    );

    // Цели
    await _pushTable(
      db: db,
      localTable: 'goals',
      cloudTable: 'goals',
      toCloud: (row) => {
        'id': row['id'],
        'title': row['title'],
        'target': row['target'],
        'saved': row['saved'],
        'currency': row['currency'] ?? 'TMT',
        'deadline': row['deadline'] != null
            ? DateTime.fromMillisecondsSinceEpoch(row['deadline'] as int)
                  .toIso8601String()
                  .split('T')[0]
            : null,
        'created_at': DateTime.fromMillisecondsSinceEpoch(
          row['created_at'] as int,
        ).toIso8601String(),
        'notified': row['notified'] == 1,
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
      },
    );

    // История целей
    await _pushTable(
      db: db,
      localTable: 'goal_history',
      cloudTable: 'goal_history',
      toCloud: (row) => {
        'id': row['id'],
        'goal_id': row['goal_id'],
        'amount': row['amount'],
        'is_deposit': row['is_deposit'] == 1,
        'date': DateTime.fromMillisecondsSinceEpoch(row['date'] as int)
            .toIso8601String(),
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
      },
    );

    // Заметки
    await _pushTable(
      db: db,
      localTable: 'notes',
      cloudTable: 'notes',
      toCloud: (row) => {
        'id': row['id'],
        'title': row['title'],
        'body': row['body'],
        'pinned': row['pinned'] == 1,
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ).toIso8601String(),
      },
    );
  }

  Future<void> _pushTable({
    required Database db,
    required String localTable,
    required String cloudTable,
    required Map<String, dynamic> Function(Map<String, dynamic>) toCloud,
  }) async {
    final unsyncedRows = await db.query(localTable, where: 'is_synced = 0');
    debugPrint('$localTable: ${unsyncedRows.length} записей для отправки');

    for (var row in unsyncedRows) {
      try {
        final data = toCloud(row);
        final id = row['id'].toString();

        final existing = await _supabase
            .from(cloudTable)
            .select('id, updated_at')
            .eq('id', id)
            .maybeSingle();

        if (existing == null) {
          await _supabase.from(cloudTable).insert(data);
          debugPrint('Создано в облаке: $cloudTable -> $id');
        } else {
          final cloudUpdated = existing['updated_at'] != null
              ? DateTime.parse(existing['updated_at'] as String)
                    .millisecondsSinceEpoch
              : 0;
          final localUpdated = row['updated_at'] as int? ?? 0;

          if (localUpdated > cloudUpdated) {
            await _supabase.from(cloudTable).update(data).eq('id', id);
            debugPrint('Обновлено в облаке: $cloudTable -> $id');
          } else {
            debugPrint('Пропущено (облако новее): $cloudTable -> $id');
          }
        }

        await db.update(
          localTable,
          {'is_synced': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
      } catch (e) {
        debugPrint('Ошибка отправки $localTable -> ${row['id']}: $e');
      }
    }
  }
}
