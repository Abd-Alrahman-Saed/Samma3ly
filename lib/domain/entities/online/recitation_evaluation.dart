import 'package:freezed_annotation/freezed_annotation.dart';
import 'timestamp_note.dart';

part 'recitation_evaluation.freezed.dart';
part 'recitation_evaluation.g.dart';

enum EvaluationStatus {
  @JsonValue('draft')
  draft,
  @JsonValue('published')
  published,
}

enum FeedbackAudioStatus {
  @JsonValue('none')
  none,
  @JsonValue('available')
  available,
  @JsonValue('expired')
  expired,
  @JsonValue('deleted')
  deleted,
}

@freezed
abstract class RecitationEvaluation with _$RecitationEvaluation {
  const factory RecitationEvaluation({
    required String id,
    required String submissionId,
    required String teacherId,
    required String studentId,
    required EvaluationStatus status,
    String? recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    double? finalScore,
    String? generalNotes,
    @Default(0) int editVersion,
    DateTime? publishedAt,
    DateTime? editedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    @Default(<TimestampNote>[]) List<TimestampNote> timestampNotes,
    @Default(FeedbackAudioStatus.none) FeedbackAudioStatus feedbackAudioStatus,
    int? feedbackAudioDurationSec,
    int? feedbackAudioSizeBytes,
    DateTime? feedbackAudioExpiresAt,
  }) = _RecitationEvaluation;

  const RecitationEvaluation._();

  bool get isPublished => status == EvaluationStatus.published;
  bool get hasScores =>
      memorizationScore != null &&
      tajweedScore != null &&
      fluencyScore != null &&
      accuracyScore != null;
  bool get isPassed => recitationOutcome == 'اجتاز';
  bool get needsRepeat => recitationOutcome == 'يُعاد';

  bool get hasFeedbackAudio => feedbackAudioStatus != FeedbackAudioStatus.none;
  bool get isFeedbackAudioAvailable =>
      feedbackAudioStatus == FeedbackAudioStatus.available &&
      (feedbackAudioExpiresAt == null ||
          feedbackAudioExpiresAt!.isAfter(DateTime.now().toUtc()));
  bool get isFeedbackAudioExpired =>
      hasFeedbackAudio && !isFeedbackAudioAvailable;

  factory RecitationEvaluation.fromJson(Map<String, dynamic> json) =>
      _$RecitationEvaluationFromJson(json);
}
