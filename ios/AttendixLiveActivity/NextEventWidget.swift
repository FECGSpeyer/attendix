import AppIntents
import SwiftUI
import WidgetKit

// NEXT_EVENT: widget "Nächster Termin" for the home screen, the lock screen
// and CarPlay (iOS 26 shows every small widget there): time, place and own
// status. From iOS 17 it also answers: Zusagen, Später, Absagen; the last two
// ask for one of the group's reasons. In CarPlay the buttons need a touchscreen.
// Docs: docs/next-event-widget.md

private let nextEventKind = "NextEventWidget"

private extension Color {
    static let nextEventTint = Color(red: 0.18, green: 0.47, blue: 0.50)
}

// MARK: - Timeline

struct NextEventEntry: TimelineEntry {
    enum Content {
        case event(NextEvent, step: NextEventStep?)
        case empty
        case signedOut
        case unavailable
    }

    let date: Date
    let content: Content
}

struct NextEventProvider: TimelineProvider {
    /// A step change (Später -> reasons) redraws from the cache.
    private static let cacheSeconds: TimeInterval = 120

    static var example: NextEvent {
        let calendar = NextEventClock.calendar
        let day = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        let date = String(format: "%04d-%02d-%02d", parts.year ?? 2027, parts.month ?? 1, parts.day ?? 1)
        return NextEvent(
            attendanceId: 0, tenantId: 0,
            title: practiceText(de: "Probe", en: "Rehearsal"),
            group: practiceText(de: "Chor", en: "Choir"),
            place: practiceText(de: "Gemeindehaus", en: "Community hall"),
            start: "\(date)T19:30", end: "\(date)T21:30", allDay: false,
            status: .open, canAccept: true, acceptUntil: nil, answerUntil: nil, canLate: true, canDecline: true,
            lateReasons: [], absenceReasons: []
        )
    }

    func placeholder(in context: Context) -> NextEventEntry {
        NextEventEntry(date: Date(), content: .event(Self.example, step: nil))
    }

    func getSnapshot(in context: Context, completion: @escaping (NextEventEntry) -> Void) {
        let access = NextEventStore.load()
        if let access = access, let event = NextEventState.cached(access)?.events.first(where: { $0.endDate > Date() }) {
            completion(NextEventEntry(date: Date(), content: .event(event, step: nil)))
        } else if context.isPreview || access == nil {
            completion(placeholder(in: context))
        } else {
            completion(NextEventEntry(date: Date(), content: .empty))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextEventEntry>) -> Void) {
        Task { completion(await Self.timeline()) }
    }

    private static func timeline() async -> Timeline<NextEventEntry> {
        let now = Date()
        guard let access = NextEventStore.load() else {
            NextEventState.clear()
            return Timeline(
                entries: [NextEventEntry(date: now, content: .signedOut)],
                policy: .after(now.addingTimeInterval(6 * 3600))
            )
        }
        let step = NextEventState.step
        let cached = NextEventState.cached(access)
        if step?.kind == .reasons, let cached = cached, now.timeIntervalSince(cached.at) < cacheSeconds {
            return timeline(cached.events, step: step, now: now)
        }
        do {
            let events = try await NextEventApi.events(access)
            NextEventState.save(events, for: access)
            return timeline(events, step: step, now: now)
        } catch NextEventError.noAccess {
            // Without it the app registers the widget again when it opens.
            NextEventStore.drop(access)
            NextEventState.clear()
            return Timeline(
                entries: [NextEventEntry(date: now, content: .signedOut)],
                policy: .after(now.addingTimeInterval(6 * 3600))
            )
        } catch {
            // No network: the last known Termine, and try again soon.
            let retry = TimelineReloadPolicy.after(now.addingTimeInterval(15 * 60))
            if let cached = cached {
                return Timeline(entries: timeline(cached.events, step: step, now: now).entries, policy: retry)
            }
            return Timeline(entries: [NextEventEntry(date: now, content: .unavailable)], policy: retry)
        }
    }

