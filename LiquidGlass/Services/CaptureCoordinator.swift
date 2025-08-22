import Foundation
import AppKit
import SwiftUI

/// Coordinates the entire screenshot capture and AI analysis flow
@available(macOS 13.0, *)
@MainActor
public final class CaptureCoordinator: ObservableObject {
    // MARK: - Singleton
    public static let shared = CaptureCoordinator()
    
    // MARK: - Published Properties
    @Published private(set) var isCapturing = false
    @Published private(set) var isProcessing = false
    @Published private(set) var currentError: AppError?
    @Published private(set) var lastResult: AnalysisResult?
    
    // MARK: - Private Properties
    private let screenCaptureManager = ScreenCaptureManager()
    private let permissionsManager = PermissionsManager.shared
    private var openAIService: OpenAIService?
    private var regionSelectorWindow: RegionSelectorWindow?
    private var capturedImageData: Data?
    private var captureCompletion: ((Result<AnalysisResult, AppError>) -> Void)?
    
    // MARK: - Public Types
    public struct AnalysisResult {
        public let image: NSImage
        public let text: String
        public let timestamp: Date
        public let metadata: Metadata
        
        public struct Metadata {
            public let model: String
            public let processingTime: TimeInterval
            public let imageSize: CGSize
            public let captureRect: CGRect?
        }
    }
    
    // MARK: - Initialization
    private init() {
        setupAPIService()
        Logger.shared.log("CaptureCoordinator initialized", level: .info)
    }
    
    // MARK: - Public Methods
    
    /// Starts the capture flow with region selection
    func startCaptureFlow(completion: ((Result<AnalysisResult, AppError>) -> Void)? = nil) {
        Task {
            await startCaptureFlowAsync(completion: completion)
        }
    }
    
    /// Captures the full screen
    func captureFullScreen(completion: ((Result<AnalysisResult, AppError>) -> Void)? = nil) {
        Task {
            await captureFullScreenAsync(completion: completion)
        }
    }
    
    /// Captures a specific region
    func captureRegion(_ rect: CGRect, completion: ((Result<AnalysisResult, AppError>) -> Void)? = nil) {
        Task {
            await captureRegionAsync(rect, completion)
        }
    }
    
    /// Cancels any ongoing capture or processing
    public func cancel() {
        isCapturing = false
        isProcessing = false
        regionSelectorWindow?.close()
        regionSelectorWindow = nil
        captureCompletion?(.failure(.cancelled))
        captureCompletion = nil
        Logger.shared.log("Capture cancelled", level: .info)
    }
    
    // MARK: - Private Methods
    
    private func setupAPIService() {
        Task {
            if let apiKey = await KeychainManager.shared.getAPIKey() {
                self.openAIService = OpenAIService(apiKey: apiKey)
                Logger.shared.log("OpenAI service initialized", level: .info)
            } else {
                Logger.shared.log("No API key found in keychain", level: .warning)
            }
        }
    }
    
    @MainActor
    private func startCaptureFlowAsync(completion: ((Result<AnalysisResult, AppError>) -> Void)?) async {
        // Check if already capturing
        guard !isCapturing else {
            completion?(.failure(.unknown("Capture already in progress")))
            return
        }
        
        // Store completion
        self.captureCompletion = completion
        
        // Check permissions first
        guard await checkPermissions() else {
            let error = AppError.capturePermissionDenied
            currentError = error
            completion?(.failure(error))
            return
        }
        
        // Check API key
        if openAIService == nil {
            if !(await refreshAPIKey()) {
                let error = AppError.apiKeyMissing
                currentError = error
                completion?(.failure(error))
                return
            }
        }
        
        // Show region selector
        isCapturing = true
        currentError = nil
        
        showRegionSelector()
    }
    
    @MainActor
    private func captureFullScreenAsync(completion: ((Result<AnalysisResult, AppError>) -> Void)?) async {
        guard !isCapturing else {
            completion?(.failure(.unknown("Capture already in progress")))
            return
        }
        
        self.captureCompletion = completion
        
        // Check permissions
        guard await checkPermissions() else {
            let error = AppError.capturePermissionDenied
            currentError = error
            completion?(.failure(error))
            return
        }
        
        // Check API key
        if openAIService == nil {
            if !(await refreshAPIKey()) {
                let error = AppError.apiKeyMissing
                currentError = error
                completion?(.failure(error))
                return
            }
        }
        
        isCapturing = true
        currentError = nil
        
        // Get full screen bounds
        guard let screen = NSScreen.main else {
            handleCaptureError(.captureNoDisplayFound)
            return
        }
        
        await performCapture(rect: screen.frame)
    }
    
    @MainActor
    private func captureRegionAsync(_ rect: CGRect, _ completion: ((Result<AnalysisResult, AppError>) -> Void)?) async {
        guard !isCapturing else {
            completion?(.failure(.unknown("Capture already in progress")))
            return
        }
        
        self.captureCompletion = completion
        
        // Validate region
        guard rect.width > 10 && rect.height > 10 else {
            let error = AppError.captureInvalidRegion
            currentError = error
            completion?(.failure(error))
            return
        }
        
        // Check permissions
        guard await checkPermissions() else {
            let error = AppError.capturePermissionDenied
            currentError = error
            completion?(.failure(error))
            return
        }
        
        // Check API key
        if openAIService == nil {
            if !(await refreshAPIKey()) {
                let error = AppError.apiKeyMissing
                currentError = error
                completion?(.failure(error))
                return
            }
        }
        
        isCapturing = true
        currentError = nil
        
        await performCapture(rect: rect)
    }
    
