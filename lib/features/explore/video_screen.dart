import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/explore/video_gateway.dart';
import 'package:amarislam/features/explore/video_tile.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:amarislam/features/quran/audio/quran_audio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// One video: player, description, its series and related videos.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key, required this.id});

  final String id;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  final _repository = Get.find<VideoRepository>();
  final _progress = Get.find<VideoProgress>();
  final _online = Get.find<ConnectivityService>().isOnline;
  late List<Video> _all = _repository.read();
  late final int _start = _progress.positionOf(widget.id);
  bool _loading = false;
  bool _unavailable = false;

  /// Set once the player is up, so a dropped network does not remove it.
  bool _opened = false;

  Video? get _video => _all.firstWhereOrNull((v) => v.id == widget.id);

  @override
  void initState() {
    super.initState();
    // A link can point to a video this phone has not downloaded yet.
    if (_video == null) _load();
  }

  Future<void> _load() async {
    _loading = true;
    await _repository.refresh(force: true);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _all = _repository.read();
    });
  }

  Future<void> _openInYoutube(Video video) async {
    var opened = false;
    try {
      opened = await launchUrl(video.url, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Reported to the user below.
    }
    if (!opened) {
      Get.snackbar(
        'error'.tr,
        'cannot_open_link'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    if (video == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _loading
            ? const LoadingView()
            : EmptyView(message: 'video_missing'.tr),
      );
    }
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final title = pick(video.title, language);
    final series = seriesOf(video, _all);
    final related = relatedTo(video, _all);
    return Scaffold(
      appBar: AppBar(
        actions: [
          Obx(() {
            final saved = _progress.saved.contains(video.id);
            return IconButton(
              icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
              tooltip: (saved ? 'favourite_remove' : 'favourite_add').tr,
              onPressed: () => _progress.toggleSaved(video.id),
            );
          }),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'share'.tr,
            onPressed: () => SharePlus.instance.share(
              ShareParams(text: '$title\n${video.url}'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _player(video, language),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  _padded(Text(title, style: theme.textTheme.titleMedium)),
                  _padded(
                    Text(video.channel, style: theme.textTheme.labelLarge),
                  ),
                  if (!video.approved) _padded(Text('video_pending'.tr)),
                  if (video.description.isNotEmpty)
                    _padded(Text(pick(video.description, language))),
                  _padded(
                    TextButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: Text('video_open_youtube'.tr),
                      onPressed: () => _openInYoutube(video),
                    ),
                  ),
                  if (series.isNotEmpty)
                    ..._section(pick(video.seriesTitle, language), series),
                  if (related.isNotEmpty)
                    ..._section('video_related'.tr, related),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _player(Video video, String language) => ConstrainedBox(
    // In landscape the player must leave room for the rest of the page.
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.6,
    ),
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: _unavailable
          ? _notice('video_unavailable'.tr)
          : Obx(() {
              if (_online.value) _opened = true;
              if (!_opened) return _notice('video_offline'.tr);
              return Get.find<VideoGateway>().player(
                youtubeId: video.youtubeId,
                language: language,
                start: _start,
                onProgress: (position, duration) =>
                    _progress.record(video.id, position, duration: duration),
                onPlay: Get.find<QuranAudio>().pause,
                onError: () {
                  if (mounted) setState(() => _unavailable = true);
                },
              );
            }),
    ),
  );

  Widget _notice(String message) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: EmptyView(message: message),
  );

  Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Align(alignment: AlignmentDirectional.centerStart, child: child),
  );

  List<Widget> _section(String title, List<Video> videos) => [
    _padded(Text(title, style: Theme.of(context).textTheme.titleSmall)),
    for (final v in videos)
      VideoTile(
        video: v,
        // Replaces this page, so only one player is ever alive.
        onTap: () => Get.offNamed(Routes.videoPath(v.id)),
      ),
  ];
}
