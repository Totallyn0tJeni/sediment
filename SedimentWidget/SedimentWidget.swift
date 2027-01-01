import SwiftUI
import WidgetKit

@main
struct SedimentWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Fragment", provider: FragmentProvider()) { entry in
            FragmentView(entry: entry)
        }
        .configurationDisplayName("Surfacing")
        .description("A few worn words from an old memory, different each day.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct FragmentEntry: TimelineEntry {
    let date: Date
    let fragment: Fragment?
}

struct FragmentProvider: TimelineProvider {
    /// Shown in the widget gallery, so choosing a widget never puts a real memory on display.
    private var sample: FragmentEntry {
        FragmentEntry(date: .now, fragment: Ground.withFoundLayer(now: .now).fragments(now: .now).first)
    }

    func placeholder(in context: Context) -> FragmentEntry { sample }

    func getSnapshot(in context: Context, completion: @escaping (FragmentEntry) -> Void) {
        completion(context.isPreview ? sample : entry(on: .now, from: FragmentArchive()?.load() ?? []))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FragmentEntry>) -> Void) {
        let fragments = FragmentArchive()?.load() ?? []
        let today = Calendar.current.startOfDay(for: .now)
        let comingDays = (1...6).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
        let entries = ([.now] + comingDays).map { entry(on: $0, from: fragments) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(on date: Date, from fragments: [Fragment]) -> FragmentEntry {
        FragmentEntry(date: date, fragment: fragments.surfacing(on: date))
    }
}

struct FragmentView: View {
    let entry: FragmentEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let fragment = entry.fragment {
                VStack(alignment: .leading, spacing: 8) {
                    FossilText(glyphs: fragment.glyphs(at: entry.date))
                        .font(.system(family == .systemMedium ? .largeTitle : .title, design: .serif))
                        .minimumScaleFactor(0.6)
                        .privacySensitive()
                    Spacer(minLength: 0)
                    Text(fragment.wasFound
                        ? "Already here"
                        : fragment.buriedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .widgetURL(fragment.url)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Nothing has surfaced")
                        .font(.system(.headline, design: .serif))
                    Text("Memories can appear here after a week underground.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) {
            if let fragment = entry.fragment {
                RockFace(color: fragment.mineral.color, seed: fragment.seed)
                    // Pushes the uneven top edge out of sight, so the rock fills the widget.
                    .padding(.top, -3 * RockFace.relief)
                    // Deepens the rock so every letter stands out from it.
                    .overlay(.black.opacity(0.3))
            } else {
                Palette.bedrock
            }
        }
    }
}

#Preview(as: .systemSmall) {
    SedimentWidget()
} timeline: {
    FragmentEntry(date: .now, fragment: Ground.withFoundLayer(now: .now).fragments(now: .now).first)
    FragmentEntry(date: .now, fragment: nil)
}
