import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/local/database/daos/audio_cache_dao.dart';
import 'data/local/database/daos/quran_reference_dao.dart';
import 'data/local/database/daos/recitation_draft_dao.dart';
import 'data/remote/google_oauth_adapter.dart';
import 'data/remote/supabase_assignment_repo.dart';
import 'data/remote/supabase_cloud_auth_repo.dart';
import 'data/remote/supabase_relationship_repo.dart';
import 'domain/repositories/online/assignment_repository.dart';
import 'domain/repositories/online/cloud_auth_repository.dart';
import 'domain/repositories/online/relationship_repository.dart';
import 'domain/services/online/quran_portion_resolver.dart';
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

final cloudAuthRepositoryProvider = Provider<CloudAuthRepository>(
  (ref) => SupabaseCloudAuthRepo(
    googleOAuth: ref.watch(googleOAuthGatewayProvider),
    userDao: ref.watch(userDaoProvider),
    studentDao: ref.watch(studentDaoProvider),
    draftDao: ref.watch(recitationDraftDaoProvider),
    audioCacheDao: ref.watch(audioCacheDaoProvider),
  ),
);

final relationshipRepositoryProvider = Provider<RelationshipRepository>(
  (ref) => SupabaseRelationshipRepo(studentDao: ref.watch(studentDaoProvider)),
);

final assignmentRepositoryProvider = Provider<AssignmentRepository>(
  (ref) => SupabaseAssignmentRepo(),
);
