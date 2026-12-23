import SwiftUI
import WidgetKit

@main
struct AttendixLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        if #available(iOS 16.1, *) {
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
