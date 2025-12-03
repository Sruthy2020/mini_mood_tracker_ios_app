import SwiftUI
import SwiftData

@main
struct MoodTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            //just go to home screen..
            HomeView()
        }
        // SwiftData container for my single model.
        .modelContainer(for: MoodEntry.self)
    }
}
