import SwiftUI
import WidgetKit

struct WidgetSnapshotActivePrayer: Codable {
  let devotion: String
  let mysteryType: String?
  let currentStep: Int
  let totalSteps: Int
}

struct WidgetSnapshotWeekDay: Codable {
  let date: String
  let weekday: String
  let completed: Bool
}

struct WidgetSnapshotGospel: Codable {
  let reference: String?
  let excerpt: String?
}

struct WidgetSnapshotDay: Codable {
  let date: String
  let season: String
  let seasonLabel: String
  let title: String?
  let vestmentColor: String?
  let mysteryType: String
  let mysteryLabel: String
  let mysteryFruit: String?
  let devotion: String
  let devotionLabel: String?
  let gospel: WidgetSnapshotGospel?
}

struct HomeWidgetSnapshotPayload: Codable {
  let schemaVersion: Int
  let generatedAt: String
  let timeZone: String
  let palette: String
  let greeting: String?
  let preferredDevotion: String
  let completedToday: Bool
  let activePrayer: WidgetSnapshotActivePrayer?
  let pinnedIntention: String?
  let week: [WidgetSnapshotWeekDay]
  let days: [WidgetSnapshotDay]
}

struct ChapelWidgetEntry: TimelineEntry {
  let date: Date
  let snapshot: HomeWidgetSnapshotPayload?
  let day: WidgetSnapshotDay?
  let isExpired: Bool
}

enum ChapelPaletteTheme {
  case chapelGreen(dark: Bool)
  case warmPaper
  case dark

  static func resolve(palette: String, colorScheme: ColorScheme) -> ChapelPaletteTheme {
    switch palette {
    case "warmPaper":
      return .warmPaper
    case "systemAuto":
      return colorScheme == .dark ? .dark : .warmPaper
    default:
      return .chapelGreen(dark: colorScheme == .dark)
    }
  }

  var background: Color {
    switch self {
    case .chapelGreen(let dark):
      return dark ? Color(red: 0.063, green: 0.082, blue: 0.075) : Color(red: 0.114, green: 0.161, blue: 0.153)
    case .warmPaper:
      return Color(red: 0.953, green: 0.925, blue: 0.875)
    case .dark:
      return Color(red: 0.090, green: 0.098, blue: 0.086)
    }
  }

  var ink: Color {
    switch self {
    case .warmPaper:
      return Color(red: 0.129, green: 0.110, blue: 0.094)
    case .chapelGreen, .dark:
      return Color(red: 0.965, green: 0.937, blue: 0.886)
    }
  }

  var muted: Color {
    switch self {
    case .warmPaper:
      return Color(red: 0.396, green: 0.365, blue: 0.333)
    case .chapelGreen, .dark:
      return Color(red: 0.784, green: 0.753, blue: 0.698)
    }
  }

  var accent: Color {
    switch self {
    case .warmPaper:
      return Color(red: 0.463, green: 0.333, blue: 0.129)
    case .chapelGreen, .dark:
      return Color(red: 0.906, green: 0.831, blue: 0.655)
    }
  }

  var oxblood: Color {
    switch self {
    case .warmPaper:
      return Color(red: 0.506, green: 0.149, blue: 0.220)
    case .chapelGreen, .dark:
      return Color(red: 0.788, green: 0.435, blue: 0.490)
    }
  }

  func vestmentColor(_ raw: String?) -> Color {
    switch raw {
    case "green":
      return self.isDarkSurface ? Color(red: 0.537, green: 0.647, blue: 0.573) : Color(red: 0.247, green: 0.353, blue: 0.286)
    case "red":
      return oxblood
    case "purple":
      return self.isDarkSurface ? Color(red: 0.663, green: 0.608, blue: 0.769) : Color(red: 0.361, green: 0.290, blue: 0.447)
    case "rose":
      return Color(red: 0.710, green: 0.420, blue: 0.478)
    default:
      return accent
    }
  }

  var isDarkSurface: Bool {
    switch self {
    case .warmPaper: return false
    case .chapelGreen, .dark: return true
    }
  }
}

enum WidgetSnapshotStore {
  static let appGroup = "group.com.evangelizae.app"
  static let snapshotKey = "snapshot"
  static let saoPauloTZ = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone(secondsFromGMT: -3 * 3600)!

  static func load() -> HomeWidgetSnapshotPayload? {
    guard let defaults = UserDefaults(suiteName: appGroup),
          let raw = defaults.string(forKey: snapshotKey),
          let data = raw.data(using: .utf8),
          let payload = try? JSONDecoder().decode(HomeWidgetSnapshotPayload.self, from: data),
          payload.schemaVersion == 1
    else {
      return nil
    }
    return payload
  }

  static func dateKey(for date: Date) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = saoPauloTZ
    let comps = cal.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
  }

  static func nextMidnight(after date: Date) -> Date {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = saoPauloTZ
    let startOfToday = cal.startOfDay(for: date)
    return cal.date(byAdding: .day, value: 1, to: startOfToday) ?? date.addingTimeInterval(3600 * 24)
  }

  static func entry(for date: Date, payload: HomeWidgetSnapshotPayload?) -> ChapelWidgetEntry {
    guard let payload else {
      return ChapelWidgetEntry(date: date, snapshot: nil, day: nil, isExpired: false)
    }
    let key = dateKey(for: date)
    let matched = payload.days.first { $0.date == key }
    return ChapelWidgetEntry(
      date: date,
      snapshot: payload,
      day: matched,
      isExpired: matched == nil
    )
  }
}

struct ChapelTimelineProvider: TimelineProvider {
  func placeholder(in context: Context) -> ChapelWidgetEntry {
    ChapelWidgetEntry(date: Date(), snapshot: nil, day: nil, isExpired: false)
  }

  func getSnapshot(in context: Context, completion: @escaping (ChapelWidgetEntry) -> Void) {
    let payload = WidgetSnapshotStore.load()
    completion(WidgetSnapshotStore.entry(for: Date(), payload: payload))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ChapelWidgetEntry>) -> Void) {
    let now = Date()
    let payload = WidgetSnapshotStore.load()
    var entries: [ChapelWidgetEntry] = [WidgetSnapshotStore.entry(for: now, payload: payload)]

    var cursor = WidgetSnapshotStore.nextMidnight(after: now)
    for _ in 0..<6 {
      entries.append(WidgetSnapshotStore.entry(for: cursor, payload: payload))
      cursor = WidgetSnapshotStore.nextMidnight(after: cursor)
    }

    let reloadDate = WidgetSnapshotStore.nextMidnight(after: now)
    completion(Timeline(entries: entries, policy: .after(reloadDate)))
  }
}

extension View {
  @ViewBuilder
  func chapelWidgetBackground(_ color: Color) -> some View {
    if #available(iOS 17.0, *) {
      self.containerBackground(color, for: .widget)
    } else {
      self.background(color)
    }
  }
}
