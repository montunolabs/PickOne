import Foundation

/// Stores tonight's mood with the time it was chosen. It ends at the next 5 in
/// the morning, so it survives a relaunch but not the night.
struct UserDefaultsTonightMoodRepository: TonightMoodRepository {
    static let moodKey = "home_tonight_mood_v1"
    static let chosenAtKey = "home_tonight_mood_chosen_at_v1"
    private static let endingHour = 5

    private let suiteName: String?
    private let calendar: Calendar

    init(suiteName: String? = nil, calendar: Calendar = .autoupdatingCurrent) {
        self.suiteName = suiteName
        self.calendar = calendar
    }

    func mood(asOf date: Date) -> TonightMood? {
        guard
            let mood = defaults.string(forKey: Self.moodKey).flatMap(TonightMood.init(rawValue:)),
            let chosenAt = defaults.object(forKey: Self.chosenAtKey) as? Date,
            let end = calendar.nextDate(
                after: chosenAt,
                matching: DateComponents(hour: Self.endingHour, minute: 0),
                matchingPolicy: .nextTime
            ),
            date < end
        else {
            return nil
        }
        return mood
    }

    func save(_ mood: TonightMood?, at date: Date) {
        defaults.set(mood?.rawValue, forKey: Self.moodKey)
        defaults.set(mood == nil ? nil : date, forKey: Self.chosenAtKey)
    }

    private var defaults: UserDefaults {
        suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }
}
