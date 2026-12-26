import SwiftUI
import WidgetKit

struct EvangelhoDiaWidget: Widget {
  let kind = "EvangelhoDiaWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ChapelTimelineProvider()) { entry in
      EvangelhoDiaWidgetView(entry: entry)
    }
    .configurationDisplayName("Evangelho do Dia")
    .description("Celebração, referência, Evangelho e Salmo Responsorial de hoje.")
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
      HStack(spacing: 9) {
        RoundedRectangle(cornerRadius: 2)
          .fill(theme.vestmentColor(entry.day?.vestmentColor))
          .frame(width: 4, height: 28)

        VStack(alignment: .leading, spacing: 1) {
          Text("EVANGELHO DO DIA")
            .font(.system(size: 9.5, weight: .bold))
            .tracking(0.8)
            .foregroundColor(theme.accent)
          Text(entry.day?.title ?? entry.day?.seasonLabel ?? "Liturgia Diária")
            .font(.caption.weight(.semibold))
            .foregroundColor(theme.ink)
            .lineLimit(1)
        }
        Spacer()
        if let ref = entry.day?.gospel?.reference, !ref.isEmpty {
          Text(ref)
            .font(.caption2.weight(.bold))
            .foregroundColor(theme.accent)
            .lineLimit(1)
        }
      }

      VStack(alignment: .leading, spacing: 6) {
        if entry.snapshot == nil || entry.isExpired {
          Text(entry.isExpired ? "Abra o aplicativo para renovar os textos litúrgicos." : "Abra o Evangelizae para carregar o Evangelho de hoje.")
            .font(.system(.footnote, design: .serif).italic())
            .foregroundColor(theme.muted)
        } else {
          let excerpt = entry.day?.gospel?.excerpt
          Text(excerpt != nil && !excerpt!.isEmpty ? "«\(excerpt!)»" : "Toque para abrir as leituras de hoje.")
            .font(.system(family == .systemLarge ? .body : .footnote, design: .serif).italic())
            .foregroundColor(theme.ink)
            .lineLimit(family == .systemLarge ? 7 : 3)

          if family == .systemLarge, let refrain = entry.day?.psalmRefrain, !refrain.isEmpty {
            Divider().background(theme.rule)
            Text("Salmo: «\(refrain)»")
              .font(.system(.caption, design: .serif).italic())
              .foregroundColor(theme.muted)
              .lineLimit(2)
          }
        }
      }
      .padding(10)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(RoundedRectangle(cornerRadius: 12).fill(theme.innerSurface))
      .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.rule, lineWidth: 0.8))

      HStack {
        Text("Ler liturgia →")
          .font(.system(size: 11, weight: .bold))
          .foregroundColor(theme.accent)
        Spacer()
        if #available(iOS 17.0, *) {
          Link(destination: URL(string: "evangelizae://pray")!) {
            ChapelActionPill(title: "Rezar", theme: theme, fontSize: 10.5)
          }
        } else {
          ChapelActionPill(title: "Rezar", theme: theme, fontSize: 10.5)
        }
      }
    }
    .padding(14)
    .chapelWidgetBackground(theme)
    .widgetURL(URL(string: "evangelizae://liturgy"))
  }
}
