import AppKit
import UserNotifications
import SwiftUI
import Carbon.HIToolbox

enum Language: String {
    case auto, japanese = "ja", english = "en"
    static let key = "appLanguage"

    static func saved(_ value: String?) -> Self {
        value.flatMap(Self.init(rawValue:)) ?? .auto
    }

    static var current: Self { saved(UserDefaults.standard.string(forKey: key)) }

    func isJapanese(_ preferred: [String]) -> Bool {
        switch self {
        case .auto: preferred.first?.split(separator: "-").first == "ja"
        case .japanese: true
        case .english: false
        }
    }

    var locale: Locale { self == .auto ? .current : Locale(identifier: rawValue) }
}

func tr(_ ja: String, _ en: String) -> String {
    Language.current.isJapanese(Locale.preferredLanguages) ? ja : en
}

struct Pomodoro: Codable {
    enum Phase: String, Codable {
        case focus, rest
        var label: String { self == .focus ? tr("集中", "Focus") : tr("休憩", "Break") }
    }
    var phase: Phase = .focus
    var paused: Int?
    var end: Date?
    var focusMinutes: Int?
    var restMinutes: Int?
    func minutes(for phase: Phase) -> Int {
        min(99, max(1, phase == .focus ? (focusMinutes ?? 25) : (restMinutes ?? 5)))
    }
    var ready: Int { paused ?? minutes(for: phase) * 60 }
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
    static func parse(_ text: String) -> Int? {
        let digits = text.folding(options: .widthInsensitive, locale: nil)
        guard digits.allSatisfy({ $0.isNumber }), let n = Int(digits), (1...99).contains(n) else { return nil }
        return n
    }
    var nextMessage: String {
        let n = minutes(for: phase)
        let time = String(n) + (n == 1 ? " minute" : " minutes")
        return phase == .rest ? tr("次は\(n)分の休憩です。", "Take a break for " + time + ".")
            : tr("次は\(n)分の集中タイムです。", "Focus for " + time + " when you’re ready.")
    }
    mutating func stop() { reset(); phase = .focus }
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
    @Published var drafts: [Pomodoro.Phase: String] = [:]
    func setMinutes(_ n: Int, for phase: Pomodoro.Phase) {
        if phase == .focus { state.focusMinutes = n } else { state.restMinutes = n }
        save()
    }
    func commitDrafts() {
        for (phase, text) in drafts {
            if let n = Pomodoro.parse(text) { setMinutes(n, for: phase) }
        }
        drafts.removeAll()
    }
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

enum TimerLocation: String, CaseIterable {
    case notch, menuBar
    static let key = "timerLocation"
    var title: String { self == .notch ? tr("ノッチ", "Notch") : tr("メニューバー", "Menu Bar") }
    func resolved(hasNotch: Bool) -> Self { hasNotch ? self : .menuBar }
}

struct LiveGeometry {
    // Expand fractional edges symmetrically so AppKit never rounds the panel off its target.
    static func pinned(_ rect: CGRect) -> CGRect { rect.integral }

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
        var notch: CGRect? = height > 0 ? CGRect(x: f.midX - 100, y: f.maxY - height, width: 200, height: height) : nil
        if height > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
           right.minX > left.maxX {
            notch = CGRect(x: left.maxX, y: f.maxY - height, width: right.minX - left.maxX, height: height)
        }
        self.init(screen: f, visibleTop: screen.visibleFrame.maxY, notch: notch)
    }
}

// Keep the timer in the camera housing band when AppKit restores windows below the menu bar.
private final class LivePanel: NSPanel {
    var notchTarget: NSRect?

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        // AppKit may pass nil for the screen during setFrame.
        if let notchTarget { return notchTarget }
        return super.constrainFrameRect(frameRect, to: screen)
    }
}

