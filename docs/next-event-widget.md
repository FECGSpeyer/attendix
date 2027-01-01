# iOS widget "Nächster Termin" (home screen, lock screen, CarPlay)

Shows time, place and own status of the next Termin of all groups and answers it: Zusagen, Später, Absagen.
CarPlay (iOS 26) shows every `systemSmall` widget, no CarPlay entitlement is needed; buttons work there on
touchscreens only.

| Part | Where |
|------|-------|
| Widget, buttons (App Intents, iOS 17+) | `ios/AttendixLiveActivity/NextEventWidget.swift` |
| Data, requests, state between renderings | `ios/AttendixLiveActivity/NextEventModel.swift` |
| Shared access (keychain), compiled into app and extension | `ios/AttendixLiveActivity/NextEventStore.swift` |
| Channel `de.attendix/next_event_widget` | `ios/Runner/NextEventWidgetPlugin.swift` |
| Access per account, reload | `lib/core/services/next_event_widget_service.dart` |
| Edge Function (rules in `widget.ts`) | `supabase/functions/next-event-widget/` |
| Table `widget_tokens` | `supabase/migrations/202701011200_widget_tokens.sql` |

## How it works

- The widget runs without the app and has no login session. After login the app fetches a token from the Edge
  Function and stores it in a keychain group shared with the extension
  (`MXM3YWAKPL.io.stephanus.attendix.shared`). A keychain group needs no App Group and no change in the
  Apple developer account. In `Runner.entitlements` the app's own group must stay first: it is the default for new
  keychain items. The team ID is written out because `$(AppIdentifierPrefix)` can be empty in Xcode Cloud archives.
- The token can only read the account's own next Termine and answer them. The server stores its hash. Logout and
  account switch delete it; 180 days without use end it.
- The widget loads once an hour, after every answer, and whenever the app is left or changes an answer. Without
  network it keeps the last known Termine.
- Answers use `applySelfStatus` like the Telegram card: same deadline rules, same notification to the leaders. Only
  the group's own reasons are accepted. Termine with registration fields and duties are answered in the app.

## Test on a device

1. Install, open the app once signed in, add the widget "Nächster Termin" (small and medium).
2. Zusagen, Später with a reason, Absagen with a reason; compare with the app.
3. Log out: the widget asks to open Attendix.
4. CarPlay simulator: Xcode → Open Developer Tool → Simulator, I/O → External Displays → CarPlay.
