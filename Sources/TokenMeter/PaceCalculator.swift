import Foundation

/// Computes how far through the usage week we are, counting only work hours.
/// The week starts on the day the weekly limit resets.
enum PaceCalculator {
    static let workdayStartHour = 8
    static let workdayEndHour = 17
    /// Calendar weekday numbers (1 = Sunday) that count as workdays.
    static let workdays = [2, 3, 4, 5, 6]
    /// UserDefaults key for the "Reset day of week" setting, a calendar weekday number.
    static let resetWeekdayKey = "resetWeekday"
    static let defaultResetWeekday = 1

    static var hoursPerDay: Double { Double(workdayEndHour - workdayStartHour) }
    static var hoursPerWeek: Double { hoursPerDay * Double(workdays.count) }

    /// Expected usage percentage (0–100) at `date`, for a week that starts at midnight on
    /// `resetWeekday` (1 = Sunday … 7 = Saturday).
    static func expectedPercent(at date: Date, resetWeekday: Int = defaultResetWeekday,
                                calendar: Calendar = .current) -> Double {
        let weekday = calendar.component(.weekday, from: date)
        let daysSinceReset = (weekday - resetWeekday + 7) % 7

        // Whole workdays since the reset, not counting today.
        let earlierWorkdays = (0..<daysSinceReset).count { offset in
            workdays.contains((resetWeekday - 1 + offset) % 7 + 1)
        }

        var todayHours = 0.0
        if workdays.contains(weekday) {
            let hoursIntoDay = date.timeIntervalSince(calendar.startOfDay(for: date)) / 3600
            todayHours = min(max(hoursIntoDay - Double(workdayStartHour), 0), hoursPerDay)
        }

        let elapsed = Double(earlierWorkdays) * hoursPerDay + todayHours
        return min(max(elapsed / hoursPerWeek * 100, 0), 100)
    }
}
