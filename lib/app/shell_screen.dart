import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/explore/explore_screen.dart';
import 'package:amarislam/features/home/home_screen.dart';
import 'package:amarislam/features/learn/learn_screen.dart';
import 'package:amarislam/features/more/more_screen.dart';
import 'package:amarislam/features/quran/quran_screen.dart';
import 'package:amarislam/notifications/reminder_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Bottom navigation: Home, Quran, Explore, Learn, More (plan decision D1).
class BottomNavScreen extends StatefulWidget {
  const BottomNavScreen({super.key, this.pages = defaultPages});

  static const List<Widget> defaultPages = [
    DashboardScreen(),
    QuranScreen(),
    ExploreScreen(),
    LearnScreen(),
    MoreScreen(),
  ];

  final List<Widget> pages;

  @override
  State<BottomNavScreen> createState() => _BottomNavScreenState();
}

class _BottomNavScreenState extends State<BottomNavScreen> {
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // A tap on a reminder that started the app opens its screen once Home is up.
    if (Get.isRegistered<ReminderService>()) {
      final route = Get.find<ReminderService>().takePendingRoute();
      if (route != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => Get.find<ReminderService>().openRoute(route),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityService>();
    final page = widget.pages[currentIndex];
    return Scaffold(
      body: Obx(
        () => connectivity.isOnline.value
            ? page
            : Column(
                children: [
                  const OfflineBanner(),
                  // The banner already covers the status bar.
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: page,
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => setState(() => currentIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_rounded),
            label: 'tab_home'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_rounded),
            label: 'tab_quran'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore),
            label: 'tab_explore'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.school),
            label: 'tab_learn'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz),
            label: 'tab_more'.tr,
          ),
        ],
      ),
    );
  }
}
