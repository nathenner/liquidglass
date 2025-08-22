import SwiftUI

struct OnboardingView: View {
    @State private var currentPage = 0
    @Binding var isPresented: Bool
    
    let totalPages = 4
    
    var body: some View {
        VStack(spacing: 0) {
            // Content
            TabView(selection: $currentPage) {
                WelcomePage()
                    .tag(0)
                
                HowItWorksPage()
                    .tag(1)
                
                PermissionsPage()
                    .tag(2)
                
                GetStartedPage()
                    .tag(3)
            }
            .tabViewStyle(.automatic)
            .frame(height: 400)
            
            // Navigation
            HStack {
                if currentPage > 0 {
                    Button("Previous") {
                        withAnimation {
                            currentPage -= 1
                        }
                    }
                    .buttonStyle(.bordered)
                }
                
                Spacer()
                
                // Page indicators
                HStack(spacing: 8) {
                    ForEach(0..<totalPages, id: \.self) { page in
                        Circle()
                            .fill(page == currentPage ? Color.accentColor : Color.gray.opacity(0.3))
                            .frame(width: 8, height: 8)
                    }
                }
                
                Spacer()
                
                if currentPage < totalPages - 1 {
                    Button("Next") {
                        withAnimation {
                            currentPage += 1
                        }
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Get Started") {
                        completeOnboarding()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        }
        .frame(width: 600, height: 500)
    }
    
    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "onboarding_completed")
        isPresented = false
        
        // Check for privacy consent
        if !PrivacyConsentWindow.isConsentGiven() {
            PrivacyConsentWindow.show {
                checkAPIKey()
            }
        } else {
            checkAPIKey()
        }
    }
    
    private func checkAPIKey() {
        if !KeychainManager.shared.hasStoredAPIKey() {
            WindowManager.shared.showPreferencesWindow()
        }
    }
}

struct WelcomePage: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 72))
                .foregroundColor(.blue)
            
            Text("Welcome to LiquidGlass")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("AI-powered screenshot analysis at your fingertips")
                .font(.title3)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 12) {
                Label("Instant screenshot capture", systemImage: "camera.fill")
                Label("AI-powered analysis", systemImage: "brain")
                Label("Secure and private", systemImage: "lock.shield.fill")
                Label("Global hotkey access", systemImage: "command")
            }
            .font(.system(size: 14))
            .padding(.top, 20)
        }
        .padding()
    }
}

struct HowItWorksPage: View {
    var body: some View {
        VStack(spacing: 30) {
            Text("How It Works")
                .font(.title)
                .fontWeight(.semibold)
            
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top, spacing: 16) {
                    Text("1")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                        .frame(width: 30)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Press ⌘⇧X")
                            .font(.headline)
                        Text("Activate LiquidGlass with the global hotkey")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(alignment: .top, spacing: 16) {
                    Text("2")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                        .frame(width: 30)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Select Area")
                            .font(.headline)
                        Text("Click and drag to capture any part of your screen")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(alignment: .top, spacing: 16) {
                    Text("3")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                        .frame(width: 30)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Get Results")
                            .font(.headline)
                        Text("AI analyzes your screenshot and provides insights")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 40)
        }
        .padding()
    }
}

struct PermissionsPage: View {
    @State private var hasScreenRecordingPermission = false
    @State private var hasAccessibilityPermission = false
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Required Permissions")
                .font(.title)
                .fontWeight(.semibold)
            
            VStack(spacing: 20) {
                PermissionRow(
                    title: "Screen Recording",
                    description: "Required to capture screenshots",
                    isGranted: hasScreenRecordingPermission,
                    action: {
                        requestScreenRecordingPermission()
                    }
                )
                
                PermissionRow(
                    title: "Accessibility (Optional)",
                    description: "Enhances screenshot selection experience",
                    isGranted: hasAccessibilityPermission,
                    action: {
                        requestAccessibilityPermission()
                    }
                )
            }
            .padding(.horizontal, 40)
        }
        .padding()
        .onAppear {
            checkPermissions()
        }
    }
    
    private func checkPermissions() {
        // Screen recording permission check would go here
        hasScreenRecordingPermission = true // Placeholder
        
        // Accessibility permission check
        hasAccessibilityPermission = AXIsProcessTrusted()
    }
    
    private func requestScreenRecordingPermission() {
        // Open System Preferences to Screen Recording
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
    
    private func requestAccessibilityPermission() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options)
    }
}

struct PermissionRow: View {
    let title: String
    let description: String
    let isGranted: Bool
    let action: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.headline)
                    if isGranted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if !isGranted {
                Button("Grant") {
                    action()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct GetStartedPage: View {
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundColor(.green)
            
            Text("You're All Set!")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("LiquidGlass is ready to use")
                .font(.title3)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "command")
                        .foregroundColor(.blue)
                    Text("Press ⌘⇧X to start capturing")
                        .font(.system(size: 14))
                }
                
                HStack {
                    Image(systemName: "menubar.arrow.up.rectangle")
                        .foregroundColor(.blue)
                    Text("Access settings from the menu bar")
                        .font(.system(size: 14))
                }
            }
            .padding(.top, 20)
        }
        .padding()
    }
}

struct OnboardingWindow {
    static func showIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: "onboarding_completed") else { return }
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        window.title = "Welcome to LiquidGlass"
        window.center()
        
        let contentView = OnboardingView(isPresented: .constant(true))
        window.contentView = NSHostingView(rootView: contentView)
        window.level = .modalPanel
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}