// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quran_portion.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuranSegment _$QuranSegmentFromJson(Map<String, dynamic> json) =>
    _QuranSegment(
      segmentOrder: (json['segmentOrder'] as num).toInt(),
      surahId: (json['surahId'] as num).toInt(),
      fromAyah: (json['fromAyah'] as num).toInt(),
      toAyah: (json['toAyah'] as num).toInt(),
      isFullSurah: json['isFullSurah'] as bool? ?? false,
    );

Map<String, dynamic> _$QuranSegmentToJson(_QuranSegment instance) =>
    <String, dynamic>{
      'segmentOrder': instance.segmentOrder,
      'surahId': instance.surahId,
      'fromAyah': instance.fromAyah,
      'toAyah': instance.toAyah,
      'isFullSurah': instance.isFullSurah,
    };

_QuranPortion _$QuranPortionFromJson(Map<String, dynamic> json) =>
    _QuranPortion(
      recitationType:
          $enumDecode(_$RecitationTypeEnumMap, json['recitationType']),
      selectionMode: $enumDecode(_$SelectionModeEnumMap, json['selectionMode']),
      segments: (json['segments'] as List<dynamic>)
          .map((e) => QuranSegment.fromJson(e as Map<String, dynamic>))
          .toList(),
      portionLabelAr: json['portionLabelAr'] as String,
      fromPage: (json['fromPage'] as num?)?.toInt(),
      toPage: (json['toPage'] as num?)?.toInt(),
      juzNumber: (json['juzNumber'] as num?)?.toInt(),
      fromQuarter: (json['fromQuarter'] as num?)?.toInt(),
      toQuarter: (json['toQuarter'] as num?)?.toInt(),
    );

Map<String, dynamic> _$QuranPortionToJson(_QuranPortion instance) =>
    <String, dynamic>{
      'recitationType': _$RecitationTypeEnumMap[instance.recitationType]!,
      'selectionMode': _$SelectionModeEnumMap[instance.selectionMode]!,
      'segments': instance.segments,
      'portionLabelAr': instance.portionLabelAr,
      'fromPage': instance.fromPage,
      'toPage': instance.toPage,
      'juzNumber': instance.juzNumber,
      'fromQuarter': instance.fromQuarter,
      'toQuarter': instance.toQuarter,
    };

const _$RecitationTypeEnumMap = {
  RecitationType.newMemorization: 'new_memorization',
  RecitationType.revision: 'revision',
};

const _$SelectionModeEnumMap = {
  SelectionMode.surahAyah: 'surah_ayah',
  SelectionMode.fullSurah: 'full_surah',
  SelectionMode.pageRange: 'page_range',
  SelectionMode.juzQuarter: 'juz_quarter',
};

_QuarterIntersection _$QuarterIntersectionFromJson(Map<String, dynamic> json) =>
    _QuarterIntersection(
      globalQuarter: (json['globalQuarter'] as num).toInt(),
      juzNumber: (json['juzNumber'] as num).toInt(),
      quarterIndex: (json['quarterIndex'] as num).toInt(),
      coveredAyahs: (json['coveredAyahs'] as num).toInt(),
      totalQuarterAyahs: (json['totalQuarterAyahs'] as num).toInt(),
    );

Map<String, dynamic> _$QuarterIntersectionToJson(
        _QuarterIntersection instance) =>
    <String, dynamic>{
      'globalQuarter': instance.globalQuarter,
      'juzNumber': instance.juzNumber,
      'quarterIndex': instance.quarterIndex,
      'coveredAyahs': instance.coveredAyahs,
      'totalQuarterAyahs': instance.totalQuarterAyahs,
    };
