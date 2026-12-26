import SwiftUI
import WidgetKit

struct TercoRapidoWidget: Widget {
  let kind = "TercoRapidoWidget"

  private var supportedFamilies: [WidgetFamily] {
    if #available(iOS 16.0, *) {
      return [.systemSmall, .systemMedium, .accessoryRectangular]
    }
    return [.systemSmall, .systemMedium]
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      TercoRapidoWidgetView(entry: entry)
    }
    .configurationDisplayName("Terço Rápido")
    .description("Dezena visual com as contas do Rosário, mistério e atalho direto para rezar.")
    .supportedFamilies(supportedFamilies)
  }
}

struct TercoRapidoWidgetView: View {
  let entry: ChapelWidgetEntry
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    if #available(iOS 16.0, *), family == .accessoryRectangular {
      LockScreenBeadsView(entry: entry)
        .widgetURL(URL(string: "evangelizae://pray"))
    } else if family == .systemSmall {
      SmallBeadsView(entry: entry, colorScheme: colorScheme)
    } else {
      MediumBeadsView(entry: entry, colorScheme: colorScheme)
    }
  }
}

private struct MediumBeadsView: View {
  let entry: ChapelWidgetEntry
  let colorScheme: ColorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )
    let active = entry.snapshot?.activePrayer
    let eyebrow: String = {
      if let d = active?.activeDecade, entry.snapshot?.preferredDevotion == "rosario" {
        return "\(d)º MISTÉRIO"
      }
      return entry.day?.seasonLabel.uppercased() ?? "TERÇO RÁPIDO"
    }()
    let beadInDecade = active?.activeBeadInDecade
    let totalBeads = active?.totalBeadsInDecade ?? 10

    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        ChapelArchEmblemView(theme: theme, size: 17)
        Text(eyebrow)
          .font(.caption2.weight(.bold))
          .tracking(0.8)
          .foregroundColor(theme.accent)
          .lineLimit(1)
        Spacer()
        ChapelActionPill(title: active != nil ? "Continuar" : "Rezar", theme: theme)
      }

      Text(active?.activeMysteryName ?? entry.day?.mysteryLabel ?? "Santo Rosário")
        .font(.system(.subheadline, design: .serif).weight(.semibold))
        .foregroundColor(theme.ink)
        .lineLimit(1)

      Text(active?.positionLabel ?? (entry.snapshot?.completedToday == true ? "✓ Rezado hoje" : "Toque para rezar"))
        .font(.caption2.weight(.semibold))
        .foregroundColor(theme.accent)
        .lineLimit(1)

      // Visual 1-Pater + 10-Ave decade chain
      HStack(spacing: 5) {
        Circle()
          .fill(theme.accent)
          .overlay(Circle().stroke(theme.ink.opacity(0.65), lineWidth: 1.2))
          .frame(width: 15, height: 15)
        Rectangle()
          .fill(theme.rule)
          .frame(width: 6, height: 1.5)
        ForEach(1...10, id: \.self) { slot in
          let isPrayed = (beadInDecade != nil && slot < beadInDecade!) ||
            (beadInDecade == nil && entry.snapshot?.completedToday == true && slot <= totalBeads)
          let isActive = beadInDecade == slot
          Circle()
            .fill(isActive ? theme.oxblood : (isPrayed ? theme.accent : Color.clear))
            .overlay(
              Circle().stroke(
                isActive ? theme.ink : (isPrayed ? theme.accent : theme.muted.opacity(0.6)),
                lineWidth: isActive ? 1.8 : 1.2
              )
            )
            .frame(width: isActive ? 13 : 11, height: isActive ? 13 : 11)
            .frame(maxWidth: .infinity)
        }
      }
      .padding(.vertical, 4)

      let fruit = active?.activeMysteryFruit ?? entry.day?.mysteryFruit
      if let fruit, !fruit.isEmpty {
        Text("Fruto: \(fruit)")
          .font(.system(.caption2, design: .serif).italic())
          .foregroundColor(theme.muted)
          .lineLimit(1)
      }
    }
    .padding(14)
    .chapelWidgetBackground(theme)
    .widgetURL(URL(string: "evangelizae://pray"))
  }
}

private struct SmallBeadsView: View {
  let entry: ChapelWidgetEntry
  let colorScheme: ColorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )
    let active = entry.snapshot?.activePrayer
    let beadInDecade = active?.activeBeadInDecade

    VStack(alignment: .leading, spacing: 6) {
      HStack {
        ChapelArchEmblemView(theme: theme, size: 17)
        Spacer()
        if let d = active?.activeDecade {
          Text("\(d)/5")
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(theme.accent)
        }
      }

      Spacer(minLength: 2)

      Text(active?.activeMysteryName ?? entry.day?.mysteryLabel ?? "Terço Rápido")
        .font(.system(.caption, design: .serif).weight(.semibold))
        .foregroundColor(theme.ink)
        .lineLimit(2)

      HStack(spacing: 3) {
        ForEach(1...5, id: \.self) { i in
          let slot = (beadInDecade ?? 0) >= 6 ? i + 5 : i
          let isPrayed = beadInDecade != nil && slot < beadInDecade!
          let isActive = beadInDecade == slot
          Circle()
            .fill(isActive ? theme.oxblood : (isPrayed ? theme.accent : Color.clear))
            .overlay(Circle().stroke(isActive ? theme.ink : theme.accent.opacity(0.65), lineWidth: 1.2))
            .frame(width: 9, height: 9)
        }
      }

      Text(active?.positionLabel ?? "Rezar agora →")
        .font(.system(size: 10, weight: .bold))
        .foregroundColor(theme.accent)
        .lineLimit(1)
    }
    .padding(14)
    .chapelWidgetBackground(theme)
    .widgetURL(URL(string: "evangelizae://pray"))
  }
}

@available(iOS 16.0, *)
private struct LockScreenBeadsView: View {
  let entry: ChapelWidgetEntry

  var body: some View {
    let active = entry.snapshot?.activePrayer
    VStack(alignment: .leading, spacing: 3) {
      Text(active?.positionLabel ?? entry.day?.mysteryLabel ?? "Terço Rápido")
        .font(.caption.weight(.semibold))
        .lineLimit(1)
      if let b = active?.activeBeadInDecade, let total = active?.totalBeadsInDecade, total > 0 {
        ProgressView(value: Double(b), total: Double(total))
      } else {
        Text("Toque para rezar")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
    }
    .chapelClearWidgetBackground()
  }
}
