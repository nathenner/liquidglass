import Foundation

enum Constants {
    // MARK: - App Info
    static let appVersion = "1.0.0"
    static let buildNumber = "100"
    static let appName = "LiquidGlass"
    static let bundleIdentifier = "com.liquidglass.app"
    
    enum API {
        #if DEBUG
        static let openAIBaseURL = "https://api.openai.com/v1"
        static let enableVerboseLogging = true
        #else
        static let openAIBaseURL = "https://api.openai.com/v1"
        static let enableVerboseLogging = false
        #endif
        
        static let visionEndpoint = "/chat/completions"
        static let model = "gpt-4-vision-preview"
        static let maxTokens = 4096
        static let temperature = 0.7
        static let keychainServiceName = "com.liquidglass.app"
        static let keychainAPIKeyAccount = "OpenAIAPIKey"
        static let defaultTimeout: TimeInterval = 30.0
        static let retryAttempts = 3
        static let retryDelay: TimeInterval = 1.0
    }
    
    enum UI {
        static let windowOpacity = 0.95
        static let windowCornerRadius: CGFloat = 12.0
        static let animationDuration = 0.25
        static let floatingWindowWidth: CGFloat = 400
        static let floatingWindowHeight: CGFloat = 300
        static let windowOffsetFromCursor: CGFloat = 20
        static let glassEffectMaterial = "NSVisualEffectMaterialHUDWindow"
    }
    
    enum Hotkey {
        static let defaultCaptureKey = "x"
        static let defaultModifiers = ["cmd", "shift"]
        static let carbonEventHotKeyID: UInt32 = 1
    }
    
    enum Screenshot {
        static let imageCompressionQuality: CGFloat = 0.8
        static let maxImageDimension: CGFloat = 2048
        static let regionSelectorBorderWidth: CGFloat = 2.0
        static let regionSelectorBorderColor = "systemBlue"
        static let crosshairSize: CGFloat = 40.0
    }
    
    enum Storage {
        static let userDefaultsSuiteName = "com.liquidglass.app.preferences"
        static let historyMaxItems = 50
        static let cacheDirectory = "LiquidGlassCache"
    }
    
    enum Analytics {
        static let isEnabled = false
        static let sessionTimeout: TimeInterval = 1800
    }
    
    enum Debug {
        #if DEBUG
        static let isDebugMode = true
        static let mockAPIResponses = false
        static let verboseLogging = true
        static let enableDebugMenu = true
        #else
        static let isDebugMode = false
        static let mockAPIResponses = false
        static let verboseLogging = false
        static let enableDebugMenu = false
        #endif
    }
}