    private func showRegionSelector() {
        regionSelectorWindow = RegionSelectorWindow()
        regionSelectorWindow?.showSelector { [weak self] rect in
            Task { @MainActor in
                await self?.performCapture(rect: rect)
            }
        }
    }
    
    @MainActor
    private func performCapture(rect: CGRect) async {
        let startTime = Date()
        
        screenCaptureManager.captureRegion(rect) { [weak self] result in
            Task { @MainActor in
                guard let self = self else { return }
                
                switch result {
                case .success(let image):
                    Logger.shared.log("Screenshot captured successfully", level: .info)
                    await self.processImage(image, captureRect: rect, startTime: startTime)
                    
                case .failure(let error):
                    self.handleCaptureError(self.mapCaptureError(error))
                }
            }
        }
    }
    
    @MainActor
    private func processImage(_ image: NSImage, captureRect: CGRect?, startTime: Date) async {
        isCapturing = false
        isProcessing = true
        
        // Store image data for potential retry
        if let data = screenCaptureManager.compressImage(image, quality: 0.9) {
            self.capturedImageData = data
        }
        
        // Show loading in floating window
        WindowManager.shared.showLoading(message: "Analyzing image...")
        
        guard let service = openAIService else {
            handleProcessingError(.apiKeyMissing)
            return
        }
        
        do {
            // Perform AI analysis with streaming
            var accumulatedText = ""
            let model = UserDefaults.standard.string(forKey: "selectedModel") ?? "gpt-4o-mini"
            
            try await service.analyzeImageStream(
                image,
                prompt: UserDefaults.standard.string(forKey: "analysisPrompt"),
                model: model,
                maxTokens: 1000
            ) { chunk in
                accumulatedText += chunk
                // Update floating window with streaming content
                DispatchQueue.main.async {
                    WindowManager.shared.updateContent(accumulatedText)
                }
            }
            
            let processingTime = Date().timeIntervalSince(startTime)
            
            // Create result
            let result = AnalysisResult(
                image: image,
                text: accumulatedText,
                timestamp: Date(),
                metadata: AnalysisResult.Metadata(
                    model: model,
                    processingTime: processingTime,
                    imageSize: image.size,
                    captureRect: captureRect
                )
            )
            
            // Store result
            self.lastResult = result
            
            // Show final result
            WindowManager.shared.showResult(result)
            
            // Clear captured data (secure deletion)
            securelyDeleteCapturedData()
            
            // Notify completion
            captureCompletion?(.success(result))
            captureCompletion = nil
            
            Logger.shared.log("Analysis completed in \(String(format: "%.2f", processingTime))s", level: .info)
            
        } catch let error as OpenAIService.VisionError {
            handleProcessingError(mapAPIError(error))
        } catch {
            handleProcessingError(.apiNetworkError(error))
        }
        
        isProcessing = false
    }
    
    private func handleCaptureError(_ error: AppError) {
        isCapturing = false
        currentError = error
        captureCompletion?(.failure(error))
        captureCompletion = nil
        
        WindowManager.shared.showError(error)
        Logger.shared.log("Capture error: \(error.localizedDescription)", level: .error)
    }
    
    private func handleProcessingError(_ error: AppError) {
        isProcessing = false
        currentError = error
        captureCompletion?(.failure(error))
        captureCompletion = nil
        
        WindowManager.shared.showError(error)
        Logger.shared.log("Processing error: \(error.localizedDescription)", level: .error)
    }
    
    // MARK: - Helper Methods
    
    private func checkPermissions() async -> Bool {
        if permissionsManager.hasScreenRecordingPermission {
            return true
        }
        
        return await permissionsManager.requestScreenRecordingPermission()
    }
    
    private func refreshAPIKey() async -> Bool {
        if let apiKey = await KeychainManager.shared.getAPIKey() {
            self.openAIService = OpenAIService(apiKey: apiKey)
            return true
        }
        return false
    }
    
    private func securelyDeleteCapturedData() {
        // Overwrite memory before deallocation
        if var data = capturedImageData {
            let count = data.count
            _ = data.withUnsafeMutableBytes { bytes in
                memset(bytes.baseAddress, 0, count)
            }
        }
        capturedImageData = nil
    }
    
    // MARK: - Error Mapping
    
    private func mapCaptureError(_ error: ScreenCaptureManager.CaptureError) -> AppError {
        switch error {
        case .permissionDenied:
            return .capturePermissionDenied
        case .systemError(let message):
            return .unknown(message)
        case .invalidRegion:
            return .captureInvalidRegion
        case .captureFailure(let message):
            return .captureFailed(message)
        }
    }
    
    private func mapAPIError(_ error: OpenAIService.VisionError) -> AppError {
        switch error {
        case .imageProcessingFailed:
            return .imageProcessingFailed
        case .imageTooLarge:
            return .imageTooLarge
        case .unsupportedModel:
            return .apiServerError("Unsupported model")
        case .apiError(let message):
            return .apiServerError(message)
        }
    }
}

// MARK: - Window Manager Integration
extension CaptureCoordinator {
    /// Called by WindowManager when floating window requests capture
    func handleFloatingWindowCaptureRequest() {
        startCaptureFlow { result in
            switch result {
            case .success:
                Logger.shared.log("Capture flow completed successfully", level: .info)
            case .failure(let error):
                Logger.shared.log("Capture flow failed: \(error)", level: .error)
            }
        }
    }
}