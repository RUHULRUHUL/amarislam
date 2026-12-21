import 'dart:async';

import 'package:amarislam/core/app_log.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// What the screens need from YouTube. Replaced in tests.
class VideoGateway {
  const VideoGateway();

  Widget thumbnail(String youtubeId) => CachedNetworkImage(
    imageUrl: 'https://i.ytimg.com/vi/$youtubeId/hqdefault.jpg',
    fit: BoxFit.cover,
    // Decoded at about the size it is shown.
    memCacheWidth: 480,
    placeholder: (_, _) => const VideoPlaceholder(),
    errorWidget: (_, _, _) => const VideoPlaceholder(),
  );

  /// Plays through YouTube's own embedded player. [onProgress] gets seconds.
  /// [onError] means the video is private, removed or not embeddable.
  Widget player({
    required String youtubeId,
    required String language,
    required int start,
    required void Function(int position, int duration) onProgress,
    required VoidCallback onPlay,
    required VoidCallback onError,
  }) => _YoutubeView(
    youtubeId: youtubeId,
    language: language,
    start: start,
    onProgress: onProgress,
    onPlay: onPlay,
    onError: onError,
  );
}

class VideoPlaceholder extends StatelessWidget {
  const VideoPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(Icons.play_circle_outline, color: colors.outline),
      ),
    );
  }
}

class _YoutubeView extends StatefulWidget {
  const _YoutubeView({
    required this.youtubeId,
    required this.language,
    required this.start,
    required this.onProgress,
    required this.onPlay,
    required this.onError,
  });

  final String youtubeId;
  final String language;
  final int start;
  final void Function(int position, int duration) onProgress;
  final VoidCallback onPlay;
  final VoidCallback onError;

  @override
  State<_YoutubeView> createState() => _YoutubeViewState();
}

class _YoutubeViewState extends State<_YoutubeView>
    with WidgetsBindingObserver {
  static const _saveEvery = 5;

  late final YoutubePlayerController _controller;
  late final StreamSubscription<YoutubePlayerValue> _values;
  late final StreamSubscription<YoutubeVideoState> _positions;
  PlayerState _state = PlayerState.unknown;
  int _position = 0;
  int _saved = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.youtubeId,
      startSeconds: widget.start.toDouble(),
      params: YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
        enableCaption: false,
        interfaceLanguage: widget.language,
        videoStateUpdateInterval: 1000,
      ),
    );
    _values = _controller.listen(_onValue);
    _positions = _controller.videoStateStream.listen((state) {
      if (_state != PlayerState.playing) return;
      _position = state.position.inSeconds;
      if ((_position - _saved).abs() >= _saveEvery) _save();
    });
  }

  void _onValue(YoutubePlayerValue value) {
    if (value.hasError) {
      AppLog.error('video', value.error.name);
      widget.onError();
      return;
    }
    if (value.playerState == _state) return;
    _state = value.playerState;
    switch (_state) {
      case PlayerState.playing:
        widget.onPlay();
      case PlayerState.paused:
        _save();
      case PlayerState.ended:
        // Finished: the next visit starts from the beginning.
        _position = 0;
        _save();
      default:
    }
  }

  void _save() {
    _saved = _position;
    widget.onProgress(_position, _controller.metadata.duration.inSeconds);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // YouTube does not allow playing in the background.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _controller.pauseVideo();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _values.cancel();
    _positions.cancel();
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => YoutubePlayer(controller: _controller);
}
