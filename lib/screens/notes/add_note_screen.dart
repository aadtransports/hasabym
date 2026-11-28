import 'package:flutter/material.dart';

import '../../models/note_model.dart';
import '../../services/note_service.dart';
import '../../theme/app_theme.dart';

class AddNoteScreen extends StatefulWidget {
  final NoteModel? existing;
  const AddNoteScreen({super.key, this.existing});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _service = NoteService();

  bool _pinned = false;
  List<NoteBlock> _blocks = [];

  // Контроллеры для каждого блока
  final Map<int, TextEditingController> _controllers = {};
  final Map<int, FocusNode> _focusNodes = {};

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final n = widget.existing!;
      _titleCtrl.text = n.title;
      _pinned = n.pinned;
      _blocks = List.from(n.blocks);
    } else {
      // По умолчанию начинаем с одного пустого текстового блока
      _blocks = [NoteBlock(type: NoteBlockType.text, content: '')];
    }
    _initControllers();
  }

  void _initControllers() {
    for (int i = 0; i < _blocks.length; i++) {
      _controllers[i] = TextEditingController(text: _blocks[i].content);
      _focusNodes[i] = FocusNode();
      // Слушаем изменения текста, чтобы сохранять их в блок
      _controllers[i]!.addListener(() {
        _blocks[i].content = _controllers[i]!.text;
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    for (var c in _controllers.values) {
      c.dispose();
    }
    for (var f in _focusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _addBlock(NoteBlockType type) {
    setState(() {
      _blocks.add(NoteBlock(type: type, content: ''));
      final index = _blocks.length - 1;
      _controllers[index] = TextEditingController();
      _focusNodes[index] = FocusNode();
      _controllers[index]!.addListener(() {
        _blocks[index].content = _controllers[index]!.text;
      });
    });
    // Фокусируемся на новом блоке
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[_blocks.length - 1]?.requestFocus();
    });
  }

  void _removeBlock(int index) {
    setState(() {
      _blocks.removeAt(index);
      _controllers[index]?.dispose();
      _focusNodes[index]?.dispose();
      _controllers.remove(index);
      _focusNodes.remove(index);
    });
  }

  void _toggleCheckbox(int index) {
    setState(() {
      _blocks[index].isDone = !_blocks[index].isDone;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Удаляем пустые блоки перед сохранением
    final nonEmptyBlocks = _blocks
        .where((b) => b.content.trim().isNotEmpty)
        .toList();
    if (nonEmptyBlocks.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Mazmuny ýazyň')));
      return;
    }

    final note = NoteModel(
      id: widget.existing?.id,
      title: _titleCtrl.text.trim(),
      pinned: _pinned,
      updatedAt: DateTime.now(),
      blocks: nonEmptyBlocks,
    );

    final finalNote = NoteModel(
      id: note.id,
      title: note.title,
      pinned: note.pinned,
      updatedAt: note.updatedAt,
      blocks: note.blocks,
    );

    if (_isEditing) {
      await _service.update(finalNote);
    } else {
      await _service.insert(finalNote);
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Üýtgetmek' : 'Bellik goşmak'),
        actions: [
          IconButton(
            icon: Icon(
              _pinned ? Icons.push_pin : Icons.push_pin_outlined,
              color: _pinned ? AppColors.gold : null,
            ),
            onPressed: () => setState(() => _pinned = !_pinned),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextFormField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ady',
                        prefixIcon: Icon(Icons.title),
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Ady ýazyň' : null,
                    ),
                    const SizedBox(height: 16),
                    // Блоки
                    ..._blocks.asMap().entries.map((entry) {
                      final i = entry.key;
                      final block = entry.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (block.type == NoteBlockType.checkbox)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: GestureDetector(
                                  onTap: () => _toggleCheckbox(i),
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: block.isDone
                                          ? AppColors.gold
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: block.isDone
                                            ? AppColors.gold
                                            : AppColors.textSecondary,
                                        width: 2,
                                      ),
                                    ),
                                    child: block.isDone
                                        ? const Icon(
                                            Icons.check,
                                            size: 18,
                                            color: Colors.black,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            if (block.type == NoteBlockType.checkbox)
                              const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _controllers[i],
                                focusNode: _focusNodes[i],
                                decoration: const InputDecoration(
                                  hintText: 'Ýaz...',
                                  border: InputBorder.none,
                                ),
                                maxLines: null,
                                style: TextStyle(
                                  color: block.isDone
                                      ? AppColors.textSecondary
                                      : AppColors.textPrimary,
                                  decoration: block.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: AppColors.expense,
                              ),
                              onPressed: () => _removeBlock(i),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              // Панель инструментов внизу
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.divider)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.text_fields,
                        color: AppColors.textPrimary,
                      ),
                      tooltip: 'Tekst goş',
                      onPressed: () => _addBlock(NoteBlockType.text),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.check_box_outlined,
                        color: AppColors.textPrimary,
                      ),
                      tooltip: 'Çekbok goş',
                      onPressed: () => _addBlock(NoteBlockType.checkbox),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _save,
                      child: Text(_isEditing ? 'SAKLAMAK' : 'GOŞMAK'),
                    ),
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
