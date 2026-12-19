import SwiftUI

@main
struct PulseBlockApp: App {
    @StateObject private var store = PulseStore()
    @StateObject private var timerEngine = FocusTimerEngine()
    @StateObject private var subscriptions = SubscriptionManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(timerEngine)
                .environmentObject(subscriptions)
                .preferredColorScheme(.light)
                .onAppear {
                    timerEngine.onSessionCompleted = { titleEn, titleZh, minutes, energy, blockId, wasIgnition in
                        store.recordCompletedFocus(
                            titleEn: titleEn,
                            titleZh: titleZh,
                            minutes: minutes,
                            energy: energy,
                            blockId: blockId,
                            wasIgnition: wasIgnition
                        )
                    }
                }
        }
    }
}
