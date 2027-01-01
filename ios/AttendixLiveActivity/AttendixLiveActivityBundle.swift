import SwiftUI
import WidgetKit

@main
struct AttendixLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        // Ablaufplan: from iOS 18 with the small family for CarPlay and the Watch.
        // Only one of the two may be registered for the same attributes.
        // WidgetBundleBuilder has no buildEither, so two plain ifs instead of one with two branches.
        if #available(iOS 18.0, *) {
            PlanLiveActivityWithSmall()
        }
        if !supportsSmallActivityFamily {
            PlanLiveActivity()
        }
        // NEXT_EVENT: Nächster Termin, also in CarPlay (NextEventWidget.swift).
        NextEventWidget()
        // PRACTICE: Stimmgerät and Metronom (PracticeWidgets.swift).
        PracticeTunerWidget()
        PracticeMetronomeWidget()
        PracticeBothWidget()
        if #available(iOS 18.0, *) {
            PracticeTunerControl()
            PracticeMetronomeControl()
        }
    }
}

/// True from iOS 18, where the Ablaufplan activity offers the small family.
private var supportsSmallActivityFamily: Bool {
    if #available(iOS 18.0, *) { return true }
    return false
}
