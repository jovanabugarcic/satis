import 'package:flutter/material.dart';

import '../../core/theme/satis_palette.dart';
import '../../models/student_work.dart' show ThesisChapter;
import '../../models/thesis_submission.dart';
import '../../widgets/chapter_review_widgets.dart';

enum _DemoStep { criteria, feedback, closed }

class ResultsDemoScreen extends StatefulWidget {
  const ResultsDemoScreen({required this.onSignIn, super.key});

  final VoidCallback onSignIn;

  @override
  State<ResultsDemoScreen> createState() => _ResultsDemoScreenState();
}

class _ResultsDemoScreenState extends State<ResultsDemoScreen> {
  static const _effectSizeCriterion =
      'Za ključna poređenja navedena je veličina efekta.';
  static const _criteria = [
    'Svaka hipoteza ima odgovarajući statistički test.',
    'Vrednosti u tekstu odgovaraju vrednostima u tabelama.',
    _effectSizeCriterion,
  ];

  _DemoStep _step = _DemoStep.criteria;
  bool _revisionSent = false;
  bool _correctionDone = false;
  SuggestionResponse? _response;

  void _restart() {
    setState(() {
      _step = _DemoStep.criteria;
      _revisionSent = false;
      _correctionDone = false;
      _response = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Povratak na početni ekran',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Satis demo'),
        actions: [
          TextButton(
            onPressed: widget.onSignIn,
            child: const Text('Prijavi se'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text('Probno poglavlje bez naloga', style: theme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  'Rezultati',
                  style: theme.headlineSmall?.copyWith(fontSize: 32),
                ),
                const SizedBox(height: 16),
                switch (_step) {
                  _DemoStep.criteria => _buildCriteria(theme),
                  _DemoStep.feedback => _buildFeedback(theme),
                  _DemoStep.closed => _buildClosure(theme),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCriteria(TextTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kriterijumi za završetak', style: theme.titleMedium),
                const SizedBox(height: 6),
                const Text(
                  'Mentor postavlja kriterijume koji se automatski pojavljuju među obavezama studenta.',
                ),
                const SizedBox(height: 10),
                for (final criterion in _criteria)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.checklist_outlined, size: 18),
                        const SizedBox(width: 10),
                        Expanded(child: Text(criterion)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => setState(() => _step = _DemoStep.feedback),
          child: const Text('Pogledaj mentorski pregled'),
        ),
      ],
    );
  }

  Widget _buildFeedback(TextTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mentorski pregled', style: theme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Verzija 1 od ${ThesisChapter.maxVersions} · ${_criteria.length - 1}/${_criteria.length} kriterijuma ispunjeno',
          style: theme.bodySmall,
        ),
        const SizedBox(height: 10),
        const Align(
          alignment: Alignment.centerLeft,
          child: ThesisFeedbackLabel(category: ThesisFeedbackCategory.required),
        ),
        ThesisCorrectionNote(
          criterion: _effectSizeCriterion,
          note: 'Uz rezultat t-testa navedi veličinu efekta.',
          isDone: _correctionDone,
          onChanged: _revisionSent
              ? (done) => setState(() => _correctionDone = done)
              : null,
        ),
        if (_revisionSent)
          const Text('Probni PDF verzije 2 je poslat.')
        else
          OutlinedButton.icon(
            onPressed: () => setState(() => _revisionSent = true),
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Pošalji probni PDF verzije 2'),
          ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ThesisFeedbackLabel(
                  category: ThesisFeedbackCategory.suggestion,
                ),
                const Text('Možeš navesti i interkvartilni raspon.'),
                const SizedBox(height: 4),
                ThesisSuggestionActions(
                  response: _response,
                  onChanged: (response) => setState(() => _response = response),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!_correctionDone)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              _revisionSent
                  ? 'Označi obaveznu izmenu kao urađenu da vidiš ishod.'
                  : 'Izmenu možeš da označiš kao urađenu nakon slanja probnog PDF-a.',
              style: theme.bodySmall,
            ),
          ),
        FilledButton(
          onPressed: _correctionDone
              ? () => setState(() => _step = _DemoStep.closed)
              : null,
          child: const Text('Prikaži ishod primera'),
        ),
      ],
    );
  }

  Widget _buildClosure(TextTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          color: SatisPalette.closedBackground,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: SatisPalette.closedText,
                  size: 30,
                ),
                const SizedBox(height: 10),
                Text('Poglavlje je zatvoreno', style: theme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  '${_criteria.length}/${_criteria.length} kriterijuma ispunjeno',
                  style: theme.titleMedium,
                ),
                Text('Mentor je odobrio PDF u verziji 2.'),
                if (_response case final response?) ...[
                  const SizedBox(height: 8),
                  Text('${response.label}.'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _restart,
          icon: const Icon(Icons.replay),
          label: const Text('Ponovi demo'),
        ),
      ],
    );
  }
}
