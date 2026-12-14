import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'تمام',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

typedef CategoryInput = ({String name, String iconKey});
/// [imagePath] هو مسار الصورة الجديدة اللي اتختارت (لو فيه).
/// [imageChanged] صح لو الصورة اتغيرت أو اتشالت (مهم في التعديل).
typedef QuestionInput = ({
  int points,
  String text,
  String answer,
  String? imagePath,
  bool imageChanged,
});

/// إضافة أو تعديل فئة. بترجّع null لو اتلغت.
Future<CategoryInput?> showCategoryDialog(
  BuildContext context, {
  Category? existing,
}) {
  return showDialog<CategoryInput>(
    context: context,
    builder: (_) => _CategoryForm(existing: existing),
  );
}

/// إضافة أو تعديل سؤال. بترجّع null لو اتلغت.
Future<QuestionInput?> showQuestionDialog(
  BuildContext context, {
  Question? existing,
  int? initialPoints,
}) {
  return showDialog<QuestionInput>(
    context: context,
    builder: (_) =>
        _QuestionForm(existing: existing, initialPoints: initialPoints),
  );
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({this.existing});

  final Category? existing;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _iconKey = widget.existing?.iconKey ?? 'quiz';
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.pop<CategoryInput>(context, (name: name, iconKey: _iconKey));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'فئة جديدة' : 'تعديل الفئة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              maxLength: 20,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'اسم الفئة',
                errorText: _showError ? 'اكتب اسم الفئة' : null,
              ),
            ),
            const SizedBox(height: 8),
            const Text('الأيقونة'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final entry in categoryIcons.entries)
                  ChoiceChip(
                    label: Icon(entry.value, color: AppColors.accent),
                    selected: _iconKey == entry.key,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _iconKey = entry.key),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

class _QuestionForm extends StatefulWidget {
  const _QuestionForm({this.existing, this.initialPoints});

  final Question? existing;
  final int? initialPoints;

  @override
  State<_QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends State<_QuestionForm> {
  late final _text = TextEditingController(text: widget.existing?.text);
  late final _answer = TextEditingController(text: widget.existing?.answer);
  late int _points =
      widget.existing?.points ?? widget.initialPoints ?? questionLevels.first;

  /// سؤال نصي (false) ولا سؤال بصورة (true).
  late bool _withImage = widget.existing?.image != null;

  /// صورة جديدة اتختارت من الجهاز.
  String? _pickedPath;
  bool _showError = false;

  bool get _hadImage => widget.existing?.image != null;
  bool get _hasImage => _pickedPath != null || _hadImage;

  @override
  void dispose() {
    _text.dispose();
    _answer.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = result?.files.first.path;
    if (path == null || !mounted) return;
    setState(() => _pickedPath = path);
  }

  void _save() {
    final text = _text.text.trim();
    final answer = _answer.text.trim();
    final invalid = answer.isEmpty ||
        (!_withImage && text.isEmpty) ||
        (_withImage && !_hasImage);
    if (invalid) {
      setState(() => _showError = true);
      return;
    }
    Navigator.pop<QuestionInput>(
      context,
      (
        points: _points,
        text: text,
        answer: answer,
        imagePath: _withImage ? _pickedPath : null,
        imageChanged: _withImage ? _pickedPath != null : _hadImage,
      ),
    );
  }

  Widget _preview() {
    File? file;
    if (_pickedPath != null) {
      file = File(_pickedPath!);
    } else if (_hadImage) {
      file = AppDatabase.instance.imageFile(widget.existing!.image!);
    }
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: file == null
          ? const Text('لسه ما اخترتش صورة')
          : Image.file(
              file,
              fit: BoxFit.contain,
              cacheWidth: 800,
              errorBuilder: (context, error, stackTrace) =>
                  const Text('الصورة مش موجودة'),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageMissing = _showError && _withImage && !_hasImage;
    return AlertDialog(
      title: Text(widget.existing == null ? 'سؤال جديد' : 'تعديل السؤال'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final level in questionLevels)
                  ButtonSegment(value: level, label: Text('$level')),
              ],
              selected: {_points},
              onSelectionChanged: (value) =>
                  setState(() => _points = value.first),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.text_fields),
                  label: Text('سؤال نصي'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.image_outlined),
                  label: Text('سؤال بصورة'),
                ),
              ],
              selected: {_withImage},
              onSelectionChanged: (value) =>
                  setState(() => _withImage = value.first),
            ),
            const SizedBox(height: 12),
            if (_withImage) ...[
              _preview(),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.upload),
                label: Text(_hasImage ? 'غيّر الصورة' : 'ارفع صورة'),
              ),
              if (imageMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'اختار صورة',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: _text,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: _withImage ? 'نص السؤال (اختياري)' : 'السؤال',
                hintText: _withImage ? 'مثلاً: إيه الدولة المظللة؟' : null,
                errorText: _showError && !_withImage && _text.text.trim().isEmpty
                    ? 'اكتب السؤال'
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _answer,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'الإجابة',
                errorText: _showError && _answer.text.trim().isEmpty
                    ? 'اكتب الإجابة'
                    : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}
