import SwiftUI

struct PreferencesView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralPreferencesView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }
                .tag(0)
            
            APIKeyConfigurationView()
                .tabItem {
                    Label("API", systemImage: "key")
                }
                .tag(1)
            
            HotkeyPreferencesView()
                .tabItem {
                    Label("Hotkeys", systemImage: "command")
                }
                .tag(2)
            
            AppearancePreferencesView()
                .tabItem {
                    Label("Appearance", systemImage: "paintbrush")
                }
                .tag(3)
            
            PrivacyPreferencesView()
                .tabItem {
                    Label("Privacy", systemImage: "lock")
                }
                .tag(4)
            
            AdvancedPreferencesView()
                .tabItem {
                    Label("Advanced", systemImage: "wrench.and.screwdriver")
                }
                .tag(5)
        }
        .frame(width: 600, height: 450)
    }
}

struct GeneralPreferencesView: View {
    @AppStorage("launch_at_login") private var launchAtLogin = false
    @AppStorage("show_in_dock") private var showInDock = false
    @AppStorage("play_sounds") private var playSounds = true
    @AppStorage("show_notifications") private var showNotifications = true
    @AppStorage("auto_copy_results") private var autoCopyResults = false
    @AppStorage("save_history") private var saveHistory = true
    @AppStorage("history_retention_days") private var historyRetentionDays = 7
    
    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { value in
                        updateLaunchAtLogin(value)
                    }
                
                Toggle("Show in Dock", isOn: $showInDock)
                    .onChange(of: showInDock) { value in
                        updateDockVisibility(value)
                    }
            } header: {
                Text("Startup")
            }
            
            Section {
                Toggle("Play Sounds", isOn: $playSounds)
                Toggle("Show Notifications", isOn: $showNotifications)
                Toggle("Auto-copy Results to Clipboard", isOn: $autoCopyResults)
            } header: {
                Text("Behavior")
            }
            
            Section {
                Toggle("Save Result History", isOn: $saveHistory)
                
                if saveHistory {
                    Stepper("Keep history for \(historyRetentionDays) days", 
                           value: $historyRetentionDays, 
                           in: 1...30)
                }
            } header: {
                Text("History")
            }
            
            Section {
                Button("Reset All Settings") {
                    resetAllSettings()
                }
                .foregroundColor(.red)
            }
        }
        .padding()
    }
    
    private func updateLaunchAtLogin(_ enabled: Bool) {
        // Implementation for launch at login
        Logger.shared.log("Launch at login: \(enabled)", level: .info)
    }
    
    private func updateDockVisibility(_ visible: Bool) {
        NSApp.setActivationPolicy(visible ? .regular : .accessory)
    }
    
    private func resetAllSettings() {
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
    }
}

struct HotkeyPreferencesView: View {
    @State private var captureHotkey = "X"
    @State private var captureModifiers = ["cmd", "shift"]
    @State private var isRecording = false
    @State private var conflictMessage: String?
    
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Screenshot Capture")
                        .font(.headline)
                    
