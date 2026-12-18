import SwiftUI

/// Shared steampunk palette: brass metal, dark engraving ink, blued steel.
enum Brass {
    static let highlight = Color(red: 0.98, green: 0.90, blue: 0.64)
    static let light = Color(red: 0.87, green: 0.74, blue: 0.43)
    static let mid = Color(red: 0.72, green: 0.57, blue: 0.28)
    static let dark = Color(red: 0.42, green: 0.31, blue: 0.13)
    static let shadow = Color(red: 0.22, green: 0.15, blue: 0.06)
    static let ink = Color(red: 0.17, green: 0.12, blue: 0.06)
    static let bluedSteel = Color(red: 0.13, green: 0.27, blue: 0.50)
    static let bluedSteelDark = Color(red: 0.06, green: 0.13, blue: 0.28)
    static let warning = Color(red: 0.55, green: 0.10, blue: 0.08)

    /// Polished metal lit from the top left.
    static let polished = Gradient(stops: [
        .init(color: highlight, location: 0),
        .init(color: light, location: 0.25),
        .init(color: mid, location: 0.55),
        .init(color: dark, location: 0.85),
        .init(color: mid, location: 1),
    ])
}

/// Brass instrument gauge under a glass dome: needle = actual usage of one limit, rim marker = expected pace.
/// All values are 0–100.
struct GaugeView: View, Animatable {
    var actual: Double?
    /// Nil hides the pace marker and uses fixed colour zones.
    var expected: Double?
    var title: String
    var subtitle: String
    var dimmed: Bool

