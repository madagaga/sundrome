import 'package:get/get.dart';

import '../../home/bindings/home_binding.dart';
import '../../library/bindings/library_binding.dart';
import '../../player/bindings/player_binding.dart';
import '../../search/bindings/search_binding.dart';

class NavigationBinding extends Bindings {
  
  @override
  void dependencies() {
    // Initialize all module bindings
    HomeBinding().dependencies();
    LibraryBinding().dependencies();
    SearchBinding().dependencies();
    PlayerBinding().dependencies();
  }
}
