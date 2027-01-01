import SwiftUI
import WidgetKit

// The Ablaufplan activity has the small family (CarPlay, Apple Watch) only from
// iOS 18, and only one of the two variants may be registered for the same
// attributes. WidgetBundleBuilder cannot express "below iOS 18": it accepts an
// `if` only as `#available` without else. So there is one bundle per system,
// without any condition, and the entry point picks it.
@main
enum AttendixWidgets {
    static func main() {
        if #available(iOS 18.0, *) {
            AttendixWidgetBundle.main()
        } else {
            AttendixWidgetBundleBeforeIOS18.main()
        }
    }
}

@available(iOS 18.0, *)
struct AttendixWidgetBundle: WidgetBundle {
    var body: some Widget {
        PlanLiveActivityWithSmall()
        // NEXT_EVENT: Nächster Termin, also in CarPlay (NextEventWidget.swift).
        NextEventWidget()
        // PRACTICE: Stimmgerät and Metronom (PracticeWidgets.swift).
        PracticeTunerWidget()
        PracticeMetronomeWidget()
        PracticeBothWidget()
        PracticeTunerControl()
        PracticeMetronomeControl()
    }
}

struct AttendixWidgetBundleBeforeIOS18: WidgetBundle {
    var body: some Widget {
        PlanLiveActivity()
        NextEventWidget()
        PracticeTunerWidget()
        PracticeMetronomeWidget()
        PracticeBothWidget()
    }
}
