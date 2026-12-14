import SwiftUI
import WidgetKit

struct EvangelhoDiaWidget: Widget {
  let kind = "EvangelhoDiaWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      EvangelhoDiaWidgetView(entry: entry)
    }
    .configurationDisplayName("Evangelho do Dia")
    .description("Título da celebração, referência e trecho inicial do Evangelho de hoje.")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

struct EvangelhoDiaWidgetView: View {
  let entry: ChapelWidgetEntry
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    let theme = ChapelPaletteTheme.resolve(
      palette: entry.snapshot?.palette ?? "chapelGreen",
      colorScheme: colorScheme
    )

    VStack(alignment: .leading, spacing: 8) {
      Text("EVANGELHO DO DIA")
        .font(.caption2.weight(.bold))
        .tracking(0.8)
        .foregroundColor(theme.accent)

      if entry.snapshot == nil || entry.isExpired {
        Text("Liturgia Diária")
          .font(.subheadline.weight(.semibold))
          .foregroundColor(theme.ink)
        Text(entry.isExpired ? "Abra o aplicativo para renovar os textos litúrgicos." : "Abra o Evangelizae para carregar o Evangelho de hoje.")
          .font(.system(.footnote, design: .serif).italic())
          .foregroundColor(theme.muted)
      } else {
        HStack(spacing: 10) {
          RoundedRectangle(cornerRadius: 2)
            .fill(theme.vestmentColor(entry.day?.vestmentColor))
            .frame(width: 4, height: 28)

          VStack(alignment: .leading, spacing: 2) {
            Text(entry.day?.title ?? entry.day?.seasonLabel ?? "Liturgia Diária")
              .font(.caption.weight(.semibold))
              .foregroundColor(theme.ink)
              .lineLimit(1)
            Text(entry.day?.gospel?.reference ?? "Evangelho do dia")
              .font(.caption2.weight(.bold))
              .foregroundColor(theme.accent)
              .lineLimit(1)
          }
        }

        let excerpt = entry.day?.gospel?.excerpt
        Text(excerpt != nil && !excerpt!.isEmpty ? "«\(excerpt!)»" : "Toque para abrir as leituras de hoje.")
          .font(.system(family == .systemLarge ? .body : .footnote, design: .serif).italic())
          .foregroundColor(theme.ink)
          .lineLimit(family == .systemLarge ? 8 : 3)
      }
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(14)
    .chapelWidgetBackground(theme.background)
    .widgetURL(URL(string: "evangelizae://liturgy"))
  }
}
