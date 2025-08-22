import Carbon
import Cocoa

struct Hotkey {
    let keyCode: UInt32
    let modifiers: UInt32
    let id: UInt32
    var handler: (() -> Void)?
    
    init(keyCode: UInt32, modifiers: UInt32, id: UInt32, handler: (() -> Void)? = nil) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.id = id
        self.handler = handler
    }
    
    static func keyCodeFromString(_ key: String) -> UInt32? {
        switch key.lowercased() {
        case "a": return UInt32(kVK_ANSI_A)
        case "b": return UInt32(kVK_ANSI_B)
        case "c": return UInt32(kVK_ANSI_C)
        case "d": return UInt32(kVK_ANSI_D)
        case "e": return UInt32(kVK_ANSI_E)
        case "f": return UInt32(kVK_ANSI_F)
        case "g": return UInt32(kVK_ANSI_G)
        case "h": return UInt32(kVK_ANSI_H)
        case "i": return UInt32(kVK_ANSI_I)
        case "j": return UInt32(kVK_ANSI_J)
        case "k": return UInt32(kVK_ANSI_K)
        case "l": return UInt32(kVK_ANSI_L)
        case "m": return UInt32(kVK_ANSI_M)
        case "n": return UInt32(kVK_ANSI_N)
        case "o": return UInt32(kVK_ANSI_O)
        case "p": return UInt32(kVK_ANSI_P)
        case "q": return UInt32(kVK_ANSI_Q)
        case "r": return UInt32(kVK_ANSI_R)
        case "s": return UInt32(kVK_ANSI_S)
        case "t": return UInt32(kVK_ANSI_T)
        case "u": return UInt32(kVK_ANSI_U)
        case "v": return UInt32(kVK_ANSI_V)
        case "w": return UInt32(kVK_ANSI_W)
        case "x": return UInt32(kVK_ANSI_X)
        case "y": return UInt32(kVK_ANSI_Y)
        case "z": return UInt32(kVK_ANSI_Z)
        case "0": return UInt32(kVK_ANSI_0)
        case "1": return UInt32(kVK_ANSI_1)
        case "2": return UInt32(kVK_ANSI_2)
        case "3": return UInt32(kVK_ANSI_3)
        case "4": return UInt32(kVK_ANSI_4)
        case "5": return UInt32(kVK_ANSI_5)
        case "6": return UInt32(kVK_ANSI_6)
        case "7": return UInt32(kVK_ANSI_7)
        case "8": return UInt32(kVK_ANSI_8)
        case "9": return UInt32(kVK_ANSI_9)
        case "space": return UInt32(kVK_Space)
        case "return": return UInt32(kVK_Return)
        case "tab": return UInt32(kVK_Tab)
        case "delete": return UInt32(kVK_Delete)
        case "escape": return UInt32(kVK_Escape)
        case "f1": return UInt32(kVK_F1)
        case "f2": return UInt32(kVK_F2)
        case "f3": return UInt32(kVK_F3)
        case "f4": return UInt32(kVK_F4)
        case "f5": return UInt32(kVK_F5)
        case "f6": return UInt32(kVK_F6)
        case "f7": return UInt32(kVK_F7)
        case "f8": return UInt32(kVK_F8)
        case "f9": return UInt32(kVK_F9)
        case "f10": return UInt32(kVK_F10)
        case "f11": return UInt32(kVK_F11)
        case "f12": return UInt32(kVK_F12)
        default: return nil
        }
    }
    
    static func modifiersFromStrings(_ modifiers: [String]) -> UInt32 {
        var result: UInt32 = 0
        
        for modifier in modifiers {
            switch modifier.lowercased() {
            case "cmd", "command":
                result |= UInt32(cmdKey)
            case "shift":
                result |= UInt32(shiftKey)
            case "option", "alt":
                result |= UInt32(optionKey)
            case "control", "ctrl":
                result |= UInt32(controlKey)
            default:
                break
            }
        }
        
        return result
    }
    
    func modifierString() -> String {
        var parts: [String] = []
        
        if modifiers & UInt32(cmdKey) != 0 {
            parts.append("⌘")
        }
        if modifiers & UInt32(shiftKey) != 0 {
            parts.append("⇧")
        }
        if modifiers & UInt32(optionKey) != 0 {
            parts.append("⌥")
        }
        if modifiers & UInt32(controlKey) != 0 {
            parts.append("⌃")
        }
        
        return parts.joined()
    }
}

class CarbonEventManager {
    private var eventHotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var registeredHotkeys: [UInt32: Hotkey] = [:]
    private static var sharedInstance: CarbonEventManager?
    
    init() {
        CarbonEventManager.sharedInstance = self
        setupEventHandler()
    }
    
    deinit {
        unregisterAllHotkeys()
        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
        }
    }
    
    private func setupEventHandler() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        
        let handler: EventHandlerUPP = { (nextHandler, eventRef, userData) -> OSStatus in
            guard let eventRef = eventRef else { return OSStatus(eventNotHandledErr) }
            
            var hotKeyID = EventHotKeyID()
            let error = GetEventParameter(
                eventRef,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            
            if error == noErr {
                CarbonEventManager.sharedInstance?.handleHotKeyEvent(id: hotKeyID.id)
                return noErr
            }
            
            return OSStatus(eventNotHandledErr)
        }
        
        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )
        
        Logger.shared.log("Carbon event handler installed", level: .debug)
    }
    
    func registerHotkey(_ hotkey: Hotkey) -> Bool {
        if registeredHotkeys[hotkey.id] != nil {
            Logger.shared.log("Hotkey with ID \(hotkey.id) already registered", level: .warning)
            return false
        }
        
        let hotKeyID = EventHotKeyID(signature: OSType(0x4C474C53), id: hotkey.id)
        var hotKeyRef: EventHotKeyRef?
        
        let error = RegisterEventHotKey(
            hotkey.keyCode,
            hotkey.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        
        if error == noErr {
            registeredHotkeys[hotkey.id] = hotkey
            Logger.shared.log("Hotkey registered: \(hotkey.modifierString())\(String(describing: hotkey.keyCode))", level: .info)
            return true
        } else {
            Logger.shared.log("Failed to register hotkey: \(error)", level: .error)
            return false
        }
    }
    
    func unregisterHotkey(id: UInt32) {
        if registeredHotkeys[id] != nil {
            registeredHotkeys.removeValue(forKey: id)
            Logger.shared.log("Hotkey unregistered: ID \(id)", level: .info)
        }
    }
    
    func unregisterAllHotkeys() {
        registeredHotkeys.removeAll()
        Logger.shared.log("All hotkeys unregistered", level: .info)
    }
    
    private func handleHotKeyEvent(id: UInt32) {
        if let hotkey = registeredHotkeys[id] {
            Logger.shared.log("Hotkey triggered: ID \(id)", level: .debug)
            DispatchQueue.main.async {
                hotkey.handler?()
            }
        }
    }
    
    func isHotkeyAvailable(keyCode: UInt32, modifiers: UInt32) -> Bool {
        for (_, hotkey) in registeredHotkeys {
            if hotkey.keyCode == keyCode && hotkey.modifiers == modifiers {
                return false
            }
        }
        return true
    }
}