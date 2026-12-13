import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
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
  bool _initialPushHandled = false;

  void _navigateToRoute(String route) {
    if (route.isEmpty || !mounted) return;
    final router = ref.read(goRouterProvider);
    router.push(route);
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final fcm = ref.read(fcmPushAdapterProvider);
      fcm.setNavigationHandler(_navigateToRoute);
      NotificationService.instance.setOnSelectPayload(_navigateToRoute);

      await fcm.tryInitialize();
      if (!mounted) return;

      final profile = ref.read(onlineProfileProvider);
      if (profile != null) {
        await ref.read(supabaseRealtimeManagerProvider).syncUser(profile.id);
        await fcm.syncUser(profile.id);
      }

      if (!_initialPushHandled && mounted) {
        _initialPushHandled = true;
        await fcm.handleInitialMessage();
      }
    });
  }

  @override
  void dispose() {
    NotificationService.instance.setOnSelectPayload(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);

    ref.listen(onlineProfileProvider, (previous, next) {
      final prevId = previous?.id;
      final nextId = next?.id;
      if (prevId != nextId) {
        unawaited(ref.read(supabaseRealtimeManagerProvider).syncUser(nextId));
        unawaited(ref.read(fcmPushAdapterProvider).syncUser(nextId));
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
