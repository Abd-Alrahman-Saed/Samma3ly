import '../../../core/errors/app_error.dart';
import '../../../core/utils/quran_utils.dart';
import '../../../data/local/database/seeds/juz_quarter_seed.dart';
import '../../../data/local/database/seeds/mushaf_page_seed.dart';
import '../../entities/online/quran_portion.dart';

class QuranPortionResolver {
  const QuranPortionResolver({
    this.pageSegments = mushafPageSeed,
    this.quarterSegments = juzQuarterSeed,
  });

  static const int maxSegments = 20;
  static const int minPage = 1;
  static const int maxPage = 604;
  static const int minJuz = 1;
  static const int maxJuz = 30;
  static const int minQuarterInJuz = 1;
  static const int maxQuarterInJuz = 8;

  final List<MushafPageSegment> pageSegments;
  final List<JuzQuarterSegment> quarterSegments;

  QuranPortion resolveSurahAyah({
    required RecitationType recitationType,
    required int surahId,
    required int fromAyah,
    required int toAyah,
    String? surahName,
  }) {
    final maxAyah = _requireValidSurah(surahId);
    if (fromAyah < 1 || toAyah < 1 || fromAyah > maxAyah || toAyah > maxAyah) {
      throw AppError.validation(
        message: 'رقم الآية خارج نطاق السورة (1–$maxAyah).',
      );
    }
    if (fromAyah > toAyah) {
      throw const AppError.validation(
        message: 'يجب أن تكون آية البداية أقل من أو تساوي آية النهاية.',
      );
    }
    final isFull = fromAyah == 1 && toAyah == maxAyah;
    final name = _surahLabel(surahId, surahName);
    final label = isFull ? '$name (كاملة)' : '$name ($fromAyah–$toAyah)';
    return QuranPortion(
      recitationType: recitationType,
      selectionMode: SelectionMode.surahAyah,
      segments: [
        QuranSegment(
          segmentOrder: 1,
          surahId: surahId,
          fromAyah: fromAyah,
          toAyah: toAyah,
          isFullSurah: isFull,
        ),
      ],
      portionLabelAr: label,
    );
  }

  QuranPortion resolveFullSurah({
    required RecitationType recitationType,
    required int surahId,
    String? surahName,
  }) {
    final maxAyah = _requireValidSurah(surahId);
    final name = _surahLabel(surahId, surahName);
    return QuranPortion(
      recitationType: recitationType,
      selectionMode: SelectionMode.fullSurah,
      segments: [
        QuranSegment(
          segmentOrder: 1,
          surahId: surahId,
          fromAyah: 1,
          toAyah: maxAyah,
          isFullSurah: true,
        ),
      ],
      portionLabelAr: '$name (كاملة)',
    );
  }

  QuranPortion resolvePageRange({
    required RecitationType recitationType,
    required int fromPage,
    required int toPage,
  }) {
    if (fromPage < minPage ||
        fromPage > maxPage ||
        toPage < minPage ||
        toPage > maxPage) {
      throw const AppError.validation(
        message: 'رقم الصفحة يجب أن يكون بين 1 و 604.',
      );
    }
    if (fromPage > toPage) {
      throw const AppError.validation(
        message: 'يجب أن تكون صفحة البداية أقل من أو تساوي صفحة النهاية.',
      );
    }

    final raw = pageSegments
        .where((s) => s.$1 >= fromPage && s.$1 <= toPage)
        .toList()
      ..sort((a, b) {
        final byPage = a.$1.compareTo(b.$1);
        return byPage != 0 ? byPage : a.$2.compareTo(b.$2);
      });

    final merged = _mergeContiguous(
      raw.map((s) => (s.$3, s.$4, s.$5)),
    );
    _requireSegmentBounds(merged);

    final label = fromPage == toPage
        ? 'صفحة $fromPage'
        : 'صفحات $fromPage–$toPage';

    return QuranPortion(
      recitationType: recitationType,
      selectionMode: SelectionMode.pageRange,
      segments: merged,
      portionLabelAr: label,
      fromPage: fromPage,
      toPage: toPage,
    );
  }

  QuranPortion resolveJuzQuarterRange({
    required RecitationType recitationType,
    required int juzNumber,
    required int fromQuarter,
    required int toQuarter,
  }) {
    if (juzNumber < minJuz || juzNumber > maxJuz) {
      throw const AppError.validation(
        message: 'رقم الجزء يجب أن يكون بين 1 و 30.',
      );
    }
    if (fromQuarter < minQuarterInJuz ||
        fromQuarter > maxQuarterInJuz ||
        toQuarter < minQuarterInJuz ||
        toQuarter > maxQuarterInJuz) {
      throw const AppError.validation(
        message: 'رقم الربع يجب أن يكون بين 1 و 8.',
      );
    }
    if (fromQuarter > toQuarter) {
      throw const AppError.validation(
        message: 'يجب أن يكون ربع البداية أقل من أو يساوي ربع النهاية.',
      );
    }

    final startGlobal = (juzNumber - 1) * 8 + fromQuarter;
    final endGlobal = (juzNumber - 1) * 8 + toQuarter;

    final raw = quarterSegments
        .where((s) => s.$1 >= startGlobal && s.$1 <= endGlobal)
        .toList()
      ..sort((a, b) {
        final byQuarter = a.$1.compareTo(b.$1);
        return byQuarter != 0 ? byQuarter : a.$4.compareTo(b.$4);
      });

    final merged = _mergeContiguous(
      raw.map((s) => (s.$5, s.$6, s.$7)),
    );
    _requireSegmentBounds(merged);

    final label = (fromQuarter == 1 && toQuarter == 8)
        ? 'الجزء $juzNumber (كامل)'
        : fromQuarter == toQuarter
            ? 'الجزء $juzNumber — الربع $fromQuarter'
            : 'الجزء $juzNumber — الأرباع $fromQuarter–$toQuarter';

    return QuranPortion(
      recitationType: recitationType,
      selectionMode: SelectionMode.juzQuarter,
      segments: merged,
      portionLabelAr: label,
      juzNumber: juzNumber,
      fromQuarter: fromQuarter,
      toQuarter: toQuarter,
    );
  }

