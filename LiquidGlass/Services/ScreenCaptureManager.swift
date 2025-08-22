import Foundation
import ScreenCaptureKit
import AppKit

@available(macOS 13.0, *)
class ScreenCaptureManager: NSObject, ObservableObject {
    static let shared = ScreenCaptureManager()
    
    enum CaptureError: Error {
        case permissionDenied
        case captureFailure(String)
        case invalidRegion
        case systemError(String)
        
        var localizedDescription: String {
            switch self {
            case .permissionDenied:
                return "Screen recording permission denied"
            case .captureFailure(let message):
                return "Capture failed: \(message)"
            case .invalidRegion:
                return "Invalid capture region"
            case .systemError(let message):
                return "System error: \(message)"
            }
        }
    }
    
    private var stream: SCStream?
    private var capturedImage: NSImage?
    
    override init() {
        super.init()
    }
    
    @MainActor
    func captureRegion(_ rect: CGRect, completion: @escaping (Result<NSImage, CaptureError>) -> Void) {
        Task {
            await captureRegionAsync(rect, completion: completion)
        }
    }
    
    @MainActor
    func captureFullScreen(completion: @escaping (Result<NSImage, CaptureError>) -> Void) {
        guard let screen = NSScreen.main else {
            completion(.failure(.captureFailure("No screen available")))
            return
        }
        
        let rect = screen.frame
        captureRegion(rect, completion: completion)
    }
    
    private func captureRegionAsync(_ rect: CGRect, completion: @escaping (Result<NSImage, CaptureError>) -> Void) async {
        do {
            // Check permissions first
            guard await checkPermissions() else {
                completion(.failure(.permissionDenied))
                return
            }
            
            // Get shareable content
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            
            guard let display = content.displays.first else {
                completion(.failure(.captureFailure("No display found")))
                return
            }
            
            // Create filter for the display
            let filter = SCContentFilter(display: display, excludingWindows: [])
            
            // Convert rect to display coordinates
            let scaledRect = convertToDisplayCoordinates(rect, for: display)
            
            // Configure stream
            let configuration = SCStreamConfiguration()
            configuration.sourceRect = scaledRect
            configuration.width = Int(scaledRect.width)
            configuration.height = Int(scaledRect.height)
            configuration.scalesToFit = false
            configuration.showsCursor = false
            
            // Handle version-specific properties
            if #available(macOS 14.0, *) {
                configuration.captureResolution = .best
            }
            configuration.pixelFormat = kCVPixelFormatType_32BGRA
            
            // Create and configure stream
            let stream = SCStream(filter: filter, configuration: configuration, delegate: self)
            self.stream = stream
            
            // Use version-appropriate capture method
            let image: CGImage
            if #available(macOS 14.0, *) {
                image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
            } else {
                // For macOS 13.0, use streaming approach
                try await stream.startCapture()
                
                // Wait a moment for capture to be ready
                try await Task.sleep(nanoseconds: 100_000_000)
                
                // Use delegate or output handler to get frame
                // For now, fallback to legacy capture
                try? await stream.stopCapture()
                
                // Use legacy method for macOS 13.0
                guard let legacyImage = captureLegacySync(rect) else {
                    completion(.failure(.captureFailure("Failed to capture using legacy method")))
                    return
                }
                completion(.success(legacyImage))
                return
            }
            
            if let nsImage = createNSImage(from: image) {
                capturedImage = nsImage
                completion(.success(nsImage))
            } else {
                completion(.failure(.captureFailure("Failed to create image from capture")))
            }
            
        } catch {
            completion(.failure(.captureFailure(error.localizedDescription)))
        }
    }
    
    private func convertToDisplayCoordinates(_ rect: CGRect, for display: SCDisplay) -> CGRect {
        // Convert from screen coordinates to display coordinates
        let displayBounds = CGRect(x: 0, y: 0, width: CGFloat(display.width), height: CGFloat(display.height))
        
        // Simple coordinate conversion - in a real app you might need more sophisticated handling
        let scaleX = displayBounds.width / NSScreen.main!.frame.width
        let scaleY = displayBounds.height / NSScreen.main!.frame.height
        
        return CGRect(
            x: rect.origin.x * scaleX,
            y: rect.origin.y * scaleY,
            width: rect.size.width * scaleX,
            height: rect.size.height * scaleY
        )
    }
    
    private func createNSImage(from cgImage: CGImage) -> NSImage? {
        let size = NSSize(width: cgImage.width, height: cgImage.height)
        let nsImage = NSImage(size: size)
        nsImage.addRepresentation(NSBitmapImageRep(cgImage: cgImage))
        return nsImage
    }
    
    @MainActor
    private func checkPermissions() async -> Bool {
        do {
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            return true
        } catch {
            Logger.shared.log("Screen capture permission check failed: \(error)", level: .error)
            return false
        }
    }
    
    func stopCapture() {
        stream?.stopCapture { error in
            if let error = error {
                Logger.shared.log("Error stopping capture: \(error)", level: .error)
            }
        }
        stream = nil
    }
    
    func compressImage(_ image: NSImage, quality: Double) -> Data? {
        guard let tiffData = image.tiffRepresentation,
              let bitmapImage = NSBitmapImageRep(data: tiffData) else {
            return nil
        }
        
        let properties: [NSBitmapImageRep.PropertyKey: Any] = [
            .compressionFactor: quality
        ]
        
        return bitmapImage.representation(using: .jpeg, properties: properties)
    }
}

// MARK: - SCStreamDelegate
@available(macOS 13.0, *)
extension ScreenCaptureManager: SCStreamDelegate {
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        Logger.shared.log("Screen capture stream stopped with error: \(error)", level: .error)
    }
}

// MARK: - Legacy Support for macOS < 14.0
extension ScreenCaptureManager {
    func captureLegacy(_ rect: CGRect, completion: @escaping (Result<NSImage, CaptureError>) -> Void) {
        // Fallback using CGWindowListCreateImage for older macOS versions
        let windowID = kCGNullWindowID
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        
        guard let cgImage = CGWindowListCreateImage(rect, options, windowID, .nominalResolution) else {
            completion(.failure(.captureFailure("Failed to capture using legacy method")))
            return
        }
        
        let nsImage = NSImage(cgImage: cgImage, size: rect.size)
        completion(.success(nsImage))
    }
    
    func captureLegacySync(_ rect: CGRect) -> NSImage? {
        // Synchronous version for use within async context
        let windowID = kCGNullWindowID
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        
        guard let cgImage = CGWindowListCreateImage(rect, options, windowID, .nominalResolution) else {
            return nil
        }
        
        return NSImage(cgImage: cgImage, size: rect.size)
    }
}