import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:amarislam/features/quiz/quiz.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _repository = Get.find<QuizRepository>();
  final _history = Get.find<QuizHistory>();
  late List<QuizQuestion> _pool = _repository.questions();
  QuizSession? _session;
  bool _refreshing = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh({bool force = false}) async {
    setState(() {
      _refreshing = true;
      _failed = false;
    });
    // A question needs its hadith, so make sure those are here too.
    await Get.find<ContentRepository>().synced?.refresh(force: force);
    final outcome = await _repository.refresh(force: force);
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _failed = outcome == null || outcome is SyncFailed;
      _pool = _repository.questions();
    });
  }

  void _start() => setState(() => _session = QuizSession(_pool));

  Future<void> _next(QuizSession session) async {
    setState(session.next);
    if (session.finished) {
      await _history.add(session.score, session.questions.length);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('quiz_title'.tr)),
    body: SafeArea(child: _body(context)),
  );

  Widget _body(BuildContext context) {
    final session = _session;
    if (session != null) {
      return session.finished
          ? _result(context, session)
          : _question(context, session);
    }
    if (_pool.isNotEmpty) return _intro(context);
    if (_refreshing) return const LoadingView();
    if (_failed) return ErrorStateView(onRetry: () => _refresh(force: true));
    return EmptyView(message: 'quiz_empty'.tr);
  }

  Widget _page(List<Widget> children) =>
      ListView(padding: const EdgeInsets.all(16), children: children);

  Widget _intro(BuildContext context) {
    final l10n = Get.find<LocaleController>();
    final past = _history.all;
    return _page([
      Text(
        'quiz_streak'.trParams({'days': l10n.number(_history.streak)}),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (past.isNotEmpty)
        Text(
          'quiz_last'.trParams({
            'score': l10n.number(past.last.score),
            'total': l10n.number(past.last.total),
          }),
        ),
      const SizedBox(height: 16),
      FilledButton(onPressed: _start, child: Text('quiz_start'.tr)),
    ]);
  }

  Widget _question(BuildContext context, QuizSession session) {
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = Get.find<LocaleController>();
    final question = session.current;
    final choices = session.choices(language);
    final picked = session.picked;
    return _page([
      Text(
        '${l10n.number(session.index + 1)} / '
        '${l10n.number(session.questions.length)}',
        style: theme.textTheme.bodySmall,
      ),
      if (!question.approved) Text('content_pending'.tr),
      const SizedBox(height: 8),
      Text(
        pick(question.question, language),
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < choices.length; i++)
        Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          color: picked == null
              ? null
              : i == session.correct
              ? colors.primaryContainer
              : i == picked
              ? colors.errorContainer
              : null,
          child: ListTile(
            title: Text(choices[i]),
            trailing: picked == null
                ? null
                : i == session.correct
                ? Icon(Icons.check, semanticLabel: 'quiz_right'.tr)
                : i == picked
                ? Icon(Icons.close, semanticLabel: 'quiz_wrong'.tr)
                : null,
            onTap: picked == null
                ? () => setState(() => session.pick(i))
                : null,
          ),
        ),
      if (picked != null) ...[
        const SizedBox(height: 12),
        Text(
          picked == session.correct ? 'quiz_right'.tr : 'quiz_wrong'.tr,
          style: theme.textTheme.titleSmall,
        ),
        Text(pick(question.explanation, language)),
        TextButton(
          onPressed: () => Get.toNamed(
            Routes.contentItemPath(SyncedHadiths.module, question.hadithId),
          ),
          child: Text('quiz_source'.tr),
        ),
        FilledButton(onPressed: () => _next(session), child: Text('next'.tr)),
      ],
    ]);
  }

  Widget _result(BuildContext context, QuizSession session) {
    final l10n = Get.find<LocaleController>();
    return _page([
      Text(
        'quiz_score'.trParams({
          'score': l10n.number(session.score),
          'total': l10n.number(session.questions.length),
        }),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: _start, child: Text('quiz_again'.tr)),
    ]);
  }
}
