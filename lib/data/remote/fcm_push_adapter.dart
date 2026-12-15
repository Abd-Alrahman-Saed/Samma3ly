import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../../core/services/notification_service.dart';
import '../../domain/repositories/online/online_notification_repository.dart';
import '../../features/online/notifications/notification_deep_link.dart';

/// Lightweight representation of an incoming push message, decoupled from
/// Firebase SDK types for deterministic unit testing (`TS-030`).
class PushMessagePayload {
  const PushMessagePayload({
    this.messageId,
    this.title,
    this.body,
    this.data = const {},
  });

  final String? messageId;
  final String? title;
  final String? body;
  final Map<String, dynamic> data;
}

/// Gateway interface wrapping Firebase Messaging so tests can verify token
/// registration, refresh, revocation, foreground display, and silent degradation.
abstract interface class PushMessagingGateway {
  Future<bool> initialize();
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushMessagePayload> get onForegroundMessage;
  Stream<PushMessagePayload> get onMessageOpenedApp;
  Future<PushMessagePayload?> getInitialMessage();
}

/// Real Firebase Messaging implementation. Every call is guarded so missing
/// `google-services.json`, absent Play Services, or denied permissions never
/// crash the app (`FR-059`, `NFR-018`).
class FirebasePushMessagingGateway implements PushMessagingGateway {
  bool _ready = false;

  @override
  Future<bool> initialize() async {
    if (_ready) return true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _ready = true;
      return true;
    } catch (e) {
      debugPrint('FCM disabled (Firebase init skipped): $e');
      _ready = false;
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> getToken() async {
    if (!_ready) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh {
    if (!_ready) return const Stream<String>.empty();
    return FirebaseMessaging.instance.onTokenRefresh;
  }

  @override
  Stream<PushMessagePayload> get onForegroundMessage {
    if (!_ready) return const Stream<PushMessagePayload>.empty();
    return FirebaseMessaging.onMessage.map(_fromRemote);
  }

  @override
  Stream<PushMessagePayload> get onMessageOpenedApp {
    if (!_ready) return const Stream<PushMessagePayload>.empty();
    return FirebaseMessaging.onMessageOpenedApp.map(_fromRemote);
  }

  @override
  Future<PushMessagePayload?> getInitialMessage() async {
    if (!_ready) return null;
    try {
      final msg = await FirebaseMessaging.instance.getInitialMessage();
      return msg == null ? null : _fromRemote(msg);
    } catch (_) {
      return null;
    }
  }

  static PushMessagePayload _fromRemote(RemoteMessage msg) {
    return PushMessagePayload(
      messageId: msg.messageId,
      title: msg.notification?.title,
      body: msg.notification?.body,
      data: Map<String, dynamic>.from(msg.data),
    );
  }
}

typedef ForegroundPushDisplay = Future<void> Function({
  required String dedupeKey,
  required String title,
  required String body,
  String? routePayload,
});

/// Coordinates Android FCM token lifecycle, foreground local display, and
/// notification tap deep-link routing (`T-030`, `FR-056`, `FR-059`).
class FcmPushAdapter {
  FcmPushAdapter({
    required OnlineNotificationRepository notificationRepo,
    PushMessagingGateway? gateway,
    ForegroundPushDisplay? foregroundDisplay,
    Future<void> Function()? localPermissionRequester,
  })  : _repo = notificationRepo,
        _gateway = gateway ?? FirebasePushMessagingGateway(),
        _foregroundDisplay = foregroundDisplay ??
            NotificationService.instance.showOnlinePushNotification,
        _localPermissionRequester = localPermissionRequester ??
            NotificationService.instance.requestPermissions;

  final OnlineNotificationRepository _repo;
  final PushMessagingGateway _gateway;
  final ForegroundPushDisplay _foregroundDisplay;
  final Future<void> Function() _localPermissionRequester;

  bool _initialized = false;
  bool _enabled = false;
  String? _currentToken;
  String? _activeUserId;
  void Function(String route)? _onNavigate;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<PushMessagePayload>? _fgSub;
  StreamSubscription<PushMessagePayload>? _openedSub;

  bool get isEnabled => _enabled;
  String? get currentToken => _currentToken;

  /// Attaches the router navigation handler for tapped push notifications.
  void setNavigationHandler(void Function(String route)? handler) {
    _onNavigate = handler;
  }

  /// Fail-safe initialization. Returns `true` if FCM is active, `false` if
  /// gracefully disabled (e.g., missing `google-services.json` or Play Services).
  Future<bool> tryInitialize() async {
    if (_initialized) return _enabled;
    _initialized = true;
    try {
      final ok = await _gateway.initialize();
      if (!ok) {
        _enabled = false;
        return false;
      }
      _enabled = true;

      _tokenRefreshSub = _gateway.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        if (_activeUserId != null) {
          unawaited(_repo.registerDeviceToken(newToken));
        }
      });

      _fgSub = _gateway.onForegroundMessage.listen((msg) {
        final route = NotificationDeepLink.routeFromFcmData(msg.data);
        final title = (msg.title != null && msg.title!.trim().isNotEmpty)
            ? msg.title!.trim()
            : 'إشعار جديد من سمعلي';
        final body = (msg.body != null && msg.body!.trim().isNotEmpty)
            ? msg.body!.trim()
            : 'افتح التطبيق لعرض التفاصيل';
        final key = msg.messageId ??
            '${msg.data['type']}_${msg.data['entity_id']}_${DateTime.now().millisecondsSinceEpoch}';
        unawaited(
          _foregroundDisplay(
            dedupeKey: key,
            title: title,
            body: body,
            routePayload: route,
          ),
        );
      });

      _openedSub = _gateway.onMessageOpenedApp.listen((msg) {
        final route = NotificationDeepLink.routeFromFcmData(msg.data);
        _onNavigate?.call(route);
      });

      return true;
    } catch (e) {
      debugPrint('FcmPushAdapter disabled: $e');
      _enabled = false;
      return false;
    }
  }

  /// Processes any initial notification that cold-launched the app.
  Future<String?> handleInitialMessage() async {
    if (!_enabled) return null;
    try {
      final initial = await _gateway.getInitialMessage();
      if (initial == null) return null;
      final route = NotificationDeepLink.routeFromFcmData(initial.data);
      _onNavigate?.call(route);
      return route;
    } catch (_) {
      return null;
    }
  }

  /// Syncs the device token whenever the signed-in cloud user changes.
  Future<void> syncUser(String? userId) async {
    _activeUserId = userId;
    if (userId == null || userId.isEmpty) return;

    if (!_initialized) {
      await tryInitialize();
    }
    if (!_enabled) return;

    try {
      try {
        await _localPermissionRequester();
      } catch (_) {}
      await _gateway.requestPermission();
      final token = await _gateway.getToken();
      if (token != null && token.trim().isNotEmpty) {
        _currentToken = token.trim();
        await _repo.registerDeviceToken(_currentToken!);
      }
    } catch (_) {
      // Silent degradation (FR-059).
    }
  }

  /// Revokes the currently registered device token from `public.device_tokens`.
  /// Hooked into `SupabaseCloudAuthRepo.onBeforeSignOut` (`T-030`).
  Future<void> unregisterCurrentToken() async {
    final token = _currentToken ?? (_enabled ? await _gateway.getToken() : null);
    _activeUserId = null;
    if (token == null || token.trim().isEmpty) return;
    try {
      await _repo.unregisterDeviceToken(token.trim());
    } catch (_) {
      // Never block sign-out.
    }
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _fgSub?.cancel();
    await _openedSub?.cancel();
  }
}
