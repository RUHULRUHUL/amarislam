import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/explore/explore_screen.dart';
import 'package:amarislam/features/home/home_screen.dart';
import 'package:amarislam/features/learn/learn_screen.dart';
import 'package:amarislam/features/more/more_screen.dart';
import 'package:amarislam/features/quran/quran_screen.dart';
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
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityService>();
    final page = widget.pages[currentIndex];
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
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
        backgroundColor: Colors.white,
        elevation: 10,
        shadowColor: const Color(0xFFDDDDDD),
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => setState(() => currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Quran',
          ),
          NavigationDestination(icon: Icon(Icons.explore), label: 'Explore'),
          NavigationDestination(icon: Icon(Icons.school), label: 'Learn'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }
}
