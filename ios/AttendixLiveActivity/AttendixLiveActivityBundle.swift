import SwiftUI
import WidgetKit

@main
struct AttendixLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        // Ablaufplan: from iOS 18 with the small family for CarPlay and the Watch.
        // Only one of the two may be registered for the same attributes.
        if #available(iOS 18.0, *) {
            PlanLiveActivityWithSmall()
        } else {
            PlanLiveActivity()
        }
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
