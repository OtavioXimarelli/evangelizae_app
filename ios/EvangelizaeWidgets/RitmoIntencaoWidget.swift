import SwiftUI
import WidgetKit

struct RitmoIntencaoWidget: Widget {
  let kind = "RitmoIntencaoWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      RitmoIntencaoWidgetView(entry: entry)
    }
    .configurationDisplayName("Ritmo Silencioso & Intenção")
    .description("Marcação silenciosa dos últimos sete dias e sua intenção fixada.")
    .supportedFamilies([.systemMedium])
  }
}

struct RitmoIntencaoWidgetView: View {
  let entry: ChapelWidgetEntry
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )
    let fallbackWeek = ["S", "T", "Q", "Q", "S", "S", "D"].map {
      WidgetSnapshotWeekDay(date: "", weekday: $0, completed: false)
    }
    let week = (entry.snapshot?.week.count == 7) ? entry.snapshot!.week : fallbackWeek

    VStack(alignment: .leading, spacing: 10) {
      Text("RITMO SILENCIOSO · ÚLTIMOS 7 DIAS")
        .font(.caption2.weight(.bold))
        .tracking(0.8)
        .foregroundColor(theme.accent)
        .lineLimit(1)

      HStack {
        ForEach(0..<week.count, id: \.self) { index in
          let day = week[index]
          VStack(spacing: 4) {
            Circle()
              .fill(day.completed ? theme.accent : Color.clear)
              .overlay(
                Circle()
                  .stroke(day.completed ? theme.accent : theme.muted.opacity(0.5), lineWidth: 1.5)
              )
              .frame(width: 14, height: 14)
            Text(day.weekday)
              .font(.caption2)
              .foregroundColor(theme.muted)
          }
          .frame(maxWidth: .infinity)
        }
      }

      let intentionText: String = {
        if let pinned = entry.snapshot?.pinnedIntention, !pinned.isEmpty {
          return "«\(pinned)»"
        }
        return entry.snapshot == nil
          ? "Abra o app para guardar suas intenções."
          : "Toque para abrir o Caderno de Intenções."
      }()

      Text(intentionText)
        .font(.system(.footnote, design: .serif).italic())
        .foregroundColor(theme.ink)
        .lineLimit(2)

      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(14)
    .chapelWidgetBackground(theme.background)
    .widgetURL(URL(string: "evangelizae://intentions"))
  }
}
