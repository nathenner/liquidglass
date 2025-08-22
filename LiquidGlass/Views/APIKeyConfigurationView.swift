import SwiftUI

struct APIKeyConfigurationView: View {
    @State private var apiKey = ""
    @State private var isValidating = false
    @State private var validationError: String?
    @State private var hasStoredKey = false
    @State private var showingDeleteConfirmation = false
    @State private var maskAPIKey = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("OpenAI API Configuration")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Your API key is stored securely in the macOS Keychain and never logged or transmitted except to OpenAI.")
                .font(.caption)
                .foregroundColor(.secondary)
            
            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    if hasStoredKey {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("API Key Configured")
                                .font(.system(size: 14))
                            Spacer()
                            Button("Remove") {
                                showingDeleteConfirmation = true
                            }
                            .buttonStyle(.borderless)
                            .foregroundColor(.red)
                        }
                        .padding(.vertical, 4)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("API Key")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            
                            HStack {
                                if maskAPIKey {
                                    SecureField("sk-...", text: $apiKey)
                                        .textFieldStyle(.roundedBorder)
                                        .disabled(isValidating)
                                } else {
                                    TextField("sk-...", text: $apiKey)
                                        .textFieldStyle(.roundedBorder)
                                        .disabled(isValidating)
                                }
                                
                                Button(action: { maskAPIKey.toggle() }) {
                                    Image(systemName: maskAPIKey ? "eye.slash" : "eye")
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.borderless)
                            }
                            
                            if let error = validationError {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.orange)
                                        .font(.system(size: 12))
                                    Text(error)
                                        .font(.system(size: 11))
                                        .foregroundColor(.orange)
                                }
                            }
                        }
                        
                        HStack {
                            Button("Get API Key") {
                                NSWorkspace.shared.open(URL(string: "https://platform.openai.com/api-keys")!)
                            }
                            .buttonStyle(.link)
                            .font(.system(size: 12))
                            
                            Spacer()
                            
                            Button("Validate & Save") {
                                validateAndSaveAPIKey()
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(apiKey.isEmpty || isValidating)
                            
                            if isValidating {
                                ProgressView()
                                    .scaleEffect(0.7)
                            }
                        }
                    }
                }
                .padding(8)
            }
            
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Security Information", systemImage: "lock.shield")
                        .font(.system(size: 13, weight: .medium))
                    
                    Text("• API keys are stored in macOS Keychain")
                        .font(.system(size: 11))
                    Text("• Keys are never included in logs or crash reports")
                        .font(.system(size: 11))
                    Text("• Communication with OpenAI uses TLS encryption")
                        .font(.system(size: 11))
                    Text("• Keys can be revoked at any time from OpenAI dashboard")
                        .font(.system(size: 11))
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .frame(width: 500)
        .onAppear {
            checkForExistingKey()
        }
        .alert("Remove API Key?", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Remove", role: .destructive) {
                removeAPIKey()
            }
        } message: {
            Text("This will remove your API key from the keychain. You'll need to enter it again to use LiquidGlass.")
        }
    }
    
    private func checkForExistingKey() {
        hasStoredKey = KeychainManager.shared.hasStoredAPIKey()
    }
    
    private func validateAndSaveAPIKey() {
        guard !apiKey.isEmpty else { return }
        
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard trimmedKey.hasPrefix("sk-") && trimmedKey.count > 20 else {
            validationError = "Invalid API key format"
            return
        }
        
        isValidating = true
        validationError = nil
        
        Task {
            do {
                let isValid = await validateAPIKeyWithOpenAI(trimmedKey)
                
                await MainActor.run {
                    if isValid {
                        do {
                            try KeychainManager.shared.saveAPIKey(trimmedKey)
                            hasStoredKey = true
                            apiKey = ""
                            Logger.shared.log("API key saved successfully", level: .info)
                        } catch {
                            validationError = "Failed to save API key: \(error.localizedDescription)"
                        }
                    } else {
                        validationError = "Invalid API key. Please check and try again."
                    }
                    isValidating = false
                }
            }
        }
    }
    
    private func validateAPIKeyWithOpenAI(_ key: String) async -> Bool {
        let url = URL(string: "https://api.openai.com/v1/models")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 200
            }
        } catch {
            Logger.shared.log("API key validation failed: \(error)", level: .debug)
        }
        
        return false
    }
    
    private func removeAPIKey() {
        do {
            try KeychainManager.shared.deleteAPIKey()
            hasStoredKey = false
            Logger.shared.log("API key removed from keychain", level: .info)
        } catch {
            validationError = "Failed to remove API key: \(error.localizedDescription)"
        }
    }
}