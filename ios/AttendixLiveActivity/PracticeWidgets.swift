import AppIntents
import SwiftUI
import WidgetKit

// PRACTICE: quick access to Metronom and Stimmgerät from the home screen,
// the lock screen (iOS 16+) and Control Center / Action button (iOS 18+).
// Every entry opens attendix://tools/<tool>; the app handles the link in
// Dart (lib/features/practice/data/practice_shortcuts.dart).

enum PracticeTool: String, CaseIterable {
    case tuner = "stimmgeraet"
    case metronome = "metronom"

    var url: URL { URL(string: "attendix://tools/\(rawValue)")! }

    var symbol: String {
        switch self {
        case .tuner: return "tuningfork"
        case .metronome: return "metronome"
        }
    }

    var title: String {
        switch self {
        case .tuner: return practiceText(de: "Stimmgerät", en: "Tuner")
        case .metronome: return practiceText(de: "Metronom", en: "Metronome")
        }
    }

    var kind: String {
        switch self {
        case .tuner: return "PracticeTunerWidget"
        case .metronome: return "PracticeMetronomeWidget"
        }
    }
}

/// The app is German and English; the extension follows the device language.
func practiceText(de: String, en: String) -> String {
    (Locale.preferredLanguages.first ?? "de").hasPrefix("de") ? de : en
}

private let practiceTint = Color(red: 0.18, green: 0.47, blue: 0.50)

struct PracticeEntry: TimelineEntry {
    let date: Date
}

/// Static content: one entry, never refreshed.
struct PracticeProvider: TimelineProvider {
    func placeholder(in context: Context) -> PracticeEntry { PracticeEntry(date: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (PracticeEntry) -> Void) {
        completion(PracticeEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PracticeEntry>) -> Void) {
        completion(Timeline(entries: [PracticeEntry(date: Date())], policy: .never))
    }
}

extension View {
    /// iOS 17 requires a container background; earlier versions paint it.
    @ViewBuilder
    func practiceBackground() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(for: .widget) { Color(.systemBackground) }
        } else {
            background(Color(.systemBackground))
        }
    }
}

// MARK: - One tool: home screen (small) and lock screen

struct PracticeToolView: View {
    let tool: PracticeTool
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: tool.symbol)
                    .font(.system(size: 22, weight: .semibold))
            }
            .widgetURL(tool.url)
            .accessibilityLabel(tool.title)
        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(systemName: tool.symbol)
                    .font(.system(size: 20, weight: .semibold))
                Text(tool.title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(tool.url)
        default:
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: tool.symbol)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundColor(practiceTint)
                Spacer(minLength: 8)
                Text(tool.title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("Attendix")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .practiceBackground()
            .widgetURL(tool.url)
        }
    }
}

/// Shared configuration for one tool. Not a `Widget` itself: WidgetKit
/// requires a parameterless `init()`, which a stored `tool` would prevent.
struct PracticeToolConfiguration {
    let tool: PracticeTool

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: tool.kind, provider: PracticeProvider()) { _ in
            PracticeToolView(tool: tool)
        }
        .configurationDisplayName(tool.title)
        .description(practiceText(
            de: "Öffnet \(tool.title) in Attendix.",
            en: "Opens the \(tool.title.lowercased()) in Attendix."
        ))
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}

struct PracticeTunerWidget: Widget {
    var body: some WidgetConfiguration { PracticeToolConfiguration(tool: .tuner).body }
}

struct PracticeMetronomeWidget: Widget {
    var body: some WidgetConfiguration { PracticeToolConfiguration(tool: .metronome).body }
}

// MARK: - Both tools side by side (home screen, medium)

struct PracticeBothView: View {
    var body: some View {
        HStack(spacing: 10) {
            ForEach(PracticeTool.allCases, id: \.rawValue) { tool in
                Link(destination: tool.url) {
                    VStack(spacing: 8) {
                        Image(systemName: tool.symbol)
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundColor(practiceTint)
                        Text(tool.title)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 16).fill(practiceTint.opacity(0.12)))
                }
            }
        }
        .practiceBackground()
    }
}

struct PracticeBothWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PracticeWidget", provider: PracticeProvider()) { _ in
            PracticeBothView()
        }
        .configurationDisplayName(practiceText(de: "Üben", en: "Practice"))
        .description(practiceText(
            de: "Stimmgerät und Metronom mit einem Tipp.",
            en: "Tuner and metronome with one tap."
        ))
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - Control Center, lock screen controls and Action button (iOS 18)

@available(iOS 18.0, *)
struct OpenTunerIntent: AppIntent {
    static let title: LocalizedStringResource = "Stimmgerät öffnen"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult & OpensIntent {
        .result(opensIntent: OpenURLIntent(PracticeTool.tuner.url))
    }
}

@available(iOS 18.0, *)
struct OpenMetronomeIntent: AppIntent {
    static let title: LocalizedStringResource = "Metronom öffnen"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult & OpensIntent {
        .result(opensIntent: OpenURLIntent(PracticeTool.metronome.url))
    }
}

@available(iOS 18.0, *)
struct PracticeTunerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "PracticeTunerControl") {
            ControlWidgetButton(action: OpenTunerIntent()) {
                Label(PracticeTool.tuner.title, systemImage: PracticeTool.tuner.symbol)
            }
        }
        .displayName(LocalizedStringResource(String.LocalizationValue(PracticeTool.tuner.title)))
    }
}

@available(iOS 18.0, *)
struct PracticeMetronomeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "PracticeMetronomeControl") {
            ControlWidgetButton(action: OpenMetronomeIntent()) {
                Label(PracticeTool.metronome.title, systemImage: PracticeTool.metronome.symbol)
            }
        }
        .displayName(LocalizedStringResource(String.LocalizationValue(PracticeTool.metronome.title)))
    }
}
