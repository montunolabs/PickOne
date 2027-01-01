import Foundation

protocol TonightMoodRepository: Sendable {
    /// The mood chosen for the current night, or `nil` once that night is over.
    func mood(asOf date: Date) -> TonightMood?
    func save(_ mood: TonightMood?, at date: Date)
}
