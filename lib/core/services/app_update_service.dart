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
/// with caching and 24-hour snooze support. Zero external dependencies beyond
/// `http` and `shared_preferences`.
class AppUpdateService {
  AppUpdateService({
    http.Client? httpClient,
    String? currentVersion,
    DateTime Function()? clock,
  })  : _httpClient = httpClient ?? http.Client(),
        _currentVersion = currentVersion ?? AppVersion.current,
        _clock = clock ?? DateTime.now;

  static const String latestReleaseEndpoint =
      'https://api.github.com/repos/Abd-Alrahman-Saed/Samma3ly/releases/latest';
  static const String fallbackReleasesPage =
      'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/latest';

  static const Duration autoCheckInterval = Duration(hours: 6);
  static const Duration snoozeDuration = Duration(hours: 24);

  static const String _prefLastCheckMs = 'app_update_last_check_ms';
  static const String _prefCachedJson = 'app_update_cached_json';
  static const String _prefSnoozedVersion = 'app_update_snoozed_version';
  static const String _prefSnoozedUntilMs = 'app_update_snoozed_until_ms';

  final http.Client _httpClient;
  final String _currentVersion;
  final DateTime Function() _clock;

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

  /// Checks whether a newer version is available.
  /// - When [force] is `false` (startup check), respects the 6-hour cache and
  ///   24-hour user snooze.
  /// - When [force] is `true` (manual "Check for updates" button), bypasses
  ///   cache & snooze and queries GitHub directly.
  Future<AppUpdateInfo?> checkForUpdate({bool force = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = _clock().millisecondsSinceEpoch;
      AppUpdateInfo? info;

      if (!force) {
        final lastMs = prefs.getInt(_prefLastCheckMs);
        final cached = prefs.getString(_prefCachedJson);
        if (lastMs != null &&
            cached != null &&
            (nowMs - lastMs) < autoCheckInterval.inMilliseconds) {
          final decoded = jsonDecode(cached);
          if (decoded is Map<String, dynamic>) {
            info = parseGitHubReleaseJson(decoded);
          }
        }
      }

      if (info == null) {
        final res = await _httpClient
            .get(
              Uri.parse(latestReleaseEndpoint),
              headers: const {
                'Accept': 'application/vnd.github+json',
                'User-Agent': 'Samma3ly-Mobile/${AppVersion.current}',
              },
            )
            .timeout(const Duration(seconds: 8));
        if (res.statusCode != 200) return null;
        final rawBody = utf8.decode(res.bodyBytes);
        final decoded = jsonDecode(rawBody);
        if (decoded is! Map<String, dynamic>) return null;
        info = parseGitHubReleaseJson(decoded);
        if (info == null) return null;
        await prefs.setInt(_prefLastCheckMs, nowMs);
        await prefs.setString(_prefCachedJson, rawBody);
      }

      if (!isNewerVersion(info.latestVersion, _currentVersion)) {
        return null;
      }

      if (!force) {
        final snoozedVer = prefs.getString(_prefSnoozedVersion);
        final snoozedUntil = prefs.getInt(_prefSnoozedUntilMs) ?? 0;
        if (snoozedVer == info.latestVersion && nowMs < snoozedUntil) {
          return null;
        }
      }

      return info;
    } catch (_) {
      // Silent degradation when offline or rate-limited.
      return null;
    }
  }

  Future<void> snoozeVersion(String version) async {
    final prefs = await SharedPreferences.getInstance();
    final untilMs =
        _clock().add(snoozeDuration).millisecondsSinceEpoch;
    await prefs.setString(_prefSnoozedVersion, version);
    await prefs.setInt(_prefSnoozedUntilMs, untilMs);
  }
}
