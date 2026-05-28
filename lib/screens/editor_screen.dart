import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import '../models/diary_entry.dart';
import '../services/diary_service.dart';
import '../services/markdown_converter.dart';

class EditorScreen extends StatefulWidget {
  final DiaryEntry entry;
  final DiaryService diaryService;

  const EditorScreen({
    super.key,
    required this.entry,
    required this.diaryService,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late QuillController _controller;
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  Timer? _saveTimer;
  bool _saving = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    final document = MarkdownConverter.fromMarkdown(widget.entry.content);
    _controller = QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _controller.addListener(_onDocumentChanged);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_hasChanges) {
      _saveNow();
    }
    _controller.removeListener(_onDocumentChanged);
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onDocumentChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }

    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), _saveNow);
  }

  Future<void> _saveNow() async {
    if (!_hasChanges) return;

    setState(() => _saving = true);
    final markdown = MarkdownConverter.toMarkdown(_controller.document);
    widget.entry.content = markdown;
    await widget.diaryService.saveEntry(widget.entry);
    _hasChanges = false;
    if (mounted) {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: Column(
          children: [
            _buildToolbar(),
            _buildFormatBar(),
            Expanded(child: _buildEditor()),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 16, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, size: 22),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          Text(
            widget.entry.dateString,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          if (_saving)
            Text('Saving...', style: TextStyle(fontSize: 12, color: Colors.grey.shade400))
          else if (!_hasChanges)
            Text('Saved', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.delete_outline, size: 20, color: Colors.grey.shade500),
            onPressed: _confirmDelete,
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete entry?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _saveTimer?.cancel();
      _hasChanges = false;
      await widget.diaryService.deleteEntry(widget.entry);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _buildFormatBar() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          _formatButton(
            icon: Icons.format_bold,
            onPressed: () {
              final isBold = _controller.getSelectionStyle().attributes.containsKey('bold');
              _controller.formatText(
                _controller.selection.start,
                _controller.selection.end - _controller.selection.start,
                isBold ? Attribute.clone(Attribute.bold, null) : Attribute.bold,
              );
            },
          ),
          _formatButton(
            icon: Icons.format_italic,
            onPressed: () {
              final isItalic = _controller.getSelectionStyle().attributes.containsKey('italic');
              _controller.formatText(
                _controller.selection.start,
                _controller.selection.end - _controller.selection.start,
                isItalic ? Attribute.clone(Attribute.italic, null) : Attribute.italic,
              );
            },
          ),
          const SizedBox(width: 8),
          _formatButton(
            icon: Icons.title,
            onPressed: () {
              final attrs = _controller.getSelectionStyle().attributes;
              final currentHeader = attrs['header'];
              if (currentHeader == null) {
                _controller.formatSelection(Attribute.h1);
              } else if (currentHeader.value == 1) {
                _controller.formatSelection(Attribute.h2);
              } else if (currentHeader.value == 2) {
                _controller.formatSelection(Attribute.h3);
              } else {
                _controller.formatSelection(const HeaderAttribute(level: null));
              }
            },
          ),
          _formatButton(
            icon: Icons.format_list_bulleted,
            onPressed: () {
              final isList = _controller.getSelectionStyle().attributes.containsKey('list');
              _controller.formatSelection(
                isList ? const ListAttribute(null) : Attribute.ul,
              );
            },
          ),
          _formatButton(
            icon: Icons.format_quote,
            onPressed: () {
              final isQuote = _controller.getSelectionStyle().attributes.containsKey('blockquote');
              if (isQuote) {
                _controller.formatSelection(Attribute.clone(Attribute.blockQuote, null));
              } else {
                _controller.formatSelection(Attribute.blockQuote);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _formatButton({required IconData icon, required VoidCallback onPressed}) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        icon: Icon(icon, size: 19, color: Colors.grey.shade600),
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        splashRadius: 18,
      ),
    );
  }

  Widget _buildEditor() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: QuillEditor(
        controller: _controller,
        focusNode: _focusNode,
        scrollController: _scrollController,
        config: QuillEditorConfig(
          placeholder: 'Start writing...',
          padding: const EdgeInsets.symmetric(vertical: 12),
          autoFocus: true,
          expands: true,
          customStyles: DefaultStyles(
            h1: DefaultTextBlockStyle(
              const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.4,
                letterSpacing: -0.5,
                color: Colors.black,
              ),
              HorizontalSpacing.zero,
              const VerticalSpacing(16, 8),
              VerticalSpacing.zero,
              null,
            ),
            h2: DefaultTextBlockStyle(
              const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                height: 1.4,
                letterSpacing: -0.3,
                color: Colors.black,
              ),
              HorizontalSpacing.zero,
              const VerticalSpacing(12, 6),
              VerticalSpacing.zero,
              null,
            ),
            h3: DefaultTextBlockStyle(
              const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: Colors.black,
              ),
              HorizontalSpacing.zero,
              const VerticalSpacing(8, 4),
              VerticalSpacing.zero,
              null,
            ),
            paragraph: DefaultTextBlockStyle(
              const TextStyle(
                fontSize: 15,
                height: 1.7,
                letterSpacing: 0.1,
                color: Colors.black87,
              ),
              HorizontalSpacing.zero,
              const VerticalSpacing(4, 4),
              VerticalSpacing.zero,
              null,
            ),
          ),
        ),
      ),
    );
  }
}
