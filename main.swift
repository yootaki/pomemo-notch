import AppKit
import UserNotifications
import SwiftUI
import Carbon.HIToolbox

struct Pomodoro: Codable {
    enum Phase: String, Codable {
        case focus, rest
        var seconds: Int { self == .focus ? 25 * 60 : 5 * 60 }
        var label: String { self == .focus ? "集中" : "休憩" }
    }
    var phase: Phase = .focus
    var paused: Int?
    var end: Date?
    var ready: Int { paused ?? phase.seconds }
    func remaining(at now: Date) -> Int {
        end.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? ready
    }
    mutating func toggle(at now: Date) {
        if end != nil {
            guard !finishIfDue(at: now) else { return }
            paused = remaining(at: now)
            end = nil
        } else {
            end = now.addingTimeInterval(Double(ready))
            paused = nil
        }
    }
    mutating func reset() { paused = nil; end = nil }
    mutating func finishIfDue(at now: Date) -> Bool {
        guard let end, end <= now else { return false }
        reset()
        phase = phase == .focus ? .rest : .focus
        return true
    }
}

@MainActor final class Model: ObservableObject {
    private let defaults = UserDefaults.standard
    @Published var note: String = "" { didSet { defaults.set(note, forKey: "scratchpad") } }
    @Published var state = Pomodoro()
    @Published var now = Date()
    var onComplete: ((Pomodoro.Phase) -> Void)?
    var remaining: Int { state.remaining(at: now) }
    var clock: String { String(format: "%02d:%02d", remaining / 60, remaining % 60) }
    init() {
        note = defaults.string(forKey: "scratchpad") ?? ""
        if let data = defaults.data(forKey: "timer"), let saved = try? JSONDecoder().decode(Pomodoro.self, from: data) {
            state = saved
        }
        if state.finishIfDue(at: now) { save() }
    }
    func save() {
        if let data = try? JSONEncoder().encode(state) { defaults.set(data, forKey: "timer") }
    }
    func tick() {
        now = Date()
        let finishedPhase = state.phase
        if state.finishIfDue(at: now) { save(); onComplete?(finishedPhase) }
    }
    func toggle() { tick(); state.toggle(at: now); save() }
    func reset() { state.reset(); save() }
}

private struct FacePixels: Shape {
    let rows: [String]
    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let width = rows.first?.count, width > 0 else { return path }
        let columns = CGFloat(width)
        let cell = min(rect.width / columns, rect.height / CGFloat(rows.count))
        let x0 = rect.midX - columns * cell / 2
        let y0 = rect.midY - CGFloat(rows.count) * cell / 2
        for (y, row) in rows.enumerated() {
            for (x, pixel) in row.enumerated() where pixel == "#" {
                path.addRect(CGRect(x: x0 + CGFloat(x) * cell, y: y0 + CGFloat(y) * cell, width: cell, height: cell))
            }
        }
        return path
    }
}

struct CompanionFace: View {
    let phase: Pomodoro.Phase
    var width: CGFloat = 48
    var body: some View {
        FacePixels(rows: phase == .focus ? FaceFrames.focus : FaceFrames.rest)
            .fill(Color(red: 0.98, green: 0.62, blue: 0.85))
            .frame(width: width, height: 19)
            .accessibilityHidden(true)
    }
}

struct LiveGeometry {
    static let wing: CGFloat = 64
    let frame: CGRect
    let gap: CGFloat
    init(screen: CGRect, visibleTop: CGFloat, notch: CGRect?) {
        let nominal = notch.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
        gap = nominal?.width ?? 26
        let width = gap + 2 * Self.wing
        let height = max(26, nominal?.height ?? 26)
        let center = nominal?.midX ?? screen.midX
        let top = nominal?.maxY ?? visibleTop
        frame = CGRect(x: center - width / 2, y: top - height, width: width, height: height)
    }
    @MainActor init(screen: NSScreen) {
        let f = screen.frame
        let height = screen.safeAreaInsets.top
        var notch: CGRect?
        if height > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
           right.minX > left.maxX {
            notch = CGRect(x: left.maxX, y: f.maxY - height, width: right.minX - left.maxX, height: height)
        }
        self.init(screen: f, visibleTop: screen.visibleFrame.maxY, notch: notch)
    }
}

struct LiveContents: View {
    @ObservedObject var model: Model
    let gap: CGFloat
    let height: CGFloat
    var body: some View {
        HStack(spacing: 0) {
            CompanionFace(phase: model.state.phase, width: 37)
                .frame(width: LiveGeometry.wing)
            Color.clear.frame(width: gap).accessibilityHidden(true)
            Text(model.clock)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
                .frame(width: LiveGeometry.wing)
                .accessibilityLabel("残り時間 " + model.clock)
        }
        .frame(height: height)
        .background(.black, in: UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10))
    }
}

