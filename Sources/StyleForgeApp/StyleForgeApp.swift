import SwiftUI

@main
struct StyleForgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = ForgeModel()

    var body: some Scene {
        WindowGroup("Style Forge") {
            ContentView(model: model)
                .frame(minWidth: 820, minHeight: 560)
        }
        .windowResizability(.contentMinSize)
    }
}
