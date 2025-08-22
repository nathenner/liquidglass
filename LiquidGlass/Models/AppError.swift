import Foundation

public enum AppError: LocalizedError {
    // API Errors
    case apiKeyMissing
    case apiKeyInvalid
    case apiTimeout
    case apiRateLimited
    case apiNetworkError(Error)
    case apiServerError(String)
    case apiResponseInvalid
    
    // Capture Errors
    case capturePermissionDenied
    case captureNoDisplayFound
    case captureInvalidRegion
    case captureFailed(String)
    case captureStreamError(String)
    case cancelled
    case unknown(String)
    case imageProcessingFailed
    case imageTooLarge
    
    // Legacy Screenshot Errors (deprecated - use capture errors instead)
    case screenshotPermissionDenied
    case screenshotCaptureFailed
    case screenshotProcessingFailed
    case screenshotTooLarge
    
    // System Errors
    case keychainError(Error)
    case fileSystemError(Error)
    case memoryPressure
    
    // User Errors
    case userCancelled
    case invalidInput(String)
    
    public var errorDescription: String? {
        switch self {
        case .apiKeyMissing:
            return "OpenAI API key not configured"
        case .apiKeyInvalid:
            return "Invalid API key. Please check your API key in preferences."
        case .apiTimeout:
            return "Request timed out. Please try again."
        case .apiRateLimited:
            return "API rate limit exceeded. Please wait a moment and try again."
        case .apiNetworkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .apiServerError(let message):
            return "Server error: \(message)"
        case .apiResponseInvalid:
            return "Invalid response from OpenAI API"
        case .capturePermissionDenied:
            return "Screen recording permission required"
        case .captureNoDisplayFound:
            return "No display found for capture"
        case .captureInvalidRegion:
            return "Invalid capture region selected"
        case .captureFailed(let message):
            return "Capture failed: \(message)"
        case .captureStreamError(let message):
            return "Capture stream error: \(message)"
        case .cancelled:
            return "Operation cancelled"
        case .unknown(let message):
            return "Unknown error: \(message)"
        case .imageProcessingFailed:
            return "Failed to process image"
        case .imageTooLarge:
            return "Image too large for processing"
        case .screenshotPermissionDenied:
            return "Screen recording permission required"
        case .screenshotCaptureFailed:
            return "Failed to capture screenshot"
        case .screenshotProcessingFailed:
            return "Failed to process screenshot"
        case .screenshotTooLarge:
            return "Screenshot too large. Please select a smaller area."
        case .keychainError(let error):
            return "Keychain error: \(error.localizedDescription)"
        case .fileSystemError(let error):
            return "File system error: \(error.localizedDescription)"
        case .memoryPressure:
            return "Low memory. Please close other apps and try again."
        case .userCancelled:
            return "Operation cancelled"
        case .invalidInput(let message):
            return "Invalid input: \(message)"
        }
    }
    
    public var recoverySuggestion: String? {
        switch self {
        case .apiKeyMissing, .apiKeyInvalid:
            return "Go to Preferences → API to configure your OpenAI API key"
        case .apiTimeout, .apiNetworkError:
            return "Check your internet connection and try again"
        case .apiRateLimited:
            return "Wait a few seconds before trying again"
        case .capturePermissionDenied:
            return "Grant permission in System Preferences → Privacy & Security → Screen Recording"
        case .captureInvalidRegion:
            return "Try selecting a larger region (minimum 10x10 pixels)"
        case .imageTooLarge:
            return "Try selecting a smaller region (max 2048x2048 pixels)"
        case .screenshotPermissionDenied:
            return "Grant permission in System Preferences → Privacy & Security → Screen Recording"
        case .screenshotTooLarge:
            return "Try selecting a smaller region (max 2048x2048 pixels)"
        case .memoryPressure:
            return "Close unused applications to free up memory"
        default:
            return nil
        }
    }
    
    public var shouldRetry: Bool {
        switch self {
        case .apiTimeout, .apiNetworkError, .apiServerError, .apiRateLimited:
            return true
        case .captureFailed, .captureStreamError:
            return true
        default:
            return false
        }
    }
    
    public var isRecoverable: Bool {
        switch self {
        case .userCancelled, .memoryPressure, .cancelled:
            return false
        default:
            return true
        }
    }
}