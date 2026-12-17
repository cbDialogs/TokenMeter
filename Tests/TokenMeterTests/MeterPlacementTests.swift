import CoreGraphics
import Testing
@testable import TokenMeter

struct MeterPlacementTests {
    let visible = CGRect(x: 0, y: 70, width: 2560, height: 1340)

    @Test func topLeftMeasuresFromTopAndLeftEdges() {
        let placement = MeterPlacement(corner: .topLeft, offsetX: 10, offsetY: 380, width: 220)
        #expect(placement.frame(in: visible) == CGRect(x: 10, y: 380, width: 220, height: 650))
    }

    @Test func bottomRightMeasuresFromBottomAndRightEdges() {
        let placement = MeterPlacement(corner: .bottomRight, offsetX: 20, offsetY: 30, width: 220)
        #expect(placement.frame(in: visible) == CGRect(x: 2320, y: 100, width: 220, height: 650))
    }

    @Test(arguments: MeterPlacement.Corner.allCases)
    func frameRoundTrips(corner: MeterPlacement.Corner) {
        let placement = MeterPlacement(corner: corner, offsetX: 35, offsetY: 120, width: 300)
        #expect(MeterPlacement(frame: placement.frame(in: visible), corner: corner, in: visible) == placement)
    }

    @Test func widthIsClamped() {
        #expect(MeterPlacement(corner: .topLeft, offsetX: 0, offsetY: 0, width: 5).size.width == 140)
        #expect(MeterPlacement(corner: .topLeft, offsetX: 0, offsetY: 0, width: 900).size.width == 440)
    }
}