    /// One entry now and one whenever something changes by itself: a step
    /// ends, the deadline passes, a Termin ends, midnight ("Morgen" -> "Heute").
    static func timeline(_ events: [NextEvent], step: NextEventStep?, now: Date) -> Timeline<NextEventEntry> {
        let calendar = NextEventClock.calendar
        var dates: [Date] = [now]
        if let step = step { dates.append(step.until) }
        for event in events {
            dates.append(event.endDate)
            if let until = event.acceptUntilDate { dates.append(until) }
            if let until = event.answerUntilDate { dates.append(until) }
        }
        for day in 1...3 {
            if let date = calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: now)) {
                dates.append(date)
            }
        }
        let limit = now.addingTimeInterval(3 * 86400)
        let moments = Set(dates.filter { $0 >= now && $0 <= limit }).sorted()
        let entries = moments.map { date -> NextEventEntry in
            guard let event = events.first(where: { $0.endDate > date }) else {
                return NextEventEntry(date: date, content: .empty)
            }
            var shown: NextEventStep?
            if let step = step, step.attendanceId == event.attendanceId, step.until > date { shown = step }
            return NextEventEntry(date: date, content: .event(event, step: shown))
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(3600)))
    }
}

// MARK: - Buttons (iOS 17)

/// Sends an answer.
@available(iOS 17.0, *)
struct NextEventAnswerIntent: AppIntent {
    static let title: LocalizedStringResource = "Termin beantworten"
    static let isDiscoverable = false

    @Parameter(title: "Termin")
    var attendanceId: Int

    @Parameter(title: "Antwort")
    var answer: String

    @Parameter(title: "Grund")
    var reason: String

    init() {}

    init(attendanceId: Int, answer: NextEventAnswer, reason: String = "") {
        self.attendanceId = attendanceId
        self.answer = answer.rawValue
        self.reason = reason
    }

    func perform() async throws -> some IntentResult {
        NextEventState.step = nil
        guard let access = NextEventStore.load(), let picked = NextEventAnswer(rawValue: answer) else {
            return .result()
        }
        let stored = await NextEventApi.answer(
            access, attendanceId: attendanceId, answer: picked, reason: reason
        )
        if stored {
            // WidgetKit reloads the timeline after this and loads the new
            // status; without network the cache shows the answer.
            if let cached = NextEventState.cached(access) {
                NextEventState.save(
                    cached.events.map { $0.attendanceId == attendanceId ? $0.answered(picked) : $0 }, for: access
                )
            }
            return .result()
        }
        NextEventState.step = NextEventStep(
            kind: .failed, attendanceId: attendanceId, answer: picked, page: 0,
            until: Date().addingTimeInterval(20)
        )
        return .result()
    }
}

/// Opens the reasons of "Später" / "Absagen" (or their next page), or closes them.
@available(iOS 17.0, *)
struct NextEventStepIntent: AppIntent {
    static let title: LocalizedStringResource = "Grund wählen"
    static let isDiscoverable = false

    @Parameter(title: "Termin")
    var attendanceId: Int

    @Parameter(title: "Antwort")
    var answer: String

    /// -1 closes the step.
    @Parameter(title: "Seite")
    var page: Int

    init() {}

    init(attendanceId: Int, answer: NextEventAnswer, page: Int) {
        self.attendanceId = attendanceId
        self.answer = answer.rawValue
        self.page = page
    }

    func perform() async throws -> some IntentResult {
        guard page >= 0, let picked = NextEventAnswer(rawValue: answer) else {
            NextEventState.step = nil
            return .result()
        }
        NextEventState.step = NextEventStep(
            kind: .reasons, attendanceId: attendanceId, answer: picked, page: page,
            until: Date().addingTimeInterval(60)
        )
        return .result()
    }
}

