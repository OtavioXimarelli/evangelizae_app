import Flutter
import UIKit
import UniformTypeIdentifiers
import UserNotifications
#if canImport(WidgetKit)
import WidgetKit
#endif

final class DeepLinkRelay: NSObject, FlutterStreamHandler {
  static let shared = DeepLinkRelay()

  private var initialUrl: String?
  private var pendingEventUrl: String?
  private var eventSink: FlutterEventSink?

  func handleIncoming(_ url: URL) {
    let raw = url.absoluteString
    if initialUrl == nil {
      initialUrl = raw
    }
    if let sink = eventSink {
      sink(raw)
    } else {
      pendingEventUrl = raw
    }
  }

  func consumeInitial() -> String? {
    let url = initialUrl
    initialUrl = nil
    pendingEventUrl = nil
    return url
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    if let pending = pendingEventUrl {
      pendingEventUrl = nil
      events(pending)
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private let reminderIdentifier = "evangelizae-daily-reminder"
  private let feedbackEmail = "contato@evangelizae.com"
  private let widgetAppGroup = "group.com.evangelizae.app"
  private let widgetSnapshotKey = "snapshot"
  private var pendingImportResult: FlutterResult?
  private var pendingExportResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      DeepLinkRelay.shared.handleIncoming(url)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    DeepLinkRelay.shared.handleIncoming(url)
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()
    let deepLinkChannel = FlutterEventChannel(
      name: "com.evangelizae.app/deep_links",
      binaryMessenger: messenger
    )
    deepLinkChannel.setStreamHandler(DeepLinkRelay.shared)

    let channel = FlutterMethodChannel(
      name: "com.evangelizae.app/mobile_ux",
      binaryMessenger: messenger
    )

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "setKeepScreenOn":
        let args = call.arguments as? [String: Any]
        let enabled = args?["enabled"] as? Bool ?? false
        DispatchQueue.main.async {
          UIApplication.shared.isIdleTimerDisabled = enabled
        }
        result(nil)

      case "canOpenDndSettings":
        result(false)

      case "isDndActive":
        result(false)

      case "openDndSettings":
        result(nil)

      case "requestNotificationPermission":
        // Explicitly omit .badge — "no badges-as-pressure" (MOBILE_PORT_GUIDE.md §7.6).
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
          DispatchQueue.main.async {
            result(granted)
          }
        }

      case "scheduleDailyReminder":
        let args = call.arguments as? [String: Any]
        let hour = args?["hour"] as? Int ?? 7
        let minute = args?["minute"] as? Int ?? 0
        let title = args?["title"] as? String ?? ""
        let body = args?["body"] as? String ?? ""
        self.scheduleReminder(hour: hour, minute: minute, title: title, body: body, result: result)

      case "cancelDailyReminder":
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [self.reminderIdentifier])
        center.removeDeliveredNotifications(withIdentifiers: [self.reminderIdentifier])
        result(nil)

      case "saveJsonExport":
        let args = call.arguments as? [String: Any]
        let filename = (args?["filename"] as? String) ?? "evangelizae-export.json"
        let content = (args?["content"] as? String) ?? ""
        self.exportJsonFile(filename: filename, content: content, useDocumentPicker: true, result: result)

      case "shareJsonExport":
        let args = call.arguments as? [String: Any]
        let filename = (args?["filename"] as? String) ?? "evangelizae-export.json"
        let content = (args?["content"] as? String) ?? ""
        self.exportJsonFile(filename: filename, content: content, useDocumentPicker: false, result: result)

      case "pickJsonImport":
        self.pickJsonFile(result: result)

      case "shareText":
        let args = call.arguments as? [String: Any]
        let text = (args?["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !text.isEmpty else {
          result(false)
          return
        }
        self.presentShareSheet(items: [text], result: result)

      case "sendNativeFeedback":
        let args = call.arguments as? [String: Any]
        let subject = (args?["subject"] as? String) ?? "Evangelizae Feedback"
        let body = (args?["body"] as? String) ?? ""
        self.dispatchNativeFeedback(subject: subject, body: body, result: result)

      case "syncHomeWidgetSnapshot":
        let args = call.arguments as? [String: Any]
        let json = args?["json"] as? String ?? ""
        if let defaults = UserDefaults(suiteName: self.widgetAppGroup) {
          defaults.set(json, forKey: self.widgetSnapshotKey)
        }
        self.reloadWidgets()
        result(nil)

      case "clearHomeWidgetSnapshot":
        if let defaults = UserDefaults(suiteName: self.widgetAppGroup) {
          defaults.removeObject(forKey: self.widgetSnapshotKey)
        }
        self.reloadWidgets()
        result(nil)

      case "getInitialDeepLink":
        result(DeepLinkRelay.shared.consumeInitial())

      case "getAppVersion":
        let shortVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        result("\(shortVersion)+\(buildNumber)")

      case "getLocalTimeZone":
        result(TimeZone.current.identifier)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func keyRootViewController() -> UIViewController? {
    return UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }?.rootViewController
  }