    // Nil values animate from/to 0 but are not drawn.
    nonisolated var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(actual ?? 0, expected ?? 0) }
        set {
            if actual != nil { actual = newValue.first }
            if expected != nil { expected = newValue.second }
        }
    }

    // Main dial sweeps 240°, from bottom-left clockwise to bottom-right.
    private static let startAngle = 150.0
    private static let sweep = 240.0
    /// Dial radius as a fraction of the whole gauge; the rest is the brass frame.
    private static let dialFraction = 0.86

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let outer = side / 2 - 1
            let radius = outer * Self.dialFraction

            drawFrame(&context, center: center, outer: outer, dial: radius)
            drawFace(&context, center: center, radius: radius)
            drawBands(&context, center: center, radius: radius)
            drawTicks(&context, center: center, radius: radius)
            if let expected {
                drawExpectedMarker(&context, center: center, radius: radius, expected: expected)
            }
            drawReadout(&context, center: center, radius: radius)
            if let actual {
                drawNeedle(&context, center: center, radius: radius, value: actual)
            }
            drawHub(&context, center: center, radius: radius * 0.075)
            drawGlass(&context, center: center, radius: radius)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: Colors

    private var inkColor: Color { Brass.ink }
    private var mutedInk: Color { Brass.ink.opacity(0.75) }
    private let greenBand = Color(red: 0.15, green: 0.40, blue: 0.29)
    private let amberBand = Color(red: 0.80, green: 0.50, blue: 0.08)
    private let redBand = Color(red: 0.62, green: 0.12, blue: 0.11)
    private let tickEnamel = Color(red: 0.96, green: 0.91, blue: 0.74)

    // MARK: Geometry

    private static func angle(for value: Double, start: Double = startAngle, sweep: Double = sweep) -> Angle {
        .degrees(start + sweep * min(max(value, 0), 100) / 100)
    }

    private static func point(_ center: CGPoint, _ radius: CGFloat, _ angle: Angle) -> CGPoint {
        CGPoint(x: center.x + radius * cos(angle.radians), y: center.y + radius * sin(angle.radians))
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    /// Linear shading across a circle, from its top-left to its bottom-right (or the reverse).
    private static func metal(_ center: CGPoint, _ radius: CGFloat, reversed: Bool = false) -> GraphicsContext.Shading {
        let d = radius * 0.72 * (reversed ? -1 : 1)
        return .linearGradient(Brass.polished,
                               startPoint: CGPoint(x: center.x - d, y: center.y - d),
                               endPoint: CGPoint(x: center.x + d, y: center.y + d))
    }

    // MARK: Drawing

    /// Turned-brass bezel with an inner lip and slotted screws.
    private func drawFrame(_ context: inout GraphicsContext, center: CGPoint, outer: CGFloat, dial: CGFloat) {
        let lip = dial + (outer - dial) * 0.28
        context.fill(Self.circle(center, outer), with: Self.metal(center, outer))
        context.stroke(Self.circle(center, outer), with: .color(Brass.shadow.opacity(0.8)), lineWidth: 1)
        // A fine groove partway across the bezel.
        let groove = dial + (outer - dial) * 0.86
        context.stroke(Self.circle(center, groove), with: .color(Brass.shadow.opacity(0.35)), lineWidth: 0.75)
        // The lip catches light from the opposite side, which reads as a bevel down to the glass.
        context.fill(Self.circle(center, lip), with: Self.metal(center, lip, reversed: true))
        context.stroke(Self.circle(center, lip), with: .color(Brass.shadow.opacity(0.5)), lineWidth: 0.75)

        let screwRadius = (outer - lip) * 0.26
        let screwOrbit = (lip + groove) / 2
        for index in 0..<8 {
            let position = Self.point(center, screwOrbit, .degrees(Double(index) * 45 + 22.5))
            context.fill(Self.circle(position, screwRadius), with: Self.metal(position, screwRadius))
            context.stroke(Self.circle(position, screwRadius), with: .color(Brass.shadow.opacity(0.7)), lineWidth: 0.5)
            // Each slot sits at its own angle, as if tightened by hand.
            let slot = Angle.degrees(Double(index * 67 % 180))
            var path = Path()
            path.move(to: Self.point(position, screwRadius * 0.8, slot))
            path.addLine(to: Self.point(position, -screwRadius * 0.8, slot))
            context.stroke(path, with: .color(Brass.shadow.opacity(0.8)), lineWidth: max(0.75, screwRadius * 0.3))
        }
    }

    /// Brushed brass dial: a conic sheen like spun metal, darkening toward the frame.
    private func drawFace(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let sheen = Gradient(colors: [Brass.light, Brass.highlight, Brass.light, Brass.mid,
                                      Brass.light, Brass.highlight, Brass.light, Brass.mid, Brass.light])
        let face = Self.circle(center, radius)
        context.fill(face, with: .conicGradient(sheen, center: center, angle: .degrees(20)))
        context.fill(face, with: .radialGradient(
            Gradient(stops: [.init(color: .clear, location: 0.6),
                             .init(color: Brass.shadow.opacity(0.45), location: 1)]),
            center: center, startRadius: 0, endRadius: radius))
        context.stroke(face, with: .color(Brass.shadow.opacity(0.8)), lineWidth: 1)
    }

    /// Zones relative to pace: green up to expected, amber to expected+10, red beyond.
    /// Without a pace: green to 70, amber to 90, red beyond.
    private func drawBands(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let bandRadius = radius * 0.875
        let bandWidth = radius * 0.09
        let greenEnd = expected ?? 70
        let amberEnd = expected.map { min($0 + 10, 100) } ?? 90
        let zones: [(Double, Double, Color)] = [
            (0, greenEnd, greenBand),
            (greenEnd, amberEnd, amberBand),
            (amberEnd, 100, redBand),
        ]
        for (from, to, color) in zones where to > from {
            var path = Path()
            path.addArc(center: center, radius: bandRadius,
                        startAngle: Self.angle(for: from), endAngle: Self.angle(for: to), clockwise: false)
            context.stroke(path, with: .color(color), lineWidth: bandWidth)
        }
        // Engraved outline around the enamel inlay.
        var outline = Path()
        outline.addArc(center: center, radius: bandRadius + bandWidth / 2,
                       startAngle: Self.angle(for: 0), endAngle: Self.angle(for: 100), clockwise: false)
        outline.addArc(center: center, radius: bandRadius - bandWidth / 2,
                       startAngle: Self.angle(for: 100), endAngle: Self.angle(for: 0), clockwise: true)
        outline.closeSubpath()
        context.stroke(outline, with: .color(inkColor.opacity(0.7)), lineWidth: 0.75)
    }

    private func drawTicks(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        for value in stride(from: 0, through: 100, by: 2) {
            let isMajor = value % 10 == 0
            let angle = Self.angle(for: Double(value))
            let outer = radius * (isMajor ? 0.92 : 0.905)
            let inner = radius * (isMajor ? 0.78 : 0.845)
            var path = Path()
            path.move(to: Self.point(center, inner, angle))
            path.addLine(to: Self.point(center, outer, angle))
            context.stroke(path, with: .color(isMajor ? inkColor : tickEnamel.opacity(0.85)),
                           lineWidth: isMajor ? 1.75 : 1)

            if value % 20 == 0 {
                let label = Text("\(value)").font(.system(size: radius * 0.105, weight: .medium, design: .serif))
                    .foregroundStyle(inkColor)
                context.draw(label, at: Self.point(center, radius * 0.66, angle))
            }
        }
    }

    private func drawExpectedMarker(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat,
                                    expected: Double) {
        let angle = Self.angle(for: expected)
        // Thin ghost needle.
        var ghost = Path()
        ghost.move(to: center)
        ghost.addLine(to: Self.point(center, radius * 0.8, angle))
        context.stroke(ghost, with: .color(inkColor.opacity(0.45)),
                       style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

        // Blued-steel pointer on the rim, pointing inward.
        let tip = Self.point(center, radius * 0.80, angle)
        let baseCenter = Self.point(center, radius * 0.95, angle)
        let perpendicular = Angle.radians(angle.radians + .pi / 2)
        let half = radius * 0.055
        var triangle = Path()
        triangle.move(to: tip)
        triangle.addLine(to: Self.point(baseCenter, half, perpendicular))
        triangle.addLine(to: Self.point(baseCenter, -half, perpendicular))
        triangle.closeSubpath()
        context.fill(triangle, with: .color(Brass.bluedSteel))
        context.stroke(triangle, with: .color(tickEnamel), lineWidth: 1)
    }

    private func drawReadout(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let valueText = actual.map { "\(Int($0.rounded()))%" } ?? "--"
        context.draw(
            Text(valueText).font(.system(size: radius * 0.23, weight: .semibold, design: .serif))
                .foregroundStyle(inkColor.opacity(dimmed ? 0.4 : 1)),
            at: CGPoint(x: center.x, y: center.y + radius * 0.27))
        context.draw(
            Text(title).font(.system(size: radius * 0.09, weight: .semibold, design: .serif))
                .foregroundStyle(inkColor),
            at: CGPoint(x: center.x, y: center.y - radius * 0.31))
        context.draw(
            Text(subtitle).font(.system(size: radius * 0.061)).foregroundStyle(mutedInk),
            at: CGPoint(x: center.x, y: center.y - radius * 0.2))
    }

    /// Blued-steel hand: a slim blade with a lozenge near the hub and a round counterweight.
    private func drawNeedle(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat, value: Double) {
        let angle = Self.angle(for: value)
        let perpendicular = Angle.radians(angle.radians + .pi / 2)
        func at(_ along: CGFloat, _ across: CGFloat) -> CGPoint {
            Self.point(Self.point(center, radius * along, angle), radius * across, perpendicular)
        }
        var path = Path()
        path.move(to: at(0.80, 0))
        path.addLine(to: at(0.34, 0.018))
        path.addLine(to: at(0.27, 0.042))
        path.addLine(to: at(0.20, 0.022))
        path.addLine(to: at(-0.17, 0.022))
        path.addLine(to: at(-0.17, -0.022))
        path.addLine(to: at(0.20, -0.022))
        path.addLine(to: at(0.27, -0.042))
        path.addLine(to: at(0.34, -0.018))
        path.closeSubpath()
        path.addPath(Self.circle(at(-0.19, 0), radius * 0.05))

        // The hand floats above the dial, so it casts a soft shadow.
        var layer = context
        layer.opacity = dimmed ? 0.4 : 1
        layer.addFilter(.shadow(color: .black.opacity(0.4), radius: radius * 0.02,
                                x: radius * 0.02, y: radius * 0.03))
        layer.fill(path, with: .linearGradient(
            Gradient(colors: [Brass.bluedSteel, Brass.bluedSteelDark]),
            startPoint: at(0, 0.045), endPoint: at(0, -0.045)))
    }

    private func drawHub(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        context.fill(Self.circle(center, radius), with: Self.metal(center, radius))
        context.stroke(Self.circle(center, radius), with: .color(Brass.shadow.opacity(0.8)), lineWidth: 0.75)
        context.fill(Self.circle(center, radius * 0.55), with: Self.metal(center, radius * 0.55, reversed: true))
        context.fill(Self.circle(center, radius * 0.2), with: .color(Brass.shadow.opacity(0.8)))
    }

    /// Domed glass: shade under the bezel, plus a soft reflection across the top-left.
    private func drawGlass(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let dome = Self.circle(center, radius)
        context.fill(dome, with: .radialGradient(
            Gradient(stops: [.init(color: .clear, location: 0.88),
                             .init(color: .black.opacity(0.3), location: 1)]),
            center: center, startRadius: 0, endRadius: radius))

        var layer = context
        layer.clip(to: dome)
        let glare = CGRect(x: center.x - radius * 1.25, y: center.y - radius * 1.35,
                           width: radius * 2.1, height: radius * 1.35)
        layer.fill(Path(ellipseIn: glare), with: .linearGradient(
            Gradient(colors: [.white.opacity(0.34), .white.opacity(0)]),
            startPoint: CGPoint(x: glare.minX + glare.width * 0.3, y: glare.minY),
            endPoint: CGPoint(x: glare.midX, y: glare.maxY)))
        // Thin rim light where the dome meets the bezel.
        var rim = Path()
        rim.addArc(center: center, radius: radius * 0.975,
                   startAngle: .degrees(195), endAngle: .degrees(285), clockwise: false)
        layer.stroke(rim, with: .color(.white.opacity(0.35)),
                     style: StrokeStyle(lineWidth: radius * 0.012, lineCap: .round))
    }
}
