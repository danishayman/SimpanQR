import AppIntents
import SwiftUI
import WidgetKit

enum Playlist: Int, AppEnum {
    case daily, work, personal
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Playlist"
    static var caseDisplayRepresentations: [Playlist: DisplayRepresentation] = [
        .daily: "Daily", .work: "Work", .personal: "Personal"
    ]
    var name: String { ["Daily","Work","Personal"][rawValue] }
}

struct ChooseDeck: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Wallet playlist"
    @Parameter(title: "Playlist", default: .daily) var playlist: Playlist
    @Parameter(title: "Independent position (1–99)", default: 1, inclusiveRange: (1,99)) var slot: Int
}

private let group = "group.my.simpan.simpanqr"
private func images(_ list: Int) -> [Data] {
    guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
          let bytes = try? Data(contentsOf: root.appendingPathComponent("Display/codes")),
          let all = try? PropertyListDecoder().decode([[Data]].self, from: bytes),
          all.indices.contains(list) else { return [] }
    return all[list]
}

struct Turn: AppIntent {
    static var title: LocalizedStringResource = "Change QR"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Position") var key: String
    @Parameter(title: "Direction") var delta: Int
    @Parameter(title: "Playlist") var list: Int
    init() {}
    init(_ entry: CardEntry, _ direction: Int) {
        key = entry.key
        list = entry.playlist.rawValue
        delta = direction
    }
    func perform() async throws -> some IntentResult {
        let n = images(list).count
        if let prefs = UserDefaults(suiteName: group), n > 0 {
            prefs.set((prefs.integer(forKey: key) + n + delta) % n, forKey: key)
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct CardEntry: TimelineEntry {
    let date = Date()
    let key: String
    let playlist: Playlist
    let index: Int
    let count: Int
    let png: Data?
}
struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(key: "", playlist: .daily, index: 0, count: 0, png: nil)
    }
    func snapshot(for configuration: ChooseDeck, in context: Context) async -> CardEntry {
        if context.isPreview { return placeholder(in: context) }
        let key = "position-\(configuration.slot)-\(configuration.playlist.rawValue)-\(context.family.rawValue)"
        let codes = images(configuration.playlist.rawValue)
        let index = (UserDefaults(suiteName: group)?.integer(forKey: key) ?? 0) % max(1,codes.count)
        return CardEntry(key: key, playlist: configuration.playlist, index: index,
                         count: codes.count, png: codes.isEmpty ? nil : codes[index])
    }
    func timeline(for configuration: ChooseDeck, in context: Context) async -> Timeline<CardEntry> {
        let entry = await snapshot(for: configuration, in: context)
        return Timeline(entries: [entry], policy: .never)
    }
}

struct DeckView: View {
    @Environment(\.widgetFamily) var family
    let entry: CardEntry
    var body: some View {
        let layout = family == .systemLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
        layout {
            if let data = entry.png, let image = UIImage(data: data) {
                Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                    .overlay(Color(red:214.0/255,green:0,blue:98.0/255).blendMode(.lighten))
                    .compositingGroup()
                    .accessibilityLabel("QR code").privacySensitive()
            } else { Image(systemName: "wallet.pass").font(.largeTitle) }
            VStack {
                Text(entry.playlist.name).font(.headline)
                if entry.count == 0 { Text("No codes").font(.caption) }
                else {
                    Text("\(entry.index+1) / \(entry.count)").font(.caption)
                    HStack {
                        Button(intent: Turn(entry,-1)) { Image(systemName:"chevron.left").frame(width:32,height:36) }.accessibilityLabel("Previous QR")
                        Button(intent: Turn(entry,1)) { Image(systemName:"chevron.right").frame(width:32,height:36) }.accessibilityLabel("Next QR")
                    }
                }
            }.frame(minWidth:120)
        }.foregroundStyle(.white).containerBackground(Color(red:0.03,green:0.17,blue:0.19),for:.widget)
    }
}

@main
struct Deck: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "SimpanQR", intent: ChooseDeck.self, provider: Provider()) { entry in
            DeckView(entry: entry)
        }.configurationDisplayName("SimpanQR").description("Show codes allowed in your wallet.")
            .supportedFamilies([.systemMedium,.systemLarge])
    }
}
