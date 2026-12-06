import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let reminderIdentifier = "evangelizae-daily-reminder"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "com.evangelizae.app/mobile_ux",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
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

      case "openExternalUrl":
        let args = call.arguments as? [String: Any]
        guard let raw = args?["url"] as? String, let url = URL(string: raw) else {
          result(false)
          return
        }
        DispatchQueue.main.async {
          UIApplication.shared.open(url, options: [:]) { opened in
            result(opened)
          }
        }

      case "saveJsonExport":
        let args = call.arguments as? [String: Any]
        let filename = (args?["filename"] as? String) ?? "evangelizae-export.json"
        let content = (args?["content"] as? String) ?? ""
        let fileUrl = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
          try content.write(to: fileUrl, atomically: true, encoding: .utf8)
          DispatchQueue.main.async {
            let rootVc = UIApplication.shared.connectedScenes
              .compactMap { $0 as? UIWindowScene }
              .flatMap { $0.windows }
              .first { $0.isKeyWindow }?.rootViewController
            guard let presenter = rootVc else {
              result(false)
              return
            }
            let activityVc = UIActivityViewController(activityItems: [fileUrl], applicationActivities: nil)
            activityVc.popoverPresentationController?.sourceView = presenter.view
            presenter.present(activityVc, animated: true) {
              result(true)
            }
          }
        } catch {
          result(false)
        }

      default:
        result(FlutterMethodNotImplemented)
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
}