  /// Resolves which of the 240 canonical [JuzQuarters] intersect [segments].
  List<QuarterIntersection> findIntersectingQuarters(
    List<QuranSegment> segments,
  ) {
    if (segments.isEmpty) return const [];

    final byQuarter = <int, List<JuzQuarterSegment>>{};
    for (final q in quarterSegments) {
      byQuarter.putIfAbsent(q.$1, () => []).add(q);
    }

    final results = <QuarterIntersection>[];
    final sortedKeys = byQuarter.keys.toList()..sort();

    for (final globalQuarter in sortedKeys) {
      final qSegs = byQuarter[globalQuarter]!;
      var totalAyahs = 0;
      var coveredAyahs = 0;

      for (final qs in qSegs) {
        final qSurah = qs.$5;
        final qFrom = qs.$6;
        final qTo = qs.$7;
        totalAyahs += qTo - qFrom + 1;

        final intervals = <(int, int)>[];
        for (final seg in segments) {
          if (seg.surahId != qSurah) continue;
          final start = seg.fromAyah > qFrom ? seg.fromAyah : qFrom;
          final end = seg.toAyah < qTo ? seg.toAyah : qTo;
          if (start <= end) {
            intervals.add((start, end));
          }
        }
        coveredAyahs += _countUnionAyahs(intervals);
      }

      if (coveredAyahs > 0) {
        final first = qSegs.first;
        results.add(
          QuarterIntersection(
            globalQuarter: globalQuarter,
            juzNumber: first.$2,
            quarterIndex: first.$3,
            coveredAyahs: coveredAyahs,
            totalQuarterAyahs: totalAyahs,
          ),
        );
      }
    }

    return results;
  }

  int _requireValidSurah(int surahId) {
    final maxAyah = QuranUtils.getAyahCount(surahId);
    if (maxAyah <= 0) {
      throw const AppError.validation(
        message: 'رقم السورة غير صالح (1–114).',
      );
    }
    return maxAyah;
  }

  String _surahLabel(int surahId, String? surahName) {
    final trimmed = surahName?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return QuranUtils.getSurahLabel(surahId);
  }

  List<QuranSegment> _mergeContiguous(Iterable<(int, int, int)> raw) {
    final merged = <(int, int, int)>[];
    for (final item in raw) {
      if (merged.isNotEmpty) {
        final prev = merged.last;
        if (prev.$1 == item.$1 && item.$2 <= prev.$3 + 1) {
          final end = item.$3 > prev.$3 ? item.$3 : prev.$3;
          merged[merged.length - 1] = (prev.$1, prev.$2, end);
          continue;
        }
      }
      merged.add(item);
    }

    return [
      for (var i = 0; i < merged.length; i++)
        QuranSegment(
          segmentOrder: i + 1,
          surahId: merged[i].$1,
          fromAyah: merged[i].$2,
          toAyah: merged[i].$3,
          isFullSurah: merged[i].$2 == 1 &&
              merged[i].$3 == QuranUtils.getAyahCount(merged[i].$1),
        ),
    ];
  }

  void _requireSegmentBounds(List<QuranSegment> segments) {
    if (segments.isEmpty) {
      throw const AppError.validation(
        message: 'لم يتم العثور على آيات ضمن النطاق المحدد.',
      );
    }
    if (segments.length > maxSegments) {
      throw const AppError.validation(
        message: 'النطاق المحدد يتجاوز الحد الأقصى (20 مقطعاً). اختر نطاقاً أصغر.',
      );
    }
  }

  int _countUnionAyahs(List<(int, int)> intervals) {
    if (intervals.isEmpty) return 0;
    intervals.sort((a, b) => a.$1.compareTo(b.$1));
    var total = 0;
    var curStart = intervals.first.$1;
    var curEnd = intervals.first.$2;
    for (var i = 1; i < intervals.length; i++) {
      final next = intervals[i];
      if (next.$1 <= curEnd + 1) {
        if (next.$2 > curEnd) curEnd = next.$2;
      } else {
        total += curEnd - curStart + 1;
        curStart = next.$1;
        curEnd = next.$2;
      }
    }
    total += curEnd - curStart + 1;
    return total;
  }
}
