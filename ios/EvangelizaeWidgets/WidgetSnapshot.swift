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

struct WidgetSnapshotSource: Codable {
  let provider: String?
  let fetchedAt: String?
  let freshness: String?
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
  let source: WidgetSnapshotSource?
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
    cal.timeZone = WidgetSnapshotStore.resolvedTimeZone(snapshot?.timeZone)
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
    switch raw?.lowercased() {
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

/// Vector pointed-arch doorway, Marian crown, and curved AM monogram emblem
/// tinted to match the active widget palette (legible on both dark chapel green
/// and warm ivory paper).
struct ChapelArchEmblemView: View {
  let theme: ChapelPaletteTheme
  var size: CGFloat = 18

  var body: some View {
    Canvas { context, canvasSize in
      let s = canvasSize.width / 24.0
      var arch = Path()
      arch.move(to: CGPoint(x: 5.0 * s, y: 19.6 * s))
      arch.addLine(to: CGPoint(x: 5.0 * s, y: 11.2 * s))
      arch.addCurve(
        to: CGPoint(x: 12.0 * s, y: 3.0 * s),
        control1: CGPoint(x: 5.0 * s, y: 7.4 * s),
        control2: CGPoint(x: 7.8 * s, y: 4.6 * s)
      )
      arch.addCurve(
        to: CGPoint(x: 19.0 * s, y: 11.2 * s),
        control1: CGPoint(x: 16.2 * s, y: 4.6 * s),
        control2: CGPoint(x: 19.0 * s, y: 7.4 * s)
      )
      arch.addLine(to: CGPoint(x: 19.0 * s, y: 19.6 * s))
      arch.move(to: CGPoint(x: 3.8 * s, y: 19.8 * s))
      arch.addLine(to: CGPoint(x: 20.2 * s, y: 19.8 * s))
      context.stroke(arch, with: .color(theme.accent), style: StrokeStyle(lineWidth: 1.6 * s, lineCap: .round, lineJoin: .round))

      var crown = Path()
      crown.move(to: CGPoint(x: 9.8 * s, y: 8.7 * s))
      crown.addLine(to: CGPoint(x: 9.4 * s, y: 7.1 * s))
      crown.addLine(to: CGPoint(x: 11.0 * s, y: 7.8 * s))
      crown.addLine(to: CGPoint(x: 12.0 * s, y: 6.3 * s))
      crown.addLine(to: CGPoint(x: 13.0 * s, y: 7.8 * s))
      crown.addLine(to: CGPoint(x: 14.6 * s, y: 7.1 * s))
      crown.addLine(to: CGPoint(x: 14.2 * s, y: 8.7 * s))
      crown.closeSubpath()
      context.fill(crown, with: .color(theme.accent))

      var uncialM = Path()
      uncialM.move(to: CGPoint(x: 8.1 * s, y: 16.9 * s))
      uncialM.addCurve(
        to: CGPoint(x: 10.8 * s, y: 13.3 * s),
        control1: CGPoint(x: 7.9 * s, y: 13.6 * s),
        control2: CGPoint(x: 9.5 * s, y: 12.8 * s)
      )
      uncialM.addCurve(
        to: CGPoint(x: 12.0 * s, y: 16.9 * s),
        control1: CGPoint(x: 11.6 * s, y: 13.7 * s),
        control2: CGPoint(x: 12.0 * s, y: 14.6 * s)
      )
      uncialM.addCurve(
        to: CGPoint(x: 13.2 * s, y: 13.3 * s),
        control1: CGPoint(x: 12.0 * s, y: 14.6 * s),
        control2: CGPoint(x: 12.4 * s, y: 13.7 * s)
      )
      uncialM.addCurve(
        to: CGPoint(x: 15.9 * s, y: 16.9 * s),
        control1: CGPoint(x: 14.5 * s, y: 12.8 * s),
        control2: CGPoint(x: 16.1 * s, y: 13.6 * s)
      )
      context.stroke(uncialM, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.35 * s, lineCap: .round, lineJoin: .round))

      var archA = Path()
      archA.move(to: CGPoint(x: 10.0 * s, y: 16.9 * s))
      archA.addCurve(
        to: CGPoint(x: 12.0 * s, y: 10.6 * s),
        control1: CGPoint(x: 10.4 * s, y: 13.8 * s),
        control2: CGPoint(x: 10.9 * s, y: 10.6 * s)
      )
      archA.addCurve(
        to: CGPoint(x: 14.0 * s, y: 16.9 * s),
        control1: CGPoint(x: 13.1 * s, y: 10.6 * s),
        control2: CGPoint(x: 13.6 * s, y: 13.8 * s)
      )
      context.stroke(archA, with: .color(theme.ink), style: StrokeStyle(lineWidth: 1.35 * s, lineCap: .round, lineJoin: .round))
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
  static let appGroup = "group.dev.ximarelli.evangelizae"
  static let snapshotKey = "snapshot"
  static let apiBaseUrlKey = "api_base_url"
  static let lastBgSyncDateKey = "last_bg_sync_date"
  static let bgLiturgyCacheKey = "bg_liturgy_cache_json"
  static let defaultApiBaseUrl = "https://api.evangelizae.com/api/v1"
  static let saoPauloTZ = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone(secondsFromGMT: -3 * 3600)!

  static func isValidIanaTimeZone(_ candidate: String?) -> Bool {
    guard let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
      return false
    }
    let lower = trimmed.lowercased()
    if lower.hasPrefix("+") || lower.hasPrefix("-") || lower.hasPrefix("gmt") || lower.hasPrefix("utc+") || lower.hasPrefix("utc-") {
      return false
    }
    if trimmed != "UTC" && !trimmed.contains("/") {
      return false
    }
    return TimeZone(identifier: trimmed) != nil
  }

  static func resolvedTimeZone(_ candidate: String? = nil) -> TimeZone {
    if let candidate, isValidIanaTimeZone(candidate), let tz = TimeZone(identifier: candidate.trimmingCharacters(in: .whitespacesAndNewlines)) {
      return tz
    }
    let current = TimeZone.current.identifier
    if isValidIanaTimeZone(current), let tz = TimeZone(identifier: current) {
      return tz
    }
    return saoPauloTZ
  }

  static func resolveApiBaseUrl(_ raw: String) -> String {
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

  static func dateKey(for date: Date, timeZone: TimeZone? = nil) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone ?? resolvedTimeZone()
    let comps = cal.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
  }

  static func addDays(_ dateKey: String, days: Int) -> String {
    guard let date = parseUtcNoon(dateKey) else { return dateKey }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    guard let next = cal.date(byAdding: .day, value: days, to: date) else { return dateKey }
    return formatUtcDateKey(next)
  }

  private static func parseUtcNoon(_ dateKey: String) -> Date? {
    let parts = dateKey.split(separator: "-")
    guard parts.count == 3, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else {
      return nil
    }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    return cal.date(from: DateComponents(year: y, month: m, day: d, hour: 12))
  }

  private static func formatUtcDateKey(_ date: Date) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let comps = cal.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
  }

  private static func calendarDayDifference(earlier: String, later: String) -> Int {
    guard let a = parseUtcNoon(earlier), let b = parseUtcNoon(later) else { return 0 }
    return Int((b.timeIntervalSince(a) / 86400.0).rounded())
  }

  private static func weekdayLabel(for dateKey: String) -> String {
    let labels = ["D", "S", "T", "Q", "Q", "S", "S"]
    guard let date = parseUtcNoon(dateKey) else { return "•" }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let dow = cal.component(.weekday, from: date) // 1 = Sunday .. 7 = Saturday
    return labels[max(0, min(6, dow - 1))]
  }

  static func nextMidnight(after date: Date, timeZone: TimeZone? = nil) -> Date {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone ?? resolvedTimeZone()
    let startOfToday = cal.startOfDay(for: date)
    return cal.date(byAdding: .day, value: 1, to: startOfToday) ?? date.addingTimeInterval(3600 * 24)
  }

  private static func nextDaypartBoundary(after date: Date, timeZone: TimeZone) -> Date? {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let startOfToday = cal.startOfDay(for: date)
    let boundaries = [5, 12, 18]
    for hour in boundaries {
      if let candidate = cal.date(byAdding: .hour, value: hour, to: startOfToday), candidate > date {
        return candidate
      }
    }
    return nil
  }

  private static func rolledWeek(from existing: [WidgetSnapshotWeekDay], todayKey: String) -> (week: [WidgetSnapshotWeekDay], didRoll: Bool) {
    guard existing.count == 7, let lastDate = existing.last?.date, lastDate < todayKey else {
      return (existing, false)
    }
    let diff = calendarDayDifference(earlier: lastDate, later: todayKey)
    var byDate: [String: Bool] = [:]
    for item in existing {
      byDate[item.date] = item.completed
    }
    var rolled: [WidgetSnapshotWeekDay] = []
    for offset in stride(from: 6, through: 0, by: -1) {
      let key = addDays(todayKey, days: -offset)
      let completed = (diff >= 1 && diff <= 6) ? (byDate[key] ?? false) : false
      rolled.append(
        WidgetSnapshotWeekDay(
          date: key,
          weekday: weekdayLabel(for: key),
          completed: completed,
          isToday: offset == 0
        )
      )
    }
    return (rolled, true)
  }

  static func entry(for date: Date, payload: HomeWidgetSnapshotPayload?) -> ChapelWidgetEntry {
    guard let payload else {
      return ChapelWidgetEntry(date: date, snapshot: nil, day: nil, isExpired: false)
    }
    let tz = resolvedTimeZone(payload.timeZone)
    let key = dateKey(for: date, timeZone: tz)
    let matched = payload.days.first { $0.date == key }
    let (week, didRoll) = rolledWeek(from: payload.week, todayKey: key)
    let effectivePayload: HomeWidgetSnapshotPayload
    if didRoll {
      effectivePayload = HomeWidgetSnapshotPayload(
        schemaVersion: payload.schemaVersion,
        generatedAt: payload.generatedAt,
        timeZone: payload.timeZone,
        palette: payload.palette,
        firstName: payload.firstName,
        greeting: payload.greeting,
        preferredDevotion: payload.preferredDevotion,
        completedToday: false,
        prayedDaysThisWeek: week.filter(\.completed).count,
        activePrayer: payload.activePrayer,
        pinnedIntention: payload.pinnedIntention,
        week: week,
        days: payload.days
      )
    } else {
      effectivePayload = payload
    }
    return ChapelWidgetEntry(
      date: date,
      snapshot: effectivePayload,
      day: matched,
      isExpired: matched == nil
    )
  }

  // MARK: - Liturgical Calendar & Rosary Helpers

  private static func easterSunday(year: Int) -> Date {
    let a = year % 19
    let b = year / 100
    let c = year % 100
    let d = b / 4
    let e = b % 4
    let f = (b + 8) / 25
    let g = (b - f + 1) / 3
    let h = (19 * a + b - d - g + 15) % 30
    let i = c / 4
    let k = c % 4
    let l = (32 + 2 * e + 2 * i - h - k) % 7
    let m = (a + 11 * h + 22 * l) / 451
    let month = (h + l - 7 * m + 114) / 31
    let day = (h + l - 7 * m + 114) % 31 + 1
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    return cal.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
  }

  private static func computeSeason(for dateKey: String) -> (String, String) {
    guard let target = parseUtcNoon(dateKey) else { return ("ordinary", "Tempo Comum") }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let year = cal.component(.year, from: target)
    for offset in -1...1 {
      let y = year + offset
      let easter = easterSunday(year: y)
      let ashWed = cal.date(byAdding: .day, value: -46, to: easter)!
      let pentecostPlus1 = cal.date(byAdding: .day, value: 50, to: easter)!
      let nov30 = cal.date(from: DateComponents(year: y, month: 11, day: 30, hour: 12))!
      let back = cal.component(.weekday, from: nov30) - 1
      let forward = (7 - back) % 7
      let adventStart = cal.date(byAdding: .day, value: forward < back ? forward : -back, to: nov30)!
      let epiphany = cal.date(from: DateComponents(year: y + 1, month: 1, day: 6, hour: 12))!
      let eDow = cal.component(.weekday, from: epiphany) - 1
      let baptism = eDow == 0
        ? cal.date(from: DateComponents(year: y + 1, month: 1, day: 7, hour: 12))!
        : cal.date(byAdding: .day, value: 7 - eDow, to: epiphany)!
      let baptismPlus1 = cal.date(byAdding: .day, value: 1, to: baptism)!
      let jan1 = cal.date(from: DateComponents(year: y, month: 1, day: 1, hour: 12))!
      let dec25 = cal.date(from: DateComponents(year: y, month: 12, day: 25, hour: 12))!

      let segments: [(String, String, Date, Date)] = [
        ("lent", "Quaresma", ashWed, easter),
        ("easter", "Tempo Pascal", easter, pentecostPlus1),
        ("advent", "Advento", adventStart, dec25),
        ("christmas", "Natal", dec25, baptismPlus1),
        ("ordinary", "Tempo Comum", jan1, ashWed),
        ("ordinary", "Tempo Comum", pentecostPlus1, adventStart),
      ]
      for seg in segments {
        if target >= seg.2 && target < seg.3 {
          return (seg.0, seg.1)
        }
      }
    }
    return ("ordinary", "Tempo Comum")
  }

  private static func computeMystery(for dateKey: String) -> (type: String, label: String, fruit: String, decades: [String]) {
    guard let date = parseUtcNoon(dateKey) else {
      return ("gloriosos", "Mistérios Gloriosos", "A virtude teologal da fé viva", [])
    }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    switch cal.component(.weekday, from: date) {
    case 2, 7: // Mon, Sat
      return ("gozosos", "Mistérios Gozosos", "A humildade cristã", [
        "A Anunciação do Anjo a Nossa Senhora",
        "A Visitação de Nossa Senhora a Santa Isabel",
        "O Nascimento de Nosso Senhor Jesus Cristo em Belém",
        "A Apresentação do Menino Jesus no Templo",
        "O Encontro do Menino Jesus no Templo entre os Doutores",
      ])
    case 3, 6: // Tue, Fri
      return ("dolorosos", "Mistérios Dolorosos", "A contrição pelos nossos pecados", [
        "A Agonia de Jesus no Jardim das Oliveiras",
        "A Flagelação de Nosso Senhor atado à Coluna",
        "A Coroação de Espinhos de Nosso Senhor",
        "Jesus carrega a Cruz a caminho do Calvário",
        "A Crucificação e Morte de Nosso Senhor Jesus Cristo",
      ])
    case 5: // Thu
      return ("luminosos", "Mistérios Luminosos", "A fidelidade às promessas do Batismo", [
        "O Batismo de Jesus no Rio Jordão",
        "A Autorrevelação nas Bodas de Caná",
        "O Anúncio do Reino de Deus e o Convite à Conversão",
        "A Transfiguração de Jesus no Monte Tabor",
        "A Instituição da Santíssima Eucaristia na Última Ceia",
      ])
    default: // Sun, Wed
      return ("gloriosos", "Mistérios Gloriosos", "A virtude teologal da fé viva", [
        "A Triunfante Ressurreição de Jesus Cristo",
        "A Ascensão de Nosso Senhor ao Céu",
        "A Vinda do Espírito Santo sobre os Apóstolos no Pentecostes",
        "A Assunção de Nossa Senhora em Corpo e Alma ao Céu",
        "A Coroação de Nossa Senhora como Rainha do Céu e da Terra",
      ])
    }
  }

  private static func devotionLabel(_ devotion: String) -> String {
    switch devotion {
    case "sao_jose": return "Terço de São José"
    case "lagrimas": return "Coroa das Lágrimas"
    default: return "Santo Rosário"
    }
  }

  private static func truncate(_ raw: String, limit: Int) -> String? {
    let collapsed = raw
      .components(separatedBy: .whitespacesAndNewlines)
      .filter { !$0.isEmpty }
      .joined(separator: " ")
    guard !collapsed.isEmpty else { return nil }
    if collapsed.count <= limit { return collapsed }
    let prefix = String(collapsed.prefix(limit))
    if let lastSpace = prefix.lastIndex(of: " ") {
      return String(prefix[..<lastSpace]).trimmingCharacters(in: .whitespaces) + "…"
    }
    return prefix.trimmingCharacters(in: .whitespaces) + "…"
  }

  private static func gospelTier(_ item: [String: Any]) -> Int {
    let raw = "\((item["title"] as? String) ?? "") \((item["reference"] as? String) ?? "")"
      .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
    let hasLong = raw.range(of: "\\b(long[ao]|complet[ao]|extens[ao]|integral)\\b", options: .regularExpression) != nil
    let hasShort = raw.range(of: "\\b(breve|curt[ao]|reduzid[ao]|resumid[ao])\\b", options: .regularExpression) != nil
    if hasLong && !hasShort { return 1 }
    if hasShort && !hasLong { return -1 }
    return 0
  }

  private static func extractGospel(from obj: [String: Any]) -> WidgetSnapshotGospel? {
    guard let groups = obj["groups"] as? [[String: Any]] else { return nil }
    var candidates: [[String: Any]] = []
    for g in groups where (g["kind"] as? String) == "GOSPEL" {
      if let items = g["items"] as? [[String: Any]] {
        candidates.append(contentsOf: items)
      }
    }
    guard var best = candidates.first else { return nil }
    var bestTier = gospelTier(best)
    var bestLen = ((best["text"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).count
    for c in candidates.dropFirst() {
      let tier = gospelTier(c)
      let len = ((c["text"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).count
      if tier > bestTier || (tier == bestTier && len > bestLen) {
        best = c
        bestTier = tier
        bestLen = len
      }
    }
    let ref = (best["reference"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
    let excerpt = (best["text"] as? String).flatMap { truncate($0, limit: 280) }
    return WidgetSnapshotGospel(
      reference: (ref?.isEmpty == false) ? ref : nil,
      excerpt: excerpt
    )
  }

  private static func extractPsalmRefrain(from obj: [String: Any]) -> String? {
    guard let groups = obj["groups"] as? [[String: Any]] else { return nil }
    for g in groups where (g["kind"] as? String) == "PSALM" {
      if let first = (g["items"] as? [[String: Any]])?.first,
         let refrain = first["refrain"] as? String {
        return truncate(refrain, limit: 180)
      }
    }
    return nil
  }

  private static func isValidDailyLiturgy(_ obj: [String: Any], expectedDate: String) -> Bool {
    guard (obj["date"] as? String) == expectedDate,
          let title = (obj["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
          !title.isEmpty,
          let color = obj["color"] as? String,
          ["GREEN", "WHITE", "RED", "PURPLE", "ROSE"].contains(color),
          obj["prayers"] is [String: Any],
          let groups = obj["groups"] as? [[String: Any]], !groups.isEmpty,
          let source = obj["source"] as? [String: Any],
          let provider = (source["provider"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
          !provider.isEmpty,
          source["fetchedAt"] is String,
          let freshness = source["freshness"] as? String,
          ["LIVE", "CACHED"].contains(freshness)
    else { return false }
    return true
  }

  static func needsRefresh(payload: HomeWidgetSnapshotPayload, todayKey: String, lastBgSyncDate: String?) -> Bool {
    guard let todayDay = payload.days.first(where: { $0.date == todayKey }) else { return true }
    let hasTitle = !(todayDay.title?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    let hasExcerpt = !(todayDay.gospel?.excerpt?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    if !hasTitle || !hasExcerpt { return true }
    if lastBgSyncDate != todayKey {
      if payload.days.first?.date != todayKey { return true }
      var count = 0
      for offset in 0..<7 {
        let k = addDays(todayKey, days: offset)
        if let d = payload.days.first(where: { $0.date == k }),
           !(d.gospel?.excerpt?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) {
          count += 1
        }
      }
      if count < 2 { return true }
    }
    return false
  }

  static func refreshIfNeeded(now: Date, completion: @escaping (HomeWidgetSnapshotPayload?) -> Void) {
    guard let defaults = UserDefaults(suiteName: appGroup),
          let payload = load()
    else {
      completion(nil)
      return
    }
    let tz = resolvedTimeZone(payload.timeZone)
    let today = dateKey(for: now, timeZone: tz)
    let lastSync = defaults.string(forKey: lastBgSyncDateKey)
    let rawBase = defaults.object(forKey: apiBaseUrlKey) as? String ?? defaultApiBaseUrl
    let baseUrl = resolveApiBaseUrl(rawBase)
    guard !baseUrl.isEmpty, needsRefresh(payload: payload, todayKey: today, lastBgSyncDate: lastSync) else {
      completion(payload)
      return
    }

    let config = URLSessionConfiguration.ephemeral
    config.timeoutIntervalForRequest = 10
    config.timeoutIntervalForResource = 10
    let session = URLSession(configuration: config)

    let fetchTodayFallback: () -> Void = {
      guard let todayUrl = URL(string: "\(baseUrl)/liturgy/today") else {
        completion(payload)
        return
      }
      var req = URLRequest(url: todayUrl)
      req.setValue(tz.identifier, forHTTPHeaderField: "X-Timezone")
      req.setValue("pt-BR", forHTTPHeaderField: "Accept-Language")
      req.setValue("application/json", forHTTPHeaderField: "Accept")
      session.dataTask(with: req) { data, response, _ in
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let data,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              isValidDailyLiturgy(obj, expectedDate: today)
        else {
          completion(payload)
          return
        }
        let updated = applyFetched([today: obj], to: payload, todayKey: today, timeZone: tz, now: now, defaults: defaults)
        completion(updated ?? payload)
      }.resume()
    }

    guard let windowUrl = URL(string: "\(baseUrl)/liturgy/window?from=\(today)&days=7") else {
      fetchTodayFallback()
      return
    }
    var req = URLRequest(url: windowUrl)
    req.setValue(tz.identifier, forHTTPHeaderField: "X-Timezone")
    req.setValue("pt-BR", forHTTPHeaderField: "Accept-Language")
    req.setValue("application/json", forHTTPHeaderField: "Accept")
    session.dataTask(with: req) { data, response, _ in
      var fetched: [String: [String: Any]] = [:]
      if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode), let data {
        let jsonObj = try? JSONSerialization.jsonObject(with: data)
        let list: [[String: Any]]? = (jsonObj as? [[String: Any]]) ?? ((jsonObj as? [String: Any])?["items"] as? [[String: Any]])
        if let list {
          for item in list {
            if let d = item["date"] as? String, isValidDailyLiturgy(item, expectedDate: d) {
              fetched[d] = item
            }
          }
        }
      } else if let http = response as? HTTPURLResponse, http.statusCode == 400 {
        completion(payload)
        return
      }
      if fetched.isEmpty {
        fetchTodayFallback()
        return
      }
      let updated = applyFetched(fetched, to: payload, todayKey: today, timeZone: tz, now: now, defaults: defaults)
      completion(updated ?? payload)
    }.resume()
  }

  private static func applyFetched(
    _ fetched: [String: [String: Any]],
    to existing: HomeWidgetSnapshotPayload,
    todayKey: String,
    timeZone: TimeZone,
    now: Date,
    defaults: UserDefaults
  ) -> HomeWidgetSnapshotPayload? {
    let (week, didRoll) = rolledWeek(from: existing.week, todayKey: todayKey)
    let completedToday = didRoll ? false : existing.completedToday
    let prayedCount = week.filter(\.completed).count
    var existingByDate: [String: WidgetSnapshotDay] = [:]
    for d in existing.days { existingByDate[d.date] = d }

    var newDays: [WidgetSnapshotDay] = []
    for offset in 0..<7 {
      let key = addDays(todayKey, days: offset)
      let season = computeSeason(for: key)
      let mystery = computeMystery(for: key)
      let dev = existing.preferredDevotion
      if let obj = fetched[key] {
        let srcObj = obj["source"] as? [String: Any]
        let source = srcObj.map {
          WidgetSnapshotSource(
            provider: $0["provider"] as? String,
            fetchedAt: $0["fetchedAt"] as? String,
            freshness: $0["freshness"] as? String
          )
        }
        newDays.append(
          WidgetSnapshotDay(
            date: key,
            season: season.0,
            seasonLabel: season.1,
            title: obj["title"] as? String,
            vestmentColor: obj["color"] as? String,
            mysteryType: mystery.type,
            mysteryLabel: mystery.label,
            mysteryFruit: mystery.fruit,
            decades: mystery.decades,
            psalmRefrain: extractPsalmRefrain(from: obj),
            devotion: dev,
            devotionLabel: devotionLabel(dev),
            gospel: extractGospel(from: obj),
            source: source
          )
        )
      } else if let prev = existingByDate[key] {
        newDays.append(
          WidgetSnapshotDay(
            date: key,
            season: season.0,
            seasonLabel: season.1,
            title: prev.title,
            vestmentColor: prev.vestmentColor,
            mysteryType: mystery.type,
            mysteryLabel: mystery.label,
            mysteryFruit: mystery.fruit,
            decades: mystery.decades,
            psalmRefrain: prev.psalmRefrain,
            devotion: dev,
            devotionLabel: devotionLabel(dev),
            gospel: prev.gospel,
            source: prev.source
          )
        )
      } else {
        newDays.append(
          WidgetSnapshotDay(
            date: key,
            season: season.0,
            seasonLabel: season.1,
            title: nil,
            vestmentColor: nil,
            mysteryType: mystery.type,
            mysteryLabel: mystery.label,
            mysteryFruit: mystery.fruit,
            decades: mystery.decades,
            psalmRefrain: nil,
            devotion: dev,
            devotionLabel: devotionLabel(dev),
            gospel: nil,
            source: nil
          )
        )
      }
    }

    let isoFormatter = ISO8601DateFormatter()
    isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let updated = HomeWidgetSnapshotPayload(
      schemaVersion: 1,
      generatedAt: isoFormatter.string(from: now),
      timeZone: timeZone.identifier,
      palette: existing.palette,
      firstName: existing.firstName,
      greeting: existing.greeting,
      preferredDevotion: existing.preferredDevotion,
      completedToday: completedToday,
      prayedDaysThisWeek: prayedCount,
      activePrayer: existing.activePrayer,
      pinnedIntention: existing.pinnedIntention,
      week: week,
      days: newDays
    )

    if let encoded = try? JSONEncoder().encode(updated),
       let rawString = String(data: encoded, encoding: .utf8) {
      defaults.set(rawString, forKey: snapshotKey)
      defaults.set(todayKey, forKey: lastBgSyncDateKey)

      var cacheDict: [String: String] = [:]
      if let rawCache = defaults.string(forKey: bgLiturgyCacheKey),
         let cacheData = rawCache.data(using: .utf8),
         let parsed = try? JSONSerialization.jsonObject(with: cacheData) as? [String: String] {
        let pruneBefore = addDays(todayKey, days: -1)
        for (k, v) in parsed where k.count == 10 && k >= pruneBefore {
          cacheDict[k] = v
        }
      }
      for (k, obj) in fetched {
        if let itemData = try? JSONSerialization.data(withJSONObject: obj),
           let itemStr = String(data: itemData, encoding: .utf8) {
          cacheDict[k] = itemStr
        }
      }
      if let outCacheData = try? JSONSerialization.data(withJSONObject: cacheDict),
         let outCacheStr = String(data: outCacheData, encoding: .utf8) {
        defaults.set(outCacheStr, forKey: bgLiturgyCacheKey)
      }
      return updated
    }
    return nil
  }

  static func timelineDates(from now: Date, timeZone: TimeZone) -> [Date] {
    var dates: [Date] = [now]
    if let daypart = nextDaypartBoundary(after: now, timeZone: timeZone) {
      dates.append(daypart)
    }
    var cursor = nextMidnight(after: now, timeZone: timeZone)
    for _ in 0..<6 {
      dates.append(cursor)
      cursor = nextMidnight(after: cursor, timeZone: timeZone)
    }
    return dates.sorted()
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
    WidgetSnapshotStore.refreshIfNeeded(now: now) { payload in
      let tz = WidgetSnapshotStore.resolvedTimeZone(payload?.timeZone)
      let dates = WidgetSnapshotStore.timelineDates(from: now, timeZone: tz)
      let entries = dates.map { WidgetSnapshotStore.entry(for: $0, payload: payload) }

      let todayKey = WidgetSnapshotStore.dateKey(for: now, timeZone: tz)
      let hasTodayExcerpt = !(payload?.days.first(where: { $0.date == todayKey })?.gospel?.excerpt?.isEmpty ?? true)
      let midnightPlus5 = WidgetSnapshotStore.nextMidnight(after: now, timeZone: tz).addingTimeInterval(300)
      let reloadDate = hasTodayExcerpt
        ? min(now.addingTimeInterval(3600 * 4), midnightPlus5)
        : now.addingTimeInterval(3600)
      completion(Timeline(entries: entries, policy: .after(reloadDate)))
    }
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
