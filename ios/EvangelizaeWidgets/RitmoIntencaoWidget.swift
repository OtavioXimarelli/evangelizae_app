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
    let fallbackWeek = ["S", "T", "Q", "Q", "S", "S", "D"].enumerated().map { idx, label in
      WidgetSnapshotWeekDay(date: "", weekday: label, completed: false, isToday: idx == 6)
    }
    let week = (entry.snapshot?.week.count == 7) ? entry.snapshot!.week : fallbackWeek
    let badgeText = entry.snapshot?.completedToday == true
      ? "✓ Rezado hoje"
      : "\(entry.prayedCount) de 7 dias"

    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Text("RITMO DE ORAÇÃO")
          .font(.caption2.weight(.bold))
          .tracking(0.8)
          .foregroundColor(theme.accent)
          .lineLimit(1)
        Spacer()
        Text(badgeText)
          .font(.system(size: 10, weight: .bold))
          .foregroundColor(theme.accent)
          .padding(.horizontal, 9)
          .padding(.vertical, 3)
          .background(Capsule().fill(theme.chipBackground))
          .overlay(Capsule().stroke(theme.rule, lineWidth: 0.8))
      }

      HStack {
        ForEach(0..<week.count, id: \.self) { index in
          let day = week[index]
          let isToday = day.isToday ?? (index == 6)
          VStack(spacing: 3) {
            ZStack {
              Circle()
                .fill(day.completed ? theme.accent : Color.clear)
              Circle()
                .stroke(
                  isToday ? theme.oxblood : (day.completed ? theme.accent : theme.muted.opacity(0.5)),
                  lineWidth: isToday ? 2 : 1.4
                )
              if day.completed {
                Image(systemName: "checkmark")
                  .font(.system(size: 8.5, weight: .bold))
                  .foregroundColor(theme.isDarkSurface ? Color(red: 0.063, green: 0.082, blue: 0.075) : Color(red: 1.0, green: 0.980, blue: 0.941))
              }
            }
            .frame(width: 17, height: 17)
            Text(day.weekday)
              .font(.system(size: 10, weight: isToday ? .bold : .regular))
              .foregroundColor(isToday ? theme.ink : theme.muted)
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

      HStack(spacing: 8) {
        Text(intentionText)
          .font(.system(.caption, design: .serif).italic())
          .foregroundColor(theme.ink)
          .lineLimit(2)
          .frame(maxWidth: .infinity, alignment: .leading)
        if #available(iOS 17.0, *) {
          Link(destination: URL(string: "evangelizae://pray")!) {
            ChapelActionPill(title: "Rezar", theme: theme, fontSize: 10.5)
          }
        } else {
          ChapelActionPill(title: "Rezar", theme: theme, fontSize: 10.5)
        }
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(RoundedRectangle(cornerRadius: 12).fill(theme.innerSurface))
      .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.rule, lineWidth: 0.8))
    }
    .padding(14)
    .chapelWidgetBackground(theme)
    .widgetURL(URL(string: "evangelizae://intentions"))
  }
}
