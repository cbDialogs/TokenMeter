import SwiftUI

/// The app's Settings window (⌘,).
struct SettingsView: View {
    @Environment(UsageService.self) private var usage
    @Environment(MeterWindowController.self) private var meter
    @AppStorage(UsageService.keepLoginFreshKey) private var keepLoginFresh = false
    @AppStorage(PaceCalculator.resetWeekdayKey) private var resetWeekday = PaceCalculator.defaultResetWeekday
    @AppStorage(MeterPlacement.cornerKey) private var corner = MeterPlacement.Corner.topRight
    @AppStorage(MeterPlacement.offsetXKey) private var offsetX = 20.0
    @AppStorage(MeterPlacement.offsetYKey) private var offsetY = 20.0
    @AppStorage(MeterPlacement.widthKey) private var width = 220.0

    var body: some View {
        Form {
            Section("Position") {
                Picker("Corner", selection: $corner) {
                    ForEach(MeterPlacement.Corner.allCases) { Text($0.label).tag($0) }
                }
                offsetField("From the \(corner.isLeft ? "left" : "right") edge", value: $offsetX)
                offsetField("From the \(corner.isTop ? "top" : "bottom") edge", value: $offsetY)
                LabeledContent("Size") {
                    Slider(value: $width, in: MeterPlacement.widthRange)
                    Text("\(Int(width)) pt").monospacedDigit().frame(width: 52, alignment: .trailing)
                }
                LabeledContent("Or drag it") {
                    Button(meter.isMoving ? "Done Moving" : "Move Meter…") { meter.toggleMoving() }
                }
            }

            Section {
                Picker("Reset day of week", selection: $resetWeekday) {
                    ForEach(1...7, id: \.self) { Text(Calendar.current.weekdaySymbols[$0 - 1]).tag($0) }
                }
            } header: {
                Text("Pace")
            } footer: {
                Text("""
                    The day your weekly limit resets. The pace marker starts from 0% on this day and \
                    reaches 100% once a full week of work hours has passed.
                    """)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }

            Section {
                Toggle("Keep Claude Code login fresh", isOn: $keepLoginFresh)
                    .onChange(of: keepLoginFresh) { _, enabled in
                        if enabled { usage.refresh() }
                    }
            } footer: {
                Text("""
                    Claude Code's login expires after about 8 hours without use, and the meter goes stale. \
                    With this on, TokenMeter runs a tiny `claude -p` prompt (Haiku, no tools) shortly \
                    before expiry so Claude Code renews its own token. Each run uses a small amount of your \
                    usage and needs `claude` installed. Off by default.
                    """)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }

    private func offsetField(_ label: String, value: Binding<Double>) -> some View {
        LabeledContent(label) {
            TextField(label, value: value, format: .number.precision(.fractionLength(0)))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 60)
            Stepper(label, value: value, step: 10).labelsHidden()
            Text("pt").foregroundStyle(.secondary)
        }
    }
}
