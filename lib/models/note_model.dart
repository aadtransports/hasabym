import 'dart:convert';

enum NoteBlockType { text, checkbox }

class NoteBlock {
  NoteBlockType type;
  String content;
  bool isDone;

  NoteBlock({required this.type, required this.content, this.isDone = false});

  Map<String, dynamic> toMap() => {
    'type': type.name,
    'content': content,
    'isDone': isDone,
  };

  factory NoteBlock.fromMap(Map<String, dynamic> map) => NoteBlock(
    type: map['type'] == 'checkbox'
        ? NoteBlockType.checkbox
        : NoteBlockType.text,
    content: map['content'] ?? '',
    isDone: map['isDone'] ?? false,
  );
}

class NoteModel {
  final String? id;
  final String title;
  final bool pinned;
  final DateTime updatedAt;
  final List<NoteBlock> blocks; // Вместо body и items

  NoteModel({
    this.id,
    required this.title,
    this.pinned = false,
    required this.updatedAt,
    this.blocks = const [],
  });

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    List<NoteBlock> parsedBlocks = [];
    String rawBody = map['body'] ?? '';

    try {
      if (rawBody.startsWith('[')) {
        final decoded = jsonDecode(rawBody) as List;
        parsedBlocks = decoded.map((e) => NoteBlock.fromMap(e)).toList();
      } else if (rawBody.isNotEmpty) {
        // Если это старый формат (просто текст), превращаем в один текстовый блок
        parsedBlocks = [NoteBlock(type: NoteBlockType.text, content: rawBody)];
      }
    } catch (_) {}

    return NoteModel(
      id: map['id']?.toString(),
      title: map['title'] as String? ?? '',
      pinned: map['pinned'] == true || map['pinned'] == 1,
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : DateTime.now(),
      blocks: parsedBlocks,
    );
  }

  // При сохранении блоки превращаются в JSON-строку
  String get serializedBody {
    return jsonEncode(blocks.map((e) => e.toMap()).toList());
  }
}
