import Cocoa

class StatusIconsView: FlippedView {
    struct Icon {
        var symbol: String
        var tooltip: String?
        var badge: WorkspaceBadge?
        var visible = false
    }

    static let spaceIdx = 0
    static let hiddenIdx = 1
    static let fullscreenIdx = 2
    static let minimizedIdx = 3

    private static let defaultSymbols: [(Symbols, String?)] = [
        (.circledNumber0, nil),
        (.circledSlashSign, NSLocalizedString("App is hidden", comment: "")),
        (.circledPlusSign, NSLocalizedString("Window is fullscreen", comment: "")),
        (.circledMinusSign, NSLocalizedString("Window is minimized", comment: "")),
    ]

    var icons: [Icon]
    private var visibleCount = 0
    private var layout: StatusIconLayout?
    private var tooltipsDirty = true
    private var tooltipStrings: [NSView.ToolTipTag: String] = [:]
    /// Single-character cell size, recomputed on appearance changes for the layout cache
    var iconCellSize: NSSize

    // periphery:ignore - AppKit private overrides, found by the ObjC runtime rather than called
    @objc func _windowChangedKeyState() {}
    // periphery:ignore - AppKit private overrides, found by the ObjC runtime rather than called
    @objc func _layoutSubtreeWithOldSize(_ oldSize: NSSize) {}

    convenience init() {
        self.init(frame: .zero)
    }

    override init(frame: NSRect) {
        icons = Self.defaultSymbols.map { Icon(symbol: $0.0.rawValue, tooltip: $0.1) }
        iconCellSize = Self.measureIconCellSize()
        super.init(frame: frame)
    }

    private static func measureIconCellSize() -> NSSize {
        let font = NSFont(name: "SF Pro Text", size: Appearance.fontHeight.rounded())!
        let measureAttrs: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: TileFontIconView.paragraphStyle]
        return NSAttributedString(string: Symbols.circledNumber0.rawValue, attributes: measureAttrs).size()
    }

    /// Re-apply appearance-baked metrics so a recycled instance survives an appearance change
    /// without being reallocated (which would free this tooltip owner; see TileView.reapplyAppearance).
    func reapplyAppearance() {
        iconCellSize = Self.measureIconCellSize()
        tooltipsDirty = true
    }

    private static func cachedAttrString(for symbol: String, color: NSColor) -> NSAttributedString {
        let size = Appearance.fontHeight
        let key = TileFontIconView.SymbolCacheKey(symbol: symbol, size: size, colorKey: TileFontIconView.symbolColorKey(color))
        if let cached = TileFontIconView.symbolCache[key] { return cached }
        let font = NSFont(name: "SF Pro Text", size: size.rounded())!
        let str = NSAttributedString(string: symbol, attributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: TileFontIconView.paragraphStyle,
        ])
        TileFontIconView.symbolCache[key] = str
        return str
    }

    required init?(coder: NSCoder) { fatalError() }

    func update(isHidden: Bool, isFullscreen: Bool, isMinimized: Bool, showSpace: Bool) {
        icons[Self.hiddenIdx].visible = isHidden
        icons[Self.fullscreenIdx].visible = isFullscreen
        icons[Self.minimizedIdx].visible = isMinimized
        icons[Self.spaceIdx].visible = showSpace
        icons[Self.spaceIdx].badge = nil
        visibleCount = icons.count(where: { $0.visible })
    }

    func setSpaceStar() {
        icons[Self.spaceIdx].symbol = Symbols.circledStar.rawValue
        icons[Self.spaceIdx].tooltip = NSLocalizedString("Window is on every Space", comment: "")
        icons[Self.spaceIdx].badge = nil
    }

    func setSpaceNumber(_ number: Int) {
        icons[Self.spaceIdx].symbol = Self.symbolForSpace(number)
        icons[Self.spaceIdx].tooltip = String(format: NSLocalizedString("Window is on Space %d", comment: ""), number)
        icons[Self.spaceIdx].badge = nil
    }

    func setWorkspace(_ name: String?) {
        let badge = TilesView.workspaceBadges.badge(for: name, small: Appearance.resolvedSize == .small, dark: Appearance.isDark)
        icons[Self.spaceIdx].symbol = badge.text.string
        icons[Self.spaceIdx].tooltip = name ?? badge.text.string
        icons[Self.spaceIdx].badge = badge
    }

    static func symbolForSpace(_ number: Int) -> String {
        let (base, offset) = number <= 9
            ? (Symbols.circledNumber0.rawValue, number * 2)
            : (Symbols.circledNumber10.rawValue, number - 10)
        return String(UnicodeScalar(Int(base.unicodeScalars.first!.value) + offset)!)
    }

    var spaceVisible: Bool { icons[Self.spaceIdx].visible }

    func layoutIcons(hWidth: CGFloat, hHeight: CGFloat, edgeInsets: CGFloat, available: CGFloat) {
        let symbol = NSSize(width: TilesView.layoutCache.iconWidth, height: TilesView.layoutCache.iconHeight)
        let layout = StatusIconLayout(count: visibleCount, symbol: symbol, badge: icons[Self.spaceIdx].badge?.size,
            headerHeight: hHeight, available: available, isLTR: App.shared.userInterfaceLayoutDirection == .leftToRight)
        self.layout = layout
        let rect = layout.frame(headerWidth: hWidth, edgeInsets: edgeInsets)
        if frame != rect { frame = rect }
        // If the title has no space left, scale the drawing and its tooltip coordinates together.
        if bounds.size != layout.size { bounds.size = layout.size }
        tooltipsDirty = true
        needsDisplay = true
    }

    func ensureTooltipsInstalled() {
        guard tooltipsDirty else { return }
        tooltipsDirty = false
        removeAllToolTips()
        tooltipStrings.removeAll()
        forEachVisibleIcon { icon, rect in
            guard let tooltip = icon.tooltip else { return }
            tooltipStrings[addToolTip(rect, owner: self, userData: nil)] = tooltip
        }
    }

    private func forEachVisibleIcon(_ body: (Icon, NSRect) -> Void) {
        guard let layout else { return }
        var index = 0
        for icon in icons where icon.visible {
            body(icon, layout.rect(at: index))
            index += 1
        }
    }

    // periphery:ignore - NSViewToolTipOwner, called by AppKit through the ObjC runtime
    @objc func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint, userData data: UnsafeMutableRawPointer?) -> String {
        return tooltipStrings[tag] ?? ""
    }

    override func draw(_ dirtyRect: NSRect) {
        guard visibleCount > 0 else { return }
        // At 13–16 pt the bundled font draws the circled glyphs about 2 pt above the badge center.
        let symbolOffset: CGFloat = icons[Self.spaceIdx].badge == nil ? 0 : 2
        forEachVisibleIcon { icon, rect in
            if let badge = icon.badge {
                badge.draw(in: rect)
            } else {
                let glyph = Self.cachedAttrString(for: icon.symbol, color: Appearance.fontColor)
                glyph.draw(at: rect.offsetBy(dx: 0, dy: symbolOffset).origin)
            }
        }
    }
}