// MARK: - Views

struct NextEventView: View {
    let entry: NextEventEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch entry.content {
        case .event(let event, let step):
            eventView(event, step)
                .widgetURL(event.url)
        case .empty:
            NextEventNotice(
                symbol: "calendar",
                text: practiceText(de: "Kein Termin geplant", en: "No upcoming event")
            )
        case .signedOut:
            NextEventNotice(
                symbol: "person.crop.circle",
                text: practiceText(de: "Attendix einmal öffnen und anmelden", en: "Open Attendix once and sign in")
            )
        case .unavailable:
            NextEventNotice(
                symbol: "wifi.slash",
                text: practiceText(de: "Gerade keine Verbindung", en: "No connection right now")
            )
        }
    }

    @ViewBuilder
    private func eventView(_ event: NextEvent, _ step: NextEventStep?) -> some View {
        if family == .accessoryRectangular {
            NextEventLockScreen(event: event, now: entry.date)
        } else if #available(iOS 17.0, *), let step = step, step.kind == .reasons {
            NextEventReasons(event: event, step: step, compact: family == .systemSmall)
        } else {
            NextEventCard(
                event: event, now: entry.date, failed: step?.kind == .failed, compact: family == .systemSmall
            )
        }
    }
}

private struct NextEventNotice: View {
    let symbol: String
    let text: String
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .accessoryRectangular {
            Label(text, systemImage: symbol)
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(.nextEventTint)
                Text(text)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

private func nextEventWhen(_ event: NextEvent, now: Date) -> String {
    let day = NextEventClock.day(event.startDate, from: now)
    return event.allDay ? day : "\(day) · \(NextEventClock.time(event.startDate))"
}

private func nextEventStatusText(_ status: NextEventStatus) -> String {
    switch status {
    case .open: return practiceText(de: "Noch offen", en: "Not answered")
    case .present: return practiceText(de: "Zugesagt", en: "Accepted")
    case .late: return practiceText(de: "Kommt später", en: "Coming late")
    case .excused: return practiceText(de: "Abgemeldet", en: "Declined")
    case .absent: return practiceText(de: "Abwesend", en: "Absent")
    }
}

private func nextEventStatusSymbol(_ status: NextEventStatus) -> String {
    switch status {
    case .open: return "questionmark.circle"
    case .present: return "checkmark.circle.fill"
    case .late: return "clock.fill"
    case .excused, .absent: return "xmark.circle.fill"
    }
}

private func nextEventStatusColor(_ status: NextEventStatus) -> Color {
    switch status {
    case .open: return .secondary
    case .present: return .green
    case .late: return .orange
    case .excused, .absent: return .red
    }
}

private struct NextEventLockScreen: View {
    let event: NextEvent
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(nextEventWhen(event, now: now))
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(event.title)
                .lineLimit(1)
            Label(nextEventStatusText(event.status), systemImage: nextEventStatusSymbol(event.status))
                .font(.caption)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Small (also CarPlay) and medium.
private struct NextEventCard: View {
    let event: NextEvent
    let now: Date
    let failed: Bool
    let compact: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(nextEventWhen(event, now: now))
                .font(.headline)
                .foregroundColor(.nextEventTint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(event.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
            Spacer(minLength: 2)
            if failed {
                Label(
                    practiceText(de: "Nicht gespeichert", en: "Not saved"),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.caption.weight(.semibold))
                .foregroundColor(.red)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            } else {
                Label(nextEventStatusText(event.status), systemImage: nextEventStatusSymbol(event.status))
                    .font(.caption.weight(.semibold))
                    .foregroundColor(nextEventStatusColor(event.status))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            if #available(iOS 17.0, *) {
                NextEventButtons(event: event, now: now, compact: compact)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var subtitle: String {
        guard let place = event.place else { return event.group }
        return compact || event.group.isEmpty ? place : "\(place) · \(event.group)"
    }
}

@available(iOS 17.0, *)
private struct NextEventButtons: View {
    let event: NextEvent
    let now: Date
    let compact: Bool

    var body: some View {
        HStack(spacing: 6) {
            if event.acceptOpen(at: now) {
                Button(intent: NextEventAnswerIntent(attendanceId: event.attendanceId, answer: .present)) {
                    label("checkmark", practiceText(de: "Zusagen", en: "Accept"), .green)
                }
            }
            if event.canLate && event.answersOpen(at: now) {
                Button(intent: NextEventStepIntent(attendanceId: event.attendanceId, answer: .late, page: 0)) {
                    label("clock", practiceText(de: "Später", en: "Late"), .orange)
                }
            }
            if event.canDecline && event.answersOpen(at: now) {
                Button(intent: NextEventStepIntent(attendanceId: event.attendanceId, answer: .excused, page: 0)) {
                    label("xmark", practiceText(de: "Absagen", en: "Decline"), .red)
                }
            }
        }
        .buttonStyle(.plain)
    }

    /// Small widget: symbols only, so the buttons stay big enough to hit.
    private func label(_ symbol: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
            if !compact {
                Text(text)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .foregroundColor(color)
        .frame(maxWidth: .infinity, minHeight: 34)
        .background(RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.18)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// The group's reasons, four per page; a tap on one sends the answer.
@available(iOS 17.0, *)
private struct NextEventReasons: View {
    let event: NextEvent
    let step: NextEventStep
    let compact: Bool

    private var all: [String] { event.reasons(for: step.answer) }
    private var pages: Int { max(1, (all.count + 3) / 4) }
    private var page: Int { step.page % pages }
    private var shown: [String] { Array(all.dropFirst(page * 4).prefix(4)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if pages > 1 {
                    Button(intent: NextEventStepIntent(
                        attendanceId: event.attendanceId, answer: step.answer, page: (page + 1) % pages
                    )) {
                        icon("ellipsis", practiceText(de: "Weitere Gründe", en: "More reasons"))
                    }
                }
                Button(intent: NextEventStepIntent(
                    attendanceId: event.attendanceId, answer: step.answer, page: -1
                )) {
                    icon("arrow.uturn.backward", practiceText(de: "Zurück", en: "Back"))
                }
            }
            if compact {
                ForEach(shown, id: \.self) { reasonButton($0) }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible())], spacing: 6) {
                    ForEach(shown, id: \.self) { reasonButton($0) }
                }
            }
            Spacer(minLength: 0)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var color: Color { step.answer == .late ? .orange : .red }

    private var title: String {
        step.answer == .late
            ? practiceText(de: "Später: Grund?", en: "Late: reason?")
            : practiceText(de: "Absage: Grund?", en: "Decline: reason?")
    }

    private func icon(_ symbol: String, _ text: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.secondary)
            .frame(width: 24, height: 20)
            .contentShape(Rectangle())
            .accessibilityLabel(text)
    }

    private func reasonButton(_ reason: String) -> some View {
        Button(intent: NextEventAnswerIntent(
            attendanceId: event.attendanceId, answer: step.answer, reason: reason
        )) {
            Text(reason)
                .font(.footnote.weight(.medium))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: compact ? 22 : 36)
                .background(RoundedRectangle(cornerRadius: 8).fill(color.opacity(0.18)))
        }
    }
}

// MARK: - Widget

struct NextEventWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: nextEventKind, provider: NextEventProvider()) { entry in
            NextEventView(entry: entry)
                .practiceBackground()
        }
        .configurationDisplayName(practiceText(de: "Nächster Termin", en: "Next event"))
        .description(practiceText(
            de: "Uhrzeit, Ort und dein Status. Zusagen, später kommen oder absagen mit einem Tipp, auch in CarPlay.",
            en: "Time, place and your status. Accept, come late or decline with a tap, also in CarPlay."
        ))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
