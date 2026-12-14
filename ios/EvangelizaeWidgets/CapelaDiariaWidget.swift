import SwiftUI
import WidgetKit

struct CapelaDiariaWidget: Widget {
  let kind = "CapelaDiariaWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      CapelaDiariaWidgetView(entry: entry)
    }
    .configurationDisplayName("Capela Diária")
    .description("Saudação, mistério de hoje, andamento da oração e atalho para rezar.")
    .supportedFamilies([.systemMedium])
  }
}

struct CapelaDiariaWidgetView: View {
  let entry: ChapelWidgetEntry
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )
    let isActive = entry.snapshot?.activePrayer != nil
    let actionTitle = isActive ? "Continuar" : "Rezar"

    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Text(entry.day?.seasonLabel.uppercased() ?? "CAPELA DIÁRIA")
          .font(.caption2.weight(.bold))
          .tracking(0.8)
          .foregroundColor(theme.accent)
          .lineLimit(1)
        Spacer()
        Text(actionTitle)
          .font(.caption.weight(.bold))
          .foregroundColor(Color(red: 0.965, green: 0.937, blue: 0.886))
          .padding(.horizontal, 12)
          .padding(.vertical, 5)
          .background(Capsule().fill(Color(red: 0.506, green: 0.149, blue: 0.220)))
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
        Text(entry.snapshot?.greeting ?? entry.day?.title ?? "Capela Diária")
          .font(.system(.headline, design: .serif).weight(.semibold))
          .foregroundColor(theme.ink)
          .lineLimit(1)

        let focus = (entry.snapshot?.preferredDevotion == "rosario")
          ? (entry.day?.mysteryLabel ?? "Mistérios de hoje")
          : (entry.day?.devotionLabel ?? entry.day?.mysteryLabel ?? "Oração do dia")
        Text(focus)
          .font(.subheadline)
          .foregroundColor(theme.muted)
          .lineLimit(1)

        if let active = entry.snapshot?.activePrayer, active.totalSteps > 0 {
          ProgressView(value: Double(active.currentStep), total: Double(active.totalSteps))
            .tint(theme.oxblood)
          Text("Passo \(active.currentStep) de \(active.totalSteps)")
            .font(.caption2.weight(.semibold))
            .foregroundColor(theme.accent)
        } else if entry.snapshot?.completedToday == true {
          Text("✓ Rezado hoje")
            .font(.caption2.weight(.semibold))
            .foregroundColor(theme.accent)
        }

        if let pinned = entry.snapshot?.pinnedIntention, !pinned.isEmpty {
          Text("«\(pinned)»")
            .font(.system(.caption2, design: .serif).italic())
            .foregroundColor(theme.muted)
            .lineLimit(1)
        }
      }
      Spacer(minLength: 0)
    }
    .padding(14)
    .chapelWidgetBackground(theme.background)
    .widgetURL(URL(string: "evangelizae://pray"))
  }
}
