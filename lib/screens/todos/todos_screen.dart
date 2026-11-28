import 'package:flutter/material.dart';

import '../../models/todo_model.dart';
import '../../services/sync_service.dart';
import '../../services/todo_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fade_slide_in.dart';
import 'add_todo_screen.dart';

class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key});

  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  final _service = TodoService();
  List<TodoModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final items = await _service.getAll();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });

    SyncService.instance.syncAll().then((_) {
      _service.getAll().then((newItems) {
        if (!mounted) return;
        setState(() {
          _items = newItems;
        });
      });
    });
  }

  Future<void> _openAdd({TodoModel? existing}) async {
    final r = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTodoScreen(existing: existing)),
    );
    if (r == true) _load();
  }

  Future<void> _toggleDone(TodoModel t) async {
    final updated = t.copyWith(done: !t.done);
    await _service.update(updated);
    _load();
  }

  Future<void> _delete(TodoModel t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pozmalymy?'),
        content: const Text('Bu iş pozular. Dowam etmelimi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ýok'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hawa',
              style: TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );
    if (ok == true && t.id != null) {
      await _service.delete(t.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _items.where((t) => !t.done).toList();
    final done = _items.where((t) => t.done).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('ETMELI IŞLER')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Etmeli iş ýok.\n+ düwmä basyp goşuň.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (pending.isNotEmpty) ...[
                  const _SectionLabel('Etmeli işler'),
                  const SizedBox(height: 8),
                  ...List.generate(pending.length, (i) {
                    final t = pending[i];
                    return FadeSlideIn(
                      key: ValueKey(t.id),
                      delay: Duration(milliseconds: i < 8 ? i * 40 : 0),
                      duration: const Duration(milliseconds: 300),
                      offsetY: 12,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _TodoTile(
                          todo: t,
                          onToggle: () => _toggleDone(t),
                          onEdit: () => _openAdd(existing: t),
                          onDelete: () => _delete(t),
                        ),
                      ),
                    );
                  }),
                ],
                if (done.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const _SectionLabel('Edilen işler'),
                  const SizedBox(height: 8),
                  ...List.generate(done.length, (i) {
                    final t = done[i];
                    return FadeSlideIn(
                      key: ValueKey('d${t.id}'),
                      delay: Duration(milliseconds: i < 8 ? i * 40 : 0),
                      duration: const Duration(milliseconds: 300),
                      offsetY: 12,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _TodoTile(
                          todo: t,
                          onToggle: () => _toggleDone(t),
                          onEdit: () => _openAdd(existing: t),
                          onDelete: () => _delete(t),
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 80),
              ],
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        letterSpacing: 1,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  final TodoModel todo;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TodoTile({
    required this.todo,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  String _fmt(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDone = todo.done;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onEdit,
        onLongPress: onDelete,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              GestureDetector(
                onTap: onToggle,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDone ? AppColors.income : AppColors.divider,
                      width: 2,
                    ),
                    color: isDone
                        ? AppColors.income.withValues(alpha: 0.2)
                        : Colors.transparent,
                  ),
                  child: isDone
                      ? const Icon(
                          Icons.check,
                          size: 18,
                          color: AppColors.income,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      todo.title,
                      style: TextStyle(
                        color: isDone
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        decoration: isDone
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    if (todo.remindAt != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.alarm,
                            size: 12,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _fmt(todo.remindAt!),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          if (todo.repeatRule != null &&
                              todo.repeatRule != 'none') ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.repeat,
                              size: 12,
                              color: AppColors.purple,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