struct LiveContents: View {
    @ObservedObject var model: Model
    let gap: CGFloat
    let height: CGFloat
    var body: some View {
        HStack(spacing: 0) {
            WheelCat(phase: model.state.phase, running: model.state.end != nil)
                .frame(width: min(height, 28), height: min(height, 28))
                .frame(width: LiveGeometry.wing)
            Color.clear.frame(width: gap).accessibilityHidden(true)
            Text(model.clock)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
                .frame(width: LiveGeometry.wing)
                .accessibilityLabel(tr("残り時間 ", "Time left: ") + model.clock)
        }
        .frame(height: height)
        .background(.black, in: UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10))
    }
}

enum Light: String, CaseIterable {
    case morning, day, dusk, night

    init(hour: Int) {
        switch hour {
        case 5..<10: self = .morning
        case 10..<16: self = .day
        case 16..<19: self = .dusk
        default: self = .night
        }
    }

    static func resolve(_ setting: String, hour: Int) -> Light {
        Light(rawValue: setting) ?? Light(hour: hour)
    }

    var title: String {
        switch self {
        case .morning: tr("朝露", "Morning Dew")
        case .day: tr("木漏れ日", "Sunlight")
        case .dusk: tr("黄昏", "Dusk")
        case .night: tr("夜凪", "Nightfall")
        }
    }

    var scheme: ColorScheme { self == .morning || self == .day ? .light : .dark }
    var palette: (base: Color, glow: Color, ink: Color) {
        switch self {
        case .morning: (.init(red: 1, green: 0.96, blue: 0.90), Almost.sun, Almost.blue)
        case .day: (.init(red: 1, green: 0.98, blue: 0.94), Almost.blue, Almost.blue)
        case .dusk: (.init(red: 0.19, green: 0.16, blue: 0.18), Almost.sun, Almost.sky)
        case .night: (.init(red: 0.08, green: 0.10, blue: 0.16), Almost.blue, Almost.sky)
        }
    }
}

private enum Almost {
    static let blue = Color(red: 0.02, green: 0.24, blue: 0.94)
    static let sky = Color(red: 0.62, green: 0.78, blue: 1)
    static let sun = Color(red: 1, green: 0.84, blue: 0)
}

