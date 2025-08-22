import Foundation
import SwiftUI

final class PreferencesManager {
    static let shared = PreferencesManager()
    
    private let userDefaults = UserDefaults.standard
    
    private init() {
        registerDefaults()
    }
    
    // MARK: - Default Values
    
    private func registerDefaults() {
        let defaults: [String: Any] = [
            // General
            "launch_at_login": false,
            "show_in_dock": false,
            "play_sounds": true,
            "show_notifications": true,
            "auto_copy_results": false,
            "save_history": true,
            "history_retention_days": 7,
            
            // Appearance
            "window_opacity": 0.95,
            "window_style": "glass",
            "animation_speed": "normal",
            "reduce_transparency": false,
            "reduce_motion": false,
            
            // Privacy
            "delete_screenshots_immediately": true,
            "anonymize_logs": true,
            "share_analytics": false,
            
            // API
            "openai_model": "gpt-4-vision-preview",
            "max_tokens": 4096,
            "temperature": 0.7,
            "api_timeout": 30,
            
            // Debug
            "enable_debug_logging": false,
            
            // Onboarding
            "onboarding_completed": false,
            "privacy_consent_accepted": false
        ]
        
        userDefaults.register(defaults: defaults)
    }
    
    // MARK: - Computed Properties
    
    var launchAtLogin: Bool {
        get { userDefaults.bool(forKey: "launch_at_login") }
        set { 
            userDefaults.set(newValue, forKey: "launch_at_login")
            updateLaunchAtLogin(newValue)
        }
    }
    
    var showInDock: Bool {
        get { userDefaults.bool(forKey: "show_in_dock") }
        set { 
            userDefaults.set(newValue, forKey: "show_in_dock")
            NSApp.setActivationPolicy(newValue ? .regular : .accessory)
        }
    }
    
    var playSounds: Bool {
        get { userDefaults.bool(forKey: "play_sounds") }
        set { userDefaults.set(newValue, forKey: "play_sounds") }
    }
    
    var showNotifications: Bool {
        get { userDefaults.bool(forKey: "show_notifications") }
        set { userDefaults.set(newValue, forKey: "show_notifications") }
    }
    
    var autoCopyResults: Bool {
        get { userDefaults.bool(forKey: "auto_copy_results") }
        set { userDefaults.set(newValue, forKey: "auto_copy_results") }
    }
    
    var saveHistory: Bool {
        get { userDefaults.bool(forKey: "save_history") }
        set { userDefaults.set(newValue, forKey: "save_history") }
    }
    
    var historyRetentionDays: Int {
        get { userDefaults.integer(forKey: "history_retention_days") }
        set { userDefaults.set(newValue, forKey: "history_retention_days") }
    }
    
    var windowOpacity: Double {
        get { userDefaults.double(forKey: "window_opacity") }
        set { userDefaults.set(newValue, forKey: "window_opacity") }
    }
    
    var windowStyle: String {
        get { userDefaults.string(forKey: "window_style") ?? "glass" }
        set { userDefaults.set(newValue, forKey: "window_style") }
    }
    
    var animationSpeed: String {
        get { userDefaults.string(forKey: "animation_speed") ?? "normal" }
        set { userDefaults.set(newValue, forKey: "animation_speed") }
    }
    
    var animationDuration: TimeInterval {
        switch animationSpeed {
        case "slow": return 0.5
        case "fast": return 0.15
        default: return 0.25
        }
    }
    
    var reduceTransparency: Bool {
        get { userDefaults.bool(forKey: "reduce_transparency") }
        set { userDefaults.set(newValue, forKey: "reduce_transparency") }
    }
    
    var reduceMotion: Bool {
        get { userDefaults.bool(forKey: "reduce_motion") }
        set { userDefaults.set(newValue, forKey: "reduce_motion") }
    }
    
    var deleteScreenshotsImmediately: Bool {
        get { userDefaults.bool(forKey: "delete_screenshots_immediately") }
        set { userDefaults.set(newValue, forKey: "delete_screenshots_immediately") }
    }
    
    var anonymizeLogs: Bool {
        get { userDefaults.bool(forKey: "anonymize_logs") }
        set { userDefaults.set(newValue, forKey: "anonymize_logs") }
    }
    
