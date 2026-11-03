import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'subsonic_service.dart';

/// SubsonicBinding
///
/// A binding for the SubsonicService.
class SubsonicBinding extends Bindings {
  @override
  void dependencies() async {
    // Create the service instance
    final service = SubsonicService();
    
    // Register the service
    Get.put<SubsonicService>(
      service,
      permanent: true, // Keep the instance alive throughout the app lifecycle
    );

    debugPrint("Init subsonic service - binding");
    
    // Load settings from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final primaryServerUrl = prefs.getString('primaryServerUrl') ?? '';    
    final username = prefs.getString('login') ?? 'user@example.com';
    final password = prefs.getString('password') ?? '';
    
    // Initialize the service asynchronously with the loaded settings
    await service.init(
      primaryServerUrl: primaryServerUrl,
      username: username,
      password: password,      
    );
  }
}
