import 'package:flutter/material.dart';

import '../../models/note_model.dart';
import '../../services/sync_service.dart';
import '../../services/note_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fade_slide_in.dart';
import 'add_note_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _service = NoteService();
  List<NoteModel> _items = [];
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

  Future<void> _openAdd({NoteModel? existing}) async {
    final r = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddNoteScreen(existing: existing)),
    );
    if (r == true) _load();
  }

  Future<void> _delete(NoteModel n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pozmalymy?'),
        content: const Text('Bu bellik pozular. Dowam etmelimi?'),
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
    if (ok == true && n.id != null) {
      await _service.delete(n.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BELLIKLER')),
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
                  'Bellik ýok.\n+ düwmä basyp goşuň.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = _items[i];
                final delayMs = (i < 8 ? i * 40 : 0);
                return FadeSlideIn(
                  key: ValueKey(n.id),
                  delay: Duration(milliseconds: delayMs),
                  duration: const Duration(milliseconds: 300),
                  offsetY: 12,
                  child: _NoteTile(
                    note: n,
                    onEdit: () => _openAdd(existing: n),
                    onDelete: () => _delete(n),
                  ),
                );
              },
            ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  final NoteModel note;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NoteTile({
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  /// Формирует короткое превью из блоков заметки.
  /// Чекбоксы отображаются как ☐ / ☑, текст — как есть.
  /// Ограничивает длину, чтобы влезло ~2 строки.
  String _buildPreview() {
    final buf = StringBuffer();
    for (final block in note.blocks) {
      if (buf.isNotEmpty) buf.write('\n');
      if (block.type == NoteBlockType.checkbox) {
        buf.write(block.isDone ? '☑ ' : '☐ ');
      }
      buf.write(block.content);
      if (buf.length > 140) break;
    }
    return buf.toString();
  }

  String _fmtDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final preview = _buildPreview();
    final dateStr = _fmtDate(note.updatedAt);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onEdit,
        onLongPress: onDelete,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Заголовок + иконка закрепления
              Row(
                children: [
                  if (note.pinned) ...[
                    const Icon(Icons.push_pin, size: 14, color: AppColors.gold),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      note.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              // Превью содержимого (максимум 2 строки)
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  preview,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 8),
              // Дата обновления
              Text(
                dateStr,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
