import AppKit
import Carbon.HIToolbox

struct PanelShortcut: Codable, Equatable {
    static let preference = "panelShortcut"
    static let standard = PanelShortcut(code: UInt16(kVK_ANSI_P), flags: [.control,.option,.shift,.command], key: "P")!
    let code: UInt16
    let modifiers: UInt32
    let key: String

    static let masks: [(NSEvent.ModifierFlags, Int, String)] = [
        (.control, controlKey, "⌃"), (.option, optionKey, "⌥"),
        (.shift, shiftKey, "⇧"), (.command, cmdKey, "⌘")
    ]
    var valid: Bool {
        code < 128 && !(53...63).contains(code) &&
        modifiers & UInt32(controlKey | optionKey | cmdKey) != 0 &&
        modifiers & ~UInt32(shiftKey | controlKey | optionKey | cmdKey) == 0 &&
        !key.isEmpty && key.count <= 8 && key.rangeOfCharacter(from: .controlCharacters) == nil
    }
    init?(code: UInt16, flags: NSEvent.ModifierFlags, key: String) {
        self.code = code
        modifiers = Self.masks.reduce(UInt32(0)) { flags.contains($1.0) ? $0 | UInt32($1.1) : $0 }
        self.key = key.uppercased()
        guard valid else { return nil }
    }
    init?(event: NSEvent) {
        let names: [UInt16:String] = [49:"Space",36:"↩",48:"⇥",51:"⌫",117:"⌦",123:"←",124:"→",125:"↓",126:"↑",
                                       115:"↖",119:"↘",116:"⇞",121:"⇟",76:"⌤"]
        var name = names[event.keyCode] ?? event.characters(byApplyingModifiers: []) ?? ""
        if let value = name.unicodeScalars.first?.value, (0xF704...0xF717).contains(value) {
            name = "F" + String(value - 0xF703)
        }
        self.init(code: event.keyCode, flags: event.modifierFlags, key: name)
    }
    var title: String {
        Self.masks.filter { modifiers & UInt32($0.1) != 0 }.map { $0.2 }.joined() + key
    }
    var data: Data? { try? JSONEncoder().encode(self) }
    static func saved(_ data: Data?) -> Self {
        guard let data, let value = try? JSONDecoder().decode(Self.self, from: data), value.valid else { return .standard }
        return value
    }
}

@MainActor final class ShortcutRecorder {
    private let alert = NSAlert()
    private let label = NSTextField(labelWithString: "")
    private var choice: PanelShortcut?

    func select(_ shortcut: PanelShortcut?) {
        choice = shortcut
        label.stringValue = shortcut?.title ?? tr("⌃、⌥、⌘ のいずれかが必要です", "Include ⌃, ⌥ or ⌘ with a key.")
        alert.buttons.first?.isEnabled = shortcut != nil
    }

    func present(current: String, error: Bool) -> PanelShortcut? {
        alert.messageText = tr("パネルのショートカット", "Panel shortcut")
        alert.informativeText = tr("現在の設定　", "Current shortcut  ") + current + "\n" +
            tr("⌃、⌥、⌘ のいずれかとキーを押してください。", "Press a key with ⌃, ⌥ or ⌘. You can also add ⇧.")
        alert.addButton(withTitle: tr("保存", "Save")).isEnabled = false
        alert.addButton(withTitle: tr("初期値に戻す", "Restore Default"))
        alert.addButton(withTitle: tr("キャンセル", "Cancel"))
        label.frame = NSRect(x: 0, y: 0, width: 300, height: 32)
        label.alignment = .center
        label.stringValue = error ? tr("登録できません。別のキーをお試しください。", "Unavailable. Try another combination.") : tr("キー入力待ち", "Waiting for keys…")
        alert.accessoryView = label
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.alert.window.isKeyWindow else { return event }
            if event.keyCode == 53 { NSApp.stopModal(withCode: .cancel); return nil }
            if event.modifierFlags.intersection([.command,.option,.control,.shift]).isEmpty,
               [36,48,49].contains(event.keyCode) { return event }
            if !event.isARepeat { self.select(PanelShortcut(event: event)) }
            return nil
        }
        defer { if let monitor { NSEvent.removeMonitor(monitor) } }
        switch alert.runModal() {
        case .alertFirstButtonReturn: return choice
        case .alertSecondButtonReturn: return .standard
        default: return nil
        }
    }
}
