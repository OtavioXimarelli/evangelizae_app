import 'package:flutter/services.dart';

/// Device & app metadata shown transparently in the opt-in feedback sheet.
class DeviceDiagnostics {
  const DeviceDiagnostics({
    required this.appVersion,
    required this.osVersion,
    required this.deviceModel,
  });

  final String appVersion;
  final String osVersion;
  final String deviceModel;
}

/// Platform boundary for 100% native OS capabilities (zero browser / zero WebView):
/// - sacred prayer chrome & keep-screen-on (§7.4)
/// - opt-in Focus / Do Not Disturb check & system shortcut (§7.5)
/// - single opt-in daily local notification, plain text, no badges (§7.6)
/// - feather-light haptic tick, off by default (§6.5)
/// - native OS Document Picker & Storage Access Framework JSON save/import
/// - native OS Share Sheet (`ACTION_SEND` / `UIActivityViewController`)
/// - native OS Mail / Share feedback dispatch (`mailto:` / Share Sheet)
/// - native OS package version metadata
abstract class MobileUxPlatform {
  Future<void> setPrayerChrome({required bool immersive, bool? keepScreenOn});
  Future<bool> canOpenDndSettings();
  Future<bool> isDndActive();
  Future<void> openDndSettings();
  Future<bool> requestNotificationPermission();
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
    required String title,
    required String body,
  });
  Future<void> cancelDailyReminder();
  Future<void> featherTick();
  Future<void> beadTick() => featherTick();
  Future<void> completionHaptic() => featherTick();
  Future<bool> saveJsonExport({required String filename, required String content});
  Future<bool> shareJsonExport({required String filename, required String content});
  Future<String?> pickJsonImport();
  Future<bool> shareText({required String text, String? subject});
  Future<bool> shareImage({
    required String filename,
    required Uint8List pngBytes,
    String? text,
    String? subject,
  }) async =>
      false;
  Future<bool> sendNativeFeedback({required String subject, required String body});
  Future<String> getAppVersion();
  Future<String?> getLocalTimeZone() async => null;
  Future<DeviceDiagnostics> getDeviceDiagnostics() async => DeviceDiagnostics(
        appVersion: await getAppVersion(),
        osVersion: 'Android',
        deviceModel: 'Dispositivo',
      );
  Future<void> openNotificationSettings() async {}

  Future<void> syncHomeWidgetSnapshot(String json) async {}
  Future<void> clearHomeWidgetSnapshot() async {}
  Future<void> configureBackgroundLiturgySync({required String apiBaseUrl}) async {}
  Future<Map<String, String>> consumeBackgroundLiturgyCache() async => const {};
  Future<bool> canPinWidgets() async => false;
  Future<bool> requestPinWidget(String kind) async => false;
  Future<String?> getInitialDeepLink() async => null;
  Stream<String?> deepLinkStream() => const Stream.empty();
}

class MethodChannelMobileUxPlatform implements MobileUxPlatform {
  const MethodChannelMobileUxPlatform();

  static const _channel = MethodChannel('dev.ximarelli.evangelizae/mobile_ux');