struct Contents: View {
    @ObservedObject var model: Model
    let toggleTimer: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 12) {
                CompanionFace(phase: model.state.phase)
                VStack(alignment: .leading, spacing: 1) {
                    Text(model.state.phase.label).font(.caption).foregroundStyle(.secondary)
                    Text(model.clock).font(.system(size: 32, weight: .semibold, design: .monospaced))
                        .accessibilityLabel("残り \(model.remaining / 60)分\(model.remaining % 60)秒")
                }
                Spacer()
                Button(model.state.end != nil ? "一時停止" : model.state.paused != nil ? "再開" : "開始") { toggleTimer() }
                    .buttonStyle(.borderedProminent).tint(Color(red: 0.31, green: 0.46, blue: 0.86))
                Button { model.reset() } label: { Image(systemName: "arrow.counterclockwise") }
                    .help("リセット").accessibilityLabel("タイマーをリセット")
            }
            Divider()
            Text("一時メモ").font(.caption).foregroundStyle(.secondary)
            ZStack(alignment: .topLeading) {
                TextEditor(text: $model.note)
                    .font(.system(size: 14)).scrollContentBackground(.hidden)
                    .padding(6).accessibilityLabel("一時メモ")
                if model.note.isEmpty {
                    Text("思いついたことを、ここに。").font(.system(size: 14))
                        .foregroundStyle(.secondary).padding(.leading, 11).padding(.top, 7)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .frame(height: 66)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
        }
        .padding(.horizontal, 15).padding(.vertical, 12)
        .frame(width: 336, height: 193)
        .preferredColorScheme(.dark)
        .background(.black)
    }
}
final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}
@MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    let model = Model()
    let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    var item: NSStatusItem!
    var timer: Timer?
    var hotKey: EventHotKeyRef?
    var handler: EventHandlerRef?
    var escape: Any?
    private let live = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private var liveGeometry: LiveGeometry?
    var hotKeyAvailable = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isFloatingPanel = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        live.level = panel.level
        live.isFloatingPanel = true
        live.collectionBehavior = panel.collectionBehavior
        live.isOpaque = false
        live.backgroundColor = .clear
        live.hasShadow = false
        live.hidesOnDeactivate = false
        live.ignoresMouseEvents = true
        live.isReleasedWhenClosed = false
        UNUserNotificationCenter.current().delegate = self
        model.onComplete = { [weak self] phase in self?.notifyCompletion(of: phase) }
        let host = NSHostingView(rootView: Contents(model: model, toggleTimer: { [weak self] in self?.toggleTimer() }))
        host.wantsLayer = true
        host.layer?.cornerRadius = 16
        host.layer?.masksToBounds = true
        panel.contentView = host
        register()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Pomemo Notch")
        item.button?.target = self
        item.button?.action = #selector(menuClick(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        escape = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            if e.keyCode == 53, self?.panel.isKeyWindow == true { self?.closePanel(); return nil }
            return e
        }
        timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        if let timer { RunLoop.main.add(timer, forMode: .common) }
        refresh()
        togglePanel()
    }
    func toggleTimer() {
        let starting = model.state.end == nil
        model.toggle()
        if starting, model.state.end != nil { closePanel() } else { refresh() }
        if starting, model.state.end != nil {
            let center = UNUserNotificationCenter.current()
            center.getNotificationSettings { settings in
                if settings.authorizationStatus == .notDetermined {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
                }
            }
        }
    }
    func notifyCompletion(of phase: Pomodoro.Phase) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                DispatchQueue.main.async { NSSound.beep() }
                return
            }
            let content = UNMutableNotificationContent()
            content.title = phase == .focus ? "集中タイム終了" : "休憩タイム終了"
            content.body = phase == .focus ? "ひと息つこう。" : "準備ができたら、次の25分を始めよう。"
            content.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)) { error in
                if error != nil { DispatchQueue.main.async { NSSound.beep() } }
            }
        }
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                           withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    func closePanel() {
        panel.orderOut(nil)
        refreshLive()
    }
    func windowDidResignKey(_ notification: Notification) { closePanel() }
    func refreshLive() {
        guard model.state.end != nil, !panel.isVisible,
              let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main else {
            if live.isVisible { live.orderOut(nil) }
            return
        }
        let g = LiveGeometry(screen: screen)
        if liveGeometry?.gap != g.gap || liveGeometry?.frame.height != g.frame.height || live.contentView == nil {
            live.contentView = NSHostingView(rootView: LiveContents(model: model, gap: g.gap, height: g.frame.height))
        }
        if liveGeometry?.frame != g.frame { live.setFrame(g.frame, display: true) }
        liveGeometry = g
        if !live.isVisible { live.orderFrontRegardless() }
    }
    func refresh() {
        model.tick()
        refreshLive()
        item.button?.title = ""
        item.button?.toolTip = hotKeyAvailable ? "Pomemo Notch · ⌃⌥⇧⌘P" : "Pomemo Notch"
    }
    @objc func menuClick(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            let menu = NSMenu()
            let open = menu.addItem(withTitle: "開く", action: #selector(togglePanel), keyEquivalent: "")
            open.target = self
            let quit = menu.addItem(withTitle: "Pomemo Notchを終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
            quit.target = NSApp
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
        } else { togglePanel() }
    }
    @objc func togglePanel() {
        if panel.isVisible { closePanel(); return }
        let cursor = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(cursor) }) ?? NSScreen.main else { return }
        let top = min(screen.frame.maxY - screen.safeAreaInsets.top, screen.visibleFrame.maxY)
        panel.setFrame(NSRect(x: screen.frame.midX - 168, y: top - 193, width: 336, height: 193), display: true)
        live.orderOut(nil)
        panel.makeKeyAndOrderFront(nil)
    }
    func register() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, data in
            guard let data else { return OSStatus(eventNotHandledErr) }
            MainActor.assumeIsolated { Unmanaged<App>.fromOpaque(data).takeUnretainedValue().togglePanel() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard installed == noErr else { return }
        hotKeyAvailable = RegisterEventHotKey(UInt32(kVK_ANSI_P), UInt32(controlKey | optionKey | shiftKey | cmdKey),
            EventHotKeyID(signature: OSType(0x4E544D4E), id: 1), GetApplicationEventTarget(), 0, &hotKey) == noErr
    }
    func applicationWillTerminate(_ notification: Notification) {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        if let escape { NSEvent.removeMonitor(escape) }
        timer?.invalidate()
        model.save()
    }
}

