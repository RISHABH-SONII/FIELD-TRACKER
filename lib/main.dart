import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'core/services/connectivity_service.dart';
import 'core/services/photo_storage_service.dart';
import 'data/database/app_database.dart';
import 'features/sync/services/mock_visit_api.dart';
import 'features/sync/services/sync_service.dart';
import 'features/visits/controllers/visits_controller.dart';
import 'features/visits/repositories/visit_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeDependencies();
  runApp(const FieldTrackApp());
}

Future<void> _initializeDependencies() async {
  final appDatabase = AppDatabase();
  final visitRepository = SqliteVisitRepository(appDatabase);
  final connectivityService = DeviceConnectivityService();
  await connectivityService.initialize();

  final mockApi = MockVisitApi();
  final syncService = SyncService(
    visitRepository: visitRepository,
    connectivityService: connectivityService,
    mockApi: mockApi,
  );
  await syncService.initialize();

  final photoStorageService = PhotoStorageService();

  Get.put<AppDatabase>(appDatabase, permanent: true);
  Get.put<VisitRepository>(visitRepository, permanent: true);
  Get.put<ConnectivityService>(connectivityService, permanent: true);
  Get.put<MockVisitApi>(mockApi, permanent: true);
  Get.put<SyncService>(syncService, permanent: true);
  Get.put<PhotoStorageService>(photoStorageService, permanent: true);
  Get.put<VisitsController>(
    VisitsController(
      visitRepository: visitRepository,
      syncService: syncService,
      connectivityService: connectivityService,
      mockApi: mockApi,
    ),
    permanent: true,
  );
}