  @override
  Future<void> setPrayerChrome({required bool immersive, bool? keepScreenOn}) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(
        immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
      await _channel.invokeMethod<void>(
        'setKeepScreenOn',
        {'enabled': keepScreenOn ?? immersive},
      );
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<bool> canOpenDndSettings() async {
    try {
      return await _channel.invokeMethod<bool>('canOpenDndSettings') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> isDndActive() async {
    try {
      return await _channel.invokeMethod<bool>('isDndActive') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> openDndSettings() async {
    try {
      await _channel.invokeMethod<void>('openDndSettings');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<bool> requestNotificationPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestNotificationPermission') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleDailyReminder', {
        'hour': hour,
        'minute': minute,
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> cancelDailyReminder() async {
    try {
      await _channel.invokeMethod<void>('cancelDailyReminder');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> beadTick() async {
    try {
      await _channel.invokeMethod<void>('performHaptic', {'kind': 'bead'});
    } on MissingPluginException {
      await HapticFeedback.selectionClick();
    } on PlatformException {
      await HapticFeedback.selectionClick();
    }
  }

  @override
  Future<void> featherTick() async {
    try {
      await _channel.invokeMethod<void>('performHaptic', {'kind': 'boundary'});
    } on MissingPluginException {
      await HapticFeedback.lightImpact();
    } on PlatformException {
      await HapticFeedback.lightImpact();
    }
  }

  @override
  Future<void> completionHaptic() async {
    try {
      await _channel.invokeMethod<void>('performHaptic', {'kind': 'completion'});
    } on MissingPluginException {
      await HapticFeedback.mediumImpact();
    } on PlatformException {
      await HapticFeedback.mediumImpact();
    }
  }

  @override
  Future<bool> saveJsonExport({required String filename, required String content}) async {
    try {
      return await _channel.invokeMethod<bool>('saveJsonExport', {
            'filename': filename,
            'content': content,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> shareJsonExport({required String filename, required String content}) async {
    try {
      return await _channel.invokeMethod<bool>('shareJsonExport', {
            'filename': filename,
            'content': content,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String?> pickJsonImport() async {
    try {
      return await _channel.invokeMethod<String>('pickJsonImport');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> shareText({required String text, String? subject}) async {
    try {
      return await _channel.invokeMethod<bool>('shareText', {
            'text': text,
            'subject': subject,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> shareImage({
    required String filename,
    required Uint8List pngBytes,
    String? text,
    String? subject,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('shareImage', {
            'filename': filename,
            'bytes': pngBytes,
            'text': text,
            'subject': subject,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> sendNativeFeedback({required String subject, required String body}) async {
    try {
      return await _channel.invokeMethod<bool>('sendNativeFeedback', {
            'subject': subject,
            'body': body,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> syncHomeWidgetSnapshot(String json) async {
    try {
      await _channel.invokeMethod<void>('syncHomeWidgetSnapshot', {'json': json});
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> clearHomeWidgetSnapshot() async {
    try {
      await _channel.invokeMethod<void>('clearHomeWidgetSnapshot');
    } on MissingPluginException {
      return;
    }
    // Platform failures propagate so callers can report honestly.
  }

  @override
  Future<void> configureBackgroundLiturgySync({required String apiBaseUrl}) async {
    try {
      await _channel.invokeMethod<void>(
        'configureBackgroundLiturgySync',
        {'apiBaseUrl': apiBaseUrl},
      );
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<Map<String, String>> consumeBackgroundLiturgyCache() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'consumeBackgroundLiturgyCache',
      );
      if (raw == null || raw.isEmpty) return const {};
      final result = <String, String>{};
      for (final entry in raw.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is String && value is String) {
          result[key] = value;
        }
      }
      return result;
    } on MissingPluginException {
      return const {};
    } on PlatformException {
      return const {};
    }
  }

  @override
  Future<bool> canPinWidgets() async {
    try {
      return await _channel.invokeMethod<bool>('canPinWidgets') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> requestPinWidget(String kind) async {
    try {
      return await _channel.invokeMethod<bool>('requestPinWidget', {'kind': kind}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static const _deepLinkChannel = EventChannel('dev.ximarelli.evangelizae/deep_links');

  @override
  Future<String?> getInitialDeepLink() async {
    try {
      return await _channel.invokeMethod<String>('getInitialDeepLink');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<String?> deepLinkStream() {
    try {
      return _deepLinkChannel.receiveBroadcastStream().map((e) => e as String?);
    } on MissingPluginException {
      return const Stream.empty();
    }
  }

  @override
  Future<String> getAppVersion() async {
    try {
      return await _channel.invokeMethod<String>('getAppVersion') ?? '1.0.0+1';
    } on MissingPluginException {
      return '1.0.0+1';
    } on PlatformException {
      return '1.0.0+1';
    }
  }

  @override
  Future<String?> getLocalTimeZone() async {
    try {
      final tz = await _channel.invokeMethod<String>('getLocalTimeZone');
      return (tz != null && tz.trim().isNotEmpty) ? tz.trim() : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<DeviceDiagnostics> getDeviceDiagnostics() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>('getDeviceDiagnostics');
      if (raw == null) {
        return DeviceDiagnostics(
          appVersion: await getAppVersion(),
          osVersion: 'Android',
          deviceModel: 'Dispositivo',
        );
      }
      final appVersion = raw['appVersion'] as String?;
      final osVersion = raw['osVersion'] as String?;
      final deviceModel = raw['deviceModel'] as String?;
      return DeviceDiagnostics(
        appVersion: (appVersion != null && appVersion.isNotEmpty)
            ? appVersion
            : await getAppVersion(),
        osVersion: (osVersion != null && osVersion.isNotEmpty) ? osVersion : 'Android',
        deviceModel: (deviceModel != null && deviceModel.isNotEmpty) ? deviceModel : 'Dispositivo',
      );
    } on MissingPluginException {
      return DeviceDiagnostics(
        appVersion: await getAppVersion(),
        osVersion: 'Android',
        deviceModel: 'Dispositivo',
      );
    } on PlatformException {
      return DeviceDiagnostics(
        appVersion: await getAppVersion(),
        osVersion: 'Android',
        deviceModel: 'Dispositivo',
      );
    }
  }

  @override
  Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
