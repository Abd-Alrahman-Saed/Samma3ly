import 'data/remote/supabase_client_factory.dart';
import 'features/online/auth/data/cached_online_session_store.dart';
import 'features/online/auth/providers/app_mode_provider.dart';
import 'features/onboarding/data/tutorial_store.dart';

Future<void> bootstrap() async {
  // Run independent pre-app initializations in parallel; offline launch
  // preserves cached signed-in session and mode. Heavy notification/timezone
  // initialization is deferred post-first-frame in `QuranApp.initState()`.
  await Future.wait([
    SupabaseClientFactory.tryInitialize(),
    CachedOnlineSessionStore.preload(),
    AppModeNotifier.preload(),
  ]);
  await TutorialStore.preload(
    signedInProfile: CachedOnlineSessionStore.preloadedProfile,
  );
}