struct Contents: View {
    @ObservedObject var model: Model
    let toggleSettings: () -> Void
    let toggleTimer: () -> Void
    @AppStorage(Language.key) private var language = Language.auto
    @AppStorage("daylightTheme") private var setting = "auto"
    @Environment(\.accessibilityReduceTransparency) private var solid
    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    @ViewBuilder private var glass: some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            Color.clear.glassEffect(.clear, in: shape)
        } else {
            shape.fill(.regularMaterial)
        }
        #else
        shape.fill(.regularMaterial)
        #endif
    }

    var body: some View {
        let light = Light.resolve(setting, hour: Calendar.current.component(.hour, from: model.now))
        let colors = light.palette
        let running = model.state.end != nil
        let action = running ? tr("一時停止", "Pause") : model.state.paused == nil ? tr("開始", "Start") : tr("再開", "Resume")
        VStack(spacing: 13) {
            HStack(spacing: 5) {
                WheelCat(phase: model.state.phase, running: running)
                    .frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 0) {
                    Text(model.state.phase.label).font(.caption.weight(.medium)).foregroundStyle(colors.ink)
                    Text(model.clock).font(.system(size: 32, weight: .semibold, design: .rounded)).monospacedDigit()
                        .accessibilityLabel(tr("残り \(model.remaining / 60)分\(model.remaining % 60)秒", "Time left: " + model.clock))
                }
                Spacer(minLength: 0)
                Button(action: toggleTimer) {
                    Image(systemName: running ? "pause.fill" : "play.fill")
                        .frame(width: 48, height: 34)
                        .background(Almost.blue, in: Capsule())
                        .contentShape(Capsule())
                }.foregroundStyle(.white).help(action).accessibilityLabel(action)
                if running || model.state.paused != nil || model.state.phase == .rest {
                    Button { model.state.stop(); model.save() } label: {
                        Image(systemName: "stop.fill").frame(width: 24, height: 32).contentShape(Rectangle())
                    }.help(tr("中止して集中の開始前に戻る", "Stop and return to focus")).accessibilityLabel(tr("中止", "Stop"))
                }
                Button { model.reset() } label: {
                    Image(systemName: "arrow.counterclockwise").frame(width: 28, height: 32).contentShape(Rectangle())
                }.help(tr("リセット", "Reset")).accessibilityLabel(tr("タイマーをリセット", "Reset timer"))
                Button(action: toggleSettings) {
                    Image(systemName: "gearshape").font(.system(size: 17))
                        .frame(width: 28, height: 32).contentShape(Rectangle())
                }.help(tr("設定", "Settings")).accessibilityLabel(tr("設定", "Settings"))
            }.buttonStyle(.plain)
            ZStack(alignment: .topLeading) {
                TextEditor(text: $model.note)
                    .font(.system(size: 14)).scrollContentBackground(.hidden)
                    .padding(7).accessibilityLabel(tr("一時メモ", "Scratchpad"))
                if model.note.isEmpty {
                    Text(tr("思いついたことを、ここに。", "Jot down a thought…")).font(.system(size: 14))
                        .foregroundStyle(.secondary).padding(.leading, 12).padding(.top, 8)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .background(.white.opacity(light.scheme == .light ? 0.68 : 0.08), in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(.primary.opacity(0.09)).allowsHitTesting(false))
        }
        .fontDesign(.rounded)
        .padding(.horizontal, 19).padding(.vertical, 16).frame(width: 336, height: 193)
        .background {
            if solid { colors.base } else {
                ZStack {
                    glass
                    colors.base.opacity(0.86)
                    RadialGradient(colors: [colors.glow.opacity(0.09), .clear], center: .topTrailing, startRadius: 0, endRadius: 207)
                    RadialGradient(colors: [.white.opacity(0.16), .clear], center: .init(x: 0.75, y: 0), startRadius: 0, endRadius: 90)
                    shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.67), .white.opacity(0.08), .white.opacity(0.36)], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
            }
        }
        .environment(\.locale, language.locale)
        .clipShape(shape).tint(colors.ink).environment(\.colorScheme, light.scheme)
    }
}
private struct SettingsPicker: NSViewRepresentable {
    let label: String
    let choices: [String]
    let index: Int
    let select: (Int) -> Void

    final class Coordinator: NSObject {
        var select: ((Int) -> Void)?
        @objc func changed(_ sender: NSPopUpButton) {
            let i = sender.indexOfSelectedItem
            if i >= 0 { select?(i) }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSPopUpButton {
        let button = NSPopUpButton(frame: .zero, pullsDown: false)
        button.target = context.coordinator
        button.action = #selector(Coordinator.changed(_:))
        button.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return button
    }

    func updateNSView(_ button: NSPopUpButton, context: Context) {
        context.coordinator.select = select
        button.setAccessibilityLabel(label)
        if button.itemTitles != choices {
            button.removeAllItems()
            button.addItems(withTitles: choices)
        }
        button.selectItem(at: index)
    }
}

private struct MinuteInput: View {
    @Binding var minutes: Int
    let title: String
    @Binding var draft: String?
    @FocusState private var focused: Bool

    private func commit() {
        if let n = draft.flatMap(Pomodoro.parse) { minutes = n }
        draft = nil
    }

