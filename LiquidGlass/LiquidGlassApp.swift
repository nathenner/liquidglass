import SwiftUI
import AppKit

@main
struct LiquidGlassApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        Logger.shared.log("LiquidGlass starting up", level: .info)
        
        NSApp.setActivationPolicy(PreferencesManager.shared.showInDock ? .regular : .accessory)
        
        statusBarController = StatusBarController()
        
        setupInitialConfiguration()
        setupHotkeys()
        
        _ = WindowManager.shared
        
        // Show onboarding if needed
        if !PreferencesManager.shared.onboardingCompleted {
            OnboardingWindow.showIfNeeded()
        } else if !PreferencesManager.shared.privacyConsentAccepted {
            PrivacyConsentWindow.show {
                self.checkAPIKey()
            }
        } else {
            checkAPIKey()
        }
    }
    
    private func checkAPIKey() {
        if !KeychainManager.shared.hasStoredAPIKey() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                WindowManager.shared.showPreferencesWindow()
            }
        }
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        Logger.shared.log("LiquidGlass shutting down", level: .info)
        HotkeyManager.shared.unregisterCaptureHotkey()
        WindowManager.shared.closeAllWindows()
    }
    
    private func setupInitialConfiguration() {
        if !KeychainManager.shared.hasStoredAPIKey() {
            Logger.shared.log("No API key found in keychain", level: .warning)
        }
        
        Logger.shared.log("Initial configuration complete", level: .info)
    }
    
    private func setupHotkeys() {
        _ = HotkeyManager.shared
        Logger.shared.log("Hotkey system initialized with \(HotkeyManager.shared.getCurrentHotkeyDescription())", level: .info)
    }
}

class StatusBarController {
    private var statusItem: NSStatusItem
    
    init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: "LiquidGlass")
            button.action = #selector(statusBarButtonClicked)
            button.target = self
        }
        
        setupMenu()
    }
    
    private func setupMenu() {
        let menu = NSMenu()
        
        menu.addItem(NSMenuItem(title: "Capture Screenshot", action: #selector(captureScreenshot), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Preferences...", action: #selector(openPreferences), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        
        statusItem.menu = menu
    }
    
    @objc private func statusBarButtonClicked() {
        Logger.shared.log("Status bar clicked", level: .debug)
    }
    
    @objc private func captureScreenshot() {
        Logger.shared.log("Screenshot capture initiated from menu", level: .info)
        Task { @MainActor in
            CaptureCoordinator.shared.startCaptureFlow { result in
                switch result {
                case .success:
                    Logger.shared.log("Capture completed successfully", level: .info)
                case .failure(let error):
                    Logger.shared.log("Capture failed: \(error)", level: .error)
                }
            }
        }
    }
    
    @objc private func openPreferences() {
        Logger.shared.log("Opening preferences", level: .info)
        WindowManager.shared.showPreferencesWindow()
    }
}