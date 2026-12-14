import 'package:flutter/services.dart';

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
  Future<void> setPrayerChrome({required bool immersive});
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
  Future<bool> saveJsonExport({required String filename, required String content});
  Future<bool> shareJsonExport({required String filename, required String content});
  Future<String?> pickJsonImport();
  Future<bool> shareText({required String text, String? subject});
  Future<bool> sendNativeFeedback({required String subject, required String body});
  Future<String> getAppVersion();

  Future<void> syncHomeWidgetSnapshot(String json) async {}
  Future<void> clearHomeWidgetSnapshot() async {}
  Future<String?> getInitialDeepLink() async => null;
  Stream<String?> deepLinkStream() => const Stream.empty();
}

class MethodChannelMobileUxPlatform implements MobileUxPlatform {
  const MethodChannelMobileUxPlatform();

  static const _channel = MethodChannel('com.evangelizae.app/mobile_ux');

  @override
  Future<void> setPrayerChrome({required bool immersive}) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(
        immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
      await _channel.invokeMethod<void>('setKeepScreenOn', {'enabled': immersive});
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
  Future<void> featherTick() => HapticFeedback.selectionClick();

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

  static const _deepLinkChannel = EventChannel('com.evangelizae.app/deep_links');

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
}
