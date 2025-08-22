import Cocoa
import SwiftUI

final class WindowManager {
    static let shared = WindowManager()
    
    private let queue = DispatchQueue(label: "com.liquidglass.windowmanager", attributes: .concurrent)
    private var _floatingWindow: FloatingWindow?
    private var _preferencesWindow: NSWindow?
    private var _regionSelectorWindow: NSWindow?
    
    private var floatingWindow: FloatingWindow? {
        get {
            queue.sync { _floatingWindow }
        }
        set {
            queue.async(flags: .barrier) { [weak self] in
                self?._floatingWindow = newValue
            }
        }
    }
    
    private var preferencesWindow: NSWindow? {
        get {
            queue.sync { _preferencesWindow }
        }
        set {
            queue.async(flags: .barrier) { [weak self] in
                self?._preferencesWindow = newValue
            }
        }
    }
    
    private var regionSelectorWindow: NSWindow? {
        get {
            queue.sync { _regionSelectorWindow }
        }
        set {
            queue.async(flags: .barrier) { [weak self] in
                self?._regionSelectorWindow = newValue
            }
        }
    }
    
    private init() {
        Logger.shared.log("WindowManager initialized", level: .debug)
        setupNotificationObservers()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationWillTerminate),
            name: NSApplication.willTerminateNotification,
            object: nil
        )
    }
    
    @objc private func applicationWillTerminate() {
        closeAllWindows()
    }
    
    // MARK: - Floating Window Management
    
    func showFloatingWindow(with content: AnyView? = nil, animated: Bool = true) {
        DispatchQueue.main.async { [weak self] in
            self?.ensureFloatingWindowExists()
            
            if let content = content {
                self?.floatingWindow?.updateContentSwiftUI(content)
            }
            
            self?.floatingWindow?.showNearCursor(animated: animated)
            Logger.shared.log("Floating window shown", level: .debug)
        }
    }
    
    func hideFloatingWindow(animated: Bool = true) {
        DispatchQueue.main.async { [weak self] in
            self?.floatingWindow?.hideWindow(animated: animated)
            Logger.shared.log("Floating window hidden", level: .debug)
        }
    }
    
    func toggleFloatingWindow() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if let window = self.floatingWindow, window.isVisible && window.alphaValue > 0 {
                self.hideFloatingWindow()
            } else {
                self.showFloatingWindow()
            }
        }
    }
    
    func updateFloatingWindowContent(_ content: AnyView) {
        DispatchQueue.main.async { [weak self] in
            self?.ensureFloatingWindowExists()
            self?.floatingWindow?.updateContentSwiftUI(content)
            Logger.shared.log("Floating window content updated", level: .debug)
        }
    }
    
    private func ensureFloatingWindowExists() {
        if floatingWindow == nil {
            let window = FloatingWindow()
            let defaultContent = AnyView(AnimatedGlassView())
            window.updateContentSwiftUI(defaultContent)
            floatingWindow = window
            Logger.shared.log("New floating window created", level: .debug)
        }
    }
    
    // MARK: - Preferences Window Management
    
    func showPreferencesWindow() {
        DispatchQueue.main.async { [weak self] in
            if self?.preferencesWindow == nil {
                self?.createPreferencesWindow()
            }
            
            self?.preferencesWindow?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            Logger.shared.log("Preferences window shown", level: .debug)
        }
    }
    
    private func createPreferencesWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 450),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        
        window.title = "LiquidGlass Preferences"
        window.center()
        window.contentView = NSHostingView(rootView: PreferencesView())
        preferencesWindow = window
    }
    
    // MARK: - Region Selector Window Management
    
    func showRegionSelector(completion: @escaping (NSRect?) -> Void) {
        DispatchQueue.main.async { [weak self] in
            self?.closeRegionSelector()
            
            // This will be implemented when RegionSelector is created
            Logger.shared.log("Region selector requested (not yet implemented)", level: .warning)
            completion(nil)
        }
    }
    
    func closeRegionSelector() {
        DispatchQueue.main.async { [weak self] in
            self?.regionSelectorWindow?.close()
            self?.regionSelectorWindow = nil
        }
    }
    
    // MARK: - Utility Methods
    
    func closeAllWindows() {
        DispatchQueue.main.async { [weak self] in
            self?.floatingWindow?.close()
            self?.preferencesWindow?.close()
            self?.regionSelectorWindow?.close()
            
            self?.floatingWindow = nil
            self?.preferencesWindow = nil
            self?.regionSelectorWindow = nil
            
            Logger.shared.log("All windows closed", level: .info)
        }
    }
    
    func isAnyWindowVisible() -> Bool {
        return queue.sync {
            let floatingVisible = _floatingWindow?.isVisible ?? false
            let preferencesVisible = _preferencesWindow?.isVisible ?? false
            let selectorVisible = _regionSelectorWindow?.isVisible ?? false
            
            return floatingVisible || preferencesVisible || selectorVisible
        }
    }
    
    // MARK: - Window State
    
    var hasFloatingWindow: Bool {
        return floatingWindow != nil
    }
    
    var isFloatingWindowVisible: Bool {
        return floatingWindow?.isVisible ?? false
    }
    
    // MARK: - Content Updates for CaptureCoordinator
    
    func showLoading(message: String = "Processing...") {
        let loadingView = AnyView(
            VStack(spacing: 16) {
                LoadingSpinner()
                    .frame(width: 40, height: 40)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .padding()
        )
        
        showFloatingWindow(with: loadingView)
    }
    
    func updateContent(_ text: String) {
        let contentView = AnyView(
            ScrollView {
                Text(text)
                    .font(.system(size: 14))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 400)
        )
        
        updateFloatingWindowContent(contentView)
    }
    
    func showResult(_ result: CaptureCoordinator.AnalysisResult) {
        let resultView = AnyView(
            ResultView(result: result)
        )
        
        showFloatingWindow(with: resultView)
        floatingWindow?.resetDismissTimer()
    }
    
    // MARK: - Error Handling
    
    func showError(_ error: Error, in window: NSWindow? = nil) {
        DispatchQueue.main.async { [weak self] in
            let alert = NSAlert()
            alert.messageText = "Error"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            
            if let window = window ?? self?.floatingWindow {
                alert.beginSheetModal(for: window)
            } else {
                alert.runModal()
            }
            
            Logger.shared.logError(error, context: "WindowManager.showError")
        }
    }
    
    func showError(_ error: AppError) {
        let errorView = AnyView(
            VStack(spacing: 16) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.red)
                
                Text("Error")
                    .font(.headline)
                
                Text(error.localizedDescription)
                    .font(.system(size: 14))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                
                if let suggestion = error.recoverySuggestion {
                    Text(suggestion)
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                        .multilineTextAlignment(.center)
                }
                
                HStack(spacing: 12) {
                    if error.shouldRetry {
                        Button("Retry") {
                            self.handleRetry(for: error)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    
                    Button("Dismiss") {
                        self.hideFloatingWindow()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
            .frame(width: 300)
        )
        
        showFloatingWindow(with: errorView)
    }
    
    private func handleRetry(for error: AppError) {
        hideFloatingWindow()
        
        switch error {
        case .apiTimeout, .apiNetworkError, .apiServerError:
            Task { @MainActor in
                CaptureCoordinator.shared.startCaptureFlow()
            }
        default:
            break
        }
    }
}