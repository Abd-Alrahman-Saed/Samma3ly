import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/online_status_banner.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../domain/services/online/audio_retention_formatter.dart';
import '../../../../online_providers.dart';
import '../../notifications/providers/notifications_provider.dart';

class TeacherInboxScreen extends ConsumerStatefulWidget {
  const TeacherInboxScreen({super.key});

  @override
  ConsumerState<TeacherInboxScreen> createState() => _TeacherInboxScreenState();
}

class _TeacherInboxScreenState extends ConsumerState<TeacherInboxScreen> {
  static const _pageSize = 20;

  SubmissionStatus _statusFilter = SubmissionStatus.submitted;
  RecitationType? _typeFilter;
  List<RecitationSubmission> _items = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _errorAr;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _errorAr = null;
    });
    try {
      final page = await ref.read(submissionRepositoryProvider).listTeacherInbox(
            status: _statusFilter,
            recitationType: _typeFilter,
            offset: 0,
            limit: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _items = page;
        _hasMore = page.length >= _pageSize;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorAr = e is AppError
            ? e.message
            : 'تعذر تحميل صندوق التسميع. تحقق من الاتصال وحاول مجدداً.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(submissionRepositoryProvider).listTeacherInbox(
            status: _statusFilter,
            recitationType: _typeFilter,
            offset: _items.length,
            limit: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...page];
        _hasMore = page.length >= _pageSize;
      });
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر تحميل المزيد.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openSubmission(RecitationSubmission sub) async {
    if (sub.status == SubmissionStatus.submitted) {
      try {
        await ref.read(evaluationRepositoryProvider).startSubmissionReview(sub.id);
      } catch (e) {
        if (mounted) {
          AppSnackbar.error(
            context,
            e is AppError ? e.message : 'تعذر فتح التسميع للمراجعة.',
          );
        }
        return;
      }
    }
    if (!mounted) return;
    await context.push('/online/teacher/submissions/${sub.id}');
    if (mounted) _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(teacherInboxRefreshTickProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _loadInitial();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('صندوق التسميع'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: OutlinedButton.icon(
              onPressed: () => context.push('/online/teacher/live-evaluation'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.phone_in_talk_rounded, size: 15),
              label: const Text(
                'تقييم لايف',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const OnlineStatusBanner(),
          // Single-row 3-tab segmented status bar (zero awkward wrapping)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  for (final st in [
                    SubmissionStatus.submitted,
                    SubmissionStatus.inReview,
                    SubmissionStatus.evaluated,
                  ])
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: _statusFilter == st,
                        label: st.arabicLabel,
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              if (_statusFilter == st) return;
                              setState(() => _statusFilter = st);
                              _loadInitial();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                vertical: 9,
                                horizontal: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _statusFilter == st
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: ExcludeSemantics(
                                child: Text(
                                  st.arabicLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _statusFilter == st
                                        ? AppColors.onPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Single-row type filter pills
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Row(
              children: [
                _TypeFilterPill(
                  label: 'الكل',
                  selected: _typeFilter == null,
                  onTap: () {
                    setState(() => _typeFilter = null);
                    _loadInitial();
                  },
                ),
                const SizedBox(width: 8),
                for (final t in RecitationType.values) ...[
                  _TypeFilterPill(
                    label: t.arabicLabel,
                    selected: _typeFilter == t,
                    onTap: () {
                      setState(() => _typeFilter = t);
                      _loadInitial();
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _errorAr != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 42,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _errorAr!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadInitial,
                                child: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border:
                                      Border.all(color: AppColors.cardBorder),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 54,
                                      height: 54,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primarySoft,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.mark_email_read_outlined,
                                        size: 28,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'لا توجد تسميعات في هذا القسم',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'عندما يرسل طلابك تسميعات جديدة ستظهر هنا مباشرة للتقييم.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadInitial,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _items.length + (_hasMore ? 1 : 0),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                if (i == _items.length) {
                                  return OutlinedButton(
                                    onPressed: _loadingMore ? null : _loadMore,
                                    child: _loadingMore
                                        ? const SizedBox(
                                            height: 16,
                                            width: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text('تحميل المزيد'),
                                  );
                                }
                                final sub = _items[i];
                                final studentName =
                                    sub.studentDisplayName ?? 'طالب';
                                final initial = studentName.isNotEmpty
                                    ? studentName[0]
                                    : 'ط';
                                final isNewMem = sub.portion.recitationType ==
                                    RecitationType.newMemorization;
                                final durSec = sub.audioDurationSec ?? 0;
                                final durLabel =
                                    '${(durSec ~/ 60).toString().padLeft(2, '0')}:${(durSec % 60).toString().padLeft(2, '0')}';

                                return Card(
                                  margin: EdgeInsets.zero,
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => _openSubmission(sub),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 18,
                                                backgroundColor: isNewMem
                                                    ? AppColors.primarySoft
                                                    : AppColors.accentSoft,
                                                child: Text(
                                                  initial,
                                                  style: TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: isNewMem
                                                        ? AppColors.primary
                                                        : AppColors.accentText,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  studentName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: isNewMem
                                                      ? AppColors.primarySoft
                                                      : AppColors.accentSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          999),
                                                ),
                                                child: Text(
                                                  sub.portion.recitationType
                                                      .arabicLabel,
                                                  style: TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: isNewMem
                                                        ? AppColors.primary
                                                        : AppColors.accentText,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            sub.portion.portionLabelAr,
                                            style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Icon(
                                                sub.isLiveCall
                                                    ? Icons
                                                        .phone_in_talk_rounded
                                                    : Icons.graphic_eq_rounded,
                                                size: 16,
                                                color: AppColors.primary,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  sub.isLiveCall
                                                      ? 'مكالمة / لايف'
                                                      : '$durLabel • ${AudioRetentionFormatter.formatExpiryCountdown(audioStatus: sub.audioStatus, audioExpiresAt: sub.audioExpiresAt)}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 11.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: sub.status ==
                                                          SubmissionStatus
                                                              .evaluated
                                                      ? AppColors.primarySoft
                                                      : AppColors.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  sub.publishedOutcome ??
                                                      (sub.status ==
                                                              SubmissionStatus
                                                                  .evaluated
                                                          ? 'عرض التقييم'
                                                          : 'ابدأ التقييم'),
                                                  style: TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: sub.status ==
                                                            SubmissionStatus
                                                                .evaluated
                                                        ? AppColors.primary
                                                        : AppColors.onPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _TypeFilterPill extends StatelessWidget {
  const _TypeFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.white,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.inputBorder,
              ),
            ),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
