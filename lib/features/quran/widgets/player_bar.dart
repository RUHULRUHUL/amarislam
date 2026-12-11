import 'package:amarislam/features/quran/audio/quran_audio.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Playback controls, shown while a surah is playing.
class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key, required this.surahName});

  final String surahName;

  static const _repeatIcons = {
    RepeatSetting.off: Icons.repeat_rounded,
    RepeatSetting.ayah: Icons.repeat_one_on_rounded,
    RepeatSetting.surah: Icons.repeat_on_rounded,
  };

  static String _speedLabel(double speed) {
    final text = speed == speed.roundToDouble() ? '${speed.round()}' : '$speed';
    return '${l10n.number(text)}×';
  }

  @override
  Widget build(BuildContext context) {
    final audio = Get.find<QuranAudio>();
    final colors = context.colors;
    final onPlayer = colors.onPrimary;

    return Material(
      color: colors.primary,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Obx(() {
          final current = (audio.index.value ?? 0) + 1;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 20, end: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$surahName • '
                        '${'ayah_n'.trParams({'n': l10n.number(current)})}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: onPlayer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'close'.tr,
                      onPressed: audio.stop,
                      icon: Icon(Icons.close_rounded, color: onPlayer),
                    ),
                  ],
                ),
              ),
              // Playback controls keep their order in right-to-left languages.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  children: [
                    _SeekBar(audio: audio, color: onPlayer),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          tooltip: 'repeat_${audio.repeat.value.name}'.tr,
                          onPressed: audio.cycleRepeat,
                          icon: Icon(
                            _repeatIcons[audio.repeat.value],
                            color: onPlayer,
                          ),
                        ),
                        IconButton(
                          tooltip: 'previous'.tr,
                          onPressed: () => audio.skip(-1),
                          icon: Icon(
                            Icons.skip_previous_rounded,
                            color: onPlayer,
                          ),
                        ),
                        IconButton(
                          tooltip: audio.playing.value ? 'pause'.tr : 'play'.tr,
                          onPressed: audio.toggle,
                          iconSize: 48,
                          icon: Icon(
                            audio.playing.value
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            color: onPlayer,
                          ),
                        ),
                        IconButton(
                          tooltip: 'next'.tr,
                          onPressed: () => audio.skip(1),
                          icon: Icon(Icons.skip_next_rounded, color: onPlayer),
                        ),
                        PopupMenuButton<double>(
                          tooltip: 'speed'.tr,
                          initialValue: audio.speed.value,
                          onSelected: audio.setSpeed,
                          itemBuilder: (_) => [
                            for (final speed in playbackSpeeds)
                              PopupMenuItem(
                                value: speed,
                                child: Text(_speedLabel(speed)),
                              ),
                          ],
                          child: SizedBox(
                            width: 56,
                            height: 48,
                            child: Center(
                              child: FittedBox(
                                child: Text(
                                  _speedLabel(audio.speed.value),
                                  style: TextStyle(
                                    color: onPlayer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _SeekBar extends StatelessWidget {
  const _SeekBar({required this.audio, required this.color});

  final QuranAudio audio;
  final Color color;

  @override
  Widget build(BuildContext context) => StreamBuilder<Duration>(
    stream: audio.player.positionStream,
    builder: (context, snapshot) {
      final position = (snapshot.data ?? Duration.zero).inMilliseconds
          .toDouble();
      final duration = (audio.player.duration ?? Duration.zero).inMilliseconds
          .toDouble();
      final max = duration > 0 ? duration : position + 1;
      return SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 3,
          activeTrackColor: color,
          inactiveTrackColor: color.withValues(alpha: 0.3),
          thumbColor: color,
        ),
        child: Slider(
          max: max,
          value: position.clamp(0, max),
          onChanged: (v) => audio.seek(Duration(milliseconds: v.toInt())),
        ),
      );
    },
  );
}
