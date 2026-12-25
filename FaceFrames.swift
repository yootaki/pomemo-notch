import UserNotifications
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

// メニューバー用。WhatGrew と同じ18pxの単色の猫で、目覚まし時計が Pomemo の目印になる。
// 外部ディスプレイの等倍表示でも潰れないよう、縮小せず1ドット=1ptで描く。
enum MenuCat {
    static let side = 18
    static let interval = 0.25
    static let idle = 8
    static let asleep = 9

    private static let awakeHead = """
    ....#.....#.......
    ....##...##.......
    ....#######...#...
    ....#######...#...
    ....#.###.#...#...
    ....#.###.#...#...
    ....#######..##...
    """
    private static let asleepHead = """
    ............####..
    ....#.....#...#...
    ....##...##..#....
    ....#######.####..
    ....#######.......
    ....#..#..#.......
    ....#######..####.
    """
    private static let clock = """
    ...############...
    ..##..........##..
    ..#............#..
    ..#............#..
    ..#............#..
    ..#............#..
    ..#............#..
    ..##..........##..
    ...############...
    ...##........##...
    """
    private static let stillHands = [(8, 9), (8, 10), (8, 11), (8, 12), (9, 12), (10, 12), (11, 12)]
    // 時計の中心から見た針の先。上から右回り。
    private static let turns = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)]

    static let frames: [[CGRect]] = {
        let moving = turns.enumerated().map { step, turn in
            let length = turn.1 == 0 ? 3 : 2
            let hand = (0...length).map { (8 + turn.0 * $0, 11 + turn.1 * $0) }
            return frame(awakeHead, hands: hand + [tailTip(left: step % 4 > 1)])
        }
        return moving + [frame(awakeHead, hands: stillHands + [tailTip(left: false)]),
                         frame(asleepHead, hands: stillHands)]
    }()

    private static func tailTip(left: Bool) -> (Int, Int) { (left ? 13 : 15, 2) }

    private static func frame(_ head: String, hands: [(Int, Int)]) -> [CGRect] {
        // 17行の絵を1ドット下げ、WhatGrew の猫と底をそろえる。
        let rows = (head + "\n" + clock).split(separator: "\n")
        let drawn = rows.enumerated().flatMap { y, row in
            row.enumerated().compactMap { x, mark in mark == "#" ? (x, y) : nil }
        }
        return (drawn + hands).map { CGRect(x: $0.0, y: $0.1 + 1, width: 1, height: 1) }
    }

    static let images: [NSImage] = frames.map { dots in
        let image = NSImage(size: NSSize(width: side, height: side), flipped: true) { _ in
            NSGraphicsContext.current?.shouldAntialias = false
            NSColor.black.setFill()
            dots.fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Pomemo Notch"
        return image
    }

    static func index(phase: Pomodoro.Phase, moving: Bool, time: TimeInterval) -> Int {
        if phase == .rest { return asleep }
        return moving ? Int(time / interval) % turns.count : idle
    }

    static func moves(showingTime: Bool, phase: Pomodoro.Phase, reduceMotion: Bool) -> Bool {
        showingTime && phase == .focus && !reduceMotion
    }

    // 画像の説明文がタイトルより優先されるため、残り時間も読み上げ名に含める。
    static func label(phase: Pomodoro.Phase, clock: String?) -> String {
        guard let clock else { return "Pomemo Notch" }
        return "Pomemo Notch, \(phase.label) \(clock)"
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

    static var current: (DockStyle, Light) {
        let defaults = UserDefaults.standard
        let light = Light.resolve(defaults.string(forKey: "daylightTheme") ?? "auto", hour: Calendar.current.component(.hour, from: Date()))
        return (saved(defaults.string(forKey: key)), light)
    }

    func notificationAttachment(_ light: Light) -> UNNotificationAttachment? {
        guard let url = Bundle.main.url(forResource: key(for: light), withExtension: "png") else { return nil }
        return try? UNNotificationAttachment(identifier: "cat", url: url)
    }

    @MainActor func icon(_ light: Light) -> NSImage {
        let key = key(for: light)
        if let cached = Self.cache[key] { return cached }
        if let url = Bundle.main.url(forResource: key, withExtension: "png"), let image = NSImage(contentsOf: url) {
            Self.cache[key] = image
            return image
        }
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
        let result = image
        Self.cache[key] = result
        return result
    }

    @MainActor static func exportIcons() throws {
        let resources = Bundle.main.resourceURL!
        for light in Light.allCases {
            for style in [DockStyle.theme, .white] {
                let url = resources.appendingPathComponent(style.key(for: light) + ".png")
                let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
                style.icon(light).draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
                NSGraphicsContext.restoreGraphicsState()
                try rep.representation(using: .png, properties: [:])!.write(to: url)
            }
        }
        let (style, light) = current
        print(style.key(for: light))
    }

    @MainActor func apply(_ light: Light) {
        let key = key(for: light)
        guard Self.applied != key else { return }
        NSApp.applicationIconImage = icon(light)
        Self.applied = key
    }
}
