import SwiftUI
import WidgetKit

struct WidgetSnapshotActivePrayer: Codable {
  let devotion: String
  let mysteryType: String?
  let currentStep: Int
  let totalSteps: Int
  let positionLabel: String?
  let activeDecade: Int?
  let activeBeadInDecade: Int?
  let totalBeadsInDecade: Int?
  let activeMysteryName: String?
  let activeMysteryFruit: String?
}

struct WidgetSnapshotWeekDay: Codable {
  let date: String
  let weekday: String
  let completed: Bool
  let isToday: Bool?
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
  let decades: [String]?
  let psalmRefrain: String?
  let devotion: String
  let devotionLabel: String?
  let gospel: WidgetSnapshotGospel?
}

struct HomeWidgetSnapshotPayload: Codable {
  let schemaVersion: Int
  let generatedAt: String
  let timeZone: String
  let palette: String
  let firstName: String?
  let greeting: String?
  let preferredDevotion: String
  let completedToday: Bool
  let prayedDaysThisWeek: Int?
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

  /// Computes a fresh time-of-day greeting at timeline evaluation time.
  var liveGreeting: String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = WidgetSnapshotStore.saoPauloTZ
    let hour = cal.component(.hour, from: date)
    let base: String = {
      switch hour {
      case 0...4: return "Boa madrugada"
      case 5...11: return "Bom dia"
      case 12...17: return "Boa tarde"
      default: return "Boa noite"
      }
    }()
    if let name = snapshot?.firstName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
      return "\(base), \(name)."
    }
    return snapshot?.greeting ?? "\(base)."
  }

  var prayedCount: Int {
    snapshot?.prayedDaysThisWeek ?? snapshot?.week.filter(\.completed).count ?? 0
  }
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

  var backgroundGradient: LinearGradient {
    switch self {
    case .chapelGreen(let dark):
      let top = dark ? Color(red: 0.075, green: 0.102, blue: 0.094) : Color(red: 0.118, green: 0.169, blue: 0.157)
      let bottom = dark ? Color(red: 0.043, green: 0.059, blue: 0.055) : Color(red: 0.078, green: 0.118, blue: 0.110)
      return LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
    case .warmPaper:
      return LinearGradient(
        colors: [Color(red: 0.980, green: 0.961, blue: 0.918), Color(red: 0.937, green: 0.902, blue: 0.839)],
        startPoint: .top,
        endPoint: .bottom
      )
    case .dark:
      return LinearGradient(
        colors: [Color(red: 0.106, green: 0.114, blue: 0.098), Color(red: 0.071, green: 0.078, blue: 0.067)],
        startPoint: .top,
        endPoint: .bottom
      )
    }
  }

  var innerSurface: Color {
    switch self {
    case .chapelGreen:
      return Color(red: 0.133, green: 0.184, blue: 0.173)
    case .warmPaper:
      return Color(red: 0.910, green: 0.867, blue: 0.792)
    case .dark:
      return Color(red: 0.133, green: 0.141, blue: 0.122)
    }
  }

  var chipBackground: Color {
    switch self {
    case .chapelGreen:
      return Color(red: 0.161, green: 0.220, blue: 0.208)
    case .warmPaper:
      return Color(red: 0.910, green: 0.867, blue: 0.792)
    case .dark:
      return Color(red: 0.169, green: 0.169, blue: 0.141)
    }
  }

  var rule: Color {
    switch self {
    case .chapelGreen:
      return Color(red: 0.906, green: 0.831, blue: 0.655).opacity(0.24)
    case .warmPaper:
      return Color(red: 0.847, green: 0.796, blue: 0.722)
    case .dark:
      return Color(red: 0.271, green: 0.259, blue: 0.224)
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
      return Color(red: 0.831, green: 0.486, blue: 0.541)
    }
  }

  var ctaFill: Color {
    Color(red: 0.506, green: 0.149, blue: 0.220)
  }

  var ctaLedge: Color {
    Color(red: 0.373, green: 0.090, blue: 0.149)
  }

  var onCta: Color {
    Color(red: 1.0, green: 0.980, blue: 0.941)
  }

  func vestmentColor(_ raw: String?) -> Color {
    switch raw {
    case "green":
      return isDarkSurface ? Color(red: 0.537, green: 0.647, blue: 0.573) : Color(red: 0.247, green: 0.353, blue: 0.286)
    case "red":
      return oxblood
    case "purple":
      return isDarkSurface ? Color(red: 0.663, green: 0.608, blue: 0.769) : Color(red: 0.361, green: 0.290, blue: 0.447)
    case "rose":
      return isDarkSurface ? Color(red: 0.875, green: 0.522, blue: 0.541) : Color(red: 0.620, green: 0.278, blue: 0.357)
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

/// Vector pointed-arch doorway and cross emblem tinted to match the active
/// widget palette (legible on both dark chapel green and warm ivory paper).
struct ChapelArchEmblemView: View {
  let theme: ChapelPaletteTheme
  var size: CGFloat = 18

  var body: some View {
    Canvas { context, canvasSize in
      let s = canvasSize.width / 24.0
      var arch = Path()
      arch.move(to: CGPoint(x: 5.5 * s, y: 20.5 * s))
      arch.addLine(to: CGPoint(x: 5.5 * s, y: 11.2 * s))
      arch.addCurve(
        to: CGPoint(x: 12.0 * s, y: 3.3 * s),
        control1: CGPoint(x: 5.5 * s, y: 7.6 * s),
        control2: CGPoint(x: 8.1 * s, y: 4.9 * s)
      )
      arch.addCurve(
        to: CGPoint(x: 18.5 * s, y: 11.2 * s),
        control1: CGPoint(x: 15.9 * s, y: 4.9 * s),
        control2: CGPoint(x: 18.5 * s, y: 7.6 * s)
      )
      arch.addLine(to: CGPoint(x: 18.5 * s, y: 20.5 * s))
      context.stroke(arch, with: .color(theme.accent), style: StrokeStyle(lineWidth: 1.7 * s, lineCap: .round, lineJoin: .round))

      var cross = Path()
      cross.move(to: CGPoint(x: 12.0 * s, y: 8.2 * s))
      cross.addLine(to: CGPoint(x: 12.0 * s, y: 16.0 * s))
      cross.move(to: CGPoint(x: 9.2 * s, y: 11.0 * s))
      cross.addLine(to: CGPoint(x: 14.8 * s, y: 11.0 * s))
      context.stroke(cross, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.7 * s, lineCap: .round))
    }
    .frame(width: size, height: size)
  }
}

/// Tactile oxblood pill echoing `ChapelPrimaryButton` with subtle bottom ledge.
struct ChapelActionPill: View {
  let title: String
  let theme: ChapelPaletteTheme
  var fontSize: CGFloat = 11.5

  var body: some View {
    Text(title)
      .font(.system(size: fontSize, weight: .bold))
      .foregroundColor(theme.onCta)
      .padding(.horizontal, 12)
      .padding(.vertical, 5)
      .background(
        ZStack {
          Capsule().fill(theme.ctaLedge).offset(y: 1.8)
          Capsule().fill(theme.ctaFill)
        }
      )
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

    // Schedule greeting rollover refreshes + midnight day transitions.
    var cursor = WidgetSnapshotStore.nextMidnight(after: now)
    for _ in 0..<6 {
      entries.append(WidgetSnapshotStore.entry(for: cursor, payload: payload))
      cursor = WidgetSnapshotStore.nextMidnight(after: cursor)
    }

    let reloadDate = min(now.addingTimeInterval(3600 * 3), WidgetSnapshotStore.nextMidnight(after: now))
    completion(Timeline(entries: entries, policy: .after(reloadDate)))
  }
}

extension View {
  @ViewBuilder
  func chapelWidgetBackground(_ theme: ChapelPaletteTheme) -> some View {
    if #available(iOS 17.0, *) {
      self.containerBackground(for: .widget) {
        theme.backgroundGradient
      }
    } else {
      self.background(theme.backgroundGradient)
    }
  }

  @ViewBuilder
  func chapelClearWidgetBackground() -> some View {
    if #available(iOS 17.0, *) {
      self.containerBackground(Color.clear, for: .widget)
    } else {
      self.background(Color.clear)
    }
  }
}
