abstract interface class AudioCacheRepository {
  Future<String?> getCachedPath({
    required String ownerCloudUserId,
    required String submissionId,
  });

  Future<String> getOrDownloadAudio({
    required String ownerCloudUserId,
    required String submissionId,
    String? activePlaybackSubmissionId,
    void Function(double progress)? onProgress,
  });

  Future<void> promoteLocalFile({
    required String ownerCloudUserId,
    required String submissionId,
    required String sourceFilePath,
    String? activePlaybackSubmissionId,
  });

  Future<void> removeEntry({
    required String ownerCloudUserId,
    required String submissionId,
  });

  Future<void> clearForOwner(String ownerCloudUserId);

  Future<int> totalBytesForOwner(String ownerCloudUserId);
}
