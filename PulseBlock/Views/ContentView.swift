import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: PulseStore
    @EnvironmentObject var timerEngine: FocusTimerEngine

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                TimelineTabView()
                    .tabItem {
                        Label(store.t("Timeline", "今日积木"), systemImage: "calendar.day.timeline.left")
                    }
                    .tag(MainTab.timeline)

                FocusDialTabView()
                    .tabItem {
                        Label(store.t("Dial", "专注仪"), systemImage: "timer")
                    }
                    .tag(MainTab.focus)

                ParkingTemplatesTabView()
                    .tabItem {
                        Label(store.t("Park & Packs", "暂存箱"), systemImage: "tray.full.fill")
                    }
                    .tag(MainTab.parking)

                DailyReceiptView()
                    .tabItem {
                        Label(store.t("Receipt", "今日小票"), systemImage: "doc.text.fill")
                    }
                    .tag(MainTab.receipt)

                InsightsProTabView()
                    .tabItem {
                        Label(store.t("Insights", "节奏"), systemImage: "chart.bar.fill")
                    }
                    .tag(MainTab.insights)
            }
            .tint(PulseTheme.terracotta)

            if let message = store.toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(PulseTheme.amber)
                    Text(message)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.cream)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(PulseTheme.inkPrimary.opacity(0.95))
                        .shadow(color: PulseTheme.dialShadow.opacity(0.22), radius: 10, y: 4)
                )
                .padding(.top, 10)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: store.toastMessage)
    }
}
