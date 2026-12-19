import SwiftUI

struct ParkingTemplatesTabView: View {
    @EnvironmentObject var store: PulseStore

    @State private var segment: Int = 0
    @State private var draftThought: String = ""
    @State private var draftEnergy: EnergyTag = .calm
    @State private var draftDuration: Int = 15

    var body: some View {
        ZStack {
            PulseBackgroundView(accent: PulseTheme.indigo)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    PulseTopBar(
                        title: LText("Park & Packs", "暂存箱与模板"),
                        subtitle: LText("Clear mental clutter · 1-tap routines", "清空大脑缓存 · 一键套用温柔日常")
                    )

                    segmentControl

                    if segment == 0 {
                        parkingLotSection
                    } else {
                        routinePacksSection
                    }

                    Spacer(minLength: 28)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
    }

    private var segmentControl: some View {
        HStack(spacing: 6) {
            segmentPill(
                index: 0,
                title: store.t("Parking Lot (\(store.parkedThoughts.count))", "灵感暂存箱 (\(store.parkedThoughts.count))"),
                icon: "tray.full.fill"
            )
            segmentPill(
                index: 1,
                title: store.t("Routine Packs", "精选日常模板"),
                icon: "wand.and.stars"
            )
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(PulseTheme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(PulseTheme.border, lineWidth: 1.2)
                )
        )
    }

    private func segmentPill(index: Int, title: String, icon: String) -> some View {
        let active = (segment == index)
        return Button {
            HapticsManager.shared.softTap()
            withAnimation(.easeInOut(duration: 0.2)) {
                segment = index
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
            .foregroundColor(active ? .white : PulseTheme.inkSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(active ? PulseTheme.indigo : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Parking Lot

    private var parkingLotSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text(store.t("QUICK BRAIN DUMP", "随手丢进暂存箱"))
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundColor(PulseTheme.inkSecondary)
                    .tracking(0.8)

                HStack(spacing: 8) {
                    TextField(store.t("Park a wandering thought...", "记录一个闪念或待办..."), text: $draftThought)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(PulseTheme.cream)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(PulseTheme.border, lineWidth: 1)
                                )
                        )

                    Button {
                        store.parkThought(draftThought, energy: draftEnergy, duration: draftDuration)
                        draftThought = ""
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(PulseTheme.indigo)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(draftThought.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(draftThought.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
                }

                HStack(spacing: 6) {
                    ForEach(EnergyTag.allCases) { tag in
                        Button {
                            draftEnergy = tag
                            HapticsManager.shared.softTap()
                        } label: {
                            Text(store.t(tag.label))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(draftEnergy == tag ? .white : tag.deepColor)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(draftEnergy == tag ? tag.color : tag.softColor))
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button {
                        let cycle = [5, 15, 25, 45]
                        if let i = cycle.firstIndex(of: draftDuration) {
                            draftDuration = cycle[(i + 1) % cycle.count]
                        } else {
                            draftDuration = 15
                        }
                        HapticsManager.shared.dialTick(major: false)
                    } label: {
                        Text("\(draftDuration)\(store.t("m", "分"))")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.inkPrimary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(PulseTheme.cardMuted))
                    }
                    .buttonStyle(.plain)
                }
            }
            .tactileCard(cornerRadius: 22, padding: 16)

            if store.parkedThoughts.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "wind")
                        .font(.system(size: 30))
                        .foregroundColor(PulseTheme.sage)
                    Text(store.t("Your mind is wonderfully clear", "暂存箱空空如也，头脑好轻盈"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("Whenever a mid-focus thought pops up, park it here so you never derail.", "专注中途冒出任何灵感或琐事，都可以先安心放进这里。"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .tactileCard(cornerRadius: 22, padding: 24)
            } else {
                ForEach(store.parkedThoughts) { thought in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 10) {
                            Circle()
                                .fill(thought.suggestedEnergy.color)
                                .frame(width: 9, height: 9)
                                .padding(.top, 6)

                            Text(thought.text)
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundColor(PulseTheme.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer()
                        }

                        HStack(spacing: 8) {
                            EnergyBadgeView(energy: thought.suggestedEnergy)

                            Text("\(thought.suggestedDuration)\(store.t("m", "分"))")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)

                            Spacer()

                            Button {
                                store.dismissThought(thought.id)
                            } label: {
                                Text(store.t("Let Go", "放下"))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(PulseTheme.inkSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(PulseTheme.cardMuted))
                            }
                            .buttonStyle(.plain)

                            Button {
                                store.convertThoughtToBlock(thought)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.up.right.square.fill")
                                        .font(.system(size: 11))
                                    Text(store.t("To Block", "转为积木"))
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(PulseTheme.sage))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .tactileCard(cornerRadius: 18, padding: 14)
                }
            }
        }
    }

    // MARK: - Curated Routine Packs

    private var routinePacksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(PulseStore.curatedRoutinePacks) { pack in
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(pack.accent.softColor)
                                .frame(width: 48, height: 48)
                            Image(systemName: pack.iconName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(pack.accent.deepColor)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(store.t(pack.name))
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundColor(PulseTheme.inkPrimary)
                                Spacer()
                                Text(store.t(pack.badge))
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .foregroundColor(pack.accent.deepColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(pack.accent.softColor))
                            }

                            Text(store.t(pack.tagline))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)
                        }
                    }

                    // Preview chips of blocks inside this pack
                    VStack(spacing: 6) {
                        ForEach(pack.blocks) { tpl in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(tpl.energy.color)
                                    .frame(width: 7, height: 7)
                                Text(TimeBlock.formatMinute(tpl.startMinuteOfDay))
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(PulseTheme.inkTertiary)
                                Text(store.t(tpl.title))
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(PulseTheme.inkPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(tpl.durationMinutes)\(store.t("m", "分"))")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(tpl.energy.deepColor)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(PulseTheme.cream)
                            )
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            store.applyRoutinePack(pack, replaceToday: true)
                        } label: {
                            Text(store.t("Use for Today", "一键铺满今日"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(TactileButtonStyle(fill: pack.accent.color, shadow: pack.accent.deepColor, verticalPadding: 10))

                        Button {
                            store.applyRoutinePack(pack, replaceToday: false)
                        } label: {
                            Text(store.t("+ Append", "+ 追加到今天"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(TactileButtonStyle(fill: PulseTheme.cardMuted, shadow: PulseTheme.border, foreground: PulseTheme.inkPrimary, verticalPadding: 10))
                    }
                }
                .tactileCard(cornerRadius: 22, padding: 16, borderColor: pack.accent.color.opacity(0.32))
            }
        }
    }
}
