import BackgroundTasks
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
  private let widgetAppGroup = "group.dev.ximarelli.evangelizae"
  private let widgetSnapshotKey = "snapshot"
  private let widgetApiBaseUrlKey = "api_base_url"
  private let widgetLastBgSyncDateKey = "last_bg_sync_date"
  private let widgetBgLiturgyCacheKey = "bg_liturgy_cache_json"
  private let defaultApiBaseUrl = "https://api.evangelizae.com/api/v1"
  private let liturgyRefreshTaskId = "dev.ximarelli.evangelizae.liturgyRefresh"
  private var pendingImportResult: FlutterResult?
  private var pendingExportResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      DeepLinkRelay.shared.handleIncoming(url)
    }
    if #available(iOS 13.0, *) {
      BGTaskScheduler.shared.register(forTaskWithIdentifier: liturgyRefreshTaskId, using: nil) { [weak self] task in
        guard let self = self, let refreshTask = task as? BGAppRefreshTask else {
          task.setTaskCompleted(success: false)
          return
        }
        self.handleLiturgyRefreshTask(refreshTask)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationDidEnterBackground(_ application: UIApplication) {
    scheduleLiturgyRefreshIfNeeded()
    super.applicationDidEnterBackground(application)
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
      name: "dev.ximarelli.evangelizae/deep_links",
      binaryMessenger: messenger
    )
    deepLinkChannel.setStreamHandler(DeepLinkRelay.shared)

    let channel = FlutterMethodChannel(
      name: "dev.ximarelli.evangelizae/mobile_ux",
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
        self.scheduleLiturgyRefreshIfNeeded()
        result(nil)

      case "clearHomeWidgetSnapshot":
        if let defaults = UserDefaults(suiteName: self.widgetAppGroup) {
          defaults.removeObject(forKey: self.widgetSnapshotKey)
          defaults.removeObject(forKey: self.widgetLastBgSyncDateKey)
          defaults.removeObject(forKey: self.widgetBgLiturgyCacheKey)
        }
        if #available(iOS 13.0, *) {
          BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: self.liturgyRefreshTaskId)
        }
        self.reloadWidgets()
        result(nil)

      case "configureBackgroundLiturgySync":
        let args = call.arguments as? [String: Any]
        let rawUrl = args?["apiBaseUrl"] as? String ?? ""
        if let defaults = UserDefaults(suiteName: self.widgetAppGroup) {
          defaults.set(self.resolveApiBaseUrl(rawUrl), forKey: self.widgetApiBaseUrlKey)
        }
        self.scheduleLiturgyRefreshIfNeeded()
        result(nil)

      case "consumeBackgroundLiturgyCache":
        result(self.consumeBackgroundLiturgyCache())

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

  private func resolveApiBaseUrl(_ raw: String) -> String {
    var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    while trimmed.hasSuffix("/") {
      trimmed.removeLast()
    }
    guard !trimmed.isEmpty else { return "" }
    if let url = URL(string: trimmed), url.path.isEmpty || url.path == "/" {
      return "\(trimmed)/api/v1"
    }
    return trimmed
  }

  private func consumeBackgroundLiturgyCache() -> [String: String] {
    guard let defaults = UserDefaults(suiteName: widgetAppGroup),
          let raw = defaults.string(forKey: widgetBgLiturgyCacheKey),
          let data = raw.data(using: .utf8),
          let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String]
    else {
      return [:]
    }
    defaults.removeObject(forKey: widgetBgLiturgyCacheKey)
    return dict
  }

  private func scheduleLiturgyRefreshIfNeeded() {
    guard let defaults = UserDefaults(suiteName: widgetAppGroup),
          let snapshot = defaults.string(forKey: widgetSnapshotKey),
          !snapshot.isEmpty
    else { return }
    if #available(iOS 13.0, *) {
      let request = BGAppRefreshTaskRequest(identifier: liturgyRefreshTaskId)
      let now = Date()
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = TimeZone.current
      let startOfTomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(3600 * 6)
      let next0015 = startOfTomorrow.addingTimeInterval(15 * 60)
      request.earliestBeginDate = min(now.addingTimeInterval(3600 * 6), next0015)
      try? BGTaskScheduler.shared.submit(request)
    }
  }

  @available(iOS 13.0, *)
  private func handleLiturgyRefreshTask(_ task: BGAppRefreshTask) {
    scheduleLiturgyRefreshIfNeeded()
    guard let defaults = UserDefaults(suiteName: widgetAppGroup),
          let rawSnapshot = defaults.string(forKey: widgetSnapshotKey),
          !rawSnapshot.isEmpty
    else {
      task.setTaskCompleted(success: true)
      return
    }
    let rawBase = defaults.object(forKey: widgetApiBaseUrlKey) as? String ?? defaultApiBaseUrl
    let baseUrl = resolveApiBaseUrl(rawBase)
    guard !baseUrl.isEmpty else {
      task.setTaskCompleted(success: true)
      return
    }
    let tz = TimeZone.current
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = tz
    let comps = cal.dateComponents([.year, .month, .day], from: Date())
    let today = String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    guard let url = URL(string: "\(baseUrl)/liturgy/window?from=\(today)&days=7") else {
      task.setTaskCompleted(success: false)
      return
    }
    var req = URLRequest(url: url)
    req.timeoutInterval = 15
    req.setValue(tz.identifier, forHTTPHeaderField: "X-Timezone")
    req.setValue("pt-BR", forHTTPHeaderField: "Accept-Language")
    req.setValue("application/json", forHTTPHeaderField: "Accept")

    let dataTask = URLSession.shared.dataTask(with: req) { [weak self] data, response, _ in
      guard let self = self else {
        task.setTaskCompleted(success: false)
        return
      }
      var fetched: [String: [String: Any]] = [:]
      if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode), let data {
        let parsed = try? JSONSerialization.jsonObject(with: data)
        let list = (parsed as? [[String: Any]]) ?? ((parsed as? [String: Any])?["items"] as? [[String: Any]])
        for item in list ?? [] {
          if let d = item["date"] as? String, d.count == 10 {
            fetched[d] = item
          }
        }
      }
      if !fetched.isEmpty {
        self.storeBackgroundLiturgy(fetched, today: today, defaults: defaults)
        self.reloadWidgets()
        task.setTaskCompleted(success: true)
      } else {
        // Fallback to /liturgy/today
        guard let todayUrl = URL(string: "\(baseUrl)/liturgy/today") else {
          task.setTaskCompleted(success: false)
          return
        }
        var todayReq = URLRequest(url: todayUrl)
        todayReq.timeoutInterval = 15
        todayReq.setValue(tz.identifier, forHTTPHeaderField: "X-Timezone")
        todayReq.setValue("pt-BR", forHTTPHeaderField: "Accept-Language")
        todayReq.setValue("application/json", forHTTPHeaderField: "Accept")
        URLSession.shared.dataTask(with: todayReq) { tData, tResp, _ in
          if let tHttp = tResp as? HTTPURLResponse, (200...299).contains(tHttp.statusCode),
             let tData,
             let obj = try? JSONSerialization.jsonObject(with: tData) as? [String: Any],
             (obj["date"] as? String) == today {
            self.storeBackgroundLiturgy([today: obj], today: today, defaults: defaults)
            self.reloadWidgets()
            task.setTaskCompleted(success: true)
          } else {
            task.setTaskCompleted(success: false)
          }
        }.resume()
      }
    }
    task.expirationHandler = {
      dataTask.cancel()
    }
    dataTask.resume()
  }

  private func storeBackgroundLiturgy(_ fetched: [String: [String: Any]], today: String, defaults: UserDefaults) {
    var cacheDict: [String: String] = [:]
    if let raw = defaults.string(forKey: widgetBgLiturgyCacheKey),
       let data = raw.data(using: .utf8),
       let existing = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
      cacheDict = existing
    }
    for (dateKey, obj) in fetched {
      if let itemData = try? JSONSerialization.data(withJSONObject: obj),
         let itemStr = String(data: itemData, encoding: .utf8) {
        cacheDict[dateKey] = itemStr
      }
    }
    if let outData = try? JSONSerialization.data(withJSONObject: cacheDict),
       let outStr = String(data: outData, encoding: .utf8) {
      defaults.set(outStr, forKey: widgetBgLiturgyCacheKey)
    }
    // Also patch the snapshot's days in place when matching dates exist so WidgetKit updates immediately.
    if let rawSnap = defaults.string(forKey: widgetSnapshotKey),
       let snapData = rawSnap.data(using: .utf8),
       var snap = try? JSONSerialization.jsonObject(with: snapData) as? [String: Any],
       var days = snap["days"] as? [[String: Any]] {
      for i in 0..<days.count {
        guard let dKey = days[i]["date"] as? String, let obj = fetched[dKey] else { continue }
        days[i]["title"] = obj["title"]
        days[i]["vestmentColor"] = obj["color"]
        if let groups = obj["groups"] as? [[String: Any]] {
          for g in groups {
            if (g["kind"] as? String) == "GOSPEL",
               let items = g["items"] as? [[String: Any]],
               let first = items.first {
              let rawText = ((first["text"] as? String) ?? "")
                .components(separatedBy: .whitespacesAndNewlines)
                .filter { !$0.isEmpty }
                .joined(separator: " ")
              let excerpt = rawText.count <= 280 ? rawText : String(rawText.prefix(280)).trimmingCharacters(in: .whitespaces) + "…"
              days[i]["gospel"] = [
                "reference": (first["reference"] as? String) ?? "",
                "excerpt": excerpt,
              ]
            } else if (g["kind"] as? String) == "PSALM",
                      let items = g["items"] as? [[String: Any]],
                      let refrain = items.first?["refrain"] as? String,
                      !refrain.isEmpty {
              days[i]["psalmRefrain"] = refrain
            }
          }
        }
        if let src = obj["source"] as? [String: Any] {
          days[i]["source"] = src
        }
      }
      snap["days"] = days
      if let updatedData = try? JSONSerialization.data(withJSONObject: snap),
         let updatedStr = String(data: updatedData, encoding: .utf8) {
        defaults.set(updatedStr, forKey: widgetSnapshotKey)
        defaults.set(today, forKey: widgetLastBgSyncDateKey)
      }
    }
  }
}