  private func exportJsonFile(
    filename: String,
    content: String,
    useDocumentPicker: Bool,
    result: @escaping FlutterResult
  ) {
    let safeName = filename.replacingOccurrences(
      of: "[^A-Za-z0-9._-]",
      with: "_",
      options: .regularExpression
    )
    let fileUrl = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
    do {
      try content.write(to: fileUrl, atomically: true, encoding: .utf8)
      DispatchQueue.main.async {
        guard let presenter = self.keyRootViewController() else {
          result(false)
          return
        }
        if useDocumentPicker {
          self.pendingExportResult = result
          let picker = UIDocumentPickerViewController(forExporting: [fileUrl], asCopy: true)
          picker.delegate = self
          presenter.present(picker, animated: true)
        } else {
          self.presentShareSheet(items: [fileUrl], result: result)
        }
      }
    } catch {
      result(false)
    }
  }

  private func pickJsonFile(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.keyRootViewController() else {
        result(nil)
        return
      }
      self.pendingImportResult = result
      let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json, .plainText], asCopy: true)
      picker.allowsMultipleSelection = false
      picker.delegate = self
      presenter.present(picker, animated: true)
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    if let exportResult = pendingExportResult {
      pendingExportResult = nil
      exportResult(!urls.isEmpty)
      return
    }
    guard let importResult = pendingImportResult else { return }
    pendingImportResult = nil
    guard let url = urls.first else {
      importResult(nil)
      return
    }
    let accessed = url.startAccessingSecurityScopedResource()
    defer {
      if accessed {
        url.stopAccessingSecurityScopedResource()
      }
    }
    let content = try? String(contentsOf: url, encoding: .utf8)
    importResult(content)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    if let exportResult = pendingExportResult {
      pendingExportResult = nil
      exportResult(false)
    }
    if let importResult = pendingImportResult {
      pendingImportResult = nil
      importResult(nil)
    }
  }

  private func presentShareSheet(items: [Any], result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.keyRootViewController() else {
        result(false)
        return
      }
      let activityVc = UIActivityViewController(activityItems: items, applicationActivities: nil)
      activityVc.popoverPresentationController?.sourceView = presenter.view
      presenter.present(activityVc, animated: true) {
        result(true)
      }
    }
  }

  private func dispatchNativeFeedback(subject: String, body: String, result: @escaping FlutterResult) {
    var components = URLComponents()
    components.scheme = "mailto"
    components.path = feedbackEmail
    components.queryItems = [
      URLQueryItem(name: "subject", value: subject),
      URLQueryItem(name: "body", value: body),
    ]
    DispatchQueue.main.async {
      if let mailUrl = components.url, UIApplication.shared.canOpenURL(mailUrl) {
        UIApplication.shared.open(mailUrl, options: [:]) { opened in
          if opened {
            result(true)
          } else {
            self.presentShareSheet(items: ["\(subject)\n\n\(body)"], result: result)
          }
        }
      } else {
        self.presentShareSheet(items: ["\(subject)\n\n\(body)"], result: result)
      }
    }
  }

  private func scheduleReminder(
    hour: Int,
    minute: Int,
    title: String,
    body: String,
    result: @escaping FlutterResult
  ) {
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])

    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default

    var dateComponents = DateComponents()
    dateComponents.calendar = Calendar(identifier: .gregorian)
    dateComponents.timeZone = TimeZone(identifier: "America/Sao_Paulo")
    dateComponents.hour = hour
    dateComponents.minute = minute

    let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
    let request = UNNotificationRequest(
      identifier: reminderIdentifier,
      content: content,
      trigger: trigger
    )
    center.add(request) { _ in
      DispatchQueue.main.async {
        result(nil)
      }
    }
  }

  private func reloadWidgets() {
    #if canImport(WidgetKit)
    if #available(iOS 14.0, *) {
      WidgetCenter.shared.reloadAllTimelines()
    }
    #endif
  }
}
