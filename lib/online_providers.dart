import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/audio/just_audio_player_gateway.dart';
import 'data/audio/lru_audio_cache_repository_impl.dart';
import 'data/audio/record_audio_recorder_gateway.dart';
import 'data/local/database/daos/audio_cache_dao.dart';
import 'data/local/database/daos/quran_reference_dao.dart';
import 'data/local/database/daos/recitation_draft_dao.dart';
import 'data/remote/fcm_push_adapter.dart';
import 'data/remote/google_oauth_adapter.dart';
import 'data/remote/resumable_audio_uploader.dart';
import 'data/remote/supabase_assignment_repo.dart';
import 'data/remote/supabase_badges_repo.dart';
import 'data/remote/supabase_cloud_auth_repo.dart';
import 'data/remote/supabase_evaluation_repo.dart';
import 'data/remote/supabase_leaderboard_repo.dart';
import 'data/remote/supabase_notification_repo.dart';
import 'data/remote/supabase_realtime_manager.dart';
import 'data/remote/supabase_relationship_repo.dart';
import 'data/remote/supabase_submission_repo.dart';
import 'data/repositories/online/local_recitation_draft_repo.dart';
import 'domain/repositories/online/assignment_repository.dart';
import 'domain/repositories/online/badges_repository.dart';
import 'domain/repositories/online/audio_cache_repository.dart';
import 'domain/repositories/online/audio_player_gateway.dart';
import 'domain/repositories/online/audio_recorder_gateway.dart';
import 'domain/repositories/online/cloud_auth_repository.dart';
import 'domain/repositories/online/evaluation_repository.dart';
import 'domain/repositories/online/leaderboard_repository.dart';
import 'domain/repositories/online/online_notification_repository.dart';
import 'domain/repositories/online/recitation_draft_repository.dart';
import 'domain/repositories/online/relationship_repository.dart';
import 'domain/repositories/online/submission_repository.dart';
import 'domain/services/online/feedback_audio_upload_service.dart';
import 'domain/services/online/memorized_juz_sync_service.dart';
import 'domain/services/online/online_session_sync_service.dart';
import 'domain/services/online/quran_portion_resolver.dart';
import 'domain/services/online/submission_upload_orchestrator.dart';
import 'features/online/auth/data/cached_online_session_store.dart';
import 'features/online/auth/providers/online_auth_provider.dart';
import 'features/online/dashboard/data/home_snapshot_cache.dart';
import 'features/online/evaluation/data/live_evaluation_draft_store.dart';
import 'providers.dart';

export 'features/online/auth/providers/app_mode_provider.dart';
export 'features/online/auth/providers/online_auth_provider.dart';

// Online Local DAOs
final quranReferenceDaoProvider = Provider<QuranReferenceDao>(
  (ref) => QuranReferenceDao(ref.watch(appDatabaseProvider)),
);

final recitationDraftDaoProvider = Provider<RecitationDraftDao>(
  (ref) => RecitationDraftDao(ref.watch(appDatabaseProvider)),
);

final audioCacheDaoProvider = Provider<AudioCacheDao>(
  (ref) => AudioCacheDao(ref.watch(appDatabaseProvider)),
);

// Pure-Dart Domain Services
final quranPortionResolverProvider = Provider<QuranPortionResolver>(
  (ref) => const QuranPortionResolver(),
);

// Remote Gateways & Repositories
final googleOAuthGatewayProvider = Provider<GoogleOAuthGateway>(
  (ref) => GoogleOAuthAdapter(),
);

final supabaseRealtimeManagerProvider = Provider<SupabaseRealtimeManager>((ref) {
  final manager = SupabaseRealtimeManager()..attachLifecycleObserver();
  ref.onDispose(() {
    manager.dispose();
  });
  return manager;
});

final onlineNotificationRepositoryProvider =
    Provider<OnlineNotificationRepository>(
  (ref) => SupabaseNotificationRepo(
    realtimeManager: ref.watch(supabaseRealtimeManagerProvider),
  ),
);

final fcmPushAdapterProvider = Provider<FcmPushAdapter>((ref) {
  final adapter = FcmPushAdapter(
    notificationRepo: ref.watch(onlineNotificationRepositoryProvider),
  );
  ref.onDispose(() {
    adapter.dispose();
  });
  return adapter;
});

final cachedOnlineSessionStoreProvider = Provider<CachedOnlineSessionStore>(
  (ref) => const CachedOnlineSessionStore(),
);

final homeSnapshotCacheProvider = Provider<HomeSnapshotCache>(
  (ref) => const HomeSnapshotCache(),
);

final liveEvaluationDraftStoreProvider = Provider<LiveEvaluationDraftStore>(
  (ref) => const LiveEvaluationDraftStore(),
);

