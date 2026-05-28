import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/diary_entry.dart';
import 'bookmark_service.dart';

class DiaryService {
  static const _folderKey = 'diary_folder_path';

  String? _folderPath;
  String? get folderPath => _folderPath;

  Future<void> init() async {
    // 1) 보안 북마크로 이전 폴더 권한 복원 시도
    final bookmarked = await BookmarkService.resolveBookmark();
    if (bookmarked != null && await Directory(bookmarked).exists()) {
      _folderPath = bookmarked;
      return;
    }

    // 2) SharedPreferences에 저장된 경로 시도
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_folderKey);
    if (saved != null && await Directory(saved).exists()) {
      _folderPath = saved;
      return;
    }

    // 3) 기본 로컬 폴더 생성
    final docsDir = await getApplicationDocumentsDirectory();
    final defaultDir = Directory(p.join(docsDir.path, 'RAM'));
    if (!await defaultDir.exists()) {
      await defaultDir.create(recursive: true);
    }
    await setFolder(defaultDir.path);
  }

  Future<void> setFolder(String path) async {
    _folderPath = path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_folderKey, path);
    await BookmarkService.saveBookmark(path);
  }

  bool get hasFolder => _folderPath != null && _folderPath!.isNotEmpty;

  Future<List<DiaryEntry>> loadEntries() async {
    if (!hasFolder) return [];

    final dir = Directory(_folderPath!);
    if (!await dir.exists()) return [];

    final entries = <DiaryEntry>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.md')) {
        final entry = await _parseFile(entity);
        if (entry != null) entries.add(entry);
      }
    }

    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  Future<DiaryEntry?> _parseFile(File file) async {
    final name = p.basenameWithoutExtension(file.path);

    // 새 형식: 2026-05-28_143052
    final fullMatch = RegExp(r'^(\d{4}-\d{2}-\d{2})_(\d{2})(\d{2})(\d{2})$').firstMatch(name);
    if (fullMatch != null) {
      final datePart = DateTime.tryParse(fullMatch.group(1)!);
      if (datePart == null) return null;
      final dt = DateTime(
        datePart.year, datePart.month, datePart.day,
        int.parse(fullMatch.group(2)!),
        int.parse(fullMatch.group(3)!),
        int.parse(fullMatch.group(4)!),
      );
      final content = await file.readAsString();
      return DiaryEntry(createdAt: dt, filePath: file.path, content: content);
    }

    // 기존 형식 호환: 2026-05-28
    final date = DateTime.tryParse(name);
    if (date != null) {
      final content = await file.readAsString();
      return DiaryEntry(createdAt: date, filePath: file.path, content: content);
    }

    return null;
  }

  Future<DiaryEntry> createEntry() async {
    final now = DateTime.now();
    final dir = Directory(p.join(_folderPath!, now.year.toString()));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final file = File(p.join(dir.path, '${dateStr}_$timeStr.md'));

    await file.writeAsString('# $dateStr\n\n');

    final content = await file.readAsString();
    return DiaryEntry(createdAt: now, filePath: file.path, content: content);
  }

  Future<void> saveEntry(DiaryEntry entry) async {
    final file = File(entry.filePath);
    await file.writeAsString(entry.content);
  }

  Future<void> deleteEntry(DiaryEntry entry) async {
    final file = File(entry.filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<List<DiaryEntry>> search(String query) async {
    if (!hasFolder || query.isEmpty) return [];

    final entries = await loadEntries();
    final lower = query.toLowerCase();
    return entries
        .where((e) => e.content.toLowerCase().contains(lower))
        .toList();
  }

  Future<List<String>> detectConflicts() async {
    if (!hasFolder) return [];

    final dir = Directory(_folderPath!);
    if (!await dir.exists()) return [];

    final conflicts = <String>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        final name = p.basename(entity.path).toLowerCase();
        if (name.contains('conflict') || name.contains('conflicted')) {
          conflicts.add(entity.path);
        }
      }
    }
    return conflicts;
  }
}
