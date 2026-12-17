import Foundation
import Testing
@testable import TokenMeter

struct PaceCalculatorTests {
    let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Chicago")!
        return cal
    }()

    /// 2026-09-21 is a Monday.
    func date(day: Int, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
    }

    func expected(_ d: Date) -> Double { PaceCalculator.expectedPercent(at: d, calendar: calendar) }

    @Test func mondayStartIsZero() { #expect(expected(date(day: 21, hour: 8)) == 0) }
    @Test func mondayEarlyMorningIsZero() { #expect(expected(date(day: 21, hour: 3)) == 0) }
    @Test func wednesdayMiddayIsHalf() { #expect(expected(date(day: 23, hour: 12, minute: 30)) == 50) }
    @Test func fridayEndIsFull() { #expect(expected(date(day: 25, hour: 17)) == 100) }
    @Test func saturdayIsFull() { #expect(expected(date(day: 26, hour: 12)) == 100) }
    @Test func resetSundayIsZero() { #expect(expected(date(day: 27, hour: 12)) == 0) }

    @Test func overnightHoldsPreviousDayEnd() {
        #expect(expected(date(day: 22, hour: 3)) == 20)
        #expect(expected(date(day: 21, hour: 17)) == 20)
        #expect(expected(date(day: 21, hour: 22)) == 20)
    }

    @Test func thursdayBeforeWorkIsSixty() { #expect(expected(date(day: 24, hour: 7, minute: 28)) == 60) }

    // Reset on Wednesday (weekday 4): the week runs Wed, Thu, Fri, Mon, Tue.
    func wednesdayReset(_ d: Date) -> Double {
        PaceCalculator.expectedPercent(at: d, resetWeekday: 4, calendar: calendar)
    }

    @Test func weekdayResetStartsAtZero() { #expect(wednesdayReset(date(day: 23, hour: 8)) == 0) }
    @Test func weekdayResetCountsFromResetDay() { #expect(wednesdayReset(date(day: 24, hour: 12, minute: 30)) == 30) }
    @Test func weekdayResetHoldsOverWeekend() {
        #expect(wednesdayReset(date(day: 25, hour: 17)) == 60)
        #expect(wednesdayReset(date(day: 26, hour: 12)) == 60)
        #expect(wednesdayReset(date(day: 27, hour: 12)) == 60)
    }
    @Test func weekdayResetCarriesIntoNextWeek() {
        #expect(wednesdayReset(date(day: 28, hour: 17)) == 80)
        #expect(wednesdayReset(date(day: 29, hour: 17)) == 100)
        #expect(wednesdayReset(date(day: 22, hour: 23)) == 100)
    }
    @Test func saturdayResetMatchesWorkWeek() {
        let d = date(day: 23, hour: 12, minute: 30)
        #expect(PaceCalculator.expectedPercent(at: d, resetWeekday: 7, calendar: calendar) == 50)
    }
}
