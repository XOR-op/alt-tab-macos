import AppKit
import XCTest

final class WorkspaceBadgeTests: XCTestCase {
    private let symbol = NSSize(width: 17, height: 16)

    func testSolidBadgeFitsMeasuredTextAndKeepsOneDigitSquare() {
        var cache = WorkspaceBadge.Cache()
        cache.update(workspaces: ["1", "10", "DEV", "WORK", "iiii", "WWWW", "工作空间"])
        for small in [true, false] {
            let height: CGFloat = small ? 18 : 23
            let single = cache.badge(for: "1", small: small, dark: true)
            XCTAssertEqual(single.size, NSSize(width: height, height: height))
            for name in ["10", "DEV", "WORK", "工作空间"] {
                let badge = cache.badge(for: name, small: small, dark: true)
                XCTAssertEqual(badge.text.string, name)
                XCTAssertEqual(badge.size.height, height)
                XCTAssertGreaterThanOrEqual(badge.size.width, badge.text.size().width + (small ? 9 : 13))
            }
            let narrow = cache.badge(for: "iiii", small: small, dark: true)
            let wide = cache.badge(for: "WWWW", small: small, dark: true)
            XCTAssertGreaterThan(wide.size.width, narrow.size.width)
        }
    }

    func testLongNameKeepsFourWholeCharactersAndUnmappedKeepsFallback() {
        var cache = WorkspaceBadge.Cache()
        let name = "e\u{301}中👨‍💻12"
        cache.update(workspaces: [name])
        XCTAssertEqual(cache.badge(for: name, small: false, dark: false).text.string, "é中👨‍💻1")
        XCTAssertEqual(cache.badge(for: nil, small: false, dark: false).text.string, "N/A")
    }

    func testPaletteResolvesCollisionsBeforeReusingColors() {
        var cache = WorkspaceBadge.Cache()
        let names = (0...10).map { String($0 * 10 + 1) }
        for count in [10, 11] {
            cache.update(workspaces: Set(names.prefix(count)))
            let fills = names.prefix(count).map { cache.badge(for: $0, small: false, dark: true).fill }
            XCTAssertEqual(Set(fills).count, 10)
        }
    }

    func testSolidBadgeUsesOpaqueFillsAndContrastingTextInBothThemes() {
        var cache = WorkspaceBadge.Cache()
        let names = ["1", "10", "DEV", "WORK"]
        cache.update(workspaces: Set(names))
        for name in names {
            let dark = cache.badge(for: name, small: false, dark: true)
            let light = cache.badge(for: name, small: false, dark: false)
            XCTAssertEqual(dark.fill.alphaComponent, 1)
            XCTAssertEqual(light.fill.alphaComponent, 1)
            XCTAssertGreaterThan(dark.fill.brightnessComponent, light.fill.brightnessComponent)
            XCTAssertEqual(ink(light), .white)
            XCTAssertLessThan(ink(dark).brightnessComponent, 0.2)
            XCTAssertEqual(dark.size, light.size)
        }
    }

    func testCacheTracksWorkspaceSetAndResolvedSize() {
        var cache = WorkspaceBadge.Cache()
        cache.update(workspaces: ["1", "11"])
        let first = cache.badge(for: "11", small: false, dark: true)
        cache.update(workspaces: ["11", "1"])
        XCTAssertTrue(first === cache.badge(for: "11", small: false, dark: true))
        XCTAssertNotEqual(first.size, cache.badge(for: "11", small: true, dark: true).size)
        cache.update(workspaces: ["11"])
        XCTAssertNotEqual(first.fill, cache.badge(for: "11", small: false, dark: true).fill)
    }

    func testWorkspaceStaysAtTrailingEdgeAndOtherIconsKeepTheirCells() {
        let badge = NSSize(width: 52, height: 23)
        for ltr in [true, false] {
            let layout = StatusIconLayout(count: 3, symbol: symbol, badge: badge, headerHeight: 32, available: 160, isLTR: ltr)
            let frame = layout.frame(headerWidth: 200, edgeInsets: 12)
            XCTAssertEqual(frame.width, 52 + 7 + 2 * symbol.width)
            let badgeRect = layout.rect(at: 0)
            XCTAssertEqual(badgeRect.size, badge)
            XCTAssertEqual(badgeRect.midY, 16)
            XCTAssertEqual(frame.minX + (ltr ? badgeRect.maxX : badgeRect.minX), ltr ? 212 : 12)
            let first = layout.rect(at: 1)
            let second = layout.rect(at: 2)
            XCTAssertEqual(first.size, symbol)
            XCTAssertEqual(ltr ? badgeRect.minX - first.maxX : first.minX - badgeRect.maxX, 7)
            XCTAssertEqual(ltr ? first.minX : first.maxX, ltr ? second.maxX : second.minX)
        }
    }

    func testSmallAndNarrowHeadersKeepAllIconsInsideBounds() {
        for width: CGFloat in [100, 79, 55] {
            let badge = NSSize(width: 42, height: 18)
            let layout = StatusIconLayout(count: 3, symbol: symbol, badge: badge, headerHeight: 16, available: width, isLTR: true)
            let frame = layout.frame(headerWidth: 140, edgeInsets: 12)
            XCTAssertEqual(frame.midY, 20)
            XCTAssertEqual(frame.height, badge.height)
            XCTAssertEqual(frame.width, min(width, 83))
            XCTAssertEqual(layout.rect(at: 2).minX, 0)
            XCTAssertGreaterThanOrEqual(layout.rect(at: 0).minX, layout.rect(at: 1).maxX)
        }
    }

    func testNoWorkspaceOrStarUsesFixedWidthCells() {
        for count in 0...4 {
            let layout = StatusIconLayout(count: count, symbol: symbol, badge: nil, headerHeight: 32, available: 160, isLTR: true)
            XCTAssertEqual(layout.size.width, CGFloat(count) * symbol.width)
            for index in 0..<count {
                XCTAssertEqual(layout.rect(at: index).size, symbol)
            }
        }
    }

    private func ink(_ badge: WorkspaceBadge) -> NSColor {
        badge.text.attribute(.foregroundColor, at: 0, effectiveRange: nil) as! NSColor
    }
}
