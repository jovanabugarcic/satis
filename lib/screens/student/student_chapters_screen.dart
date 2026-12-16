import 'package:flutter/material.dart';

import '../../core/theme/satis_palette.dart';
import '../../models/student_work.dart';
import '../../services/demo_auth_service.dart';
import '../../services/demo_workspace.dart';

class StudentChaptersScreen extends StatelessWidget {
  const StudentChaptersScreen({
    required this.work,
    required this.student,
    required this.workspace,
    required this.onOpenChapter,
    super.key,
  });

  final StudentWork work;
  final DemoUser student;
  final DemoWorkspace workspace;
  final ValueChanged<ThesisChapter> onOpenChapter;

  Future<void> _addChapter(BuildContext context) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _ChapterTitleDialog(),
    );
    if (title == null || !context.mounted) return;
    if (!workspace.addChapter(student, title)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Već postoji celina sa tim nazivom.')),
      );
    }
  }

  Widget _chapterRow(ThesisChapter chapter) {
    return Card(
      color: chapter.isClosed
          ? SatisPalette.closedBackground
          : SatisPalette.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          chapter.isClosed
              ? Icons.check_circle_outline
              : Icons.article_outlined,
          color: chapter.isClosed ? SatisPalette.closedText : SatisPalette.ink,
        ),
        title: Text(chapter.title),
        subtitle: Text(chapter.summaryLabel),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => onOpenChapter(chapter),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final chapters = work.chapters;
    final closed = chapters.where((chapter) => chapter.isClosed);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text('Delovi rada', style: theme.headlineSmall),
        const SizedBox(height: 6),
        const Text(
          'Poglavlje je deo teksta, kao „Uvod“ ili „Rezultati“. Svaki novi PDF koji pošalješ za taj deo je nova verzija.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _addChapter(context),
            icon: const Icon(Icons.add),
            label: const Text('Dodaj poglavlje'),
          ),
        ),
        if (chapters.isEmpty)
          const Text(
            'Ako mentor pregleda ceo PDF, dodaj jednu celinu pod nazivom „Ceo rad“.',
          ),
        for (final chapter in chapters)
          if (!chapter.isClosed) _chapterRow(chapter),
        if (closed.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Zatvorena poglavlja', style: theme.titleSmall),
          const SizedBox(height: 8),
          for (final chapter in closed) _chapterRow(chapter),
        ],
        if (work.wholeThesis.submissions.isNotEmpty)
          ListTile(
            title: const Text('Ranije predaje celog rada'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onOpenChapter(work.wholeThesis),
          ),
      ],
    );
  }
}

class _ChapterTitleDialog extends StatefulWidget {
  const _ChapterTitleDialog();

  @override
  State<_ChapterTitleDialog> createState() => _ChapterTitleDialogState();
}

class _ChapterTitleDialogState extends State<_ChapterTitleDialog> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';

  void _save() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_title.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Dodaj poglavlje'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Naziv poglavlja',
            hintText: 'Uvod, Rezultati ili Ceo rad',
          ),
          onChanged: (value) => _title = value,
          onFieldSubmitted: (_) => _save(),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Unesi naziv poglavlja.'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Otkaži'),
        ),
        FilledButton(onPressed: _save, child: const Text('Dodaj')),
      ],
    );
  }
}
