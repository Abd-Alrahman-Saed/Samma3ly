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
      appBar: AppBar(title: const Text('صندوق التسميع الأونلاين')),
      body: Column(
        children: [
          const OnlineStatusBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final st in [
                  SubmissionStatus.submitted,
                  SubmissionStatus.inReview,
                  SubmissionStatus.evaluated,
                ])
                  ChoiceChip(
                    label: Text(st.arabicLabel),
                    selected: _statusFilter == st,
                    onSelected: (_) {
                      setState(() => _statusFilter = st);
                      _loadInitial();
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('الكل'),
                  selected: _typeFilter == null,
                  onSelected: (_) {
                    setState(() => _typeFilter = null);
                    _loadInitial();
                  },
                ),
                for (final t in RecitationType.values)
                  ChoiceChip(
                    label: Text(t.arabicLabel),
                    selected: _typeFilter == t,
                    onSelected: (_) {
                      setState(() => _typeFilter = t);
                      _loadInitial();
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _errorAr != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_errorAr!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _loadInitial,
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      )
                    : _items.isEmpty
                        ? const Center(child: Text('لا توجد تسميعات في هذا القسم.'))
                        : RefreshIndicator(
                            onRefresh: _loadInitial,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _items.length + (_hasMore ? 1 : 0),
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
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
                                final countdown = AudioRetentionFormatter
                                    .formatExpiryCountdown(
                                  audioStatus: sub.audioStatus,
                                  audioExpiresAt: sub.audioExpiresAt,
                                );
                                return Card(
                                  child: ListTile(
                                    onTap: () => _openSubmission(sub),
                                    title: Text(
                                      '${sub.studentDisplayName ?? "طالب"} — ${sub.portion.portionLabelAr}',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${sub.portion.recitationType.arabicLabel} • المحاولة ${sub.attemptNumber} • ${sub.audioDurationSec} ث\n$countdown',
                                    ),
                                    isThreeLine: true,
                                    trailing: Chip(
                                      label: Text(
                                        sub.publishedOutcome ??
                                            sub.status.arabicLabel,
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