if CommandLine.arguments.contains("--self-test") {
    let t = Date(timeIntervalSince1970: 1000)
    var p = Pomodoro()
    precondition(p.remaining(at: t) == 1500)
    let screen = CGRect(x: -1440, y: 0, width: 1440, height: 900)
    let notch = CGRect(x: -817, y: 868, width: 194, height: 32)
    let live = LiveGeometry(screen: screen, visibleTop: 868, notch: notch)
    precondition(live.frame.maxY == 900 && live.frame.midX == notch.midX && live.gap == 194)
    precondition(live.frame.minX + LiveGeometry.wing == notch.minX)
    precondition(live.frame.maxX - LiveGeometry.wing == notch.maxX)
    let fallback = LiveGeometry(screen: screen, visibleTop: 876, notch: nil)
    precondition(fallback.frame.maxY == 876 && fallback.frame.midX == screen.midX)
    precondition(FaceFrames.focus != FaceFrames.rest)
    let faceBounds = FacePixels(rows: FaceFrames.focus).path(in: CGRect(x: 0, y: 0, width: 48, height: 19)).boundingRect
    precondition(!faceBounds.isEmpty && faceBounds.maxX <= 48.01 && faceBounds.maxY <= 19.01)
    for frame in [FaceFrames.focus, FaceFrames.rest] {
        precondition(frame.joined().contains("#") && Set(frame.map { $0.count }).count == 1)
    }
    p.toggle(at: t)
    precondition(p.remaining(at: t.addingTimeInterval(60)) == 1440)
    p.toggle(at: t.addingTimeInterval(60))
    precondition(p.end == nil && p.remaining(at: t.addingTimeInterval(600)) == 1440)
    p.toggle(at: t.addingTimeInterval(600))
    let restored = try JSONDecoder().decode(Pomodoro.self, from: JSONEncoder().encode(p))
    precondition(restored.end == t.addingTimeInterval(2040))
    precondition(!p.finishIfDue(at: t.addingTimeInterval(2039)))
    precondition(p.finishIfDue(at: t.addingTimeInterval(2040)))
    precondition(!p.finishIfDue(at: t.addingTimeInterval(2041)))
    precondition(p.phase == .rest && p.remaining(at: t) == 300 && p.end == nil)
    p.toggle(at: t)
    precondition(p.finishIfDue(at: t.addingTimeInterval(300)) && p.phase == .focus)
    p.toggle(at: t)
    p.reset()
    precondition(p.end == nil && p.remaining(at: t) == 1500)
    print("Pomodoro checks passed")
} else {
    MainActor.assumeIsolated {
        let application = NSApplication.shared
        let delegate = App()
        application.setActivationPolicy(.accessory)
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
