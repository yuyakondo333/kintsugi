import Foundation
import SwiftData

@Model
final class Relapse {
    @Attribute(.unique) var id: UUID
    var habit: Habit?
    var occurredAt: Date
    var trigger: RelapseTrigger
    var emotion: RelapseEmotion
    var location: RelapseLocation
    var note: String?
    var streakBeforeSeconds: Int
    var crackPatternSeed: Int
    var createdAt: Date

    init(
        habit: Habit,
        trigger: RelapseTrigger,
        emotion: RelapseEmotion,
        location: RelapseLocation,
        note: String? = nil,
        streakBeforeSeconds: Int,
        crackPatternSeed: Int
    ) {
        self.id = UUID()
        self.habit = habit
        self.occurredAt = .now
        self.trigger = trigger
        self.emotion = emotion
        self.location = location
        self.note = note
        self.streakBeforeSeconds = streakBeforeSeconds
        self.crackPatternSeed = crackPatternSeed
        self.createdAt = .now
    }
}
