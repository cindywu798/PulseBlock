import SwiftUI

struct FocusDialTabView: View {
    @EnvironmentObject var store: PulseStore
    @EnvironmentObject var timerEngine: FocusTimerEngine

    @State private var showParkSheet = false
    @State private var showBlockPicker = false

    private let quickMinutes = [5, 15, 25, 45, 60]

    var body: some View {
        ZStack {
            PulseBackgroundView(accent: timerEngine.activeEnergy.color)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    PulseTopBar(
                        title: LText("Focus Dial", "拟物专注仪"),
                        subtitle: LText("Tactile rotary timer · zero guilt", "旋钮阻尼计时 · 无痛进入心流")
                    )

                    activeIntentionPill

                    TactileDialView(
                        selectedMinutes: timerEngine.selectedMinutes,
                        remainingText: timerEngine.formattedRemaining,
                        progress: timerEngine.progress,
                        isRunning: timerEngine.isRunning,
                        isPaused: timerEngine.isPaused,
                        isIgnitionMode: timerEngine.isIgnitionMode,
                        accentColor: timerEngine.isIgnitionMode ? PulseTheme.amber : timerEngine.activeEnergy.color,
                        accentDeepColor: timerEngine.isIgnitionMode ? PulseTheme.amberDeep : timerEngine.activeEnergy.deepColor,
                        onSelectMinutes: { mins in
                            timerEngine.setDialMinutes(mins)
                        }
                    )

                    if !timerEngine.isRunning && !timerEngine.isPaused {
                        quickMinuteRow
                    }

                    if timerEngine.showIgnitionOffer {
                        ignitionOfferCard
                    } else if timerEngine.showSessionCelebration {
                        sessionCelebrationCard
                    } else {
                        primaryControlSection
                    }

                    distractionParkingStrip
                    soundscapeDeckCard

                    Spacer(minLength: 26)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showParkSheet) {
            QuickParkThoughtSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showBlockPicker) {
            FocusBlockPickerSheet()
                .environmentObject(store)
                .environmentObject(timerEngine)
        }
    }