    var shareAnalytics: Bool {
        get { userDefaults.bool(forKey: "share_analytics") }
        set { userDefaults.set(newValue, forKey: "share_analytics") }
    }
    
    var openAIModel: String {
        get { userDefaults.string(forKey: "openai_model") ?? "gpt-4-vision-preview" }
        set { userDefaults.set(newValue, forKey: "openai_model") }
    }
    
    var maxTokens: Int {
        get { userDefaults.integer(forKey: "max_tokens") }
        set { userDefaults.set(newValue, forKey: "max_tokens") }
    }
    
    var temperature: Double {
        get { userDefaults.double(forKey: "temperature") }
        set { userDefaults.set(newValue, forKey: "temperature") }
    }
    
    var apiTimeout: TimeInterval {
        get { TimeInterval(userDefaults.integer(forKey: "api_timeout")) }
        set { userDefaults.set(Int(newValue), forKey: "api_timeout") }
    }
    
    var enableDebugLogging: Bool {
        get { userDefaults.bool(forKey: "enable_debug_logging") }
        set { userDefaults.set(newValue, forKey: "enable_debug_logging") }
    }
    
    var onboardingCompleted: Bool {
        get { userDefaults.bool(forKey: "onboarding_completed") }
        set { userDefaults.set(newValue, forKey: "onboarding_completed") }
    }
    
    var privacyConsentAccepted: Bool {
        get { userDefaults.bool(forKey: "privacy_consent_accepted") }
        set { userDefaults.set(newValue, forKey: "privacy_consent_accepted") }
    }
    
    // MARK: - Methods
    
    func resetAllSettings() {
        if let bundleID = Bundle.main.bundleIdentifier {
            userDefaults.removePersistentDomain(forName: bundleID)
            userDefaults.synchronize()
            registerDefaults()
            Logger.shared.log("All settings reset to defaults", level: .info)
        }
    }
    
    func exportSettings() -> Data? {
        let settings = userDefaults.dictionaryRepresentation().filter { key, _ in
            !key.hasPrefix("NS") && !key.hasPrefix("Apple")
        }
        
        do {
            let data = try JSONSerialization.data(withJSONObject: settings, options: .prettyPrinted)
            Logger.shared.log("Settings exported successfully", level: .info)
            return data
        } catch {
            Logger.shared.log("Failed to export settings: \(error)", level: .error)
            return nil
        }
    }
    
    func importSettings(from data: Data) -> Bool {
        do {
            if let settings = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                for (key, value) in settings {
                    userDefaults.set(value, forKey: key)
                }
                userDefaults.synchronize()
                Logger.shared.log("Settings imported successfully", level: .info)
                return true
            }
        } catch {
            Logger.shared.log("Failed to import settings: \(error)", level: .error)
        }
        return false
    }
    
    private func updateLaunchAtLogin(_ enabled: Bool) {
        // Implementation for launch at login using SMAppService or LoginItems
        Logger.shared.log("Launch at login updated: \(enabled)", level: .info)
    }
    
    // MARK: - Hotkey Settings
    
    func saveHotkey(key: String, modifiers: [String]) {
        userDefaults.set(key, forKey: "hotkey_capture_key")
        userDefaults.set(modifiers, forKey: "hotkey_capture_modifiers")
    }
    
    func getHotkey() -> (key: String, modifiers: [String]) {
        let key = userDefaults.string(forKey: "hotkey_capture_key") ?? Constants.Hotkey.defaultCaptureKey
        let modifiers = userDefaults.stringArray(forKey: "hotkey_capture_modifiers") ?? Constants.Hotkey.defaultModifiers
        return (key, modifiers)
    }
}

// MARK: - Property Wrapper for Type-Safe UserDefaults

@propertyWrapper
struct UserDefault<T> {
    let key: String
    let defaultValue: T
    let userDefaults: UserDefaults
    
    init(key: String, defaultValue: T, userDefaults: UserDefaults = .standard) {
        self.key = key
        self.defaultValue = defaultValue
        self.userDefaults = userDefaults
    }
    
    var wrappedValue: T {
        get { userDefaults.object(forKey: key) as? T ?? defaultValue }
        set { userDefaults.set(newValue, forKey: key) }
    }
}