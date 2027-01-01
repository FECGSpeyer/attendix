import SwiftUI
import WidgetKit

@main
struct AttendixLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        // Ablaufplan: from iOS 18 with the small family for CarPlay and the Watch.
        // Only one of the two may be registered for the same attributes.
        // WidgetBundleBuilder has no buildEither and accepts an if only as an
        // availability check (a plain runtime if does not compile), so one
        // #available and one #unavailable instead of one if with two branches.
        if #available(iOS 18.0, *) {
            PlanLiveActivityWithSmall()
        }
        if #unavailable(iOS 18.0) {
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
