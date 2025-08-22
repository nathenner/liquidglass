import SwiftUI
import AppKit

struct GlassEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var cornerRadius: CGFloat
    var state: NSVisualEffectView.State
    
    init(
        material: NSVisualEffectView.Material = .hudWindow,
        blendingMode: NSVisualEffectView.BlendingMode = .behindWindow,
        cornerRadius: CGFloat = Constants.UI.windowCornerRadius,
        state: NSVisualEffectView.State = .active
    ) {
        self.material = material
        self.blendingMode = blendingMode
        self.cornerRadius = cornerRadius
        self.state = state
    }
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let effectView = NSVisualEffectView()
        effectView.material = material
        effectView.blendingMode = blendingMode
        effectView.state = state
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = cornerRadius
        effectView.layer?.masksToBounds = true
        
        effectView.layer?.borderWidth = 0.5
        effectView.layer?.borderColor = NSColor.white.withAlphaComponent(0.1).cgColor
        
        effectView.layer?.shadowColor = NSColor.black.cgColor
        effectView.layer?.shadowOpacity = 0.3
        effectView.layer?.shadowOffset = CGSize(width: 0, height: -2)
        effectView.layer?.shadowRadius = 10
        
        Logger.shared.log("GlassEffectView created with material: \(material)", level: .debug)
        
        return effectView
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
        nsView.layer?.cornerRadius = cornerRadius
    }
}

struct GlassContainer<Content: View>: View {
    let content: Content
    var material: NSVisualEffectView.Material = .hudWindow
    var cornerRadius: CGFloat = Constants.UI.windowCornerRadius
    
    init(
        material: NSVisualEffectView.Material = .hudWindow,
        cornerRadius: CGFloat = Constants.UI.windowCornerRadius,
        @ViewBuilder content: () -> Content
    ) {
        self.material = material
        self.cornerRadius = cornerRadius
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            GlassEffectView(
                material: material,
                cornerRadius: cornerRadius
            )
            
            content
                .padding()
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.2),
                            Color.white.opacity(0.05)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

struct AnimatedGlassView: View {
    @State private var isAnimating = false
    var showLoadingIndicator: Bool = false
    
    var body: some View {
        GlassContainer {
            VStack(spacing: 20) {
                if showLoadingIndicator {
                    LoadingSpinner()
                        .frame(width: 50, height: 50)
                }
                
                HStack {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.9))
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isAnimating)
                    
                    Text("LiquidGlass")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                }
                
                Text("Ready to capture")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .frame(width: Constants.UI.floatingWindowWidth - 40, height: Constants.UI.floatingWindowHeight - 40)
        }
        .onAppear {
            isAnimating = true
        }
    }
}

#Preview {
    AnimatedGlassView(showLoadingIndicator: true)
        .frame(width: 400, height: 300)
        .background(Color.black)
}