import Foundation

// NEXT_EVENT: data of the widget "Nächster Termin" and its requests to the
// Edge Function next-event-widget.

enum NextEventStatus: String, Codable {
    case open, present, late, excused, absent
}

struct NextEvent: Codable {
    let attendanceId: Int
    let tenantId: Int
    let title: String
    let group: String
    let place: String?
    /// Wall clock in Europe/Berlin, "yyyy-MM-dd'T'HH:mm".
    let start: String
    let end: String
    let allDay: Bool
    var status: NextEventStatus
    var canAccept: Bool
    let acceptUntil: String?
    /// No answer at all after this.
    let answerUntil: String?
    var canLate: Bool
    var canDecline: Bool
    let lateReasons: [String]
    let absenceReasons: [String]

    var startDate: Date { NextEventClock.date(start) ?? .distantPast }
    var endDate: Date { NextEventClock.date(end) ?? .distantPast }
    var acceptUntilDate: Date? { acceptUntil.flatMap { NextEventClock.date($0) } }
    var answerUntilDate: Date? { answerUntil.flatMap { NextEventClock.date($0) } }

    /// The server takes answers until the Termin is over.
    func answersOpen(at date: Date) -> Bool {
        guard let until = answerUntilDate else { return true }
        return date < until
    }

    /// The Termin after a stored answer, until the server's version is loaded.
    func answered(_ answer: NextEventAnswer) -> NextEvent {
        var event = self
        switch answer {
        case .present:
            event.status = .present
            event.canAccept = false
        case .late:
            event.status = .late
            event.canLate = false
        case .excused:
            event.status = .excused
            event.canLate = false
            event.canDecline = false
        }
        return event
    }

    func acceptOpen(at date: Date) -> Bool {
        guard canAccept, answersOpen(at: date) else { return false }
        guard let until = acceptUntilDate else { return true }
        return date < until
    }

    var url: URL? {
        URL(string: "attendix://open-attendance?id=\(attendanceId)&tenantId=\(tenantId)")
    }

    func reasons(for answer: NextEventAnswer) -> [String] {
        switch answer {
        case .present: return []
        case .late: return lateReasons
        case .excused: return absenceReasons
        }
    }
}

/// Answers of the widget, named like the server's.
enum NextEventAnswer: String, Codable {
    case present, late, excused
}

/// The server sends wall clock times of Europe/Berlin.
enum NextEventClock {
    static let zone = TimeZone(identifier: "Europe/Berlin") ?? .current

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    private static func formatter(_ format: String, locale: Locale) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = zone
        formatter.dateFormat = format
        return formatter
    }

    static func date(_ wallClock: String) -> Date? {
        formatter("yyyy-MM-dd'T'HH:mm", locale: Locale(identifier: "en_US_POSIX")).date(from: wallClock)
    }

    static func time(_ date: Date) -> String {
        formatter("HH:mm", locale: Locale(identifier: "de_DE")).string(from: date)
    }

    /// "Heute", "Morgen" or "Di., 5.1.".
    static func day(_ date: Date, from now: Date) -> String {
        let calendar = NextEventClock.calendar
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
        ).day ?? 0
        if days <= 0 { return practiceText(de: "Heute", en: "Today") }
        if days == 1 { return practiceText(de: "Morgen", en: "Tomorrow") }
        let german = practiceText(de: "de", en: "en") == "de"
        return formatter(german ? "EEE d.M." : "EEE, MMM d", locale: Locale(identifier: german ? "de_DE" : "en_US"))
            .string(from: date)
    }
}

// MARK: - Requests

enum NextEventError: Error {
    /// Logged out, or the token is no longer accepted: open the app once.
    case noAccess
    case failed
}

enum NextEventApi {
    private struct EventsResponse: Decodable { let events: [NextEvent] }

    private static func post(_ access: NextEventAccess, _ body: [String: Any]) async throws -> (Data, Int) {
        guard let url = URL(string: "\(access.url)/functions/v1/next-event-widget") else {
            throw NextEventError.failed
        }
        var body = body
        body["token"] = access.token
        var request = URLRequest(url: url, timeoutInterval: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(access.apiKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(access.apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    static func events(_ access: NextEventAccess) async throws -> [NextEvent] {
        let (data, status) = try await post(access, ["action": "events"])
        if status == 401 { throw NextEventError.noAccess }
        guard status == 200 else { throw NextEventError.failed }
        return try JSONDecoder().decode(EventsResponse.self, from: data).events
    }

    /// False when the server did not store the answer (deadline passed, Termin gone).
    static func answer(
        _ access: NextEventAccess, attendanceId: Int, answer: NextEventAnswer, reason: String
    ) async -> Bool {
        let body: [String: Any] = [
            "action": "answer", "attendanceId": attendanceId, "answer": answer.rawValue, "reason": reason,
        ]
        guard let (_, status) = try? await post(access, body) else { return false }
        return status == 200
    }
}

// MARK: - State between two renderings (only inside the widget extension)

/// Open step of the widget: choosing the reason, or the notice that an answer
/// was not stored. It ends by itself after a short time.
struct NextEventStep: Codable {
    enum Kind: String, Codable { case reasons, failed }
    let kind: Kind
    let attendanceId: Int
    let answer: NextEventAnswer
    let page: Int
    let until: Date
}

enum NextEventState {
    private static let eventsKey = "next_event_cache"
    private static let stepKey = "next_event_step"

    private struct Cache: Codable {
        let token: String
        let at: Date
        let events: [NextEvent]
    }

    /// The last loaded Termine of this access, for a step change and without network.
    static func cached(_ access: NextEventAccess) -> (events: [NextEvent], at: Date)? {
        guard let data = UserDefaults.standard.data(forKey: eventsKey),
              let cache = try? JSONDecoder().decode(Cache.self, from: data),
              cache.token == access.token else { return nil }
        return (cache.events, cache.at)
    }

    static func save(_ events: [NextEvent], for access: NextEventAccess) {
        let cache = Cache(token: access.token, at: Date(), events: events)
        UserDefaults.standard.set(try? JSONEncoder().encode(cache), forKey: eventsKey)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: eventsKey)
        UserDefaults.standard.removeObject(forKey: stepKey)
    }

    static var step: NextEventStep? {
        get {
            guard let data = UserDefaults.standard.data(forKey: stepKey),
                  let step = try? JSONDecoder().decode(NextEventStep.self, from: data),
                  step.until > Date() else { return nil }
            return step
        }
        set {
            if let newValue = newValue {
                UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: stepKey)
            } else {
                UserDefaults.standard.removeObject(forKey: stepKey)
            }
        }
    }
}
