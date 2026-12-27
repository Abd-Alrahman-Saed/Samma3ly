import 'core/services/notification_service.dart';
import 'data/remote/supabase_client_factory.dart';
import 'features/online/auth/data/cached_online_session_store.dart';
import 'features/onboarding/data/tutorial_store.dart';

Future<void> bootstrap() async {
  // Initialize pre-app services cleanly; offline launch preserves cached signed-in session.
  await NotificationService.instance.init();
  await SupabaseClientFactory.tryInitialize();
  await CachedOnlineSessionStore.preload();
  await TutorialStore.preload(
    signedInProfile: CachedOnlineSessionStore.preloadedProfile,
  );
}
