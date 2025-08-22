import Cocoa
import SwiftUI

class FloatingWindow: NSWindow {
    private var trackingArea: NSTrackingArea?
    private weak var dismissTimer: Timer?
    
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: Constants.UI.floatingWindowWidth, height: Constants.UI.floatingWindowHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        setupWindow()
    }
    
    private func setupWindow() {
        isOpaque = false
        backgroundColor = .clear
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        isMovableByWindowBackground = false
        hasShadow = true
        animationBehavior = .documentWindow
        
        alphaValue = 0
        
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        
        Logger.shared.log("FloatingWindow initialized", level: .debug)
    }
    
    func showAtPosition(_ position: NSPoint, animated: Bool = true) {
        let adjustedPosition = adjustPositionToScreen(position)
        setFrameOrigin(adjustedPosition)
        
        makeKeyAndOrderFront(nil)
        
        if animated {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = Constants.UI.animationDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                animator().alphaValue = Constants.UI.windowOpacity
            }, completionHandler: {
                Logger.shared.log("FloatingWindow shown at position: \(adjustedPosition)", level: .debug)
            })
        } else {
            alphaValue = Constants.UI.windowOpacity
        }
        
        setupTrackingArea()
        startDismissTimer()
    }
    
    func showNearCursor(animated: Bool = true) {
        let mouseLocation = NSEvent.mouseLocation
        let offsetPosition = NSPoint(
            x: mouseLocation.x + Constants.UI.windowOffsetFromCursor,
            y: mouseLocation.y - frame.height - Constants.UI.windowOffsetFromCursor
        )
        showAtPosition(offsetPosition, animated: animated)
    }
    
    func hideWindow(animated: Bool = true) {
        stopDismissTimer()
        
        if animated {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = Constants.UI.animationDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeIn)
                animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                self?.orderOut(nil)
                Logger.shared.log("FloatingWindow hidden", level: .debug)
            })
        } else {
            alphaValue = 0
            orderOut(nil)
        }
    }
    
    func toggleVisibility() {
        if isVisible && alphaValue > 0 {
            hideWindow()
        } else {
            showNearCursor()
        }
    }
    
    private func adjustPositionToScreen(_ position: NSPoint) -> NSPoint {
        guard let screen = NSScreen.main else { return position }
        
        let screenFrame = screen.visibleFrame
        var adjustedPosition = position
        
        if adjustedPosition.x + frame.width > screenFrame.maxX {
            adjustedPosition.x = screenFrame.maxX - frame.width - 10
        }
        if adjustedPosition.x < screenFrame.minX {
            adjustedPosition.x = screenFrame.minX + 10
        }
        
        if adjustedPosition.y < screenFrame.minY {
            adjustedPosition.y = screenFrame.minY + 10
        }
        if adjustedPosition.y + frame.height > screenFrame.maxY {
            adjustedPosition.y = screenFrame.maxY - frame.height - 10
        }
        
        return adjustedPosition
    }
    
    private func setupTrackingArea() {
        if let existingTrackingArea = trackingArea {
            contentView?.removeTrackingArea(existingTrackingArea)
        }
        
        guard let contentView = contentView else { return }
        
        trackingArea = NSTrackingArea(
            rect: contentView.bounds,
            options: [.activeAlways, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )
        
        if let trackingArea = trackingArea {
            contentView.addTrackingArea(trackingArea)
        }
    }
    
    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        stopDismissTimer()
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.1
            animator().alphaValue = 1.0
        }
    }
    
    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.1
            animator().alphaValue = Constants.UI.windowOpacity
        }
        
        startDismissTimer()
    }
    
    private func startDismissTimer() {
        stopDismissTimer()
        dismissTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
            self?.hideWindow()
        }
    }
    
    private func stopDismissTimer() {
        dismissTimer?.invalidate()
        dismissTimer = nil
    }
    
    func resetDismissTimer() {
        stopDismissTimer()
        startDismissTimer()
    }
    
    override func resignKey() {
        super.resignKey()
        if !isMouseInWindow() {
            hideWindow()
        }
    }
    
    private func isMouseInWindow() -> Bool {
        let mouseLocation = NSEvent.mouseLocation
        let windowFrame = frame
        return NSPointInRect(mouseLocation, windowFrame)
    }
    
    func updateContent(with view: NSView) {
        contentView = view
        setupTrackingArea()
    }
    
    func updateContentSwiftUI<Content: View>(_ content: Content) {
        let hostingView = NSHostingView(rootView: content)
        contentView = hostingView
        setupTrackingArea()
    }
}