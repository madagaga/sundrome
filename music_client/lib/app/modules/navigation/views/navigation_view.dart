import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../home/views/home_view.dart';
import '../../home/controllers/home_controller.dart';
import '../../library/views/library_view.dart';
import '../../search/views/search_view.dart';
import '../../../services/update_checker.dart';
import '../../../widgets/floating_nav_bar.dart';

class NavigationView extends StatefulWidget {
  const NavigationView({super.key});

  @override
  State<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<NavigationView> {
  int _selectedIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    checkForUpdate();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Content scrolls freely behind the floating navbar.
          // Each screen has a SizedBox(height:100) at bottom to keep last item scrollable above the bar.
          PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _selectedIndex = index);
              if (index == 0) Get.find<HomeController>().loadData();
            },
            children: const [
              HomeView(),
              LibraryView(),
              SearchView(),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: FloatingNavBar.kOuterPaddingVertical,
                ),
                child: FloatingNavBar(
                  currentIndex: _selectedIndex,
                  onTap: (index) {
                    if (index == 0 && _selectedIndex == 0) {
                      Get.find<HomeController>().loadData();
                    }
                    setState(() => _selectedIndex = index);
                    _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
