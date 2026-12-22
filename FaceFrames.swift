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
