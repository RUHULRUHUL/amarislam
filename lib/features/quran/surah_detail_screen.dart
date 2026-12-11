import 'package:amarislam/core/constants/app_image.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:amarislam/core/widgets/spacing.dart';
import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:amarislam/features/quran/surah_detail_controller.dart';

class SurahDetailScreen extends StatefulWidget {
  final Surah surah;
  const SurahDetailScreen({super.key, required this.surah});

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen> {
  late final SurahDetailsController controller;
  final SettingsController settings = Get.find<SettingsController>();

  /// Grows with the text size so the header never clips.
  double get _headerHeight =>
      MediaQuery.textScalerOf(context).scale(250.h).clamp(220, 420).toDouble();

  String get _surahName => switch (l10n.language.value) {
    AppLanguage.bn => widget.surah.nameBangla,
    AppLanguage.ar => widget.surah.nameArabic,
    AppLanguage.en => widget.surah.nameEnglish,
  };
  final ScrollController _scrollController = ScrollController();
  Worker? _worker;
  final Map<int, double> _itemHeights = {};

  @override
  void initState() {
    super.initState();
    controller = Get.put(SurahDetailsController());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.loadAyahs(widget.surah.number);
    });

    _worker = ever(controller.playingAyahIndex, (int? index) {
      if (index != null && _scrollController.hasClients) {
        double targetOffset = 0;
        if (index == 0) {
          targetOffset = 0;
        } else {
          targetOffset = _headerHeight;
          for (int i = 0; i < index; i++) {
            targetOffset += _itemHeights[i] ?? 255.h;
          }
        }

        if (_scrollController.position.maxScrollExtent > 0) {
          targetOffset = targetOffset.clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
        }

        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _worker?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Obx(
            () => CustomScrollView(
              controller: _scrollController,
              slivers: [
                _buildAppBar(),
                if (controller.isLoading.value && controller.ayahs.isEmpty)
                  const SliverFillRemaining(child: LoadingView())
                else if (controller.ayahs.isEmpty)
                  SliverFillRemaining(
                    child: EmptyView(message: 'surah_unavailable'.tr),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.only(bottom: 120.h),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _buildAyahItem(controller.ayahs[index], index),
                        childCount: controller.ayahs.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _buildBottomPlayer(),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    final colors = context.colors;
    final bold = TextStyle(
      color: colors.onPrimary,
      fontWeight: FontWeight.w600,
    );
    return SliverAppBar(
      expandedHeight: _headerHeight,
      pinned: true,
      backgroundColor: colors.primary,
      leading: BackButton(color: colors.onPrimary),
      flexibleSpace: FlexibleSpaceBar(
        background: ColoredBox(
          color: colors.primary,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.1,
                  child: Image.asset(AppImage.quranHeader, fit: BoxFit.cover),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 48, 16, 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _surahName,
                        style: TextStyle(
                          fontSize: 32.sp,
                          fontWeight: FontWeight.bold,
                          color: colors.onPrimary,
                        ),
                      ),
                      10.height,
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.surah.revelationType.toLowerCase().tr,
                            style: bold,
                          ),
                          10.width,
                          CircleAvatar(
                            radius: 2,
                            backgroundColor: colors.onPrimary,
                          ),
                          10.width,
                          Text(
                            'verses'.trParams({
                              'count': l10n.number(widget.surah.numberOfAyahs),
                            }),
                            style: bold,
                          ),
                        ],
                      ),
                      20.height,
                      FilledButton.icon(
                        onPressed: () =>
                            controller.playAyah(0, widget.surah.number),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.onPrimary,
                          foregroundColor: colors.primary,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text('play_surah'.tr),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAyahItem(Ayah ayah, int index) {
    return MeasureSize(
      onChange: (size) {
        _itemHeights[index] = size.height;
      },
      child: Obx(() {
        final colors = context.colors;
        final int? playingIndex = controller.playingAyahIndex.value;
        final bool isCurrentAyah = playingIndex == index;
        // Used by the ayah actions that are commented out below (Phase 3).
        // ignore: unused_local_variable
        final bool isBookmarked = controller.isBookmarked(
          widget.surah.number,
          ayah.numberInSurah,
        );
        // ignore: unused_local_variable
        final bool isCurrentlyPlayingThis =
            isCurrentAyah && controller.isPlaying.value;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          decoration: BoxDecoration(
            color: isCurrentAyah
                ? colors.primaryContainer.withValues(alpha: 0.4)
                : colors.surface,
            border: BorderDirectional(
              bottom: BorderSide(color: colors.outlineVariant),
              start: isCurrentAyah
                  ? BorderSide(color: colors.primary, width: 6)
                  : BorderSide.none,
            ),
          ),
          child: InkWell(
            onTap: () => controller.playAyah(index, widget.surah.number),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14.r,
                            backgroundColor: colors.primary,
                            child: FittedBox(
                              child: Text(
                                l10n.number(ayah.numberInSurah),
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          if (isCurrentAyah) ...[
                            8.width,
                            MusicVisualizer(
                              isPlaying: controller.isPlaying.value,
                              color: colors.primary,
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Row(
                    //   children: [
                    //     _buildAyahAction(
                    //       icon: isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    //       onTap: () => controller.toggleBookmark(widget.surah.number, widget.surah.nameEnglish, ayah.numberInSurah),
                    //     ),
                    //     _buildAyahAction(
                    //       icon: Icons.copy_rounded,
                    //       onTap: () => controller.copyAyah(ayah),
                    //     ),
                    //     _buildAyahAction(
                    //       icon: isCurrentlyPlayingThis ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                    //       onTap: () => controller.playAyah(index, widget.surah.number),
                    //     ),
                    //   ],
                    // ),
                  ],
                ),
                20.height,
                // Quran text: shown exactly as stored, always right to left.
                Obx(
                  () => Text(
                    ayah.textArabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: AppFonts.quran,
                      fontSize: 28.sp * settings.arabicScale.value,
                      fontWeight: FontWeight.bold,
                      color: isCurrentAyah ? colors.primary : colors.onSurface,
                      height: 1.8,
                    ),
                  ),
                ),
                Obx(
                  () => settings.showBangla.value
                      ? Padding(
                          padding: EdgeInsets.only(top: 15.h),
                          child: Text(
                            ayah.textBangla,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontFamily: AppFonts.bangla,
                              fontSize: 17.sp,
                              height: 1.5,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                Obx(
                  () => settings.showEnglish.value
                      ? Padding(
                          padding: EdgeInsets.only(top: 10.h),
                          child: Text(
                            ayah.textEnglish,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontFamily: AppFonts.latin,
                              fontSize: 15.sp,
                              color: colors.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ignore: unused_element
  Widget _buildAyahAction({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: color, size: 22.r),
      constraints: const BoxConstraints(),
      padding: EdgeInsets.symmetric(horizontal: 8.w),
    );
  }

  Widget _buildBottomPlayer() {
    return Obx(() {
      final int? playingIndex = controller.playingAyahIndex.value;
      if (playingIndex == null || controller.ayahs.isEmpty) {
        return const SizedBox.shrink();
      }

      final ayah = controller.ayahs[playingIndex];
      final colors = context.colors;
      final onPlayer = colors.onPrimary;

      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.0, end: 0.0),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInBack,
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, 120.h * value),
            child: Opacity(
              opacity: (1.0 - value).clamp(0.0, 1.0),
              child: child,
            ),
          );
        },
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: 15.w, vertical: 20.h),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          // Playback controls keep their order in right-to-left languages.
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreamBuilder<Duration>(
                    stream: controller.audioPlayer.positionStream,
                    builder: (context, snapshot) {
                      final position = (snapshot.data ?? Duration.zero)
                          .inMilliseconds
                          .toDouble();
                      final duration =
                          (controller.audioPlayer.duration ?? Duration.zero)
                              .inMilliseconds
                              .toDouble();
                      final max = duration > 0 ? duration : position + 1;

                      return Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10.w),
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 12,
                            ),
                            activeTrackColor: onPlayer,
                            inactiveTrackColor: onPlayer.withValues(alpha: 0.3),
                            thumbColor: onPlayer,
                          ),
                          child: Slider(
                            min: 0,
                            max: max,
                            value: position.clamp(0, max),
                            onChanged: (value) {
                              controller.audioPlayer.seek(
                                Duration(milliseconds: value.toInt()),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 0, 15.w, 15.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ayah_n'.trParams({
                                  'n': l10n.number(ayah.numberInSurah),
                                }),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: onPlayer,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.sp,
                                ),
                              ),
                              Text(
                                _surahName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: onPlayer,
                                  fontSize: 12.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'previous'.tr,
                          onPressed: () =>
                              controller.audioPlayer.seekToPrevious(),
                          icon: Icon(
                            Icons.skip_previous_rounded,
                            color: onPlayer,
                          ),
                          iconSize: 28.r,
                        ),
                        IconButton(
                          tooltip: controller.isPlaying.value
                              ? 'pause'.tr
                              : 'play'.tr,
                          onPressed: () => controller.togglePlayPause(),
                          icon: Icon(
                            controller.isPlaying.value
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            color: onPlayer,
                            size: 48.r,
                          ),
                        ),
                        IconButton(
                          tooltip: 'next'.tr,
                          onPressed: () => controller.audioPlayer.seekToNext(),
                          icon: Icon(Icons.skip_next_rounded, color: onPlayer),
                          iconSize: 28.r,
                        ),
                        IconButton(
                          tooltip: 'close'.tr,
                          onPressed: () => controller.stopAudio(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: onPlayer,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  // ignore: unused_element
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}

typedef OnWidgetSizeChange = void Function(Size size);

class MeasureSizeRenderObject extends RenderProxyBox {
  Size? oldSize;
  OnWidgetSizeChange onChange;

  MeasureSizeRenderObject(this.onChange);

  @override
  void performLayout() {
    super.performLayout();

    Size newSize = child!.size;
    if (oldSize == newSize) return;

    oldSize = newSize;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onChange(newSize);
    });
  }
}

class MeasureSize extends SingleChildRenderObjectWidget {
  final OnWidgetSizeChange onChange;

  const MeasureSize({
    super.key,
    required this.onChange,
    required Widget super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return MeasureSizeRenderObject(onChange);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant MeasureSizeRenderObject renderObject,
  ) {
    renderObject.onChange = onChange;
  }
}

class MusicVisualizer extends StatelessWidget {
  final bool isPlaying;
  final Color color;
  const MusicVisualizer({
    super.key,
    required this.isPlaying,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30.w,
      height: 25.h,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(
          5,
          (index) =>
              VisualizerBar(index: index, isPlaying: isPlaying, color: color),
        ),
      ),
    );
  }
}

class VisualizerBar extends StatefulWidget {
  final int index;
  final bool isPlaying;
  final Color color;
  const VisualizerBar({
    super.key,
    required this.index,
    required this.isPlaying,
    required this.color,
  });

  @override
  State<VisualizerBar> createState() => _VisualizerBarState();
}

class _VisualizerBarState extends State<VisualizerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 400 + (widget.index * 150)),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 2,
      end: 18,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  /// Animates only while playing and when motion is allowed.
  void _sync() {
    if (widget.isPlaying && !MediaQuery.disableAnimationsOf(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(VisualizerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 3.w,
          height: widget.isPlaying ? _animation.value.h : 5.h,
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(5),
          ),
        );
      },
    );
  }
}
