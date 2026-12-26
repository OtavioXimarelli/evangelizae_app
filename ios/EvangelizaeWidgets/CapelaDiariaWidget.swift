import SwiftUI
import WidgetKit

struct CapelaDiariaWidget: Widget {
  let kind = "CapelaDiariaWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      CapelaDiariaWidgetView(entry: entry)
    }
    .configurationDisplayName("Capela Diária")
    .description("Saudação, mistério de hoje, andamento da oração e atalhos rápidos.")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

struct CapelaDiariaWidgetView: View {
  let entry: ChapelWidgetEntry
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )
    let isActive = entry.snapshot?.activePrayer != nil
    let actionTitle = isActive ? "Continuar" : "Rezar"

    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        ChapelArchEmblemView(theme: theme, size: 17)
        Text(entry.day?.seasonLabel.uppercased() ?? "CAPELA DIÁRIA")
          .font(.caption2.weight(.bold))
          .tracking(0.8)
          .foregroundColor(theme.accent)
          .lineLimit(1)
        Spacer()
        if #available(iOS 17.0, *) {
          Link(destination: URL(string: "evangelizae://pray")!) {
            ChapelActionPill(title: actionTitle, theme: theme)
          }
        } else {
          ChapelActionPill(title: actionTitle, theme: theme)
        }
      }

      if entry.snapshot == nil || entry.isExpired {
        Text(entry.isExpired ? "Abra o app para atualizar" : "Capela Diária")
          .font(.system(.headline, design: .serif).weight(.semibold))
          .foregroundColor(theme.ink)
          .lineLimit(1)
        Text(entry.isExpired ? "Agenda offline aguardando abertura" : "Seu santuário diário de oração")
          .font(.caption)
          .foregroundColor(theme.muted)
          .lineLimit(1)
      } else {
        Text(entry.liveGreeting)
          .font(.system(.headline, design: .serif).weight(.semibold))
          .foregroundColor(theme.ink)
          .lineLimit(1)

        let focus = (entry.snapshot?.preferredDevotion == "rosario")
          ? (entry.day?.mysteryLabel ?? "Mistérios de hoje")
          : (entry.day?.devotionLabel ?? entry.day?.mysteryLabel ?? "Oração do dia")
        Text(focus)
          .font(.caption)
          .foregroundColor(theme.muted)
          .lineLimit(1)

        if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
          ProgressView(value: Double(active.currentStep), total: Double(active.totalSteps))
            .tint(theme.isDarkSurface ? theme.accent : theme.ctaFill)
          Text(active.positionLabel ?? "Passo \(active.currentStep) de \(active.totalSteps)")
            .font(.caption2.weight(.semibold))
            .foregroundColor(theme.accent)
            .lineLimit(1)
        } else if entry.snapshot?.completedToday == true {
          Text("✓ Rezado hoje")
            .font(.caption2.weight(.semibold))
            .foregroundColor(theme.accent)
        }

        if let pinned = entry.snapshot?.pinnedIntention, !pinned.isEmpty {
          Text("«\(pinned)»")
            .font(.system(.caption2, design: .serif).italic())
            .foregroundColor(theme.ink)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(theme.innerSurface))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.rule, lineWidth: 0.8))
        }

        if family == .systemLarge, let excerpt = entry.day?.gospel?.excerpt, !excerpt.isEmpty {
          VStack(alignment: .leading, spacing: 3) {
            Text(entry.day?.gospel?.reference ?? "Evangelho do dia")
              .font(.caption2.weight(.bold))
              .foregroundColor(theme.accent)
            Text("«\(excerpt)»")
              .font(.system(.caption, design: .serif).italic())
              .foregroundColor(theme.ink)
              .lineLimit(5)
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(RoundedRectangle(cornerRadius: 12).fill(theme.innerSurface))
          .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.rule, lineWidth: 0.8))
        }

        Spacer(minLength: 0)

        HStack(spacing: 6) {
          if #available(iOS 17.0, *) {
            Link(destination: URL(string: "evangelizae://liturgy")!) {
              shortcutChip("Evangelho", theme: theme)
            }
            Link(destination: URL(string: "evangelizae://intentions")!) {
              shortcutChip("Intenções", theme: theme)
            }
          } else {
            shortcutChip("Evangelho", theme: theme)
            shortcutChip("Intenções", theme: theme)
          }
          Spacer()
        }
      }
    }
    .padding(14)
    .chapelWidgetBackground(theme)
    .widgetURL(URL(string: "evangelizae://sanctuary"))
  }

  private func shortcutChip(_ label: String, theme: ChapelPaletteTheme) -> some View {
    Text(label)
      .font(.system(size: 10.5, weight: .bold))
      .foregroundColor(theme.ink)
      .padding(.horizontal, 10)
      .padding(.vertical, 4)
      .background(Capsule().fill(theme.chipBackground))
      .overlay(Capsule().stroke(theme.rule, lineWidth: 0.8))
  }
}