                    HStack {
                        Text("Current:")
                        Text(formatHotkey())
                            .font(.system(.body, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(4)
                        
                        Spacer()
                        
                        Button(isRecording ? "Recording..." : "Change") {
                            toggleRecording()
                        }
                        .buttonStyle(.bordered)
                    }
                    
                    if let conflict = conflictMessage {
                        Label(conflict, systemImage: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                .padding(.vertical, 8)
            } header: {
                Text("Global Hotkeys")
            }
            
            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Screen Capture")
                            .font(.system(size: 13))
                        Text("Capture a screenshot region")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(formatHotkey())
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
                
                HStack {
                    VStack(alignment: .leading) {
                        Text("Toggle Window")
                            .font(.system(size: 13))
                        Text("Show/hide floating window")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text("⌘⇧X")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            } header: {
                Text("All Keyboard Shortcuts")
            }
        }
        .padding()
    }
    
    private func formatHotkey() -> String {
        let symbols = captureModifiers.compactMap { mod -> String? in
            switch mod {
            case "cmd": return "⌘"
            case "shift": return "⇧"
            case "option": return "⌥"
            case "control": return "⌃"
            default: return nil
            }
        }.joined()
        
        return symbols + captureHotkey.uppercased()
    }
    
    private func toggleRecording() {
        isRecording.toggle()
        // Hotkey recording implementation
    }
}

struct AppearancePreferencesView: View {
    @AppStorage("window_opacity") private var windowOpacity = 0.95
    @AppStorage("window_style") private var windowStyle = "glass"
    @AppStorage("animation_speed") private var animationSpeed = "normal"
    @AppStorage("reduce_transparency") private var reduceTransparency = false
    @AppStorage("reduce_motion") private var reduceMotion = false
    
    var body: some View {
        Form {
            Section {
                Slider(value: $windowOpacity, in: 0.5...1.0) {
                    Text("Window Opacity: \(Int(windowOpacity * 100))%")
                }
                
                Picker("Window Style", selection: $windowStyle) {
                    Text("Glass Effect").tag("glass")
                    Text("Solid").tag("solid")
                    Text("Minimal").tag("minimal")
                }
                
                Picker("Animation Speed", selection: $animationSpeed) {
                    Text("Slow").tag("slow")
                    Text("Normal").tag("normal")
                    Text("Fast").tag("fast")
                }
            } header: {
                Text("Window Appearance")
            }
            
            Section {
                Toggle("Reduce Transparency", isOn: $reduceTransparency)
                Toggle("Reduce Motion", isOn: $reduceMotion)
            } header: {
                Text("Accessibility")
            }
        }
        .padding()
    }
}

struct PrivacyPreferencesView: View {
    @AppStorage("delete_screenshots_immediately") private var deleteImmediately = true
    @AppStorage("anonymize_logs") private var anonymizeLogs = true
    @AppStorage("share_analytics") private var shareAnalytics = false
    @State private var showingPrivacyPolicy = false
    
    var body: some View {
        Form {
            Section {
                Toggle("Delete Screenshots Immediately After Processing", isOn: $deleteImmediately)
                Toggle("Anonymize Debug Logs", isOn: $anonymizeLogs)
                Toggle("Share Anonymous Usage Analytics", isOn: $shareAnalytics)
            } header: {
                Text("Data Handling")
            }
            
            Section(header: Text("Privacy Actions")) {
                Button("View Privacy Policy") {
                    NSWorkspace.shared.open(URL(string: "https://openai.com/policies/privacy-policy")!)
                }
                
                Button("Clear All Temporary Data") {
                    SecureDataHandler.shared.clearTemporaryData()
                }
                .foregroundColor(.orange)
                
                Button("Revoke Privacy Consent") {
                    revokeConsent()
                }
                .foregroundColor(.red)
            }
        }
        .padding()
    }
    
    private func revokeConsent() {
        UserDefaults.standard.removeObject(forKey: "privacy_consent_accepted")
        NSApp.terminate(nil)
    }
}

struct AdvancedPreferencesView: View {
    @AppStorage("openai_model") private var openAIModel = "gpt-4-vision-preview"
    @AppStorage("max_tokens") private var maxTokens = 4096
    @AppStorage("temperature") private var temperature = 0.7
    @AppStorage("api_timeout") private var apiTimeout = 30
    @AppStorage("enable_debug_logging") private var enableDebugLogging = false
    
    var body: some View {
        Form {
            Section {
                Picker("Model", selection: $openAIModel) {
                    Text("GPT-4 Vision").tag("gpt-4-vision-preview")
                    Text("GPT-4 Turbo").tag("gpt-4-turbo-preview")
                }
                
                Stepper("Max Tokens: \(maxTokens)", value: $maxTokens, in: 1000...8000, step: 500)
                
                Slider(value: $temperature, in: 0...1) {
                    Text("Temperature: \(String(format: "%.1f", temperature))")
                }
                
                Stepper("API Timeout: \(apiTimeout)s", value: $apiTimeout, in: 10...120, step: 5)
            } header: {
                Text("OpenAI Configuration")
            }
            
            Section {
                Toggle("Enable Debug Logging", isOn: $enableDebugLogging)
                
                if enableDebugLogging {
                    Button("Open Log File") {
                        if let logURL = Logger.shared.getLogFileURL() {
                            NSWorkspace.shared.open(logURL)
                        }
                    }
                    
                    Button("Clear Logs") {
                        Logger.shared.clearLogs()
                    }
                }
            } header: {
                Text("Debugging")
            }
        }
        .padding()
    }
}