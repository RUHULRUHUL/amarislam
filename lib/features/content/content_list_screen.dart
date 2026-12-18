import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Every item of one module, with search, categories and saved items.
class ContentListScreen extends StatefulWidget {
  const ContentListScreen({super.key, required this.module});

  final String module;

  @override
  State<ContentListScreen> createState() => _ContentListScreenState();
}

class _ContentListScreenState extends State<ContentListScreen> {
  static const _savedFilter = '#saved';

  final _favourites = Get.find<ContentFavourites>();
  late Future<ContentModule> _module = _load();

  /// Set while the server is being asked for new items.
  bool _refreshing = false;
  bool _refreshFailed = false;
  String _query = '';
  String? _filter;

  Future<ContentModule> _load() =>
      Get.find<ContentRepository>().module(widget.module);

  @override
  void initState() {
    super.initState();
    if (widget.module == SyncedHadiths.module) _refresh();
  }

  /// Shows what is cached and updates it in the background.
  Future<void> _refresh({bool force = false}) async {
    final synced = Get.find<ContentRepository>().synced;
    if (synced == null) return;
    setState(() {
      _refreshing = true;
      _refreshFailed = false;
    });
    final outcome = await synced.refresh(force: force);
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _refreshFailed = outcome == null || outcome is SyncFailed;
      if (outcome is SyncUpdated) _module = _load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('module_${widget.module}'.tr)),
    body: FutureBuilder(
      future: _module,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          AppLog.error('content', snapshot.error!);
          return ErrorStateView(
            onRetry: () => setState(() {
              _module = _load();
            }),
          );
        }
        final module = snapshot.data;
        if (module == null) return const LoadingView();
        if (module.items.isEmpty && widget.module == SyncedHadiths.module) {
          if (_refreshing) return const LoadingView();
          if (_refreshFailed) {
            return ErrorStateView(onRetry: () => _refresh(force: true));
          }
          return EmptyView(message: 'no_hadith'.tr);
        }
        if (module.items.isEmpty) {
          return EmptyView(message: 'content_awaiting_review'.tr);
        }
        return _list(context, module);
      },
    ),
  );

  Widget _list(BuildContext context, ContentModule module) {
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      children: [
        if (module.isGuide)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              pick(module.method, language),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'content_search'.tr,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 8,
            children: [
              _chip('all'.tr, null),
              _chip('saved'.tr, _savedFilter),
              if (module.categories.length > 1)
                for (final c in module.categories)
                  if (module.items.any((i) => i.category == c.id))
                    _chip(pick(c.title, language), c.id),
            ],
          ),
        ),
        Expanded(
          child: Obx(() {
            final saved = _favourites.ids.toSet();
            final learned = _favourites.learned.toSet();
            final items = [
              for (final i in module.items)
                if (i.matches(_query) &&
                    switch (_filter) {
                      null => true,
                      _savedFilter => saved.contains(i.id),
                      final category => i.category == category,
                    })
                  i,
            ];
            if (items.isEmpty) {
              return EmptyView(message: 'content_no_matches'.tr);
            }
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) => _tile(
                items[index],
                language,
                saved,
                module.isGuide ? learned : null,
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _chip(String label, String? value) => ChoiceChip(
    label: Text(label),
    selected: _filter == value,
    onSelected: (_) => setState(() => _filter = value),
  );

  /// [learned] is given for guides, which show a checklist.
  Widget _tile(
    ContentItem item,
    String language,
    Set<String> saved,
    Set<String>? learned,
  ) {
    final title = pick(item.title, language);
    // Names are short, so the Arabic fits beside them, unless it is already
    // the title.
    final arabic = widget.module == 'names' && item.arabic != title
        ? item.arabic
        : null;
    final meaning = widget.module == 'names' ? item.text[language] : null;
    return ListTile(
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: meaning == null ? null : Text(meaning),
      leading: learned != null
          ? Checkbox(
              value: learned.contains(item.id),
              semanticLabel: 'learned'.tr,
              onChanged: (_) => _favourites.toggleLearned(item.id),
            )
          : saved.contains(item.id)
          ? const Icon(Icons.favorite)
          : null,
      trailing: arabic == null
          ? const Icon(Icons.chevron_right)
          : Text(
              arabic,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'Amiri', fontSize: 22),
            ),
      onTap: () => Get.toNamed(Routes.contentItemPath(widget.module, item.id)),
    );
  }
}
