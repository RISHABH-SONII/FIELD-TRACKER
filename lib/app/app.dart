import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/constants/app_constants.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

/// Root GetMaterialApp widget for FieldTrack.
class FieldTrackApp extends StatelessWidget {
  const FieldTrackApp({super.key, this.initialRoute = AppRoutes.splash});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: initialRoute,
      getPages: AppRoutes.pages,
    );
  }
}
