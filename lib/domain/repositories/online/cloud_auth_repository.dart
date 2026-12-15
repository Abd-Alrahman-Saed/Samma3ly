import '../../entities/online/online_profile.dart';

abstract interface class CloudAuthRepository {
  bool get isConfigured;
  String? get currentUserId;
  Stream<String?> watchAuthUserId();

  Future<OnlineProfile> signInWithGoogle();
  Future<OnlineProfile?> fetchCurrentProfile();
  Future<OnlineProfile> completeOnboarding({
    required String displayName,
    required bool isTeacher,
    required bool isStudent,
    required bool isMinorSelfDeclared,
    required bool guardianConsentConfirmed,
  });
  Future<OnlineProfile> updateProfile({
    String? displayName,
    String? phone,
    bool? isTeacher,
    bool? isStudent,
  });
  Future<void> signOut();
  Future<void> deleteCloudAccount();
}
