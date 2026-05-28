class DiaryEntry {
  final DateTime createdAt;
  final String filePath;
  String content;

  DiaryEntry({
    required this.createdAt,
    required this.filePath,
    required this.content,
  });

  String get title {
    final lines = content.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) {
        return trimmed.replaceFirst(RegExp(r'^#+\s*'), '');
      }
    }
    return dateString;
  }

  String get preview {
    final lines = content.split('\n');
    final buffer = StringBuffer();
    bool skippedTitle = false;
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (!skippedTitle) {
        skippedTitle = true;
        continue;
      }
      buffer.write(trimmed);
      buffer.write(' ');
      if (buffer.length > 100) break;
    }
    final result = buffer.toString().trim();
    return result.length > 100 ? '${result.substring(0, 100)}...' : result;
  }

  String get dateString {
    final y = createdAt.year.toString();
    final m = createdAt.month.toString().padLeft(2, '0');
    final d = createdAt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String get timeString {
    final h = createdAt.hour.toString().padLeft(2, '0');
    final min = createdAt.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }
}
