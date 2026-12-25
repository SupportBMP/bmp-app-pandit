import 'dart:io' show Platform;

import 'package:package_info_plus/package_info_plus.dart';

import '../api/api.dart';
import '../config/env.dart';

/// Force-update rule from `GET /api/app/config`, which admins edit on the
/// dashboard's "App Version Control" page.
class ForceUpdate {
  const ForceUpdate({required this.required, required this.storeUrl});

  final bool required;
  final String storeUrl;

  /// Compares the installed build with the configured minimum. A missing or
  /// malformed minimum never blocks the app.
  factory ForceUpdate.evaluate(Map config, {required String version, required int build}) {
    final bool below;
    if (config['compareBy'] == 'versionCode') {
      final min = int.tryParse('${config['minimumVersionCode']}');
      below = min != null && build < min;
    } else {
      final min = _parse('${config['minimumVersion'] ?? ''}');
      final current = _parse(version);
      below = min != null && current != null && _compare(current, min) < 0;
    }
    final url = '${config['playStoreUrl'] ?? ''}'.trim();
    return ForceUpdate(required: below, storeUrl: url.isEmpty ? Env.appDownloadUrl : url);
  }

  /// Returns null when the check can't be done (offline, server error), so a
  /// failed check never locks a Pandit out. The backend only holds an Android
  /// configuration.
  static Future<ForceUpdate?> fetch() async {
    if (!Platform.isAndroid) return null;
    try {
      final info = await PackageInfo.fromPlatform();
      final build = int.tryParse(info.buildNumber);
      if (build == null) return null;
      final res = await Api.appConfig().timeout(const Duration(seconds: 10));
      final data = res is Map ? res['data'] : null;
      if (data is! Map) return null;
      return ForceUpdate.evaluate(data, version: info.version, build: build);
    } catch (_) {
      return null;
    }
  }

  /// `2.0.1`, `2.0.1+30` or `2.0.1-beta` → `[2, 0, 1]`; null if not a version.
  static List<int>? _parse(String v) {
    final parts = v.trim().split(RegExp(r'[+-]')).first.split('.').map(int.tryParse).toList();
    return parts.contains(null) ? null : parts.cast<int>();
  }

  static int _compare(List<int> a, List<int> b) {
    for (var i = 0; i < a.length || i < b.length; i++) {
      final d = (i < a.length ? a[i] : 0) - (i < b.length ? b[i] : 0);
      if (d != 0) return d;
    }
    return 0;
  }
}
