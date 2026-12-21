import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/constants/app_image.dart';
import 'package:amarislam/features/home/home_cards.dart';
import 'package:amarislam/features/home/home_controller.dart';
import 'package:amarislam/features/home/home_customize_sheet.dart';
import 'package:amarislam/features/home/home_layout.dart';
import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final HomeController controller = Get.find<HomeController>();
  final ProfileController profile = Get.find<ProfileController>();
  final HomeLayout layout = Get.find<HomeLayout>();

  Widget _cardFor(HomeCard card) => switch (card) {
    HomeCard.nextPrayer => _buildNextPrayerCard(),
    HomeCard.schedule => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader('todays_schedule'.tr),
        _buildHorizontalPrayerList(),
        const SizedBox(height: 5),
      ],
    ),
    HomeCard.continueReading => const ContinueReadingCard(),
    HomeCard.dailyHadith => const DailyHadithHomeCard(),
    HomeCard.continueWatching => const ContinueWatchingCard(),
    HomeCard.upcomingDate => const UpcomingDateCard(),
    HomeCard.quickAccess => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_buildHeader('quick_access'.tr), _buildQuickAccessGrid()],
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(
          'app_name'.tr,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'home_customize'.tr,
            onPressed: () => showHomeCustomize(context, layout),
            icon: const Icon(Icons.tune),
          ),
          IconButton.filledTonal(
            tooltip: 'notifications'.tr,
            onPressed: () => Get.toNamed(Routes.prayerSettings),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGreetingSection(),
            Obx(
              () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final card in layout.visible) _cardFor(card)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreetingSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
            final name = profile.name.value;
            return Text(
              'greeting'.trParams({
                'name': name.isEmpty ? 'default_user'.tr : name,
              }),
              style: TextStyle(
                fontSize: 16,
                color: context.colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            );
          }),
          const SizedBox(height: 4),
          Obx(
            () => Text(
              l10n.longDate(controller.today.value),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextPrayerCard() {
    final colors = context.colors;
    final onCard = TextStyle(color: colors.onPrimary);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Get.toNamed(Routes.prayer),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -30,
                bottom: -20,
                child: Opacity(
                  opacity: 0.15,
                  child: Image.asset(
                    AppImage.mosjid,
                    width: 180,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Obx(() {
                  final next = controller.nextPrayer.value;
                  final remaining = controller.countdown.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'next_prayer'.tr,
                        style: onCard.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        next?.key.tr ?? '',
                        style: onCard.copyWith(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_filled,
                            color: colors.onPrimary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              next == null ? '' : l10n.time(next.time),
                              style: onCard.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.onPrimary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          remaining == null
                              ? ''
                              : 'remaining'.trParams({
                                  'time': l10n.countdown(remaining),
                                }),
                          style: onCard.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: 22,
        end: 22,
        top: 25,
        bottom: 12,
      ),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildHorizontalPrayerList() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      physics: const BouncingScrollPhysics(),
      child: Obx(() {
        final nextKey = controller.nextPrayer.value?.key;
        final colors = context.colors;
        return Row(
          children: [
            for (final prayer in controller.prayerList)
              Container(
                constraints: const BoxConstraints(minWidth: 110),
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: prayer.key == nextKey
                      ? colors.primaryContainer
                      : colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: prayer.key == nextKey
                        ? colors.primary
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: prayer.key == nextKey
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                  ),
                  child: Column(
                    children: [
                      Text(
                        prayer.key.tr,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.time(prayer.time),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildQuickAccessGrid() {
    final colors = context.colors;
    final scaler = MediaQuery.textScalerOf(context);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      itemCount: HomeController.categories.length,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: scaler.scale(130),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        // Icon area plus the text lines at the current scale.
        mainAxisExtent: 68 + scaler.scale(76),
      ),
      itemBuilder: (context, index) {
        final category = HomeController.categories[index];

        return Card(
          child: InkWell(
            onTap: () => Get.toNamed(category.route),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colors.primaryContainer,
                    child: Icon(
                      category.icon,
                      size: 24,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: Text(
                      category.key.tr,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '${category.key}_sub'.tr,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