    private var activeIntentionPill: some View {
        Button {
            HapticsManager.shared.softTap()
            showBlockPicker = true
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(timerEngine.activeEnergy.color)
                    .frame(width: 10, height: 10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("FOCUSING ON", "当前积木"))
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(PulseTheme.inkTertiary)
                        .tracking(0.8)
                    Text(timerEngine.activeDisplayTitle(store.language))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                        .lineLimit(1)
                }

                Spacer()

                EnergyBadgeView(energy: timerEngine.activeEnergy)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(PulseTheme.inkTertiary)
            }
            .tactileCard(cornerRadius: 18, padding: 13)
        }
        .buttonStyle(.plain)
    }

    private var quickMinuteRow: some View {
        HStack(spacing: 8) {
            ForEach(quickMinutes, id: \.self) { mins in
                let isSelected = timerEngine.selectedMinutes == mins && !timerEngine.isIgnitionMode
                Button {
                    HapticsManager.shared.dialTick(major: true)
                    SoundManager.shared.playDialTick(major: true)
                    timerEngine.setDialMinutes(mins)
                } label: {
                    Text("\(mins)\(store.t("m", "分"))")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(isSelected ? .white : PulseTheme.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? timerEngine.activeEnergy.color : PulseTheme.card)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(isSelected ? timerEngine.activeEnergy.deepColor : PulseTheme.border, lineWidth: 1.1)
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var primaryControlSection: some View {
        VStack(spacing: 10) {
            if !timerEngine.isRunning && !timerEngine.isPaused {
                HStack(spacing: 10) {
                    Button {
                        timerEngine.startOrResume()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "play.fill")
                            Text(store.t("Start \(timerEngine.selectedMinutes)m", "开始 \(timerEngine.selectedMinutes) 分钟"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        TactileButtonStyle(
                            fill: timerEngine.activeEnergy.color,
                            shadow: timerEngine.activeEnergy.deepColor
                        )
                    )

                    Button {
                        timerEngine.startTwoMinuteIgnition()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "flame.fill")
                            Text(store.t("Just 2 Min", "2分钟无痛启动"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        TactileButtonStyle(
                            fill: PulseTheme.amber,
                            shadow: PulseTheme.amberDeep,
                            foreground: PulseTheme.inkPrimary
                        )
                    )
                }
            } else {
                HStack(spacing: 10) {
                    Button {
                        if timerEngine.isRunning {
                            timerEngine.pause()
                        } else {
                            timerEngine.startOrResume()
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: timerEngine.isRunning ? "pause.fill" : "play.fill")
                            Text(timerEngine.isRunning ? store.t("Pause", "暂停") : store.t("Resume", "继续专注"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        TactileButtonStyle(
                            fill: timerEngine.isRunning ? PulseTheme.indigo : PulseTheme.terracotta,
                            shadow: timerEngine.isRunning ? PulseTheme.indigoDeep : PulseTheme.terracottaDeep
                        )
                    )

                    Button {
                        timerEngine.finishEarlyAndLog()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text(store.t("Done & Log", "完成并记票"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        TactileButtonStyle(
                            fill: PulseTheme.sage,
                            shadow: PulseTheme.sageDeep
                        )
                    )

                    Button {
                        timerEngine.stopAndReset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(PulseTheme.inkSecondary)
                            .frame(width: 48, height: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .fill(PulseTheme.card)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .stroke(PulseTheme.border, lineWidth: 1.2)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 4)
                }
            }
        }
    }

    private var ignitionOfferCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(PulseTheme.amberDeep)
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.t("2 Minutes Complete! You started!", "2 分钟无痛启动达成！你已经迈出最难的一步"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("Feel momentum? Ride the wave—or stop right here guilt-free.", "顺手的话可以顺势加 15 分钟，现在收工也完全值得庆祝！"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }
            }

            HStack(spacing: 10) {
                Button {
                    timerEngine.keepRolling(extraMinutes: 15)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "bolt.fill")
                        Text(store.t("Keep Rolling (+15m)", "顺势继续 (+15分)"))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: PulseTheme.terracotta, shadow: PulseTheme.terracottaDeep))

                Button {
                    timerEngine.celebrateIgnitionAndStop()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "heart.fill")
                        Text(store.t("Celebrate & Stop", "庆祝收工"))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: PulseTheme.sage, shadow: PulseTheme.sageDeep))
            }
        }
        .tactileCard(
            cornerRadius: 22,
            padding: 16,
            fill: Color(hex: 0xFBF4E5),
            borderColor: PulseTheme.amber.opacity(0.55)
        )
    }

    private var sessionCelebrationCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 24))
                    .foregroundColor(PulseTheme.sage)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("+\(timerEngine.lastCompletedMinutes)m printed to Today's Receipt", "+\(timerEngine.lastCompletedMinutes) 分钟已印入今日专注小票"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("Gentle work well done. Exhale and drop your shoulders.", "温柔地完成了这一块。呼一口气，放轻松双肩。"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    timerEngine.showSessionCelebration = false
                    store.selectedTab = .receipt
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.text.fill")
                        Text(store.t("View Daily Receipt", "查看今日小票"))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: PulseTheme.sage, shadow: PulseTheme.sageDeep))

                Button {
                    timerEngine.showSessionCelebration = false
                } label: {
                    Text(store.t("New Block", "再专注一块"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: PulseTheme.cardMuted, shadow: PulseTheme.border, foreground: PulseTheme.inkPrimary))
            }
        }
        .tactileCard(
            cornerRadius: 22,
            padding: 16,
            fill: EnergyTag.calm.softColor,
            borderColor: PulseTheme.sage.opacity(0.45)
        )
    }

    private var distractionParkingStrip: some View {
        Button {
            HapticsManager.shared.tap()
            showParkSheet = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(EnergyTag.flow.softColor)
                        .frame(width: 38, height: 38)
                    Image(systemName: "tray.and.arrow.down.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(PulseTheme.indigoDeep)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("+ Park Thought (Stay in Flow)", "+ 暂存突发杂念（不离开专注）"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("Catch intrusive ideas in 2s so they never hijack your session", "2秒丢进暂存箱，思绪不打断当前计时"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }

                Spacer()

                Text("\(store.parkedThoughts.count)")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundColor(PulseTheme.indigoDeep)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(EnergyTag.flow.softColor))
            }
            .tactileCard(cornerRadius: 18, padding: 13)
        }
        .buttonStyle(.plain)
    }

    private var soundscapeDeckCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "headphones")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(PulseTheme.terracotta)
                    Text(store.t("AMBIENT SOUNDSCAPE", "实时合成白噪环境音"))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                        .tracking(0.8)
                }

                Spacer()

                if timerEngine.selectedSoundscape != .off {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(PulseTheme.sage)
                            .frame(width: 7, height: 7)
                        Text(store.t("Live Synth", "实时发声中"))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(PulseTheme.sageDeep)
                    }
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                ForEach(SoundscapeType.allCases) { scape in
                    let active = timerEngine.selectedSoundscape == scape
                    Button {
                        timerEngine.selectSoundscape(scape)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: scape.iconName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(active ? .white : scape.accent.deepColor)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(store.t(scape.label))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(active ? .white : PulseTheme.inkPrimary)
                                Text(store.t(scape.subtitle))
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundColor(active ? .white.opacity(0.85) : PulseTheme.inkSecondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(11)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(active ? scape.accent.color : PulseTheme.cardMuted.opacity(0.65))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(active ? scape.accent.deepColor : PulseTheme.border, lineWidth: 1.1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .tactileCard(cornerRadius: 22, padding: 16)
    }
}

struct QuickParkThoughtSheet: View {
    @EnvironmentObject var store: PulseStore
    @Environment(\.dismiss) private var dismiss

    @State private var thoughtText: String = ""
    @State private var energy: EnergyTag = .calm
    @State private var duration: Int = 15

    var body: some View {
        NavigationView {
            ZStack {
                PulseTheme.cream.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 16) {
                    Text(store.t("Drop the distraction here so your focus stays unbroken.", "把突然冒出的念头放进这里，等会儿再处理，现在继续安心专注。"))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)

                    TextField(store.t("e.g., Check train tickets, water plants...", "例如：查一下车票、记得给绿植浇水..."), text: $thoughtText)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(PulseTheme.card)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(PulseTheme.border, lineWidth: 1.2)
                                )
                        )

                    HStack(spacing: 8) {
                        ForEach(EnergyTag.allCases) { tag in
                            Button {
                                energy = tag
                                HapticsManager.shared.softTap()
                            } label: {
                                Text(store.t(tag.label))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(energy == tag ? .white : tag.deepColor)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule().fill(energy == tag ? tag.color : tag.softColor)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        store.parkThought(thoughtText, energy: energy, duration: duration)
                        dismiss()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "tray.and.arrow.down.fill")
                            Text(store.t("Park & Return to Focus", "安全暂存，回到专注"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: PulseTheme.indigo, shadow: PulseTheme.indigoDeep))
                    .disabled(thoughtText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(thoughtText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1.0)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle(store.t("Park Thought", "暂存杂念"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.t("Cancel", "取消")) { dismiss() }
                        .foregroundColor(PulseTheme.inkSecondary)
                }
            }
        }
    }
}

struct FocusBlockPickerSheet: View {
    @EnvironmentObject var store: PulseStore
    @EnvironmentObject var timerEngine: FocusTimerEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ZStack {
                PulseTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(store.sortedBlocks) { block in
                            Button {
                                timerEngine.loadBlock(block, autoStart: false)
                                HapticsManager.shared.tap()
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(block.energy.color)
                                        .frame(width: 12, height: 12)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(block.displayTitle(store.language))
                                            .font(.system(size: 15, weight: .bold, design: .rounded))
                                            .foregroundColor(PulseTheme.inkPrimary)
                                        Text("\(block.timeRangeString) · \(block.durationMinutes)\(store.t("m", "分"))")
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .foregroundColor(PulseTheme.inkSecondary)
                                    }
                                    Spacer()
                                    if timerEngine.activeBlockId == block.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(block.energy.color)
                                    }
                                }
                                .tactileCard(cornerRadius: 16, padding: 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(store.t("Pick Block to Focus", "选择要专注的积木"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.t("Done", "完成")) { dismiss() }
                        .foregroundColor(PulseTheme.inkSecondary)
                }
            }
        }
    }
}
