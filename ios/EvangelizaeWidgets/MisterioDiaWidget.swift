import SwiftUI
import WidgetKit

struct MisterioDiaWidget: Widget {
  let kind = "MisterioDiaWidget"

  private var supportedFamilies: [WidgetFamily] {
    if #available(iOS 16.0, *) {
      return [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline]
    }
    return [.systemSmall, .systemMedium]
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      MisterioDiaWidgetView(entry: entry)
    }
    .configurationDisplayName("Mistério & Tempo Litúrgico")
    .description("Tempo litúrgico, mistério de hoje e lista das 5 dezenas.")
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
      case .systemMedium:
        MediumMysteryView(entry: entry, colorScheme: colorScheme)
      default:
        SmallHomeView(entry: entry, colorScheme: colorScheme)
      }
    } else if family == .systemMedium {
      MediumMysteryView(entry: entry, colorScheme: colorScheme)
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

    VStack(alignment: .leading, spacing: 5) {
      HStack(spacing: 6) {
        ChapelArchEmblemView(theme: theme, size: 17)
        Circle()
          .fill(theme.vestmentColor(entry.day?.vestmentColor))
          .frame(width: 7, height: 7)
        Text(entry.day?.seasonLabel.uppercased() ?? "EVANGELIZAE")
          .font(.system(size: 9.5, weight: .bold))
          .tracking(0.5)
          .foregroundColor(theme.accent)
          .lineLimit(1)
      }

      Spacer(minLength: 2)

      if entry.snapshot == nil || entry.isExpired {
        Text(entry.isExpired ? "Atualizar no app" : "Mistérios de hoje")
          .font(.system(.subheadline, design: .serif).weight(.semibold))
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
          if let pos = entry.snapshot?.activePrayer?.positionLabel, !pos.isEmpty {
            return pos
          }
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

      let statusLabel: String = {
        if entry.snapshot?.activePrayer != nil { return "Continuar →" }
        if entry.snapshot?.completedToday == true { return "✓ Rezado" }
        return "Rezar →"
      }()

      Text(statusLabel)
        .font(.system(size: 10, weight: .bold))
        .foregroundColor(theme.accent)
        .padding(.horizontal, 9)
        .padding(.vertical, 3)
        .background(Capsule().fill(theme.chipBackground))
        .overlay(Capsule().stroke(theme.rule, lineWidth: 0.8))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(14)
    .chapelWidgetBackground(theme)
    .widgetURL(URL(string: "evangelizae://pray"))
  }
}

private struct MediumMysteryView: View {
  let entry: ChapelWidgetEntry
  let colorScheme: ColorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )
    let decades = entry.day?.decades ?? []

    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        ChapelArchEmblemView(theme: theme, size: 17)
        Circle()
          .fill(theme.vestmentColor(entry.day?.vestmentColor))
          .frame(width: 7, height: 7)
        Text(entry.day?.seasonLabel.uppercased() ?? "TEMPO LITÚRGICO")
          .font(.caption2.weight(.bold))
          .foregroundColor(theme.accent)
          .lineLimit(1)
        Spacer()
        ChapelActionPill(
          title: entry.snapshot?.activePrayer != nil ? "Continuar" : "Rezar",
          theme: theme
        )
      }

      Text(entry.day?.mysteryLabel ?? "Mistérios de hoje")
        .font(.system(.subheadline, design: .serif).weight(.semibold))
        .foregroundColor(theme.ink)
        .lineLimit(1)

      if !decades.isEmpty {
        VStack(alignment: .leading, spacing: 2.5) {
          ForEach(0..<min(5, decades.count), id: \.self) { idx in
            let isCurrent = entry.snapshot?.activePrayer?.activeDecade == (idx + 1)
            Text("\(idx + 1). \(decades[idx])")
              .font(.system(size: 10.5, weight: isCurrent ? .bold : .regular))
              .foregroundColor(isCurrent ? theme.accent : theme.ink)
              .lineLimit(1)
          }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(theme.innerSurface))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.rule, lineWidth: 0.8))
      }
    }
    .padding(14)
    .chapelWidgetBackground(theme)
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
      if let pos = entry.snapshot?.activePrayer?.positionLabel, !pos.isEmpty {
        Text(pos)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      } else if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
        Text("Passo \(active.currentStep) de \(active.totalSteps)")
          .font(.caption2)
          .foregroundStyle(.secondary)
      } else if entry.snapshot?.completedToday == true {
        Text("✓ Rezado hoje")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
    }
    .chapelClearWidgetBackground()
  }
}

@available(iOS 16.0, *)
private struct LockScreenInlineView: View {
  let entry: ChapelWidgetEntry

  var body: some View {
    let label = entry.day?.mysteryLabel ?? "Capela Diária"
    if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
      Text("\(label) · \(active.currentStep)/\(active.totalSteps)")
        .chapelClearWidgetBackground()
    } else {
      Text(label)
        .chapelClearWidgetBackground()
    }
  }
}
