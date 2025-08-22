import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "camera.viewfinder")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("LiquidGlass")
                .font(.largeTitle)
                .fontWeight(.bold)
            Text("AI-Powered Screenshot Analysis")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}

#Preview {
    ContentView()
}