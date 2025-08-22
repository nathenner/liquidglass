import SwiftUI
import AppKit

@available(macOS 13.0, *)
public struct RegionSelector: View {
    @Binding var isSelecting: Bool
    @Binding var selectedRegion: CGRect
    let onComplete: (CGRect) -> Void
    
    @State private var startPoint: CGPoint = .zero
    @State private var endPoint: CGPoint = .zero
    @State private var isDragging = false
    @State private var currentRect: CGRect = .zero
    
    private var selectionRect: CGRect {
        let x = min(startPoint.x, endPoint.x)
        let y = min(startPoint.y, endPoint.y)
        let width = abs(startPoint.x - endPoint.x)
        let height = abs(startPoint.y - endPoint.y)
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    public var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                
                if isDragging {
                    Rectangle()
                        .fill(Color.clear)
                        .border(Color.blue, width: 2)
                        .background(
                            Color.blue.opacity(0.1)
                        )
                        .frame(width: selectionRect.width, height: selectionRect.height)
                        .position(
                            x: selectionRect.midX,
                            y: selectionRect.midY
                        )
                    
                    VStack {
                        Text("\(Int(selectionRect.width)) × \(Int(selectionRect.height))")
                            .font(.system(size: 12, weight: .medium))
                            .padding(4)
                            .background(Color.black.opacity(0.7))
                            .foregroundColor(.white)
                            .cornerRadius(4)
                    }
                    .position(
                        x: selectionRect.midX,
                        y: max(selectionRect.minY - 20, 20)
                    )
                }
                
                CrosshairView()
                    .position(x: endPoint.x, y: endPoint.y)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .onAppear {
                NSCursor.crosshair.push()
            }
            .onDisappear {
                NSCursor.pop()
            }
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if !isDragging {
                            startPoint = value.startLocation
                            isDragging = true
                        }
                        endPoint = value.location
                        currentRect = selectionRect
                    }
                    .onEnded { value in
                        endPoint = value.location
                        let finalRect = selectionRect
                        
                        if finalRect.width > 10 && finalRect.height > 10 {
                            selectedRegion = finalRect
                            onComplete(finalRect)
                        }
                        
                        isSelecting = false
                        isDragging = false
                    }
            )
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                if !isDragging {
                    endPoint = NSEvent.mouseLocation
                }
            }
        }
    }
}

@available(macOS 13.0, *)
struct CrosshairView: View {
    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color.white)
                .frame(width: 1, height: 20)
            
            Rectangle()
                .fill(Color.white)
                .frame(width: 20, height: 1)
            
            Circle()
                .stroke(Color.white, lineWidth: 1)
                .frame(width: 8, height: 8)
        }
        .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 0)
    }
}

@available(macOS 13.0, *)
public class RegionSelectorWindow: NSWindow {
    public init() {
        let screens = NSScreen.screens
        var totalFrame = CGRect.zero
        
        for screen in screens {
            totalFrame = totalFrame.union(screen.frame)
        }
        
        super.init(
            contentRect: totalFrame,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .statusBar
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.isMovableByWindowBackground = false
        self.ignoresMouseEvents = false
        self.acceptsMouseMovedEvents = true
    }
    
    public func showSelector(completion: @escaping (CGRect) -> Void) {
        let selectorView = RegionSelectorView { rect in
            self.close()
            completion(rect)
        }
        
        self.contentView = NSHostingView(rootView: selectorView)
        self.makeKeyAndOrderFront(nil)
    }
}

@available(macOS 13.0, *)
struct RegionSelectorView: View {
    let completion: (CGRect) -> Void
    @State private var isSelecting = true
    @State private var selectedRegion: CGRect = .zero
    
    var body: some View {
        RegionSelector(
            isSelecting: $isSelecting,
            selectedRegion: $selectedRegion,
            onComplete: completion
        )
    }
}