import AppKit
import SwiftUI

@main
struct TokenMeterApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        // The meter itself is an AppKit window owned by MeterWindowController.
        Settings {
            SettingsView()
                .environment(appDelegate.usage)
                .environment(appDelegate.meter)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Refresh") { appDelegate.usage.refresh() }
                    .keyboardShortcut("r")
                Button(appDelegate.meter.isMoving ? "Done Moving" : "Move Meter") {
                    appDelegate.meter.toggleMoving()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let usage = UsageService()
    private(set) lazy var meter = MeterWindowController(usage: usage)

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Needed when launched via `swift run` (no bundle), harmless in the .app.
        NSApp.setActivationPolicy(.regular)
        meter.show()
        usage.start()
    }

    // The meter never closes, and closing Settings must not quit the app.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
