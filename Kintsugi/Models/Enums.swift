import Foundation

enum HabitCategory: String, Codable, CaseIterable {
    case smoking
    case drinking
    case socialMedia
    case lateNight
    case snacking
    case nailBiting
    case shopping
    case caffeine
    case gambling
    case other
}

enum RelapseTrigger: String, Codable, CaseIterable {
    case stress
    case boredom
    case fatigue
    case social
    case habitual
    case other
}

enum RelapseEmotion: String, Codable, CaseIterable {
    case anxiety
    case anger
    case sadness
    case loneliness
    case joy
    case other
}

enum RelapseLocation: String, Codable, CaseIterable {
    case home
    case work
    case outside
    case restaurant
    case other
}
