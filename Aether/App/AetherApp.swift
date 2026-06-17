//
//  AetherApp.swift
//  Aether
//
//  Application entry point. Configures the SwiftData container, injects the
//  CognitiveLoadEngine into the environment, and routes between the interactive
//  onboarding flow and the main canvas.
//

import SwiftUI
import SwiftData

@main
struct AetherApp: App {

    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: ListCategory.self, TaskItem.self
            )
        } catch {
            fatalError("Failed to create AetherModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("aether.didOnboard") private var didOnboard = false

    @State private var store: AetherStore?
    @State private var onboarding = OnboardingModel()

    var body: some View {
        Group {
            if let store, didOnboard {
                CanvasListView(store: store)
                    .environment(store.cognitiveLoad)
            } else {
                OnboardingFlow(model: onboarding)
                    .environment(CognitiveLoadEngine())
            }
        }
        .onAppear {
            if store == nil { store = AetherStore(context: context) }
            onboarding.onComplete = { title, tintHex in
                store?.createCategory(title: title, tintHex: tintHex)
                didOnboard = true
            }
        }
    }
}
