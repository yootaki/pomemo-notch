import SwiftUI

enum FaceFrames {
    static let interval = 0.08
    static let images: [CGImage] = {
        guard let url = Bundle.main.url(forResource: "CatWheel", withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil),
              sheet.width == 56 * 18, sheet.height == 56 else { return [] }
        return (0..<18).compactMap {
            sheet.cropping(to: CGRect(x: $0 * 56, y: 0, width: 56, height: 56))
        }
    }()

    static func index(phase: Pomodoro.Phase, moving: Bool, time: TimeInterval) -> Int {
        if phase == .rest { return 17 }
        return moving ? Int(time / interval) % 16 : 16
    }
}

struct WheelCat: View {
    let phase: Pomodoro.Phase
    let running: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let moving = running && phase == .focus && !reduceMotion
        TimelineView(.animation(minimumInterval: FaceFrames.interval, paused: !moving)) { context in
            let index = FaceFrames.index(phase: phase, moving: moving,
                                         time: context.date.timeIntervalSince1970)
            if FaceFrames.images.indices.contains(index) {
                Image(decorative: FaceFrames.images[index], scale: 1)
                    .interpolation(.none).resizable()
            } else {
                Image(systemName: "pawprint.fill")
            }
        }.accessibilityHidden(true)
    }
}

enum DockStyle: String, CaseIterable {
    case theme, white, classic
    static let key = "dockStyle"
    static func saved(_ value: String?) -> Self { value.flatMap(Self.init(rawValue:)) ?? .theme }
    var title: String {
        switch self {
        case .theme: return tr("テーマに合わせる", "Match theme")
        case .white: return tr("白", "White")
        case .classic: return tr("黒", "Black")
        }
    }

    @MainActor private static var cache: [String: NSImage] = [:]
    @MainActor private static var applied: String?
    private func key(for light: Light) -> String { self == .theme ? light.rawValue : rawValue }

    @MainActor func icon(_ light: Light) -> NSImage {
        let key = key(for: light)
        if let cached = Self.cache[key] { return cached }
        let base = self == .white ? NSColor.white : NSColor(light.palette.base)
        let glow = NSColor(light.palette.glow).withAlphaComponent(0.32)
        let image = NSImage(size: NSSize(width: 512, height: 512), flipped: false) { _ in
            let rect = NSRect(x: 46, y: 46, width: 420, height: 420)
            let tile = NSBezierPath(roundedRect: rect, xRadius: 95, yRadius: 95)
            tile.addClip()
            base.setFill()
            tile.fill()
            if self == .theme {
                NSGradient(starting: glow, ending: glow.withAlphaComponent(0))?
                    .draw(in: rect, relativeCenterPosition: NSPoint(x: 0.7, y: 0.9))
            }
            if let frame = FaceFrames.images.first, let ctx = NSGraphicsContext.current?.cgContext {
                ctx.interpolationQuality = .none
                ctx.draw(frame, in: CGRect(x: 74, y: 74, width: 364, height: 364))
            }
            return true
        }
        let result = self == .classic ? NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath) : image
        Self.cache[key] = result
        return result
    }

    @MainActor func apply(_ light: Light) {
        let key = key(for: light)
        guard Self.applied != key else { return }
        NSApp.applicationIconImage = icon(light)
        Self.applied = key
    }
}
