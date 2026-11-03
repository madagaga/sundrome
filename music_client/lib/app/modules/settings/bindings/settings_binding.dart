import 'package:get/get.dart';

import '../controllers/settings_controller.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    // Use put instead of lazyPut to ensure the controller is created immediately
    Get.put<SettingsController>(
      SettingsController(),
      permanent: true, // Keep the instance alive throughout the app lifecycle
    );
  }
}
