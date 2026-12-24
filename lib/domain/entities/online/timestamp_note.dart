import 'package:freezed_annotation/freezed_annotation.dart';

part 'timestamp_note.freezed.dart';
part 'timestamp_note.g.dart';

@freezed
abstract class TimestampNote with _$TimestampNote {
  const factory TimestampNote({
    required String id,
    required String evaluationId,
    int? timestampMs,
    int? surahId,
    int? ayahNumber,
    @Default('عام') String category,
    required String noteText,
    DateTime? createdAt,
  }) = _TimestampNote;

  const TimestampNote._();

  bool get hasTimestamp => timestampMs != null;

  Duration? get position =>
      timestampMs == null ? null : Duration(milliseconds: timestampMs!);

  factory TimestampNote.fromJson(Map<String, dynamic> json) =>
      _$TimestampNoteFromJson(json);
}
