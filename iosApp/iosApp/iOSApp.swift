import SwiftUI

@main
struct iOSApp: App {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()

                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .task {
                try? await Task.sleep(for: reduceMotion ? .seconds(1.2) : .seconds(2.4))
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? .linear(duration: 0.15) : .easeOut(duration: 0.45)) {
                    showSplash = false
                }
            }
        }
    }
}
