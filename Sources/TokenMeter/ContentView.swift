import SwiftUI

/// Three equal gauges, one over the other: Fable weekly, all-models weekly, 5-hour session.
struct ContentView: View {
    @Environment(UsageService.self) private var usage
    @Environment(MeterWindowController.self) private var meter
    @AppStorage(PaceCalculator.resetWeekdayKey) private var resetWeekday = PaceCalculator.defaultResetWeekday

    var body: some View {
        // Re-evaluate the expected pace every minute.
        TimelineView(.everyMinute) { timeline in
            let expected = PaceCalculator.expectedPercent(at: timeline.date, resetWeekday: resetWeekday)
            let pace = "pace \(Int(expected.rounded()))%"
            let dimmed = usage.errorMessage != nil
            VStack(spacing: 6) {
                GaugeView(
                    actual: usage.modelPercent,
                    expected: expected,
                    title: "\(UsageService.modelName) weekly",
                    subtitle: pace + resetText(usage.modelResetsAt, prefix: " · resets "),
                    dimmed: dimmed
                )
                GaugeView(
                    actual: usage.weeklyAllPercent,
                    expected: expected,
                    title: "All models weekly",
                    subtitle: pace + resetText(usage.weeklyAllResetsAt, prefix: " · resets "),
                    dimmed: dimmed
                )
                GaugeView(
                    actual: usage.sessionPercent,
                    expected: nil,
                    title: "Session",
                    subtitle: resetText(usage.sessionResetsAt, prefix: "resets "),
                    dimmed: dimmed
                )
                statusLine
            }
            .animation(.spring(duration: 0.8, bounce: 0.3), value: usage.modelPercent)
            .animation(.spring(duration: 0.8, bounce: 0.3), value: usage.weeklyAllPercent)
            .animation(.spring(duration: 0.8, bounce: 0.3), value: usage.sessionPercent)
            .animation(.easeInOut(duration: 0.8), value: expected)
            .padding(10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            // Fully transparent pixels let clicks through, so give the drag something to hold.
            if meter.isMoving {
                RoundedRectangle(cornerRadius: 16).fill(Color.accentColor.opacity(0.15))
            }
        }
        .overlay {
            if meter.isMoving {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
        }
    }

    @ViewBuilder private var statusLine: some View {
        Group {
            if meter.isMoving {
                Text("Drag to move · ⇧⌘M when done")
                    .foregroundStyle(Brass.ink)
            } else if usage.isRefreshingLogin {
                Label("Renewing Claude Code login…", systemImage: "arrow.clockwise")
                    .foregroundStyle(Brass.ink)
            } else if let error = usage.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Brass.warning)
            } else {
                let updated = usage.lastUpdated.map { "Updated \($0.formatted(date: .omitted, time: .shortened))" }
                Text(updated ?? (usage.isLoading ? "Loading…" : "--"))
                    .foregroundStyle(Brass.ink)
            }
        }
        .font(.caption)
        .lineLimit(2)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.7)
        // The window is transparent, so the text sits on its own brass plaque over the wallpaper.
        .padding(.horizontal, 10)
        .padding(.vertical, 2)
        .background(
            LinearGradient(colors: [Brass.highlight, Brass.light, Brass.mid], startPoint: .top, endPoint: .bottom),
            in: Capsule())
        .overlay(Capsule().strokeBorder(Brass.dark, lineWidth: 1))
    }

    private func resetText(_ date: Date?, prefix: String) -> String {
        guard let date else { return "" }
        let sameDay = Calendar.current.isDateInToday(date)
        let style = sameDay
            ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
        return prefix + style
    }
}
