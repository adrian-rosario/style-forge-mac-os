import SwiftUI

@main
struct StyleForgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = ForgeModel()
    @State private var generate = GenerateModel()

    var body: some Scene {
        WindowGroup("Style Forge") {
            ContentView(model: model, generate: generate)
                .frame(minWidth: 820, minHeight: 560)
        }
        .windowResizability(.contentMinSize)
    }
}
