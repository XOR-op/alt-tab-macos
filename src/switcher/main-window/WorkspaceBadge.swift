import AppKit

final class WorkspaceBadge {
    private static let palette: [(dark: Int, light: Int)] = [
        (0x62E5BB, 0x006950), (0xFFAD72, 0xA53E04),
        (0x7DCEFF, 0x005D97), (0xFFA1D7, 0xAA1C69),
        (0xC3ABFF, 0x6740B4), (0xC2E873, 0x496608),
        (0xFF9289, 0xB22833), (0x75E2EE, 0x006673),
        (0x9CACFF, 0x3649AD), (0xFFD16D, 0x845100),
    ]
    private static let unmapped = (dark: 0xCAD1DE, light: 0x535B69)
    private static let smallFont = roundedFont(11)
    private static let regularFont = roundedFont(14)

    struct Cache {
        private struct Key: Hashable {
            let workspace: String?
            let small: Bool
            let dark: Bool
        }

        private var slots = [String: Int]()
        private var badges = [Key: WorkspaceBadge]()

        /// Use the whole AeroSpace snapshot so filtering or reordering the switcher can't change colors.
        mutating func update(workspaces: Set<String>) {
            guard workspaces.count != slots.count || !workspaces.allSatisfy({ slots[$0] != nil }) else { return }
            slots.removeAll(keepingCapacity: true)
            badges.removeAll(keepingCapacity: true)
            var claimed = Set<Int>()
            for name in workspaces.sorted() {
                let preferred = preferredSlot(name)
                let slot = palette.indices.lazy.map { (preferred + $0) % palette.count }
                    .first { !claimed.contains($0) } ?? preferred
                slots[name] = slot
                claimed.insert(slot)
            }
        }

        private func preferredSlot(_ name: String) -> Int {
            if let number = Int(name), number >= 0 {
                return (number % palette.count + palette.count - 1) % palette.count
            }
            // Swift's hashValue is randomized between launches.
            let hash = name.utf8.reduce(UInt32(2166136261)) { ($0 ^ UInt32($1)) &* 16777619 }
            return Int(hash) % palette.count
        }

        mutating func badge(for workspace: String?, small: Bool, dark: Bool) -> WorkspaceBadge {
            let key = Key(workspace: workspace, small: small, dark: dark)
            if let badge = badges[key] { return badge }
            let colors = workspace.flatMap { slots[$0] }.map { palette[$0] } ?? unmapped
            let fill = WorkspaceBadge.color(dark ? colors.dark : colors.light)
            let badge = WorkspaceBadge(workspace ?? "N/A", small: small, dark: dark, fill: fill)
            badges[key] = badge
            return badge
        }
    }

    let size: NSSize
    let text: NSAttributedString
    private let textOrigin: NSPoint
    let fill: NSColor

    private init(_ name: String, small: Bool, dark: Bool, fill: NSColor) {
        self.fill = fill
        let font = small ? Self.smallFont : Self.regularFont
        let ink = dark ? Self.color(0x131725) : NSColor.white
        text = NSAttributedString(string: String(name.prefix(4)), attributes: [.font: font, .foregroundColor: ink])
        let width = text.size().width
        let height: CGFloat = small ? 18 : 23
        size = NSSize(width: max(height, ceil(width) + (small ? 9 : 13)), height: height)
        textOrigin = NSPoint(x: (size.width - width).rounded() / 2, y: (height - 2 * font.ascender + font.capHeight).rounded() / 2)
    }

    private static func roundedFont(_ size: CGFloat) -> NSFont {
        let font = NSFont.systemFont(ofSize: size, weight: .bold)
        guard let descriptor = font.fontDescriptor.withDesign(.rounded) else { return font }
        return NSFont(descriptor: descriptor, size: size) ?? font
    }

    private static func color(_ rgb: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    func draw(in rect: NSRect) {
        let radius = rect.height * 0.29
        fill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        text.draw(at: NSPoint(x: rect.minX + textOrigin.x, y: rect.minY + textOrigin.y))
    }
}

/// The workspace is the first visible item, anchored to the trailing edge. Drawing and tooltips use the same rects.
struct StatusIconLayout {
    let size: NSSize
    private let symbol: NSSize
    private let badge: NSSize?
    private let badgeSlot: CGFloat
    private let headerHeight: CGFloat
    private let available: CGFloat
    private let isLTR: Bool

    init(count: Int, symbol: NSSize, badge: NSSize?, headerHeight: CGFloat, available: CGFloat, isLTR: Bool) {
        self.symbol = symbol
        self.badge = badge
        self.headerHeight = headerHeight
        self.available = available
        self.isLTR = isLTR
        let symbols = CGFloat(badge == nil ? count : count - 1) * symbol.width
        let width = symbols + (badge?.width ?? 0)
        let gap = badge == nil ? 0 : min(7, max(0, available - width))
        badgeSlot = (badge?.width ?? 0) + gap
        size = NSSize(width: width + gap, height: max(headerHeight, badge?.height ?? 0))
    }

    func frame(headerWidth: CGFloat, edgeInsets: CGFloat) -> NSRect {
        let width = min(size.width, available)
        let x = isLTR ? edgeInsets + headerWidth - width : edgeInsets
        return NSRect(x: x, y: edgeInsets + (headerHeight - size.height) / 2, width: width, height: size.height)
    }

    func rect(at index: Int) -> NSRect {
        if index == 0, let badge {
            return NSRect(x: isLTR ? size.width - badge.width : 0, y: (size.height - badge.height) / 2, width: badge.width, height: badge.height)
        }
        let offset = badgeSlot + CGFloat(index - (badge == nil ? 0 : 1)) * symbol.width
        let x = isLTR ? size.width - offset - symbol.width : offset
        return NSRect(x: x, y: ((size.height - symbol.height) / 2).rounded(), width: symbol.width, height: symbol.height)
    }
}
