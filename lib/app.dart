import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/online/notifications/providers/notifications_provider.dart';
import 'online_providers.dart';

/// القسم ح.8: الوضع الداكن أُزيل — التطبيق فاتح دائماً بغضّ النظر عن إعداد
/// النظام. `AppTheme.dark` بقي في الكود (استخدامه في اختبارات golden لا
/// يمسّ المستخدم)، لكن لا يُستدعى من هنا إطلاقاً.
class QuranApp extends ConsumerStatefulWidget {
  const QuranApp({super.key});

  @override
  ConsumerState<QuranApp> createState() => _QuranAppState();
}

class _QuranAppState extends ConsumerState<QuranApp> {
  bool _initialPushQueried = false;
  String? _pendingPushRoute;

  void _navigateToRoute(String route) {
    if (route.isEmpty || !mounted) return;
    final profile = ref.read(onlineProfileProvider);
    if (profile == null) {
      // Cold-start race guard (MAJOR-1): defer until onlineProfileProvider hydrates
      // and goRouterProvider rebuilds with authenticated routes.
      _pendingPushRoute = route;
      return;
    }
    _pendingPushRoute = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(goRouterProvider).push(route);
    });
  }

  void _flushPendingPushRoute() {
    final pending = _pendingPushRoute;
    if (pending == null || !mounted) return;
    if (ref.read(onlineProfileProvider) == null) return;
    _pendingPushRoute = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(goRouterProvider).push(pending);
    });
  }

  @override
  void initState() {
    super.initState();
    NotificationService.instance.setOnSelectPayload(_navigateToRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_initDeferredServices());
    });
  }

  Future<void> _initDeferredServices() async {
    if (!mounted) return;
    final fcm = ref.read(fcmPushAdapterProvider);
    fcm.setNavigationHandler(_navigateToRoute);

    // Initialize local notifications (including timezone DB) after first frame
    // so cold start paints immediately without blocking the splash screen.
    await Future.wait([
      NotificationService.instance.init(),
      fcm.tryInitialize(),
    ]);
    if (!mounted) return;

    final profile = ref.read(onlineProfileProvider);
    if (profile != null) {
      await Future.wait([
        ref.read(supabaseRealtimeManagerProvider).syncUser(profile.id),
        fcm.syncUser(profile.id),
      ]);
    }

    if (!_initialPushQueried && mounted) {
      _initialPushQueried = true;
      final initialRoute = await fcm.handleInitialMessage();
      if (initialRoute != null && ref.read(onlineProfileProvider) != null) {
        _flushPendingPushRoute();
      }
    }
  }

  @override
  void dispose() {
    NotificationService.instance.setOnSelectPayload(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    final profile = ref.watch(onlineProfileProvider);

    // Keep notificationsProvider mounted while signed in so Realtime events
    // invalidate inbox/assignments/submissions providers globally (T-029).
    if (profile != null) {
      ref.watch(notificationsProvider);
    }

    ref.listen(onlineProfileProvider, (previous, next) {
      final prevId = previous?.id;
      final nextId = next?.id;
      if (prevId != nextId) {
        unawaited(ref.read(supabaseRealtimeManagerProvider).syncUser(nextId));
        unawaited(ref.read(fcmPushAdapterProvider).syncUser(nextId));
      }
      if (next != null) {
        _flushPendingPushRoute();
      }
    });

    return MaterialApp.router(
      title: 'نظام إدارة وتحفيظ القرآن الكريم',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'SA'),
      supportedLocales: const [
        Locale('ar', 'SA'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
