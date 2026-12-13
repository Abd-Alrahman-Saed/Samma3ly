import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/online_status_banner.dart';
import '../../../domain/entities/online/quota_status.dart';
import '../../../domain/services/online/audio_retention_formatter.dart';
import '../../../online_providers.dart';

/// Operator-only cloud health dashboard (`FR-064`, `T-031`, `THREAT-009`).
///
/// Strictly gated to `profile.isOperator == true` on both client UI and
/// backend `rpc_get_operator_health()`. Never exposes user PII.
class OperatorHealthScreen extends ConsumerStatefulWidget {
  const OperatorHealthScreen({super.key});

  @override
  ConsumerState<OperatorHealthScreen> createState() =>
      _OperatorHealthScreenState();
}

class _OperatorHealthScreenState extends ConsumerState<OperatorHealthScreen> {
  OperatorHealth? _health;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final profile = ref.read(onlineProfileProvider);
    if (profile == null || !profile.isOperator) return;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final health =
          await ref.read(onlineNotificationRepositoryProvider).getOperatorHealth();
      if (!mounted) return;
      setState(() {
        _health = health;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(onlineProfileProvider);

    if (profile == null || !profile.isOperator) {
      return Scaffold(
        backgroundColor: AppColors.appBackground,
        appBar: AppBar(title: const Text('صحة النظام السحابي')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 48, color: AppColors.error),
                SizedBox(height: 12),
                Text(
                  'هذه الصفحة مخصصة لمشغّل النظام فقط (غير مصرح بالوصول).',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('صحة النظام السحابي'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          OnlineStatusBanner(
            circuitBreakerState: _health?.circuitBreakerState,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _health == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _health == null) {
      final msg = _error is AppError
          ? (_error as AppError).message
          : 'تعذر تحميل مؤشرات النظام السحابي حالياً.';
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          const Icon(Icons.error_outline, size: 44, color: AppColors.error),
          const SizedBox(height: 12),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: _load,
              child: const Text('إعادة المحاولة'),
            ),
          ),
        ],
      );
    }

    final h = _health;
    if (h == null) return const SizedBox.shrink();

    final storageMb = (h.totalStorageBytes / (1024 * 1024)).toStringAsFixed(2);
    final pctLabel = '${h.storagePct.toStringAsFixed(1)}%';
    final cbText = AudioRetentionFormatter.formatCircuitBreakerBanner(
      h.circuitBreakerState,
    );
    final sweepLabel = h.lastSweepAt != null
        ? _formatDateTime(h.lastSweepAt!)
        : 'لم يُنفَّذ بعد';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        _MetricCard(
          icon: Icons.storage_rounded,
          title: 'استهلاك التخزين الصوتي',
          value: '$storageMb MB ($pctLabel من 1 GB)',
          subtitle: cbText,
          accent: switch (h.circuitBreakerState) {
            CircuitBreakerState.normal => AppColors.primary,
            CircuitBreakerState.warning => const Color(0xFFB26A00),
            CircuitBreakerState.paused => AppColors.error,
          },
        ),
        const SizedBox(height: 10),
        _MetricCard(
          icon: Icons.pending_actions_rounded,
          title: 'التسميعات المعلقة بانتظار التقييم',
          value: '${h.pendingSubmissions}',
          subtitle: 'إجمالي التسميعات بحالة مرسلة أو قيد التقييم (بدون بيانات شخصية)',
          accent: AppColors.primary,
        ),
        const SizedBox(height: 10),
        _MetricCard(
          icon: Icons.cleaning_services_outlined,
          title: 'آخر تشغيل لمهمة التنظيف اليومية',
          value: sweepLabel,
          subtitle: 'وظيفة retention-sweep لتنظيف الملفات المنتهية وإرسال التذكيرات',
          accent: AppColors.primary,
        ),
      ],
    );
  }

  static String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d  $hh:$mm';
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
