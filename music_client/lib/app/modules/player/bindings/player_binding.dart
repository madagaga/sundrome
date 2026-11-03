import 'package:get/get.dart';

import '../controllers/player_controller.dart';

class PlayerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PlayerController>(
      () => PlayerController(),
      fenix: true, // This ensures the controller is recreated if it was destroyed
    );
  }
}
