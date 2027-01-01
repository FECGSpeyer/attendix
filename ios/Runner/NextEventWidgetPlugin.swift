import Flutter
import Foundation
import WidgetKit

// NEXT_EVENT: hands the widget "Nächster Termin" its access and reloads it.
// Channel de.attendix/next_event_widget; Dart side:
// lib/core/services/next_event_widget_service.dart.
//
// access -> { token, userId, url, apiKey } or nil
// save { token, url, apiKey, userId } -> Bool (false: keychain not available)
// clear, reload
public class NextEventWidgetPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "de.attendix/next_event_widget", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(NextEventWidgetPlugin(), channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "access":
            result(NextEventStore.load().map { ["token": $0.token, "userId": $0.userId, "url": $0.url, "apiKey": $0.apiKey] })
        case "save":
            guard let args = call.arguments as? [String: Any],
                  let token = args["token"] as? String,
                  let url = args["url"] as? String,
                  let apiKey = args["apiKey"] as? String,
                  let userId = args["userId"] as? String else {
                result(false)
                return
            }
            let access = NextEventAccess(token: token, url: url, apiKey: apiKey, userId: userId)
            let saved = NextEventStore.save(access)
            reload()
            result(saved)
        case "clear":
            NextEventStore.clear()
            reload()
            result(nil)
        case "reload":
            reload()
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func reload() {
        WidgetCenter.shared.reloadTimelines(ofKind: "NextEventWidget")
    }
}
