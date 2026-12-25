import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Single source of truth for the running app version (verified against
/// `pubspec.yaml` in `test/core/services/app_update_service_test.dart`).
abstract final class AppVersion {
  static const String current = '2.2.0';
}

@immutable
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.downloadUrl,
    required this.releasePageUrl,
    required this.releaseNotes,
    this.releaseTitle,
  });

  final String latestVersion;
  final String downloadUrl;
  final String releasePageUrl;
  final String releaseNotes;
  final String? releaseTitle;
}

/// Checks GitHub Releases (`Abd-Alrahman-Saed/Samma3ly`) for newer versions
/// with 5-minute cooldown, 6-second HTTP timeout, and resilient cache retention
/// on network failures. Zero external dependencies beyond `http` and
/// `shared_preferences`.
class AppUpdateService {
  AppUpdateService({
    http.Client? httpClient,
    String? currentVersion,
    DateTime Function()? clock,
    Duration? requestTimeout,
  })  : _httpClient = httpClient ?? http.Client(),
        _currentVersion = currentVersion ?? AppVersion.current,
        _clock = clock ?? DateTime.now,
        _requestTimeout = requestTimeout ?? httpTimeout;

  static const String latestReleaseEndpoint =
      'https://api.github.com/repos/Abd-Alrahman-Saed/Samma3ly/releases/latest';
  static const String fallbackReleasesPage =
      'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/latest';

  static const Duration autoCheckInterval = Duration(minutes: 5);
  static const Duration httpTimeout = Duration(seconds: 6);

  static const String _prefLastCheckMs = 'app_update_last_check_ms';
  static const String _prefCachedJson = 'app_update_cached_json';

  final http.Client _httpClient;
  final String _currentVersion;
  final DateTime Function() _clock;
  final Duration _requestTimeout;

  /// Parses a SemVer string like `v2.1.0`, `2.1.0+4`, or `2.1.0-beta.1`
  /// into `(major, minor, patch, isPreRelease)`. Returns `null` if invalid.
  static ({int major, int minor, int patch, bool isPreRelease})? parseSemVer(
    String raw,
  ) {
    var clean = raw.trim();
    if (clean.startsWith('v') || clean.startsWith('V')) {
      clean = clean.substring(1);
    }
    final plusIdx = clean.indexOf('+');
    if (plusIdx != -1) clean = clean.substring(0, plusIdx);

    var isPre = false;
    final dashIdx = clean.indexOf('-');
    if (dashIdx != -1) {
      isPre = true;
      clean = clean.substring(0, dashIdx);
    }

    final parts = clean.split('.');
    if (parts.length < 2 || parts.length > 3) return null;
    final major = int.tryParse(parts[0]);
    final minor = int.tryParse(parts[1]);
    final patch = parts.length == 3 ? int.tryParse(parts[2]) : 0;
    if (major == null || minor == null || patch == null) return null;
    if (major < 0 || minor < 0 || patch < 0) return null;
    return (major: major, minor: minor, patch: patch, isPreRelease: isPre);
  }

  /// Returns `true` strictly when [candidate] is a newer release than [current].
  static bool isNewerVersion(String candidate, String current) {
    final c = parseSemVer(candidate);
    final cur = parseSemVer(current);
    if (c == null || cur == null) return false;
    if (c.major != cur.major) return c.major > cur.major;
    if (c.minor != cur.minor) return c.minor > cur.minor;
    if (c.patch != cur.patch) return c.patch > cur.patch;
    // Same numeric version: stable beats pre-release.
    return !c.isPreRelease && cur.isPreRelease;
  }

  /// Strips simple HTML wrapper tags (like `<div dir="rtl">`) for clean dialog display.
  static String cleanReleaseNotes(String raw) {
    return raw
        .replaceAll(RegExp(r'<\/?div[^>]*>', caseSensitive: false), '')
        .replaceAll(RegExp(r'\r\n'), '\n')
        .trim();
  }

  /// Parses GitHub's `/releases/latest` JSON payload into [AppUpdateInfo].
  static AppUpdateInfo? parseGitHubReleaseJson(Map<String, dynamic> json) {
    final tag = json['tag_name']?.toString().trim() ?? '';
    if (tag.isEmpty || parseSemVer(tag) == null) return null;
    final cleanVersion = tag.startsWith('v') || tag.startsWith('V')
        ? tag.substring(1)
        : tag;
    final htmlUrl =
        json['html_url']?.toString().trim().isNotEmpty == true
            ? json['html_url'].toString().trim()
            : fallbackReleasesPage;

    String? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map) {
          final name = asset['name']?.toString().toLowerCase() ?? '';
          final url = asset['browser_download_url']?.toString().trim() ?? '';
          if (name.endsWith('.apk') && url.startsWith('https://')) {
            apkUrl = url;
            break;
          }
        }
      }
    }

    return AppUpdateInfo(
      latestVersion: cleanVersion,
      downloadUrl: apkUrl ?? htmlUrl,
      releasePageUrl: htmlUrl,
      releaseNotes: cleanReleaseNotes(json['body']?.toString() ?? ''),
      releaseTitle: json['name']?.toString().trim(),
    );
  }

  AppUpdateInfo? _readCachedUpdate(SharedPreferences prefs) {
    final cached = prefs.getString(_prefCachedJson);
    if (cached == null || cached.isEmpty) return null;
    try {
      final decoded = jsonDecode(cached);
      if (decoded is Map<String, dynamic>) {
        return parseGitHubReleaseJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt cache; next successful check will refresh it.
    }
    return null;
  }

  AppUpdateInfo? _ifNewer(AppUpdateInfo? info) {
    if (info == null) return null;
    return isNewerVersion(info.latestVersion, _currentVersion) ? info : null;
  }

  /// Checks whether a newer version is available.
  /// - When [force] is `false` (startup check), respects the 5-minute cooldown.
  /// - When [force] is `true` (manual "Check for updates" button), queries
  ///   GitHub directly.
  /// - Always retains any previously cached newer release on failure (offline,
  ///   timeout, HTTP 403/5xx) and never surfaces errors to callers.
  Future<AppUpdateInfo?> checkForUpdate({bool force = false}) async {
    AppUpdateInfo? cachedInfo;
    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = _clock().millisecondsSinceEpoch;
      cachedInfo = _readCachedUpdate(prefs);

      if (!force) {
        final lastMs = prefs.getInt(_prefLastCheckMs);
        if (lastMs != null && cachedInfo != null) {
          final elapsedMs = nowMs - lastMs;
          if (elapsedMs >= 0 && elapsedMs < autoCheckInterval.inMilliseconds) {
            return _ifNewer(cachedInfo);
          }
        }
      }

      final res = await _httpClient
          .get(
            Uri.parse(latestReleaseEndpoint),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Samma3ly-Mobile/${AppVersion.current}',
            },
          )
          .timeout(_requestTimeout);
      if (res.statusCode != 200) {
        return _ifNewer(cachedInfo);
      }
      final rawBody = utf8.decode(res.bodyBytes);
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) {
        return _ifNewer(cachedInfo);
      }
      final freshInfo = parseGitHubReleaseJson(decoded);
      if (freshInfo == null) {
        return _ifNewer(cachedInfo);
      }
      await prefs.setInt(_prefLastCheckMs, nowMs);
      await prefs.setString(_prefCachedJson, rawBody);

      return _ifNewer(freshInfo);
    } catch (_) {
      // Silent degradation when offline, timed out, or rate-limited:
      // preserve any previously cached newer update.
      return _ifNewer(cachedInfo);
    }
  }
}
