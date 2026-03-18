import Foundation
import SwiftData

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String
    var category: HabitCategory
    var icon: String
    var costPerUnit: Double?
    var timePerUnitMinutes: Int?
    var startedAt: Date
    var createdAt: Date
    var updatedAt: Date
    var sortOrder: Int

    @Relationship(deleteRule: .cascade, inverse: \Relapse.habit)
    var relapses: [Relapse] = []

    init(
        name: String,
        category: HabitCategory,
        icon: String,
        costPerUnit: Double? = nil,
        timePerUnitMinutes: Int? = nil,
        startedAt: Date = .now
    ) {
        self.id = UUID()
        self.name = name
        self.category = category
        self.icon = icon
        self.costPerUnit = costPerUnit
        self.timePerUnitMinutes = timePerUnitMinutes
        self.startedAt = startedAt
        self.createdAt = .now
        self.updatedAt = .now
        self.sortOrder = 0
    }

    var elapsed: TimeInterval {
        Date.now.timeIntervalSince(startedAt)
    }

    var savedMoney: Double? {
        guard let cost = costPerUnit else { return nil }
        return cost * (elapsed / 86400.0)
    }
}