    var body: some View {
        HStack(spacing: 6) {
            TextField("", text: Binding(get: { draft ?? String(minutes) }, set: { text in
                draft = text

            }))
            .focused($focused).textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing)
            .frame(width: 48).accessibilityLabel(title)
            .onSubmit { commit(); focused = false }
            .onChange(of: focused) { _, active in if !active { commit() } }
            .overlay { if let draft, Pomodoro.parse(draft) == nil {
                RoundedRectangle(cornerRadius: 5).stroke(.red).allowsHitTesting(false)
            } }
            Text(tr("分", "min"))
            Stepper(title, value: $minutes, in: 1...99).labelsHidden()
                .onChange(of: minutes) { _, n in if draft.flatMap(Pomodoro.parse) != n { draft = nil } }
        }.help(tr("1〜99分", "1–99 minutes"))
    }
}

private struct SettingsView: View {
    @AppStorage(DockStyle.key) private var dockStyle = DockStyle.theme
    @ObservedObject var model: Model

    private func durationRow(_ phase: Pomodoro.Phase, _ title: String) -> some View {
        let minutes = Binding<Int>(get: { model.state.minutes(for: phase) }, set: { value in
            model.setMinutes(value, for: phase)
        })
        return HStack {
            Text(title)
            Spacer()
            MinuteInput(minutes: minutes, title: title, draft: $model.drafts[phase]).frame(width: 140, height: 26)
        }
    }

    @AppStorage(Language.key) private var language = Language.auto
    @AppStorage(TimerLocation.key) private var location = TimerLocation.notch
    @AppStorage("daylightTheme") private var theme = "auto"
    let shortcut: String
    let edit: () -> Void
    let close: () -> Void

    private func row(_ label: String, choices: [String], index: Int, select: @escaping (Int) -> Void) -> some View {
        HStack {
            Text(label)
            Spacer(minLength: 4)
            SettingsPicker(label: label, choices: choices, index: index, select: select)
                .frame(width: 140, height: 26)
        }
    }

