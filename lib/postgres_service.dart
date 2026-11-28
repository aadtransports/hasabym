// lib/postgres_service.dart

import 'package:supabase_flutter/supabase_flutter.dart';

class PostgresService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==========================================
  // РАЗДЕЛ: БАЛАНС (transactions)
  // ==========================================

  // 1. Получить все транзакции (для отображения списка)
  Future<List<Map<String, dynamic>>> getTransactions() async {
    final response = await _supabase
        .from('transactions')
        .select()
        .order('date', ascending: false); // Сначала новые
    return response;
  }

  // 2. Добавить новую транзакцию
  Future<void> addTransaction({
    required String type, // 'income' или 'expense'
    required double amount,
    String? category,
    String? note,
    DateTime? date,
  }) async {
    await _supabase.from('transactions').insert({
      'type': type,
      'amount': amount,
      'category': category,
      'note': note,
      'date': (date ?? DateTime.now()).toIso8601String().split('T')[0],
    });
  }

  // 3. Удалить транзакцию
  Future<void> deleteTransaction(String id) async {
    await _supabase.from('transactions').delete().eq('id', id);
  }

  // 4. Получить статистику для экрана Баланса (общий баланс, доходы, расходы)
  Future<Map<String, double>> getBalanceStats() async {
    final data = await getTransactions();

    double totalIncome = 0;
    double totalExpense = 0;

    for (var item in data) {
      final amount = (item['amount'] as num).toDouble();
      if (item['type'] == 'income') {
        totalIncome += amount;
      } else {
        totalExpense += amount;
      }
    }

    return {
      'income': totalIncome,
      'expense': totalExpense,
      'balance': totalIncome - totalExpense,
    };
  }

  // ==========================================
  // РАЗДЕЛ: ПУТЕВКИ (vouchers)
  // ==========================================

  Future<List<Map<String, dynamic>>> getVouchers() async {
    final response = await _supabase
        .from('vouchers')
        .select()
        .order('voucher_date', ascending: false);
    return response;
  }

  Future<void> addVoucher({
    required int quantity,
    double pricePerUnit = 300.0,
    double taxPerUnit = 100.0,
    DateTime? date,
  }) async {
    await _supabase.from('vouchers').insert({
      'quantity': quantity,
      'price_per_unit': pricePerUnit,
      'tax_per_unit': taxPerUnit,
      'voucher_date': (date ?? DateTime.now()).toIso8601String().split('T')[0],
    });
  }

  Future<void> deleteVoucher(String id) async {
    await _supabase.from('vouchers').delete().eq('id', id);
  }

  // ==========================================
  // РАЗДЕЛ: ДЕЛА (tasks)
  // ==========================================

  Future<List<Map<String, dynamic>>> getTasks() async {
    final response = await _supabase
        .from('tasks')
        .select()
        .order('due_date', ascending: true);
    return response;
  }

  Future<void> addTask({
    required String title,
    DateTime? dueDate,
    String? repeatRule,
  }) async {
    await _supabase.from('tasks').insert({
      'title': title,
      'due_date': dueDate?.toIso8601String(),
      'repeat_rule': repeatRule,
      'is_completed': false,
    });
  }

  Future<void> toggleTaskStatus(String id, bool isCompleted) async {
    await _supabase
        .from('tasks')
        .update({'is_completed': isCompleted})
        .eq('id', id);
  }

  Future<void> deleteTask(String id) async {
    await _supabase.from('tasks').delete().eq('id', id);
  }
}
