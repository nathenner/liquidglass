import Foundation
import ScreenCaptureKit
import AppKit

@available(macOS 13.0, *)
@MainActor
public class PermissionsManager: ObservableObject {
    @Published public var hasScreenRecordingPermission = false
    @Published public var isCheckingPermission = false
    
    public static let shared = PermissionsManager()
    
    private init() {
        Task {
            await checkScreenRecordingPermission()
        }
    }
    
    public func checkScreenRecordingPermission() async {
        isCheckingPermission = true
        
        do {
            _ = try await SCShareableContent.current
            hasScreenRecordingPermission = true
        } catch {
            hasScreenRecordingPermission = false
        }
        
        isCheckingPermission = false
    }
    
    public func requestScreenRecordingPermission() async -> Bool {
        if hasScreenRecordingPermission {
            return true
        }
        
        do {
            _ = try await SCShareableContent.current
            hasScreenRecordingPermission = true
            return true
        } catch {
            await openSystemPreferences()
            
            for _ in 0..<30 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                
                do {
                    _ = try await SCShareableContent.current
                    hasScreenRecordingPermission = true
                    return true
                } catch {
                    continue
                }
            }
            
            return false
        }
    }
    
    private func openSystemPreferences() async {
        let preferencesURL: URL
        
        if #available(macOS 14.0, *) {
            preferencesURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!
        } else {
            preferencesURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenRecording")!
        }
        
        NSWorkspace.shared.open(preferencesURL)
    }
    
    public func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "Screen Recording Permission Required"
        alert.informativeText = "LiquidGlass needs screen recording permission to capture screenshots. Please grant permission in System Settings."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Cancel")
        
        let response = alert.runModal()
        
        if response == .alertFirstButtonReturn {
            Task {
                await openSystemPreferences()
            }
        }
    }
}