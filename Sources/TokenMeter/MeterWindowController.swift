import AppKit
import Observation
import SwiftUI

/// A borderless window that may become key, so it can be dragged and resized while being moved.
final class MeterWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Where the meter sits: a corner of the main display plus a distance from its two edges.
struct MeterPlacement: Equatable {
    enum Corner: String, CaseIterable, Identifiable {
        case topLeft, topRight, bottomLeft, bottomRight
        var id: String { rawValue }
        var label: String {
            switch self {
            case .topLeft: "Top left"
            case .topRight: "Top right"
            case .bottomLeft: "Bottom left"
            case .bottomRight: "Bottom right"
            }
        }
        var isLeft: Bool { self == .topLeft || self == .bottomLeft }
        var isTop: Bool { self == .topLeft || self == .topRight }
    }

    static let cornerKey = "meterCorner"
    static let offsetXKey = "meterOffsetX"
    static let offsetYKey = "meterOffsetY"
    static let widthKey = "meterWidth"
    static let widthRange = 140.0...440.0
    /// Height of the meter for a width of 1.
    static let aspect = 650.0 / 220.0
    static var defaults: [String: Any] {
        [cornerKey: Corner.topRight.rawValue, offsetXKey: 20.0, offsetYKey: 20.0, widthKey: 220.0]
    }

    var corner: Corner
    /// Distance from the corner's vertical and horizontal screen edges, in points.
    var offsetX: Double
    var offsetY: Double
    var width: Double

    var size: CGSize {
        let width = min(max(self.width, Self.widthRange.lowerBound), Self.widthRange.upperBound).rounded()
        return CGSize(width: width, height: (width * Self.aspect).rounded())
    }

    /// The window frame inside `visible`, in AppKit's bottom-left coordinates.
    func frame(in visible: CGRect) -> CGRect {
        let size = size
        let x = corner.isLeft ? visible.minX + offsetX : visible.maxX - offsetX - size.width
        let y = corner.isTop ? visible.maxY - offsetY - size.height : visible.minY + offsetY
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }

    /// The placement that puts the meter at `frame`, measured from `corner`.
    init(frame: CGRect, corner: Corner, in visible: CGRect) {
        self.corner = corner
        offsetX = (corner.isLeft ? frame.minX - visible.minX : visible.maxX - frame.maxX).rounded()
        offsetY = (corner.isTop ? visible.maxY - frame.maxY : frame.minY - visible.minY).rounded()
        width = frame.width.rounded()
    }

    init(corner: Corner, offsetX: Double, offsetY: Double, width: Double) {
        self.corner = corner
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.width = width
    }

    init(defaults: UserDefaults = .standard) {
        corner = Corner(rawValue: defaults.string(forKey: Self.cornerKey) ?? "") ?? .topRight
        offsetX = defaults.double(forKey: Self.offsetXKey)
        offsetY = defaults.double(forKey: Self.offsetYKey)
        width = defaults.double(forKey: Self.widthKey)
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(corner.rawValue, forKey: Self.cornerKey)
        defaults.set(offsetX, forKey: Self.offsetXKey)
        defaults.set(offsetY, forKey: Self.offsetYKey)
        defaults.set(width, forKey: Self.widthKey)
    }
}

/// Owns the meter window. Normally it sits on the desktop, under every other window, and
/// ignores the mouse. In move mode it floats on top and can be dragged and resized.
@MainActor
@Observable
final class MeterWindowController {
    private(set) var isMoving = false
    @ObservationIgnored private let window: MeterWindow
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init(usage: UsageService) {
        UserDefaults.standard.register(defaults: MeterPlacement.defaults)
        window = MeterWindow(contentRect: NSRect(origin: .zero, size: MeterPlacement().size),
                             styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.contentAspectRatio = NSSize(width: 1, height: MeterPlacement.aspect)
        window.contentMinSize = MeterPlacement(corner: .topLeft, offsetX: 0, offsetY: 0,
                                               width: MeterPlacement.widthRange.lowerBound).size
        window.contentMaxSize = MeterPlacement(corner: .topLeft, offsetX: 0, offsetY: 0,
                                               width: MeterPlacement.widthRange.upperBound).size
        window.contentView = NSHostingView(rootView: ContentView().environment(usage).environment(self))
        applyWindowMode()
    }

    func show() {
        // Follow the Settings window and changes to the displays.
        let centre = NotificationCenter.default
        for name in [UserDefaults.didChangeNotification, NSApplication.didChangeScreenParametersNotification] {
            observers.append(centre.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.placeWindow() }
            })
        }
        placeWindow()
        window.orderFront(nil)
    }

    func toggleMoving() {
        isMoving.toggle()
        applyWindowMode()
        if isMoving {
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
        } else {
            // Keep where it was dragged to, measured from the corner chosen in Settings.
            MeterPlacement(frame: window.frame, corner: MeterPlacement().corner, in: visibleFrame).save()
            window.orderFront(nil)
        }
    }

    private func applyWindowMode() {
        if isMoving {
            window.styleMask = [.borderless, .resizable]
            window.level = .floating
            window.ignoresMouseEvents = false
            window.isMovableByWindowBackground = true
            window.collectionBehavior = [.canJoinAllSpaces]
        } else {
            window.styleMask = [.borderless]
            // Just above the desktop icons, below every ordinary window.
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
            window.ignoresMouseEvents = true
            window.isMovableByWindowBackground = false
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        }
    }

    /// The main display, less the menu bar and Dock.
    private var visibleFrame: CGRect { NSScreen.screens.first?.visibleFrame ?? .zero }

    private func placeWindow() {
        guard !isMoving else { return }
        var frame = MeterPlacement().frame(in: visibleFrame)
        // A placement that ends up off every display would be impossible to find.
        if !NSScreen.screens.contains(where: { $0.frame.intersects(frame) }) {
            frame = MeterPlacement(corner: .topRight, offsetX: 20, offsetY: 20, width: frame.width)
                .frame(in: visibleFrame)
        }
        if frame != window.frame { window.setFrame(frame, display: true) }
    }
}
