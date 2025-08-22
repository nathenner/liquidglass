import Foundation
import Cocoa

final class HotkeyManager {
    static let shared = HotkeyManager()
    
    private let carbonEventManager: CarbonEventManager
    private var captureHandler: (() -> Void)?
    
    private init() {
        self.carbonEventManager = CarbonEventManager()
        setupDefaultHotkey()
    }
    
    private func setupDefaultHotkey() {
        registerCaptureHotkey(
            key: Constants.Hotkey.defaultCaptureKey,
            modifiers: Constants.Hotkey.defaultModifiers
        ) { [weak self] in
            self?.handleCaptureHotkey()
        }
    }
    
    func registerCaptureHotkey(key: String, modifiers: [String], handler: @escaping () -> Void) {
        guard let keyCode = Hotkey.keyCodeFromString(key) else {
            Logger.shared.log("Invalid key code: \(key)", level: .error)
            return
        }
        
        let modifierFlags = Hotkey.modifiersFromStrings(modifiers)
        
        let hotkey = Hotkey(
            keyCode: keyCode,
            modifiers: modifierFlags,
            id: Constants.Hotkey.carbonEventHotKeyID,
            handler: handler
        )
        
        if carbonEventManager.registerHotkey(hotkey) {
            self.captureHandler = handler
            Logger.shared.log("Capture hotkey registered: \(hotkey.modifierString())\(key.uppercased())", level: .info)
        } else {
            Logger.shared.log("Failed to register capture hotkey", level: .error)
        }
    }
    
    func unregisterCaptureHotkey() {
        carbonEventManager.unregisterHotkey(id: Constants.Hotkey.carbonEventHotKeyID)
        captureHandler = nil
        Logger.shared.log("Capture hotkey unregistered", level: .info)
    }
    
    private func handleCaptureHotkey() {
        Logger.shared.log("Capture hotkey triggered", level: .info)
        
        DispatchQueue.main.async {
            WindowManager.shared.toggleFloatingWindow()
        }
    }
    
    func updateHotkey(key: String, modifiers: [String]) -> Bool {
        unregisterCaptureHotkey()
        
        guard let keyCode = Hotkey.keyCodeFromString(key) else {
            Logger.shared.log("Invalid key code for update: \(key)", level: .error)
            return false
        }
        
        let modifierFlags = Hotkey.modifiersFromStrings(modifiers)
        
        if !carbonEventManager.isHotkeyAvailable(keyCode: keyCode, modifiers: modifierFlags) {
            Logger.shared.log("Hotkey combination already in use", level: .warning)
            setupDefaultHotkey()
            return false
        }
        
        registerCaptureHotkey(key: key, modifiers: modifiers) { [weak self] in
            self?.handleCaptureHotkey()
        }
        
        return true
    }
    
    func checkHotkeyAvailability(key: String, modifiers: [String]) -> Bool {
        guard let keyCode = Hotkey.keyCodeFromString(key) else {
            return false
        }
        
        let modifierFlags = Hotkey.modifiersFromStrings(modifiers)
        return carbonEventManager.isHotkeyAvailable(keyCode: keyCode, modifiers: modifierFlags)
    }
    
    func getCurrentHotkeyDescription() -> String {
        let modifierSymbols = Constants.Hotkey.defaultModifiers.compactMap { modifier -> String? in
            switch modifier.lowercased() {
            case "cmd", "command": return "⌘"
            case "shift": return "⇧"
            case "option", "alt": return "⌥"
            case "control", "ctrl": return "⌃"
            default: return nil
            }
        }
        
        return modifierSymbols.joined() + Constants.Hotkey.defaultCaptureKey.uppercased()
    }
}