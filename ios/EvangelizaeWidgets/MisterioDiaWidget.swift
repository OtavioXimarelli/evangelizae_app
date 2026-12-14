import SwiftUI
import WidgetKit

struct MisterioDiaWidget: Widget {
  let kind = "MisterioDiaWidget"

  private var supportedFamilies: [WidgetFamily] {
    if #available(iOS 16.0, *) {
      return [.systemSmall, .accessoryRectangular, .accessoryInline]
    }
    return [.systemSmall]
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      MisterioDiaWidgetView(entry: entry)
    }
    .configurationDisplayName("Mistério & Tempo Litúrgico")
    .description("Tempo litúrgico e mistério ou devoção de hoje.")
    .supportedFamilies(supportedFamilies)
  }
}

struct MisterioDiaWidgetView: View {
  let entry: ChapelWidgetEntry
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    if #available(iOS 16.0, *) {
      switch family {
      case .accessoryRectangular:
        LockScreenRectangularView(entry: entry)
          .widgetURL(URL(string: "evangelizae://pray"))
      case .accessoryInline:
        LockScreenInlineView(entry: entry)
          .widgetURL(URL(string: "evangelizae://pray"))
      default:
        SmallHomeView(entry: entry, colorScheme: colorScheme)
      }
    } else {
      SmallHomeView(entry: entry, colorScheme: colorScheme)
    }
  }
}

private struct SmallHomeView: View {
  let entry: ChapelWidgetEntry
  let colorScheme: ColorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )

    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        Circle()
          .fill(theme.vestmentColor(entry.day?.vestmentColor))
          .frame(width: 8, height: 8)
        Text(entry.day?.seasonLabel.uppercased() ?? "EVANGELIZAE")
          .font(.caption2.weight(.bold))
          .tracking(0.6)
          .foregroundColor(theme.accent)
          .lineLimit(1)
      }

      Spacer(minLength: 2)

      if entry.snapshot == nil || entry.isExpired {
        Text(entry.isExpired ? "Atualizar no app" : "Mistérios de hoje")
          .font(.system(.headline, design: .serif).weight(.semibold))
          .foregroundColor(theme.ink)
          .lineLimit(2)
        Text("Tocar para rezar")
          .font(.caption2)
          .foregroundColor(theme.muted)
      } else {
        let title = (entry.snapshot?.preferredDevotion == "rosario")
          ? (entry.day?.mysteryLabel ?? "Mistérios de hoje")
          : (entry.day?.devotionLabel ?? entry.day?.mysteryLabel ?? "Devoção de hoje")
        Text(title)
          .font(.system(.subheadline, design: .serif).weight(.semibold))
          .foregroundColor(theme.ink)
          .lineLimit(2)

        let subtitle: String = {
          if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
            return "Passo \(active.currentStep) de \(active.totalSteps)"
          }
          if let fruit = entry.day?.mysteryFruit, !fruit.isEmpty {
            return fruit
          }
          return entry.snapshot?.completedToday == true ? "✓ Rezado hoje" : "Tocar para rezar"
        }()

        Text(subtitle)
          .font(.caption2)
          .foregroundColor(theme.muted)
          .lineLimit(2)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(14)
    .chapelWidgetBackground(theme.background)
    .widgetURL(URL(string: "evangelizae://pray"))
  }
}

@available(iOS 16.0, *)
private struct LockScreenRectangularView: View {
  let entry: ChapelWidgetEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(entry.day?.seasonLabel.uppercased() ?? "EVANGELIZAE")
        .font(.caption2.weight(.bold))
        .lineLimit(1)
      Text(entry.day?.mysteryLabel ?? "Mistérios de hoje")
        .font(.caption.weight(.semibold))
        .lineLimit(1)
      if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
        Text("Passo \(active.currentStep) de \(active.totalSteps)")
          .font(.caption2)
          .foregroundStyle(.secondary)
      } else if entry.snapshot?.completedToday == true {
        Text("✓ Rezado hoje")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
    }
    .chapelWidgetBackground(Color.clear)
  }
}

@available(iOS 16.0, *)
private struct LockScreenInlineView: View {
  let entry: ChapelWidgetEntry

  var body: some View {
    let label = entry.day?.mysteryLabel ?? "Capela Diária"
    if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
      Text("\(label) · \(active.currentStep)/\(active.totalSteps)")
        .chapelWidgetBackground(Color.clear)
    } else {
      Text(label)
        .chapelWidgetBackground(Color.clear)
    }
  }
}
