import 'package:get/get.dart';

import '../data/local/models/profile_photo_store.dart';
import '../data/remote/persona_remote.dart';
import '../data/remote/photo_remote.dart';
import '../data/remote/session_storage.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/client_repository.dart';
import '../data/repositories/feedback_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/work_session_repository.dart';
import '../features/auth/auth_controller.dart';
import '../features/cafes/cafe_controller.dart';
import '../features/cafes/location_service.dart';
import '../features/cafes/nearby_places_service.dart';
import '../features/challenges/challenges_picker.dart';
import '../features/earnings/earnings_controller.dart';
import '../features/feedback/feedback_controller.dart';
import '../features/profile/alarm_sound_controller.dart';
import '../features/profile/profile_controller.dart';
import '../features/profile/profile_photo_controller.dart';
import '../features/session/session_controller.dart';
import '../features/sync/sync_controller.dart';
import '../features/sync/sync_service.dart';
import '../features/tasks/task_controller.dart';
import 'currency/currency_controller.dart';
import 'currency/currency_service.dart';
import 'navigation/main_shell.dart';
import 'notifications/alarm_sound.dart';
import 'notifications/notification_service.dart';

/// Registrasi seluruh dependency (Service, Repository, dan GetxController) aplikasi.
class AppBindings extends Bindings {
  @override
  void dependencies() {
    // Core services & local/remote stores
    Get.put<SessionStorage>(const SessionStorage(), permanent: true);
    Get.put<AlarmSoundStore>(const AlarmSoundStore(), permanent: true);
    Get.put<NotificationService>(NotificationService(), permanent: true);
    Get.put<CurrencyService>(CurrencyService(), permanent: true);
    Get.put<ProfilePhotoStore>(ProfilePhotoStore(), permanent: true);
    Get.put<PersonaRemote>(PersonaRemote(), permanent: true);
    Get.put<PhotoRemote>(PhotoRemote(), permanent: true);
    Get.put<LocationService>(LocationService(), permanent: true);
    Get.put<NearbyPlacesService>(NearbyPlacesService(), permanent: true);
    Get.put<ChallengePicker>(ChallengePicker(), permanent: true);
    Get.put<SyncService>(SyncService(), permanent: true);

    // Repositories
    Get.put<AuthRepository>(AuthRepository(), permanent: true);
    Get.put<ProfileRepository>(ProfileRepository(), permanent: true);
    Get.put<ClientRepository>(ClientRepository(), permanent: true);
    Get.put<TaskRepository>(TaskRepository(), permanent: true);
    Get.put<WorkSessionRepository>(WorkSessionRepository(), permanent: true);
    Get.put<FeedbackRepository>(FeedbackRepository(), permanent: true);

    // GetX Controllers
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<CurrencyController>(CurrencyController(), permanent: true);
    Get.put<ProfileController>(ProfileController(), permanent: true);
    Get.put<ProfilePhotoController>(ProfilePhotoController(), permanent: true);
    Get.put<ClientsController>(ClientsController(), permanent: true);
    Get.put<TasksController>(TasksController(), permanent: true);
    Get.put<AlarmSoundController>(AlarmSoundController(), permanent: true);
    Get.put<SyncController>(SyncController(), permanent: true);
    Get.put<SessionController>(SessionController(), permanent: true);
    Get.put<EarningsController>(EarningsController(), permanent: true);
    Get.put<FeedbackController>(FeedbackController(), permanent: true);
    Get.put<MainShellController>(MainShellController(), permanent: true);
    Get.lazyPut<CafeController>(() => CafeController(), fenix: true);
  }
}
