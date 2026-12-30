import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/services/online/audio_retention_formatter.dart';
import 'package:quran_mobile/domain/services/online/quran_portion_resolver.dart';

void main() {
  const resolver = QuranPortionResolver();

  group('QuranPortionResolver', () {
    test('resolves surah_ayah mode with partial and full surah detection', () {
      final partial = resolver.resolveSurahAyah(
        recitationType: RecitationType.newMemorization,
        surahId: 2,
        fromAyah: 1,
        toAyah: 5,
        surahName: 'البقرة',
      );
      expect(partial.selectionMode, SelectionMode.surahAyah);
      expect(partial.segments, hasLength(1));
      expect(partial.segments.first.surahId, 2);
      expect(partial.segments.first.fromAyah, 1);
      expect(partial.segments.first.toAyah, 5);
      expect(partial.segments.first.isFullSurah, isFalse);
      expect(partial.portionLabelAr, 'البقرة (1–5)');
      expect(partial.totalAyahs, 5);

      final full = resolver.resolveSurahAyah(
        recitationType: RecitationType.revision,
        surahId: 1,
        fromAyah: 1,
        toAyah: 7,
        surahName: 'الفاتحة',
      );
      expect(full.segments.first.isFullSurah, isTrue);
      expect(full.portionLabelAr, 'الفاتحة (كاملة)');
    });

    test('resolves full_surah mode accurately', () {
      final portion = resolver.resolveFullSurah(
        recitationType: RecitationType.revision,
        surahId: 112,
        surahName: 'الإخلاص',
      );
      expect(portion.selectionMode, SelectionMode.fullSurah);
      expect(portion.segments, hasLength(1));
      expect(portion.segments.first.fromAyah, 1);
      expect(portion.segments.first.toAyah, 4);
      expect(portion.segments.first.isFullSurah, isTrue);
      expect(portion.portionLabelAr, 'الإخلاص (كاملة)');
    });

    test('defaults to canonical Arabic surah names when surahName is omitted',
        () {
      expect(
        resolver
            .resolveFullSurah(
              recitationType: RecitationType.newMemorization,
              surahId: 102,
            )
            .portionLabelAr,
        'سورة التكاثر (كاملة)',
      );
      expect(
        resolver
            .resolveSurahAyah(
              recitationType: RecitationType.revision,
              surahId: 74,
              fromAyah: 1,
              toAyah: 10,
            )
            .portionLabelAr,
        'سورة المدثر (1–10)',
      );
      expect(
        resolver
            .resolveFullSurah(
              recitationType: RecitationType.revision,
              surahId: 87,
            )
            .portionLabelAr,
        'سورة الأعلى (كاملة)',
      );
      expect(
        resolver
            .resolveFullSurah(
              recitationType: RecitationType.revision,
              surahId: 114,
            )
            .portionLabelAr,
        'سورة الناس (كاملة)',
      );
    });

    test('resolves multi-surah Page 604 into 3 canonical ordered segments', () {
      final portion = resolver.resolvePageRange(
        recitationType: RecitationType.revision,
        fromPage: 604,
        toPage: 604,
      );
      expect(portion.selectionMode, SelectionMode.pageRange);
      expect(portion.fromPage, 604);
      expect(portion.toPage, 604);
      expect(portion.portionLabelAr, 'صفحة 604');
      expect(portion.segments, hasLength(3));

      expect(portion.segments[0].segmentOrder, 1);
      expect(portion.segments[0].surahId, 112);
      expect(portion.segments[0].fromAyah, 1);
      expect(portion.segments[0].toAyah, 4);
      expect(portion.segments[0].isFullSurah, isTrue);

      expect(portion.segments[1].segmentOrder, 2);
      expect(portion.segments[1].surahId, 113);
      expect(portion.segments[1].fromAyah, 1);
      expect(portion.segments[1].toAyah, 5);
      expect(portion.segments[1].isFullSurah, isTrue);

      expect(portion.segments[2].segmentOrder, 3);
      expect(portion.segments[2].surahId, 114);
      expect(portion.segments[2].fromAyah, 1);
      expect(portion.segments[2].toAyah, 6);
      expect(portion.segments[2].isFullSurah, isTrue);
    });

    test('merges contiguous same-surah pages into a single segment', () {
      final portion = resolver.resolvePageRange(
        recitationType: RecitationType.newMemorization,
        fromPage: 2,
        toPage: 3,
      );
      expect(portion.segments, hasLength(1));
      expect(portion.segments.first.surahId, 2);
      expect(portion.segments.first.fromAyah, 1);
      expect(portion.segments.first.toAyah, 16);
      expect(portion.portionLabelAr, 'صفحات 2–3');
    });

    test('resolves juz_quarter range accurately', () {
      final q1 = resolver.resolveJuzQuarterRange(
        recitationType: RecitationType.newMemorization,
        juzNumber: 1,
        fromQuarter: 1,
        toQuarter: 1,
      );
      expect(q1.selectionMode, SelectionMode.juzQuarter);
      expect(q1.juzNumber, 1);
      expect(q1.fromQuarter, 1);
      expect(q1.toQuarter, 1);
      expect(q1.segments, hasLength(2));
      expect(q1.segments[0].surahId, 1);
      expect(q1.segments[0].isFullSurah, isTrue);
      expect(q1.segments[1].surahId, 2);
      expect(q1.segments[1].fromAyah, 1);
      expect(q1.segments[1].toAyah, 25);
      expect(q1.portionLabelAr, 'الجزء 1 — الربع 1');
    });

    test('rejects invalid surah, reverse ranges, out-of-bounds, and >20 segments', () {
      expect(
        () => resolver.resolveSurahAyah(
          recitationType: RecitationType.revision,
          surahId: 0,
          fromAyah: 1,
          toAyah: 1,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => resolver.resolveSurahAyah(
          recitationType: RecitationType.revision,
          surahId: 1,
          fromAyah: 5,
          toAyah: 2,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => resolver.resolveSurahAyah(
          recitationType: RecitationType.revision,
          surahId: 1,
          fromAyah: 1,
          toAyah: 8,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => resolver.resolvePageRange(
          recitationType: RecitationType.revision,
          fromPage: 10,
          toPage: 5,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => resolver.resolvePageRange(
          recitationType: RecitationType.revision,
          fromPage: 0,
          toPage: 605,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => resolver.resolveJuzQuarterRange(
          recitationType: RecitationType.revision,
          juzNumber: 31,
          fromQuarter: 1,
          toQuarter: 1,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => resolver.resolveJuzQuarterRange(
          recitationType: RecitationType.revision,
          juzNumber: 1,
          fromQuarter: 5,
          toQuarter: 2,
        ),
        throwsA(isA<ValidationError>()),
      );
      // Juz 30 has 37 surahs (> 20 segments limit).
      expect(
        () => resolver.resolveJuzQuarterRange(
          recitationType: RecitationType.revision,
          juzNumber: 30,
          fromQuarter: 1,
          toQuarter: 8,
        ),
        throwsA(isA<ValidationError>()),
      );
    });

    test('maps canonical segments to intersecting JuzQuarters for FR-053', () {
      final q1Portion = resolver.resolveJuzQuarterRange(
        recitationType: RecitationType.newMemorization,
        juzNumber: 1,
        fromQuarter: 1,
        toQuarter: 1,
      );
      final intersections =
          resolver.findIntersectingQuarters(q1Portion.segments);
      expect(intersections, hasLength(1));
      expect(intersections.first.globalQuarter, 1);
      expect(intersections.first.juzNumber, 1);
      expect(intersections.first.quarterIndex, 1);
      expect(intersections.first.isFullyCovered, isTrue);

      final partialFatiha = resolver.resolveFullSurah(
        recitationType: RecitationType.newMemorization,
        surahId: 1,
      );
      final partialHits =
          resolver.findIntersectingQuarters(partialFatiha.segments);
      expect(partialHits, hasLength(1));
      expect(partialHits.first.globalQuarter, 1);
      expect(partialHits.first.coveredAyahs, 7);
      expect(partialHits.first.isFullyCovered, isFalse);
    });
  });

  group('AudioRetentionFormatter', () {
    final now = DateTime.utc(2026, 12, 13, 12, 0);

    test('formats Arabic countdowns and expired/deleted states', () {
      expect(
        AudioRetentionFormatter.formatExpiryCountdown(
          audioStatus: AudioStatus.deleted,
          audioExpiresAt: now.add(const Duration(days: 5)),
          now: now,
        ),
        'تم حذف التسجيل الصوتي',
      );
      expect(
        AudioRetentionFormatter.formatExpiryCountdown(
          audioStatus: AudioStatus.expired,
          audioExpiresAt: now.subtract(const Duration(days: 1)),
          now: now,
        ),
        contains('انتهت صلاحية التسجيل الصوتي'),
      );
      expect(
        AudioRetentionFormatter.formatExpiryCountdown(
          audioStatus: AudioStatus.available,
          audioExpiresAt: now.add(const Duration(days: 14)),
          now: now,
        ),
        'متبقي 14 يوماً لحذف الصوت',
      );
      expect(
        AudioRetentionFormatter.formatExpiryCountdown(
          audioStatus: AudioStatus.available,
          audioExpiresAt: now.add(const Duration(days: 5)),
          now: now,
        ),
        'متبقي 5 أيام لحذف الصوت',
      );
      expect(
        AudioRetentionFormatter.formatExpiryCountdown(
          audioStatus: AudioStatus.available,
          audioExpiresAt: now.add(const Duration(hours: 6)),
          now: now,
        ),
        'متبقي 6 ساعات لحذف الصوت',
      );
      expect(
        AudioRetentionFormatter.formatQuotaError('QUOTA_DAILY'),
        'وصلت للحد اليومي للتسميعات (4 تسميعات يومياً).',
      );
      expect(
        AudioRetentionFormatter.formatQuotaError('QUOTA_MONTHLY'),
        'وصلت للحد الشهري للتسميعات (125 تسميعاً خلال 30 يوماً).',
      );
      expect(
        AudioRetentionFormatter.formatQuotaError('STORAGE_CIRCUIT_BREAKER'),
        contains('مسودة محلية'),
      );
      expect(
        AudioRetentionFormatter.formatCircuitBreakerBanner(
          CircuitBreakerState.paused,
        ),
        contains('90%'),
      );
    });

    test('QuotaStatus enforces 4/day and 125/30d boundaries without pending cap', () {
      const allowedFourthDaily = QuotaStatus(
        usedToday: 3,
        maxPerDay: 4,
        usedLast30Days: 0,
        maxPer30Days: 125,
        pendingCount: 0,
      );
      expect(allowedFourthDaily.canSubmit, isTrue);

      const rejectedFifthDaily = QuotaStatus(
        usedToday: 4,
        maxPerDay: 4,
        usedLast30Days: 4,
        maxPer30Days: 125,
        pendingCount: 0,
      );
      expect(rejectedFifthDaily.canSubmit, isFalse);

      const allowedFinalMonthly = QuotaStatus(
        usedToday: 0,
        maxPerDay: 4,
        usedLast30Days: 124,
        maxPer30Days: 125,
        pendingCount: 0,
      );
      expect(allowedFinalMonthly.canSubmit, isTrue);

      const rejectedOverMonthly = QuotaStatus(
        usedToday: 0,
        maxPerDay: 4,
        usedLast30Days: 125,
        maxPer30Days: 125,
        pendingCount: 0,
      );
      expect(rejectedOverMonthly.canSubmit, isFalse);

      const allowedWithFivePending = QuotaStatus(
        usedToday: 0,
        maxPerDay: 4,
        usedLast30Days: 5,
        maxPer30Days: 125,
        pendingCount: 5,
      );
      expect(allowedWithFivePending.canSubmit, isTrue);

      const allowedWithSixPending = QuotaStatus(
        usedToday: 1,
        maxPerDay: 4,
        usedLast30Days: 6,
        maxPer30Days: 125,
        pendingCount: 6,
      );
      expect(allowedWithSixPending.canSubmit, isTrue);

      const allowedWithManyPending = QuotaStatus(
        usedToday: 2,
        maxPerDay: 4,
        usedLast30Days: 10,
        maxPer30Days: 125,
        pendingCount: 10,
        maxPending: 5,
      );
      expect(allowedWithManyPending.canSubmit, isTrue);
    });
  });

  test('NFR-023: lib/domain/ has zero cloud or audio SDK imports', () {
    final domainDir = Directory('lib/domain');
    final forbidden = RegExp(
      r'''import\s+['"]package:(supabase_flutter|google_sign_in|firebase_|record|just_audio)''',
    );
    final violations = <String>[];
    for (final entity in domainDir.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        final content = entity.readAsStringSync();
        if (forbidden.hasMatch(content)) {
          violations.add(entity.path);
        }
      }
    }
    expect(violations, isEmpty, reason: 'Forbidden SDK imports in lib/domain');
  });
}
