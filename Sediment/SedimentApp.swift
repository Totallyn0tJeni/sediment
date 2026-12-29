import SwiftUI

@main
struct SedimentApp: App {
    @State private var store = GroundStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            GroundView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Palette.bone)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { store.settle() }
        }
    }
}
