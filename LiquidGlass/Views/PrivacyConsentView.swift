import SwiftUI

struct PrivacyConsentView: View {
    @Binding var isPresented: Bool
    @State private var hasAgreedToTerms = false
    @State private var hasAgreedToDataProcessing = false
    @State private var hasAgreedToScreenCapture = false
    
    var onAccept: () -> Void
    
    var allAgreed: Bool {
        hasAgreedToTerms && hasAgreedToDataProcessing && hasAgreedToScreenCapture
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 48))
                    .foregroundColor(.blue)
                
                Text("Privacy & Data Usage")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Please review and accept our privacy practices")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 20)
            .padding(.bottom, 16)
            
            Divider()
            
            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Screenshot Processing
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Screenshot Processing", systemImage: "camera.viewfinder")
                                .font(.headline)
                            
                            Text("LiquidGlass captures screenshots of selected screen regions and sends them to OpenAI's Vision API for analysis. Screenshots are:")
                                .font(.system(size: 13))
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Label("Processed locally before transmission", systemImage: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 12))
                                Label("Automatically deleted after processing", systemImage: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 12))
                                Label("Never stored permanently on disk", systemImage: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 12))
                                Label("Not included in logs or crash reports", systemImage: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 12))
                            }
                            .padding(.leading, 16)
                        }
                    }
                    
                    // Data Transmission
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Data Transmission", systemImage: "network")
                                .font(.headline)
                            
                            Text("Data sent to OpenAI includes:")
                                .font(.system(size: 13))
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("• Compressed screenshot images")
                                Text("• Your prompts and instructions")
                                Text("• Model configuration parameters")
                            }
                            .font(.system(size: 12))
                            .padding(.leading, 16)
                            
                            Text("All data is transmitted using TLS encryption. OpenAI's data usage policies apply to processed content.")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // Local Storage
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Local Storage", systemImage: "internaldrive")
                                .font(.headline)
                            
                            Text("LiquidGlass stores locally:")
                                .font(.system(size: 13))
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("• Your preferences and settings")
                                Text("• API key (in secure Keychain)")
                                Text("• Temporary cache (auto-cleared)")
                                Text("• Optional result history (if enabled)")
                            }
                            .font(.system(size: 12))
                            .padding(.leading, 16)
                        }
                    }
                    
                    // Consent Checkboxes
                    VStack(alignment: .leading, spacing: 12) {
                        Divider()
                        
                        Toggle(isOn: $hasAgreedToScreenCapture) {
                            Text("I understand that screenshots will be captured and sent to OpenAI")
                                .font(.system(size: 13))
                        }
                        
                        Toggle(isOn: $hasAgreedToDataProcessing) {
                            Text("I agree to the processing of captured data as described")
                                .font(.system(size: 13))
                        }
                        
                        Toggle(isOn: $hasAgreedToTerms) {
                            HStack {
                                Text("I accept the ")
                                    .font(.system(size: 13))
                                Button("Terms of Service") {
                                    NSWorkspace.shared.open(URL(string: "https://openai.com/policies/terms-of-use")!)
                                }
                                .buttonStyle(.link)
                                .font(.system(size: 13))
                                Text(" and ")
                                    .font(.system(size: 13))
                                Button("Privacy Policy") {
                                    NSWorkspace.shared.open(URL(string: "https://openai.com/policies/privacy-policy")!)
                                }
                                .buttonStyle(.link)
                                .font(.system(size: 13))
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(20)
            }
            .frame(height: 400)
            
            Divider()
            
            // Footer
            HStack {
                Button("Decline") {
                    isPresented = false
                    NSApp.terminate(nil)
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                Button("Accept & Continue") {
                    saveConsent()
                    onAccept()
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(!allAgreed)
            }
            .padding(20)
        }
        .frame(width: 600)
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    private func saveConsent() {
        UserDefaults.standard.set(true, forKey: "privacy_consent_accepted")
        UserDefaults.standard.set(Date(), forKey: "privacy_consent_date")
        UserDefaults.standard.set(true, forKey: "screenshot_consent")
        UserDefaults.standard.set(true, forKey: "data_processing_consent")
        UserDefaults.standard.set(true, forKey: "terms_accepted")
        Logger.shared.log("Privacy consent saved", level: .info)
    }
}

struct PrivacyConsentWindow {
    static func show(onAccept: @escaping () -> Void) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 600),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        window.title = "Privacy Consent"
        window.center()
        
        let contentView = PrivacyConsentView(
            isPresented: .constant(true),
            onAccept: {
                onAccept()
                window.close()
            }
        )
        
        window.contentView = NSHostingView(rootView: contentView)
        window.isReleasedWhenClosed = false
        window.level = .modalPanel
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    static func isConsentGiven() -> Bool {
        return UserDefaults.standard.bool(forKey: "privacy_consent_accepted")
    }
}