    var body: some View {
        let light = Light.resolve(theme, hour: Calendar.current.component(.hour, from: Date()))
        VStack(spacing: 12) {
            HStack {
                Text(tr("設定", "Settings")).font(.headline)
                Spacer()
                Button(action: close) { Image(systemName: "xmark").frame(width: 22, height: 22) }
                    .buttonStyle(.plain).accessibilityLabel(tr("閉じる", "Close"))
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("Dockアイコン", "Dock Icon"))
                    Text(dockStyle.title).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    ForEach(DockStyle.allCases, id: \.self) { style in
                        Button {
                            dockStyle = style
                            style.apply(light)
                        } label: {
                            Image(nsImage: style.icon(light))
                                .resizable().frame(width: 40, height: 40)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(style == dockStyle ? Almost.blue : .clear, lineWidth: 2))
                        }.buttonStyle(.plain).help(style.title).accessibilityLabel(style.title)
                            .accessibilityAddTraits(style == dockStyle ? .isSelected : [])
                    }
                }.frame(width: 140)
            }
            durationRow(.focus, tr("集中時間", "Focus Duration"))
            durationRow(.rest, tr("休憩時間", "Break Duration"))
            row(tr("タイマーの表示位置", "Timer Location"), choices: TimerLocation.allCases.map(\.title),
                index: location == .notch ? 0 : 1) { location = TimerLocation.allCases[$0] }
            let themes = ["auto"] + Light.allCases.map(\.rawValue)
            row(tr("テーマ", "Theme"), choices: [tr("自動（時間帯）", "Automatic")] + Light.allCases.map(\.title),
                index: themes.firstIndex(of: theme) ?? 0) { theme = themes[$0] }
            let languages: [Language] = [.auto, .japanese, .english]
            row(tr("言語", "Language"), choices: [tr("自動（システム）", "System"), "日本語", "English"],
                index: languages.firstIndex(of: language) ?? 0) { language = languages[$0] }
            Divider()
            HStack {
                Text(tr("開閉ショートカット", "Panel Shortcut"))
                Spacer()
                Button(action: edit) { Text(shortcut).lineLimit(1).minimumScaleFactor(0.75).frame(width: 120) }
                    .help(tr("ショートカットを変更", "Change shortcut"))
            }
        }
        .padding(16).frame(width: 304, height: 340)
        .background(light.palette.base.opacity(0.92), in: RoundedRectangle(cornerRadius: 16))
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.16)))
        .environment(\.locale, language.locale).environment(\.colorScheme, light.scheme)
    }
}

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}
@MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    let model = Model()
    private let settings = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    var item: NSStatusItem!
    var timer: Timer?
    var hotKey: EventHotKeyRef?
    var handler: EventHandlerRef?
    var escape: Any?
    private let live = LivePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private var liveGeometry: LiveGeometry?
    private var shortcut = PanelShortcut.saved(UserDefaults.standard.data(forKey: PanelShortcut.preference))
    private var recorder: ShortcutRecorder?
    private var hotKeyID: UInt32 = 0
    private var shortcutTitle: String {
        hotKey == nil ? shortcut.title + tr("（使用不可）", " (unavailable)") : shortcut.title
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let modal = sender.modalWindow { modal.makeKeyAndOrderFront(nil) }
        else if settings.isVisible { settings.makeKeyAndOrderFront(nil) }
        else if panel.isVisible { panel.makeKeyAndOrderFront(nil) }
        else { togglePanel() }
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let bar = NSMenu()
        let appMenu = NSMenu()
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = appMenu
        appMenu.addItem(withTitle: tr("設定…", "Settings…"), action: #selector(toggleSettings), keyEquivalent: ",").target = self
        appMenu.addItem(withTitle: tr("Pomemo Notchを終了", "Quit Pomemo Notch"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: tr("編集", "Edit"))
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
        edit.addItem(withTitle: tr("切り取り", "Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: tr("コピー", "Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: tr("貼り付け", "Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: tr("すべて選択", "Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        NSApp.mainMenu = bar
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isFloatingPanel = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        settings.delegate = self
        settings.level = panel.level
        settings.isOpaque = false
        settings.backgroundColor = .clear
        settings.hidesOnDeactivate = false
        settings.isReleasedWhenClosed = false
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
        let host = NSHostingView(rootView: Contents(model: model, toggleSettings: { [weak self] in self?.toggleSettings() }, toggleTimer: { [weak self] in self?.toggleTimer() }))
        host.wantsLayer = true
        host.layer?.cornerRadius = 16
        host.layer?.masksToBounds = true
        panel.contentView = host
        register()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = MenuCat.images[MenuCat.idle]
        item.button?.target = self
        item.button?.action = #selector(menuClick(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        escape = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            if e.keyCode == 53, self?.settings.isVisible == true { self?.toggleSettings(); return nil }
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
        let message = model.state.nextMessage
        let (style, light) = DockStyle.current
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                DispatchQueue.main.async { NSSound.beep() }
                return
            }
            let content = UNMutableNotificationContent()
            content.title = phase == .focus ? tr("集中タイム終了", "Focus session complete") : tr("休憩タイム終了", "Break over")
            content.body = message
            if let cat = style.notificationAttachment(light) { content.attachments = [cat] }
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
    private func hideSettings() {
        guard settings.isVisible else { return }
        model.commitDrafts()
        panel.removeChildWindow(settings)
        settings.orderOut(nil)
        settings.contentView = nil
    }

    @objc func toggleSettings() {
        if settings.isVisible { hideSettings(); panel.makeKey(); return }
        if !panel.isVisible { togglePanel() }
        guard let screen = panel.screen else { return }
        let content = SettingsView(model: model, shortcut: shortcutTitle, edit: { [weak self] in self?.editShortcut() },
                                   close: { [weak self] in self?.toggleSettings() })
        settings.contentView = NSHostingView(rootView: content)
        let bounds = screen.visibleFrame
        let right = panel.frame.maxX + 12
        let left = panel.frame.minX - 316
        let beside = right + 304 <= bounds.maxX || left >= bounds.minX
        let x = right + 304 <= bounds.maxX ? right : (beside ? left : panel.frame.midX - 152)
        let top = beside ? panel.frame.maxY : panel.frame.minY - 8
        settings.setFrame(NSRect(x: x, y: top - 340, width: 304, height: 340), display: true)
        panel.addChildWindow(settings, ordered: .above)
        settings.makeKeyAndOrderFront(nil)
    }

    func closePanel() {
        hideSettings()
        panel.orderOut(nil)
        refreshLive()
    }
    func windowDidResignKey(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.settings.isKeyWindow { return }
            if self.panel.isKeyWindow { self.hideSettings() }
            else { self.closePanel() }
        }
    }
    private var catTimer: Timer?
    private var showingMenuTimer = false

    private func updateCat() {
        let index = MenuCat.index(phase: model.state.phase, moving: catTimer != nil,
                                  time: Date().timeIntervalSince1970)
        item.button?.image = MenuCat.images[index]
    }

    private func showMenuTimer(_ visible: Bool) {
        guard let button = item?.button else { return }
        let animate = MenuCat.moves(showingTime: visible, phase: model.state.phase,
                                    reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        if !animate {
            catTimer?.invalidate()
            catTimer = nil
        } else if catTimer == nil {
            let tick = Timer(timeInterval: MenuCat.interval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.updateCat() }
            }
            catTimer = tick
            RunLoop.main.add(tick, forMode: .common)
        }
        if visible {
            button.imagePosition = .imageLeading
            button.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
            button.title = " " + model.clock
        } else if showingMenuTimer {
            button.title = ""
            button.imagePosition = .imageOnly
        }
        showingMenuTimer = visible
        button.setAccessibilityLabel(MenuCat.label(phase: model.state.phase, clock: visible ? model.clock : nil))
        updateCat()
    }

    func refreshLive() {
        let screen = NSScreen.screens.first { $0.safeAreaInsets.top > 0 }
        let setting = UserDefaults.standard.string(forKey: TimerLocation.key)
        let location = TimerLocation(rawValue: setting ?? "") ?? .notch
        let inMenu = location.resolved(hasNotch: screen != nil) == .menuBar
        showMenuTimer(inMenu && model.state.end != nil)
        guard !inMenu, model.state.end != nil, !panel.isVisible, let screen else {
            if live.isVisible { live.orderOut(nil) }
            live.notchTarget = nil
            live.contentView = nil
            return
        }
        let g = LiveGeometry(screen: screen)
        if liveGeometry?.gap != g.gap || liveGeometry?.frame.height != g.frame.height || live.contentView == nil {
            live.contentView = NSHostingView(rootView: LiveContents(model: model, gap: g.gap, height: g.frame.height))
        }
        liveGeometry = g
        let target = LiveGeometry.pinned(g.frame)
        live.notchTarget = target
        if !live.isVisible {
            live.setFrame(target, display: false)
            live.orderFrontRegardless()
        }
        if live.frame != target { live.setFrame(target, display: true) }
    }
    func refresh() {
        let (style, light) = DockStyle.current
        style.apply(light)
        model.tick()
        refreshLive()
        item.button?.toolTip = "Pomemo Notch · " + shortcutTitle
    }
    @objc func menuClick(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            let menu = NSMenu()
            let open = menu.addItem(withTitle: tr("開く", "Open"), action: #selector(togglePanel), keyEquivalent: "")
            open.target = self
            menu.addItem(.separator())
            menu.addItem(withTitle: tr("設定…", "Settings…"), action: #selector(toggleSettings), keyEquivalent: "").target = self
            menu.addItem(.separator())
            let quit = menu.addItem(withTitle: tr("Pomemo Notchを終了", "Quit Pomemo Notch"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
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
            MainActor.assumeIsolated {
                let app = Unmanaged<App>.fromOpaque(data).takeUnretainedValue()
                if let recorder = app.recorder { recorder.select(app.shortcut) }
                else { app.togglePanel() }
            }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard installed == noErr else { return }
        _ = applyShortcut(shortcut)
    }

    private func applyShortcut(_ value: PanelShortcut) -> Bool {
        guard handler != nil else { return false }
        if hotKey != nil, value.code == shortcut.code, value.modifiers == shortcut.modifiers { return true }
        var candidate: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x4E544D4E), id: hotKeyID &+ 1)
        guard RegisterEventHotKey(UInt32(value.code), value.modifiers, id,
                                  GetApplicationEventTarget(), UInt32(kEventHotKeyExclusive), &candidate) == noErr, let candidate else { return false }
        if let hotKey, UnregisterEventHotKey(hotKey) != noErr {
            UnregisterEventHotKey(candidate)
            return false
        }
        hotKey = candidate
        hotKeyID = id.id
        shortcut = value
        return true
    }

    @objc func editShortcut() {
        guard recorder == nil else { return }
        closePanel()
        NSApp.activate(ignoringOtherApps: true)
        var failed = false
        defer { recorder = nil; togglePanel() }
        while true {
            let dialog = ShortcutRecorder()
            recorder = dialog
            guard let choice = dialog.present(current: shortcutTitle, error: failed) else { return }
            if applyShortcut(choice) {
                UserDefaults.standard.set(choice.data, forKey: PanelShortcut.preference)
                refresh()
                return
            }
            failed = true
        }
    }
    func applicationWillTerminate(_ notification: Notification) {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        if let escape { NSEvent.removeMonitor(escape) }
        catTimer?.invalidate()
        timer?.invalidate()
        model.save()
    }
}

#if EXPORT_ICONS
try MainActor.assumeIsolated { try DockStyle.exportIcons() }
#else
if CommandLine.arguments.contains("--self-test") {
    precondition(DockStyle.saved("unknown") == .theme)
    for style in DockStyle.allCases {
        for light in Light.allCases {
            precondition(style.notificationAttachment(light) != nil)
        }
    }
    precondition(DockStyle.allCases.allSatisfy { DockStyle.saved($0.rawValue) == $0 })
    precondition(PanelShortcut.standard.title == "⌃⌥⇧⌘P")
    precondition(PanelShortcut(code: 0, flags: [], key: "a") == nil)
    precondition(PanelShortcut(code: 0, flags: .shift, key: "A") == nil)
    precondition(PanelShortcut(code: 53, flags: .command, key: "Escape") == nil)
    let custom = PanelShortcut(code: 35, flags: [.control, .option], key: "p")!
    precondition(custom.title == "⌃⌥P")
    precondition(PanelShortcut.saved(custom.data) == custom)
    precondition(PanelShortcut.saved(Data()) == .standard)
    precondition(Language.japanese.isJapanese(["en"]))
    precondition(!Language.english.isJapanese(["ja"]))
    precondition(Language.auto.isJapanese(["ja-JP"]))
    precondition(!Language.auto.isJapanese(["en-JP", "ja"]))
    precondition(Language.saved("invalid") == .auto)
    precondition(Language.saved("ja") == .japanese)
    precondition([4,5,9,10,15,16,18,19].map(Light.init(hour:)) == [.night,.morning,.morning,.day,.day,.dusk,.dusk,.night])
    precondition(Light.resolve("day", hour: 22) == .day)
    precondition(Light.resolve("invalid", hour: 22) == .night)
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
    let odd = CGRect(x: 599.5, y: 950, width: 313, height: 32)
    precondition(LiveGeometry.pinned(odd) == CGRect(x: 599, y: 950, width: 314, height: 32))
    precondition(TimerLocation.notch.resolved(hasNotch: false) == .menuBar)
    precondition(TimerLocation.menuBar.resolved(hasNotch: true) == .menuBar)
    precondition(TimerLocation.notch.resolved(hasNotch: true) == .notch)
    precondition(FaceFrames.images.count == 18)
    let menuArea = CGRect(x: 0, y: 0, width: MenuCat.side, height: MenuCat.side)
    precondition(MenuCat.images.count == 10)
    precondition(MenuCat.frames.indices.allSatisfy { !MenuCat.frames[..<$0].contains(MenuCat.frames[$0]) })
    precondition(MenuCat.frames.allSatisfy { $0.allSatisfy(menuArea.contains) })
    precondition(MenuCat.images.allSatisfy { $0.isTemplate && $0.size == menuArea.size })
    precondition(MenuCat.index(phase: .focus, moving: false, time: 1) == MenuCat.idle)
    precondition(MenuCat.index(phase: .rest, moving: true, time: 1) == MenuCat.asleep)
    precondition(MenuCat.index(phase: .focus, moving: true, time: 0.26) == 1)
    precondition(MenuCat.index(phase: .focus, moving: true, time: 2) == 0)
    precondition(MenuCat.moves(showingTime: true, phase: .focus, reduceMotion: false))
    precondition(!MenuCat.moves(showingTime: false, phase: .focus, reduceMotion: false))
    precondition(!MenuCat.moves(showingTime: true, phase: .rest, reduceMotion: false))
    precondition(!MenuCat.moves(showingTime: true, phase: .focus, reduceMotion: true))
    precondition(MenuCat.label(phase: .focus, clock: nil) == "Pomemo Notch")
    precondition(MenuCat.label(phase: .rest, clock: "04:59") == "Pomemo Notch, \(Pomodoro.Phase.rest.label) 04:59")
    precondition(FaceFrames.index(phase: .focus, moving: false, time: 1) == 16)
    precondition(FaceFrames.index(phase: .rest, moving: true, time: 1) == 17)
    precondition(FaceFrames.index(phase: .focus, moving: true, time: 0.081) == 1)
    precondition(FaceFrames.index(phase: .focus, moving: true, time: 1.28) == 0)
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
    var testTimer = try JSONDecoder().decode(Pomodoro.self, from: Data(#"{"phase":"focus"}"#.utf8))
    precondition(testTimer.ready == 1500)
    testTimer.focusMinutes = 30
    testTimer.restMinutes = 8
    precondition(testTimer.ready == 1800)
    testTimer.toggle(at: t)
    testTimer.focusMinutes = 15
    precondition(testTimer.remaining(at: t) == 1800)
    testTimer.toggle(at: t.addingTimeInterval(10))
    testTimer.focusMinutes = 1
    precondition(testTimer.ready == 1790)
    testTimer.reset()
    precondition(testTimer.ready == 60)
    testTimer.toggle(at: t)
    precondition(testTimer.finishIfDue(at: t.addingTimeInterval(60)))
    let savedCustom = try JSONDecoder().decode(Pomodoro.self, from: JSONEncoder().encode(testTimer))
    precondition(savedCustom.ready == 480 && savedCustom.focusMinutes == 1)
    precondition(savedCustom.nextMessage.contains("8"))
    for phase in [Pomodoro.Phase.focus, .rest] {
        var session = savedCustom
        session.phase = phase
        session.toggle(at: t)
        session.stop()
        precondition(session.phase == .focus && session.end == nil && session.ready == 60)
        session.phase = phase
        session.toggle(at: t)
        session.toggle(at: t.addingTimeInterval(4))
        session.stop()
        precondition(session.paused == nil && session.phase == .focus && session.nextMessage.contains("1"))
    }
    precondition(Pomodoro.parse("９９") == 99 && Pomodoro.parse("1") == 1)
    for bad in ["", "0", "100", "-1", "1.5", "a"] { precondition(Pomodoro.parse(bad) == nil) }
    print("Pomodoro checks passed")
} else {
    MainActor.assumeIsolated {
        let application = NSApplication.shared
        let delegate = App()
        application.setActivationPolicy(.regular)
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
#endif
