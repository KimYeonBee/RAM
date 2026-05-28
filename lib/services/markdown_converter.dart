import 'package:flutter_quill/flutter_quill.dart';

class MarkdownConverter {
  static Document fromMarkdown(String markdown) {
    final ops = <Map<String, dynamic>>[];
    final lines = markdown.split('\n');

    for (final line in lines) {
      Map<String, dynamic>? blockAttr;
      String content;

      if (line.startsWith('### ')) {
        content = line.substring(4);
        blockAttr = {'header': 3};
      } else if (line.startsWith('## ')) {
        content = line.substring(3);
        blockAttr = {'header': 2};
      } else if (line.startsWith('# ')) {
        content = line.substring(2);
        blockAttr = {'header': 1};
      } else if (line.startsWith('- ') || (line.startsWith('* ') && !line.startsWith('**'))) {
        content = line.substring(2);
        blockAttr = {'list': 'bullet'};
      } else if (RegExp(r'^\d+\.\s').hasMatch(line)) {
        content = line.replaceFirst(RegExp(r'^\d+\.\s'), '');
        blockAttr = {'list': 'ordered'};
      } else if (line.startsWith('> ')) {
        content = line.substring(2);
        blockAttr = {'blockquote': true};
      } else {
        content = line;
      }

      _parseInline(ops, content);

      if (blockAttr != null) {
        ops.add({'insert': '\n', 'attributes': blockAttr});
      } else {
        ops.add({'insert': '\n'});
      }
    }

    if (ops.isEmpty) {
      ops.add({'insert': '\n'});
    }

    return Document.fromJson(ops);
  }

  static void _parseInline(List<Map<String, dynamic>> ops, String text) {
    if (text.isEmpty) return;

    final pattern = RegExp(r'\*\*\*(.+?)\*\*\*|\*\*(.+?)\*\*|\*(.+?)\*');
    int lastEnd = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > lastEnd) {
        ops.add({'insert': text.substring(lastEnd, match.start)});
      }

      if (match.group(1) != null) {
        ops.add({
          'insert': match.group(1)!,
          'attributes': {'bold': true, 'italic': true},
        });
      } else if (match.group(2) != null) {
        ops.add({
          'insert': match.group(2)!,
          'attributes': {'bold': true},
        });
      } else if (match.group(3) != null) {
        ops.add({
          'insert': match.group(3)!,
          'attributes': {'italic': true},
        });
      }

      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      ops.add({'insert': text.substring(lastEnd)});
    }
  }

  static String toMarkdown(Document document) {
    final deltaJson = document.toDelta().toJson();
    final buffer = StringBuffer();
    final lineSegments = <_Segment>[];

    for (final op in deltaJson) {
      final data = op['insert'];
      if (data is! String) continue;

      final attrs = op['attributes'] as Map<String, dynamic>?;

      if (data == '\n') {
        _flushLine(buffer, lineSegments, attrs);
        lineSegments.clear();
      } else if (data.contains('\n')) {
        final parts = data.split('\n');
        for (int i = 0; i < parts.length; i++) {
          if (parts[i].isNotEmpty) {
            lineSegments.add(_Segment(parts[i], attrs));
          }
          if (i < parts.length - 1) {
            _flushLine(buffer, lineSegments, null);
            lineSegments.clear();
          }
        }
      } else {
        lineSegments.add(_Segment(data, attrs));
      }
    }

    if (lineSegments.isNotEmpty) {
      _flushLine(buffer, lineSegments, null);
    }

    return buffer.toString().trimRight();
  }

  static void _flushLine(
    StringBuffer buffer,
    List<_Segment> segments,
    Map<String, dynamic>? blockAttrs,
  ) {
    String prefix = '';
    if (blockAttrs != null) {
      if (blockAttrs.containsKey('header')) {
        final level = blockAttrs['header'] as int;
        prefix = '${'#' * level} ';
      } else if (blockAttrs['list'] == 'bullet') {
        prefix = '- ';
      } else if (blockAttrs['list'] == 'ordered') {
        prefix = '1. ';
      } else if (blockAttrs.containsKey('blockquote')) {
        prefix = '> ';
      }
    }

    buffer.write(prefix);

    for (final seg in segments) {
      String text = seg.text;
      final a = seg.attrs;
      if (a != null) {
        final bold = a['bold'] == true;
        final italic = a['italic'] == true;
        if (bold && italic) {
          text = '***$text***';
        } else if (bold) {
          text = '**$text**';
        } else if (italic) {
          text = '*$text*';
        }
      }
      buffer.write(text);
    }

    buffer.writeln();
  }
}

class _Segment {
  final String text;
  final Map<String, dynamic>? attrs;
  _Segment(this.text, this.attrs);
}
