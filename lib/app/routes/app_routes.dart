import 'package:get/get.dart';

import '../../features/visits/controllers/log_visit_controller.dart';
import '../../features/visits/screens/log_visit_screen.dart';
import '../../features/visits/screens/splash_screen.dart';
import '../../features/visits/screens/todays_visits_screen.dart';

/// Named routes for FieldTrack.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String todaysVisits = '/todays-visits';
  static const String logVisit = '/log-visit';

  static List<GetPage<dynamic>> get pages => [
    GetPage<void>(name: splash, page: () => const SplashScreen()),
    GetPage<void>(
      name: todaysVisits,
      page: () => const TodaysVisitsScreen(),
      transition: Transition.fadeIn,
    ),
    GetPage<void>(
      name: logVisit,
      page: () => const LogVisitScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut<LogVisitController>(
          () => LogVisitController(
            visitRepository: Get.find(),
            photoStorageService: Get.find(),
            visitsController: Get.find(),
          ),
        );
      }),
      transition: Transition.cupertino,
    ),
  ];
}