final cloudAuthRepositoryProvider = Provider<CloudAuthRepository>(
  (ref) => SupabaseCloudAuthRepo(
    googleOAuth: ref.watch(googleOAuthGatewayProvider),
    userDao: ref.watch(userDaoProvider),
    studentDao: ref.watch(studentDaoProvider),
    draftDao: ref.watch(recitationDraftDaoProvider),
    audioCacheDao: ref.watch(audioCacheDaoProvider),
    onBeforeSignOut: () async {
      await ref.read(fcmPushAdapterProvider).unregisterCurrentToken();
      await ref.read(supabaseRealtimeManagerProvider).syncUser(null);
    },
  ),
);

final relationshipRepositoryProvider = Provider<RelationshipRepository>(
  (ref) => SupabaseRelationshipRepo(studentDao: ref.watch(studentDaoProvider)),
);

final assignmentRepositoryProvider = Provider<AssignmentRepository>(
  (ref) => SupabaseAssignmentRepo(),
);

final submissionRepositoryProvider = Provider<SubmissionRepository>(
  (ref) => SupabaseSubmissionRepo(),
);

final evaluationRepositoryProvider = Provider<EvaluationRepository>(
  (ref) => SupabaseEvaluationRepo(),
);

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => SupabaseLeaderboardRepo(),
);

final badgesRepositoryProvider = Provider<BadgesRepository>(
  (ref) => SupabaseBadgesRepo(),
);

final memorizedJuzSyncServiceProvider = Provider<MemorizedJuzSyncService>(
  (ref) => MemorizedJuzSyncService(
    studentDao: ref.watch(studentDaoProvider),
    juzQuarterProgressService: ref.watch(juzQuarterProgressServiceProvider),
    leaderboardRepo: ref.watch(leaderboardRepositoryProvider),
    isTeacherAuthenticated: () {
      final profile = ref.read(onlineProfileProvider);
      return profile != null && profile.isTeacher;
    },
  ),
);

final onlineSessionSyncServiceProvider = Provider<OnlineSessionSyncService>(
  (ref) => OnlineSessionSyncService(
    db: ref.watch(appDatabaseProvider),
    studentDao: ref.watch(studentDaoProvider),
    sessionDao: ref.watch(sessionDaoProvider),
    progressService: ref.watch(progressServiceProvider),
    portionResolver: ref.watch(quranPortionResolverProvider),
    memorizedJuzSyncService: ref.watch(memorizedJuzSyncServiceProvider),
  ),
);

final localRecitationDraftRepoProvider = Provider<LocalRecitationDraftRepo>(
  (ref) => LocalRecitationDraftRepo(ref.watch(recitationDraftDaoProvider)),
);

final recitationDraftRepositoryProvider = Provider<RecitationDraftRepository>(
  (ref) => ref.watch(localRecitationDraftRepoProvider),
);

final audioRecorderGatewayProvider = Provider<AudioRecorderGateway>((ref) {
  final gw = RecordAudioRecorderGateway();
  ref.onDispose(gw.dispose);
  return gw;
});

final audioPlayerGatewayProvider = Provider<AudioPlayerGateway>((ref) {
  final gw = JustAudioPlayerGateway();
  ref.onDispose(gw.dispose);
  return gw;
});

final audioCacheRepositoryProvider = Provider<AudioCacheRepository>(
  (ref) => LruAudioCacheRepositoryImpl(
    audioCacheDao: ref.watch(audioCacheDaoProvider),
    fetchSignedUrl: (cacheKey) {
      final evalId =
          FeedbackAudioUploadService.evaluationIdFromCacheKey(cacheKey);
      if (evalId != null) {
        return ref
            .read(evaluationRepositoryProvider)
            .getFeedbackAudioUrl(evalId);
      }
      return ref.read(submissionRepositoryProvider).getSignedAudioUrl(cacheKey);
    },
  ),
);

final feedbackAudioUploadServiceProvider = Provider<FeedbackAudioUploadService>(
  (ref) => FeedbackAudioUploadService(
    evaluationRepo: ref.watch(evaluationRepositoryProvider),
    uploader: ref.watch(audioTransferGatewayProvider),
  ),
);

final audioTransferGatewayProvider = Provider<AudioTransferGateway>(
  (ref) => ResumableAudioUploader(),
);

final submissionUploadOrchestratorProvider =
    Provider<SubmissionUploadOrchestrator>((ref) {
  final draftRepo = ref.watch(localRecitationDraftRepoProvider);
  return SubmissionUploadOrchestrator(
    submissionRepo: ref.watch(submissionRepositoryProvider),
    draftRepo: draftRepo,
    uploader: ref.watch(audioTransferGatewayProvider),
    audioCacheRepo: ref.watch(audioCacheRepositoryProvider),
    getTusUrl: (owner, id) => draftRepo.getTusUploadUrl(
      ownerCloudUserId: owner,
      clientSubmissionId: id,
    ),
    saveTusUrl: (owner, id, url) => draftRepo.saveTusUploadUrl(
      ownerCloudUserId: owner,
      clientSubmissionId: id,
      tusUploadUrl: url,
    ),
  );
});
