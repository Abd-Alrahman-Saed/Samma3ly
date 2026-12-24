// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timestamp_note.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TimestampNote _$TimestampNoteFromJson(Map<String, dynamic> json) =>
    _TimestampNote(
      id: json['id'] as String,
      evaluationId: json['evaluationId'] as String,
      timestampMs: (json['timestampMs'] as num?)?.toInt(),
      surahId: (json['surahId'] as num?)?.toInt(),
      ayahNumber: (json['ayahNumber'] as num?)?.toInt(),
      category: json['category'] as String? ?? 'عام',
      noteText: json['noteText'] as String,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$TimestampNoteToJson(_TimestampNote instance) =>
    <String, dynamic>{
      'id': instance.id,
      'evaluationId': instance.evaluationId,
      'timestampMs': instance.timestampMs,
      'surahId': instance.surahId,
      'ayahNumber': instance.ayahNumber,
      'category': instance.category,
      'noteText': instance.noteText,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
