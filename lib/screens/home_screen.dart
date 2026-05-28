import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/diary_entry.dart';
import '../services/diary_service.dart';
import 'editor_screen.dart';

class HomeScreen extends StatefulWidget {
  final DiaryService diaryService;

  const HomeScreen({super.key, required this.diaryService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<DiaryEntry> _entries = [];
  List<String> _conflicts = [];
  bool _loading = true;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  DiaryService get _service => widget.diaryService;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    if (!_service.hasFolder) {
      setState(() => _loading = false);
      return;
    }

    final entries = _searchQuery.isEmpty
        ? await _service.loadEntries()
        : await _service.search(_searchQuery);
    final conflicts = await _service.detectConflicts();

    setState(() {
      _entries = entries;
      _conflicts = conflicts;
      _loading = false;
    });
  }

  Future<void> _selectFolder() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select diary folder',
    );
    if (result != null) {
      await _service.setFolder(result);
      await _loadData();
    }
  }

  Future<void> _createTodayEntry() async {
    final entry = await _service.createEntry();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          entry: entry,
          diaryService: _service,
        ),
      ),
    );
    await _loadData();
  }

  Future<void> _openEntry(DiaryEntry entry) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          entry: entry,
          diaryService: _service,
        ),
      ),
    );
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (_conflicts.isNotEmpty) _buildConflictBanner(),
            _buildSearchBar(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      floatingActionButton: _service.hasFolder
          ? FloatingActionButton(
              onPressed: _createTodayEntry,
              backgroundColor: const Color(0xFF2C2C2C),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        children: [
          const Text(
            'RAM',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.folder_outlined, size: 22),
            onPressed: _selectFolder,
            tooltip: 'Select folder',
          ),
        ],
      ),
    );
  }

  Widget _buildConflictBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700, size: 20),
          const SizedBox(width: 8),
          Text(
            '${_conflicts.length} conflict file(s) detected',
            style: TextStyle(color: Colors.amber.shade900, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          _searchQuery = value;
          _loadData();
        },
        decoration: InputDecoration(
          hintText: 'Search...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
          prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _searchQuery = '';
                    _loadData();
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade400),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_service.hasFolder) {
      return _buildEmptyState();
    }

    if (_entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.note_alt_outlined, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty ? 'No results found' : 'No entries yet',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Tap + to write today\'s entry',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 80),
      itemCount: _entries.length,
      separatorBuilder: (_, __) => Divider(color: Colors.grey.shade100, height: 1),
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return _buildEntryTile(entry);
      },
    );
  }

  Widget _buildEntryTile(DiaryEntry entry) {
    return InkWell(
      onTap: () => _openEntry(entry),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                Text(
                  '${entry.dateString}  ${entry.timeString}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                ),
              ],
            ),
            if (entry.preview.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                entry.preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade500,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.folder_open_outlined, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            'Select a diary folder to start',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            'Your entries are stored as markdown files',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _selectFolder,
            icon: const Icon(Icons.folder_outlined, size: 18),
            label: const Text('Choose Folder'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2C2C2C),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}
