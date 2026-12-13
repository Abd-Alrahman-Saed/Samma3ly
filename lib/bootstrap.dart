import 'core/services/notification_service.dart';
import 'data/remote/supabase_client_factory.dart';

Future<void> bootstrap() async {
  // Initialize pre-app services cleanly; offline mode never fails if cloud is unconfigured.
  await NotificationService.instance.init();
  await SupabaseClientFactory.tryInitialize();
}
