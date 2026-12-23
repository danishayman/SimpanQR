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

// Mirrors the type AppDelegate writes.
struct Face: Codable {
    let png: Data
    let logo: Data?
    let bank: String
    let start, end, ink: Int
    let national: Bool
}

private func faces(_ list: Int) -> [Face] {
    guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
          let bytes = try? Data(contentsOf: root.appendingPathComponent("Display/codes")) else { return [] }
    let decoder = PropertyListDecoder()
    if let all = try? decoder.decode([[Face]].self, from: bytes) {
        return all.indices.contains(list) ? all[list] : []
    }
    // Written before 1.4, when only the images were shared.
    guard let all = try? decoder.decode([[Data]].self, from: bytes),
          all.indices.contains(list) else { return [] }
    return all[list].map {
        Face(png: $0, logo: nil, bank: "", start: 0x2144ac, end: 0x102256, ink: 0xffffff, national: false)
    }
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
        let n = faces(list).count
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
    let face: Face?
    /// Colors of the next cards, nearest first.
    let behind: [Int]
}
struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(key: "", playlist: .daily, index: 0, count: 0, face: nil, behind: [])
    }
    func snapshot(for configuration: ChooseDeck, in context: Context) async -> CardEntry {
        if context.isPreview { return placeholder(in: context) }
        let key = "position-\(configuration.slot)-\(configuration.playlist.rawValue)-\(context.family.rawValue)"
        let codes = faces(configuration.playlist.rawValue)
        let index = (UserDefaults(suiteName: group)?.integer(forKey: key) ?? 0) % max(1,codes.count)
        return CardEntry(key: key, playlist: configuration.playlist, index: index,
                         count: codes.count, face: codes.isEmpty ? nil : codes[index],
                         behind: codes.count < 2 ? [] : (1...min(2, codes.count - 1)).map {
                             codes[(index + $0) % codes.count].start
                         })
    }
    func timeline(for configuration: ChooseDeck, in context: Context) async -> Timeline<CardEntry> {
        let entry = await snapshot(for: configuration, in: context)
        return Timeline(entries: [entry], policy: .never)
    }
}

private extension Color {
    init(rgb: Int) {
        self.init(red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}
private let pink = Color(rgb: 0xd60062)
private let night = Color(rgb: 0x17171c)

/// The pink frame of a stand. The QR keeps hard edges at any size.
struct FrameView: View {
    let face: Face
    let titled: Bool
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                if titled && face.national {
                    (Text("Duit") + Text("Now").foregroundColor(pink) + Text(" QR").fontWeight(.medium))
                        .font(.system(size: 14, weight: .heavy)).foregroundColor(night).padding(.top, 5)
                }
                if let image = UIImage(data: face.png) {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                        .overlay(pink.blendMode(.lighten)).compositingGroup()
                        .accessibilityLabel("\(face.bank) QR code").privacySensitive()
                }
            }
            .background(Color.white, in: RoundedRectangle(cornerRadius: 7))
            .padding(4)
            if titled && face.national {
                Text("MALAYSIA NATIONAL QR").font(.system(size: 11, weight: .heavy))
                    .foregroundColor(.white).padding(.bottom, 5)
            }
        }
        .background(pink, in: RoundedRectangle(cornerRadius: 11))
    }
}

struct DeckView: View {
    @Environment(\.widgetFamily) var family
    let entry: CardEntry
    private var large: Bool { family == .systemLarge }
    private var ink: Color { Color(rgb: entry.face?.ink ?? 0xffffff) }
    private let foot: CGFloat = 46

    @ViewBuilder private var logo: some View {
        if let data = entry.face?.logo, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFit()
                .accessibilityLabel(entry.face?.bank ?? "")
        }
    }
    @ViewBuilder private var code: some View {
        if let face = entry.face { FrameView(face: face, titled: large) }
        else {
            Text("Edit a card and pick this playlist to show it here.")
                .font(.footnote).multilineTextAlignment(.center).foregroundColor(.white)
        }
    }
    private var controls: some View {
        HStack(spacing: 0) {
            if entry.count > 1 {
                Button(intent: Turn(entry, -1)) {
                    Image(systemName: "chevron.left").frame(width: 44, height: foot).contentShape(Rectangle())
                }.accessibilityLabel("Previous QR")
            }
            VStack(spacing: 0) {
                Text(entry.playlist.name).font(.footnote.bold())
                if entry.count > 0 { Text("\(entry.index + 1) of \(entry.count)").font(.caption2) }
            }.frame(maxWidth: .infinity).lineLimit(1)
            if entry.count > 1 {
                Button(intent: Turn(entry, 1)) {
                    Image(systemName: "chevron.right").frame(width: 44, height: foot).contentShape(Rectangle())
                }.accessibilityLabel("Next QR")
            }
        }.buttonStyle(.plain).foregroundColor(ink).frame(height: foot)
    }
    private var card: some View {
        ZStack(alignment: .bottom) {
            Color(rgb: entry.face?.start ?? 0x17171c)
            Color(rgb: entry.face?.end ?? 0x2b2b33).frame(height: foot)
            if large {
                VStack(spacing: 0) {
                    logo.frame(height: 30).padding(.top, 10).padding(.horizontal, 28)
                    code.padding(.vertical, 8).padding(.horizontal, 14).frame(maxHeight: .infinity)
                    controls
                }
            } else {
                HStack(spacing: 0) {
                    code.padding(8).frame(maxWidth: .infinity)
                    VStack(spacing: 0) {
                        logo.padding(.vertical, 10).padding(.trailing, 14).frame(maxHeight: .infinity)
                        controls
                    }.frame(width: 150)
                }
            }
        }
    }
    var body: some View {
        let step: CGFloat = large ? 9 : 6
        ZStack(alignment: .top) {
            ForEach(Array(entry.behind.enumerated().reversed()), id: \.offset) { i, color in
                UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18)
                    .fill(Color(rgb: color))
                    .padding(.horizontal, CGFloat(i + 1) * 13)
                    .padding(.top, CGFloat(entry.behind.count - 1 - i) * step + 4)
            }
            card.clipShape(UnevenRoundedRectangle(
                    topLeadingRadius: entry.behind.isEmpty ? 0 : 20,
                    topTrailingRadius: entry.behind.isEmpty ? 0 : 20))
                .padding(.top, entry.behind.isEmpty ? 0 : CGFloat(entry.behind.count) * step + 4)
        }
        .containerBackground(for: .widget) {
            Color(.systemBackground).overlay(Color(rgb: entry.face?.start ?? 0x17171c).opacity(0.28))
        }
    }
}

@main
struct Deck: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "SimpanQR", intent: ChooseDeck.self, provider: Provider()) { entry in
            DeckView(entry: entry)
        }.configurationDisplayName("SimpanQR").description("Show codes allowed in your wallet.")
            .supportedFamilies([.systemMedium,.systemLarge])
            .contentMarginsDisabled()
    }
}
