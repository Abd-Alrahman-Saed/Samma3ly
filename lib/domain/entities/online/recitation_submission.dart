import 'package:freezed_annotation/freezed_annotation.dart';
import 'quran_portion.dart';

part 'recitation_submission.freezed.dart';
part 'recitation_submission.g.dart';

enum SubmissionStatus {
  @JsonValue('submitted')
  submitted,
  @JsonValue('in_review')
  inReview,
  @JsonValue('evaluated')
  evaluated,
  @JsonValue('withdrawn')
  withdrawn,
  @JsonValue('cancelled')
  cancelled,
  @JsonValue('expired')
  expired,
}

extension SubmissionStatusX on SubmissionStatus {
  String get arabicLabel => switch (this) {
        SubmissionStatus.submitted => 'بانتظار التقييم',
        SubmissionStatus.inReview => 'قيد المراجعة',
        SubmissionStatus.evaluated => 'تم التقييم',
        SubmissionStatus.withdrawn => 'تم السحب',
        SubmissionStatus.cancelled => 'ملغي',
        SubmissionStatus.expired => 'منتهي الصلاحية',
      };
}

enum AudioStatus {
  @JsonValue('available')
  available,
  @JsonValue('expired')
  expired,
  @JsonValue('deleted')
  deleted,
}

@freezed
abstract class RecitationSubmission with _$RecitationSubmission {
  const factory RecitationSubmission({
    required String id,
    required String clientSubmissionId,
    required String linkId,
    required String teacherId,
    required String studentId,
    String? studentDisplayName,
    String? teacherDisplayName,
    String? assignmentId,
    String? parentSubmissionId,
    @Default(1) int attemptNumber,
    required QuranPortion portion,
    String? studentNotes,
    required SubmissionStatus status,
    required String audioStoragePath,
    required int audioSizeBytes,
    required int audioDurationSec,
    @Default('audio/mp4') String audioMimeType,
    required AudioStatus audioStatus,
    required DateTime audioExpiresAt,
    @Default(0) int reminderStage,
    required DateTime submittedAt,
    DateTime? reviewStartedAt,
    DateTime? evaluatedAt,
    DateTime? updatedAt,
    String? publishedOutcome,
  }) = _RecitationSubmission;

  const RecitationSubmission._();

  bool get canWithdraw => status == SubmissionStatus.submitted;
  bool get isAudioAvailable => audioStatus == AudioStatus.available;
  bool get isPending =>
      status == SubmissionStatus.submitted ||
      status == SubmissionStatus.inReview;
  bool get canRetake =>
      status == SubmissionStatus.evaluated && publishedOutcome == 'يُعاد';

  factory RecitationSubmission.fromJson(Map<String, dynamic> json) =>
      _$RecitationSubmissionFromJson(json);
}
