import 'package:freezed_annotation/freezed_annotation.dart';

part 'quran_portion.freezed.dart';
part 'quran_portion.g.dart';

enum RecitationType {
  @JsonValue('new_memorization')
  newMemorization,
  @JsonValue('revision')
  revision,
}

extension RecitationTypeX on RecitationType {
  String get dbValue => switch (this) {
        RecitationType.newMemorization => 'new_memorization',
        RecitationType.revision => 'revision',
      };

  String get arabicLabel => switch (this) {
        RecitationType.newMemorization => 'حفظ جديد',
        RecitationType.revision => 'مراجعة',
      };
}

enum SelectionMode {
  @JsonValue('surah_ayah')
  surahAyah,
  @JsonValue('full_surah')
  fullSurah,
  @JsonValue('page_range')
  pageRange,
  @JsonValue('juz_quarter')
  juzQuarter,
}

extension SelectionModeX on SelectionMode {
  String get dbValue => switch (this) {
        SelectionMode.surahAyah => 'surah_ayah',
        SelectionMode.fullSurah => 'full_surah',
        SelectionMode.pageRange => 'page_range',
        SelectionMode.juzQuarter => 'juz_quarter',
      };

  String get arabicLabel => switch (this) {
        SelectionMode.surahAyah => 'سورة وآيات',
        SelectionMode.fullSurah => 'سورة كاملة',
        SelectionMode.pageRange => 'صفحات المصحف',
        SelectionMode.juzQuarter => 'جزء وأرباع',
      };
}

@freezed
abstract class QuranSegment with _$QuranSegment {
  const factory QuranSegment({
    required int segmentOrder,
    required int surahId,
    required int fromAyah,
    required int toAyah,
    @Default(false) bool isFullSurah,
  }) = _QuranSegment;

  const QuranSegment._();

  int get ayahCount => toAyah - fromAyah + 1;

  factory QuranSegment.fromJson(Map<String, dynamic> json) =>
      _$QuranSegmentFromJson(json);
}

@freezed
abstract class QuranPortion with _$QuranPortion {
  const factory QuranPortion({
    required RecitationType recitationType,
    required SelectionMode selectionMode,
    required List<QuranSegment> segments,
    required String portionLabelAr,
    int? fromPage,
    int? toPage,
    int? juzNumber,
    int? fromQuarter,
    int? toQuarter,
  }) = _QuranPortion;

  const QuranPortion._();

  int get totalAyahs => segments.fold(0, (sum, s) => sum + s.ayahCount);

  Map<String, dynamic> toSelectionMeta() => {
        if (fromPage != null) 'from_page': fromPage,
        if (toPage != null) 'to_page': toPage,
        if (juzNumber != null) 'juz_number': juzNumber,
        if (fromQuarter != null) 'from_quarter': fromQuarter,
        if (toQuarter != null) 'to_quarter': toQuarter,
        'portion_label_ar': portionLabelAr,
      };

  factory QuranPortion.fromJson(Map<String, dynamic> json) =>
      _$QuranPortionFromJson(json);
}

@freezed
abstract class QuarterIntersection with _$QuarterIntersection {
  const factory QuarterIntersection({
    required int globalQuarter,
    required int juzNumber,
    required int quarterIndex,
    required int coveredAyahs,
    required int totalQuarterAyahs,
  }) = _QuarterIntersection;

  const QuarterIntersection._();

  bool get isFullyCovered => coveredAyahs >= totalQuarterAyahs;

  factory QuarterIntersection.fromJson(Map<String, dynamic> json) =>
      _$QuarterIntersectionFromJson(json);
}
