import SwiftData
import SwiftUI

@main
struct KintsugiApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Habit.self, Relapse.self])
    }
}
