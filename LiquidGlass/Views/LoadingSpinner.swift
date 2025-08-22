import SwiftUI

struct LoadingSpinner: View {
    @State private var isRotating = false
    @State private var trimEnd: CGFloat = 0.6
    
    var lineWidth: CGFloat = 3
    var color: Color = .white
    
    var body: some View {
        Circle()
            .trim(from: 0, to: trimEnd)
            .stroke(
                LinearGradient(
                    gradient: Gradient(colors: [
                        color.opacity(0.3),
                        color
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                style: StrokeStyle(
                    lineWidth: lineWidth,
                    lineCap: .round
                )
            )
            .rotationEffect(Angle(degrees: isRotating ? 360 : 0))
            .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isRotating)
            .onAppear {
                isRotating = true
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    trimEnd = 0.9
                }
            }
    }
}

struct PulsingDot: View {
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    
    var color: Color = .white
    var size: CGFloat = 10
    
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    scale = 1.3
                    opacity = 0.5
                }
            }
    }
}

struct ProcessingIndicator: View {
    @State private var dotPositions: [CGFloat] = [0, 0, 0]
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 8, height: 8)
                    .offset(y: dotPositions[index])
                    .animation(
                        .easeInOut(duration: 0.5)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.15),
                        value: dotPositions[index]
                    )
            }
        }
        .onAppear {
            for index in 0..<3 {
                dotPositions[index] = -10
            }
        }
    }
}

struct ShimmerEffect: ViewModifier {
    @State private var phase: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .white.opacity(0.3), location: 0.5),
                        .init(color: .clear, location: 1)
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .offset(x: phase * 400 - 200)
                .mask(content)
            )
            .onAppear {
                withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    func shimmer() -> some View {
        modifier(ShimmerEffect())
    }
}

#Preview {
    VStack(spacing: 40) {
        LoadingSpinner()
            .frame(width: 50, height: 50)
        
        PulsingDot()
        
        ProcessingIndicator()
        
        Text("Processing...")
            .font(.title)
            .shimmer()
    }
    .padding()
    .frame(width: 300, height: 400)
    .background(Color.black)
}