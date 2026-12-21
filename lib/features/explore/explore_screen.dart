import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/explore/video_tile.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Videos chosen by the editors, with search, categories and history.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const _saved = '#saved';
  static const _continue = '#continue';
  static const _history = '#history';

  final _repository = Get.find<VideoRepository>();
  final _progress = Get.find<VideoProgress>();
  late List<Video> _videos = _repository.read();
  bool _refreshing = false;
  bool _failed = false;
  String _query = '';
  String? _filter;
  String? _language;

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
    final outcome = await _repository.refresh(force: force);
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _failed = outcome == null || outcome is SyncFailed;
      _videos = _repository.read();
      // A filter whose last video was removed would hide everything.
      if (!_videos.any((v) => v.language == _language)) _language = null;
      if (_filter?.startsWith('#') == false &&
          !_videos.any((v) => v.category == _filter)) {
        _filter = null;
      }
    });
  }

  List<Video> _shown() {
    final byId = {for (final v in _videos) v.id: v};
    final base = switch (_filter) {
      null => _videos,
      _saved => _videos.where((v) => _progress.saved.contains(v.id)),
      _continue => _progress.unfinished.map((id) => byId[id]).nonNulls,
      _history => _progress.history.map((id) => byId[id]).nonNulls,
      final category => _videos.where((v) => v.category == category),
    };
    return [
      for (final v in base)
        if ((_language == null || v.language == _language) && v.matches(_query))
          v,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final languages = {for (final v in _videos) v.language}..remove('');
    return Scaffold(
      appBar: AppBar(
        title: Text('tab_explore'.tr),
        actions: [
          if (languages.length > 1)
            PopupMenuButton<String>(
              icon: const Icon(Icons.translate),
              tooltip: 'video_language'.tr,
              initialValue: _language ?? '',
              onSelected: (v) =>
                  setState(() => _language = v.isEmpty ? null : v),
              itemBuilder: (_) => [
                PopupMenuItem(value: '', child: Text('all'.tr)),
                for (final code in languages)
                  PopupMenuItem(
                    value: code,
                    child: Text(
                      AppLanguage.values
                              .firstWhereOrNull((l) => l.name == code)
                              ?.nativeName ??
                          code,
                    ),
                  ),
              ],
            ),
        ],
      ),
      body: _videos.isEmpty ? _empty() : _list(context),
    );
  }

  Widget _empty() {
    if (_refreshing) return const LoadingView();
    // Pulling down asks the server now, instead of waiting for the next check.
    return RefreshIndicator(
      onRefresh: () => _refresh(force: true),
      child: LayoutBuilder(
        builder: (_, box) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: box.maxHeight,
              child: _failed
                  ? ErrorStateView(onRetry: () => _refresh(force: true))
                  : EmptyView(message: 'videos_empty'.tr),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final categories = {
      for (final v in _videos) v.category: pick(v.categoryTitle, language),
    };
    return Column(
      children: [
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
              _chip('saved'.tr, _saved),
              _chip('video_continue'.tr, _continue),
              _chip('video_history'.tr, _history),
              for (final c in categories.entries) _chip(c.value, c.key),
            ],
          ),
        ),
        if (_filter == _history)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _progress.clearHistory,
              child: Text('video_clear_history'.tr),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _refresh(force: true),
            child: Obx(() {
              final saved = _progress.saved.toSet();
              final videos = _shown();
              if (videos.isEmpty) {
                return EmptyView(message: 'content_no_matches'.tr);
              }
              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: videos.length,
                itemBuilder: (_, i) => VideoTile(
                  video: videos[i],
                  saved: saved.contains(videos[i].id),
                  onTap: () => Get.toNamed(Routes.videoPath(videos[i].id)),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String? value) => ChoiceChip(
    label: Text(label),
    selected: _filter == value,
    onSelected: (_) => setState(() => _filter = value),
  );
}
