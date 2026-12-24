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

enum SubmissionMode {
  @JsonValue('audio_recording')
  audioRecording,
  @JsonValue('live_call')
  liveCall,
}

extension SubmissionModeX on SubmissionMode {
  String get dbValue => switch (this) {
        SubmissionMode.audioRecording => 'audio_recording',
        SubmissionMode.liveCall => 'live_call',
      };

  String get arabicLabel => switch (this) {
        SubmissionMode.audioRecording => 'تسجيل صوتي',
        SubmissionMode.liveCall => 'مكالمة / لايف',
      };
}

enum AudioStatus {
  @JsonValue('available')
  available,
  @JsonValue('expired')
  expired,
  @JsonValue('deleted')
  deleted,
  @JsonValue('none')
  none,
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
    @Default(SubmissionMode.audioRecording) SubmissionMode submissionMode,
    required QuranPortion portion,
    String? studentNotes,
    required SubmissionStatus status,
    String? audioStoragePath,
    int? audioSizeBytes,
    int? audioDurationSec,
    @Default('audio/mp4') String audioMimeType,
    required AudioStatus audioStatus,
    DateTime? audioExpiresAt,
    @Default(0) int reminderStage,
    required DateTime submittedAt,
    DateTime? reviewStartedAt,
    DateTime? evaluatedAt,
    DateTime? updatedAt,
    String? publishedOutcome,
  }) = _RecitationSubmission;

  const RecitationSubmission._();

  bool get isLiveCall => submissionMode == SubmissionMode.liveCall;
  bool get canWithdraw => !isLiveCall && status == SubmissionStatus.submitted;
  bool get isAudioAvailable => !isLiveCall && audioStatus == AudioStatus.available;
  bool get isPending =>
      status == SubmissionStatus.submitted ||
      status == SubmissionStatus.inReview;
  bool get canRetake =>
      status == SubmissionStatus.evaluated && publishedOutcome == 'يُعاد';

  factory RecitationSubmission.fromJson(Map<String, dynamic> json) =>
      _$RecitationSubmissionFromJson(json);
}
