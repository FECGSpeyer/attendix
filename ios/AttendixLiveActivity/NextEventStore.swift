import Foundation
import Security

// NEXT_EVENT: access of the widget "Nächster Termin" to the server. Compiled
// into the app (writes it, NextEventWidgetPlugin.swift) and the widget
// extension (reads it).
//
/// The widget runs without the app and has no login session. The app fetches a
/// token that can only read and answer the account's own next Termine (Edge
/// Function next-event-widget) and puts it into a keychain group both share.
/// A keychain group needs no App Group in the Apple developer account.
struct NextEventAccess: Codable, Equatable {
    let token: String
    /// Supabase URL and anon key of the app.
    let url: String
    let apiKey: String
    /// Account the token belongs to.
    let userId: String
}

enum NextEventStore {
    private static let service = "attendix.next-event-widget"
    private static let account = "access"

    /// `<team>.io.stephanus.attendix.shared` (Info.plist, same as in the entitlements).
    private static var group: String? {
        Bundle.main.object(forInfoDictionaryKey: "AttendixSharedKeychainGroup") as? String
    }

    private static func baseQuery() -> [String: Any]? {
        guard let group = group, !group.isEmpty else { return nil }
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: group,
        ]
    }

    static func load() -> NextEventAccess? {
        guard var query = baseQuery() else { return nil }
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(NextEventAccess.self, from: data)
    }

    @discardableResult
    static func save(_ access: NextEventAccess) -> Bool {
        guard var query = baseQuery(), let data = try? JSONEncoder().encode(access) else { return false }
        SecItemDelete(query as CFDictionary)
        query[kSecValueData as String] = data
        // CarPlay and the lock screen show the widget while the iPhone is locked.
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    /// The server no longer accepts this access. A newer one the app stored
    /// meanwhile stays.
    static func drop(_ access: NextEventAccess) {
        if load()?.token == access.token { clear() }
    }

    static func clear() {
        guard let query = baseQuery() else { return }
        SecItemDelete(query as CFDictionary)
    }
}
