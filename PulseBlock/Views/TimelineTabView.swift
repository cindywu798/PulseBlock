import SwiftUI

struct TimelineTabView: View {
    @EnvironmentObject var store: PulseStore
    @EnvironmentObject var timerEngine: FocusTimerEngine

    @State private var showAddSheet = false
    @State private var editingBlock: TimeBlock? = nil
    @State private var showMicroStepSheet = false

    private var todayDateLabel: LText {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "EEEE, MMM d"
        let en = formatter.string(from: Date())

        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "M月d日 EEEE"
        let zh = formatter.string(from: Date())
        return LText("PulseBlock · \(en)", "慢屿专注 · \(zh)")
    }

    var body: some View {
        ZStack {
            PulseBackgroundView(accent: PulseTheme.terracotta)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    PulseTopBar(
                        title: LText("Today's Blocks", "今日积木"),
                        subtitle: todayDateLabel
                    )

                    calmOverviewCard
                    antiParalysisBanner
                    timelineHeaderRow

                    if store.sortedBlocks.isEmpty {
                        emptyTimelineCard
                    } else {
                        VStack(spacing: 12) {
                            ForEach(store.sortedBlocks) { block in
                                TimeBlockRowCard(
                                    block: block,
                                    onToggleComplete: {
                                        store.toggleBlockCompletion(block.id)
                                    },
                                    onStartNow: {
                                        timerEngine.loadBlock(block, autoStart: true)
                                        store.selectedTab = .focus
                                    },
                                    onEdit: {
                                        editingBlock = block
                                    }
                                )
                            }
                        }
                    }

                    Spacer(minLength: 28)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showAddSheet) {
            BlockEditorSheet(existingBlock: nil)
                .environmentObject(store)
        }
        .sheet(item: $editingBlock) { block in
            BlockEditorSheet(existingBlock: block)
                .environmentObject(store)
        }
        .sheet(isPresented: $showMicroStepSheet) {
            MicroStepPickerSheet()
                .environmentObject(store)
                .environmentObject(timerEngine)
        }
    }

    private var calmOverviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.t("GENTLE RHYTHM TODAY", "今日温柔节奏"))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                        .tracking(0.8)

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(store.totalCalmMinutesToday)")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(PulseTheme.inkPrimary)
                        Text(store.t("calm mins", "分钟安静专注"))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(store.completedBlockCount)/\(max(store.blocks.count, 1))")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.sageDeep)
                    Text(store.t("blocks placed", "块积木完成"))
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(EnergyTag.calm.softColor)
                )
            }

            // Visual color-coded block ribbon
            GeometryReader { geo in
                let totalDur = max(1, store.sortedBlocks.reduce(0) { $0 + $1.durationMinutes })
                HStack(spacing: 4) {
                    ForEach(store.sortedBlocks) { block in
                        let ratio = CGFloat(block.durationMinutes) / CGFloat(totalDur)
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(block.isCompleted ? block.energy.color : block.energy.color.opacity(0.28))
                            .frame(width: max(10, (geo.size.width - CGFloat(max(0, store.sortedBlocks.count - 1)) * 4) * ratio))
                    }
                }
            }
            .frame(height: 10)

            HStack(spacing: 12) {
                ForEach(EnergyTag.allCases) { tag in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(tag.color)
                            .frame(width: 7, height: 7)
                        Text(store.t(tag.label))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                    }
                }
            }
        }
        .tactileCard(cornerRadius: 24, padding: 18)
    }

    private var antiParalysisBanner: some View {
        Button {
            HapticsManager.shared.tap()
            SoundManager.shared.playSoftTap()
            showMicroStepSheet = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(PulseTheme.amber.opacity(0.22))
                        .frame(width: 46, height: 46)
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(PulseTheme.amberDeep)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(store.t("Overwhelmed? Pick 1 Tiny Step", "卡住不想动？挑 1 个 2 分钟微步骤"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("Zero-guilt 2-min micro-action to melt task paralysis", "拒绝内耗，用极小动作无痛融化启动阻力"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(PulseTheme.amberDeep)
            }
            .tactileCard(
                cornerRadius: 20,
                padding: 14,
                fill: Color(hex: 0xFBF4E6),
                borderColor: PulseTheme.amber.opacity(0.45)
            )
        }
        .buttonStyle(.plain)
    }

    private var timelineHeaderRow: some View {
        HStack {
            Text(store.t("VISUAL TIMELINE", "视觉时间积木"))
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundColor(PulseTheme.inkSecondary)
                .tracking(0.9)

            Spacer()

            Button {
                HapticsManager.shared.tap()
                showAddSheet = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .heavy))
                    Text(store.t("Add Block", "添加积木"))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(PulseTheme.terracotta)
                        .shadow(color: PulseTheme.terracottaDeep.opacity(0.28), radius: 4, y: 2)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
    }

    private var emptyTimelineCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 32))
                .foregroundColor(PulseTheme.sage)
            Text(store.t("Your day is a blank canvas", "今天是一张温柔的留白画布"))
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(PulseTheme.inkPrimary)
            Text(store.t("Add a single 15m block or load a curated pack from Park & Packs.", "添加一块 15 分钟小积木，或去「暂存箱」一键载入日常模板。"))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(PulseTheme.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .tactileCard(cornerRadius: 22, padding: 24)
    }
}

private struct TimeBlockRowCard: View {
    @EnvironmentObject var store: PulseStore
    let block: TimeBlock
    let onToggleComplete: () -> Void
    let onStartNow: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // Left visual time column + color rail
            VStack(spacing: 6) {
                Text(block.startTimeString)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(block.isCompleted ? PulseTheme.inkTertiary : PulseTheme.inkSecondary)

                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(block.isCompleted ? block.energy.color.opacity(0.45) : block.energy.color)
                    .frame(width: 5)
                    .frame(minHeight: CGFloat(min(72, max(36, block.durationMinutes + 18))))
            }
            .frame(width: 44)
            .padding(.top, 4)

            // Main tactile time block card
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Button(action: onToggleComplete) {
                        ZStack {
                            Circle()
                                .fill(block.isCompleted ? block.energy.color : block.energy.softColor)
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Circle()
                                        .stroke(block.energy.color.opacity(0.55), lineWidth: 1.5)
                                )
                            if block.isCompleted {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundColor(.white)
                            } else {
                                Image(systemName: block.iconName)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(block.energy.deepColor)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .center, spacing: 6) {
                            Text(block.displayTitle(store.language))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(block.isCompleted ? PulseTheme.inkSecondary : PulseTheme.inkPrimary)
                                .strikethrough(block.isCompleted, color: PulseTheme.inkTertiary)
                                .lineLimit(2)

                            Spacer(minLength: 4)

                            Text("\(block.durationMinutes)\(store.t("m", "分"))")
                                .font(.system(size: 12, weight: .heavy, design: .rounded))
                                .foregroundColor(block.energy.deepColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule().fill(block.energy.softColor)
                                )
                        }

                        if !block.displayNote(store.language).isEmpty {
                            Text(block.displayNote(store.language))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)
                                .lineLimit(2)
                        }
                    }
                }

                HStack(spacing: 8) {
                    EnergyBadgeView(energy: block.energy)

                    Text(block.timeRangeString)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(PulseTheme.inkTertiary)

                    Spacer()

                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(PulseTheme.inkSecondary)
                            .padding(7)
                            .background(Circle().fill(PulseTheme.cardMuted))
                    }
                    .buttonStyle(.plain)

                    if !block.isCompleted {
                        Button(action: onStartNow) {
                            HStack(spacing: 4) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 10, weight: .bold))
                                Text(store.t("Start Now", "立刻专注"))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(block.energy.color)
                                    .shadow(color: block.energy.deepColor.opacity(0.28), radius: 3, y: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text(store.t("Done ✓", "已完成 ✓"))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(PulseTheme.sageDeep)
                    }
                }
            }
            .tactileCard(
                cornerRadius: 20,
                padding: 14,
                fill: block.isCompleted ? PulseTheme.card.opacity(0.75) : PulseTheme.card,
                borderColor: block.isCompleted ? PulseTheme.border.opacity(0.7) : block.energy.color.opacity(0.32)
            )
        }
    }
}

struct BlockEditorSheet: View {
    @EnvironmentObject var store: PulseStore
    @Environment(\.dismiss) private var dismiss

    let existingBlock: TimeBlock?

    @State private var title: String = ""
    @State private var note: String = ""
    @State private var durationMinutes: Int = 25
    @State private var startHour: Int = 10
    @State private var startMinute: Int = 0
    @State private var energy: EnergyTag = .flow
    @State private var iconName: String = "sparkles"

    private let durationPresets = [5, 15, 25, 45, 60]
    private let iconOptions = [
        "sparkles", "cup.and.saucer.fill", "paintbrush.fill", "figure.walk",
        "envelope.fill", "book.fill", "lightbulb.fill", "moon.stars.fill",
        "leaf.fill", "headphones"
    ]

    var body: some View {
        NavigationView {
            ZStack {
                PulseTheme.cream.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(store.t("BLOCK NAME", "积木名称"))
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)

                            TextField(store.t("e.g., Sketch homepage layout", "例如：画完首页草图"), text: $title)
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

                            TextField(store.t("Gentle cue or first tiny step (optional)", "温柔提示或第一步微动作（可选）"), text: $note)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(PulseTheme.card)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(PulseTheme.border, lineWidth: 1.2)
                                        )
                                )
                        }

                        // Duration pills
                        VStack(alignment: .leading, spacing: 8) {
                            Text(store.t("DURATION", "时长积木"))
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)

                            HStack(spacing: 8) {
                                ForEach(durationPresets, id: \.self) { mins in
                                    Button {
                                        durationMinutes = mins
                                        HapticsManager.shared.dialTick(major: false)
                                        SoundManager.shared.playDialTick(major: false)
                                    } label: {
                                        Text("\(mins)\(store.t("m", "分"))")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(durationMinutes == mins ? .white : PulseTheme.inkPrimary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 11)
                                            .background(
                                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                    .fill(durationMinutes == mins ? energy.color : PulseTheme.card)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                            .stroke(durationMinutes == mins ? energy.deepColor : PulseTheme.border, lineWidth: 1.2)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Start time selector
                        VStack(alignment: .leading, spacing: 8) {
                            Text(store.t("START TIME", "开始时间"))
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)

                            HStack(spacing: 12) {
                                Picker("Hour", selection: $startHour) {
                                    ForEach(6..<24, id: \.self) { h in
                                        Text(String(format: "%02d", h)).tag(h)
                                    }
                                }
                                .pickerStyle(.menu)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 12).fill(PulseTheme.card))

                                Text(":")
                                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                                    .foregroundColor(PulseTheme.inkPrimary)

                                Picker("Minute", selection: $startMinute) {
                                    ForEach([0, 15, 30, 45], id: \.self) { m in
                                        Text(String(format: "%02d", m)).tag(m)
                                    }
                                }
                                .pickerStyle(.menu)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 12).fill(PulseTheme.card))

                                Spacer()
                            }
                        }

                        // Energy Tag selector
                        VStack(alignment: .leading, spacing: 8) {
                            Text(store.t("ENERGY COLOR TAG", "能量色彩标签"))
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(EnergyTag.allCases) { tag in
                                    Button {
                                        energy = tag
                                        HapticsManager.shared.softTap()
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: tag.iconName)
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(energy == tag ? .white : tag.deepColor)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(store.t(tag.label))
                                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                                    .foregroundColor(energy == tag ? .white : PulseTheme.inkPrimary)
                                                Text(store.t(tag.subtitle))
                                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                                    .foregroundColor(energy == tag ? .white.opacity(0.88) : PulseTheme.inkSecondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer(minLength: 0)
                                        }
                                        .padding(11)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(energy == tag ? tag.color : tag.softColor)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(tag.color.opacity(0.4), lineWidth: 1.2)
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Icon Picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text(store.t("SYMBOL", "图标"))
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(PulseTheme.inkSecondary)

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                                ForEach(iconOptions, id: \.self) { sym in
                                    Button {
                                        iconName = sym
                                        HapticsManager.shared.softTap()
                                    } label: {
                                        Image(systemName: sym)
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundColor(iconName == sym ? .white : PulseTheme.inkPrimary)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 42)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(iconName == sym ? energy.color : PulseTheme.card)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                            .stroke(PulseTheme.border, lineWidth: 1)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Save & Delete buttons
                        VStack(spacing: 10) {
                            Button {
                                saveAndClose()
                            } label: {
                                Text(existingBlock == nil ? store.t("Place Block in Today", "放入今日时间轴") : store.t("Save Changes", "保存修改"))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(TactileButtonStyle(fill: energy.color, shadow: energy.deepColor))
                            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .opacity(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1.0)

                            if let existing = existingBlock {
                                Button(role: .destructive) {
                                    store.deleteBlock(existing.id)
                                    dismiss()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "trash")
                                        Text(store.t("Delete Block", "删除该积木"))
                                    }
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(PulseTheme.terracottaDeep)
                                    .padding(.vertical, 8)
                                }
                            }
                        }
                        .padding(.top, 6)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(existingBlock == nil ? store.t("New Time Block", "新建时间积木") : store.t("Edit Time Block", "编辑积木"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.t("Cancel", "取消")) {
                        dismiss()
                    }
                    .foregroundColor(PulseTheme.inkSecondary)
                }
            }
        }
        .onAppear {
            if let existing = existingBlock {
                title = existing.displayTitle(store.language)
                note = existing.displayNote(store.language)
                durationMinutes = existing.durationMinutes
                startHour = existing.startMinuteOfDay / 60
                startMinute = (existing.startMinuteOfDay % 60 / 15) * 15
                energy = existing.energy
                iconName = existing.iconName
            }
        }
    }

    private func saveAndClose() {
        let startMins = startHour * 60 + startMinute
        if var existing = existingBlock {
            let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.titleEn = trimmedTitle
            existing.titleZh = trimmedTitle
            existing.noteEn = trimmedNote
            existing.noteZh = trimmedNote
            existing.durationMinutes = durationMinutes
            existing.startMinuteOfDay = startMins
            existing.energy = energy
            existing.iconName = iconName
            store.updateBlock(existing)
        } else {
            store.addBlock(
                title: title,
                note: note,
                startMinuteOfDay: startMins,
                durationMinutes: durationMinutes,
                energy: energy,
                iconName: iconName
            )
        }
        dismiss()
    }
}

struct MicroStepPickerSheet: View {
    @EnvironmentObject var store: PulseStore
    @EnvironmentObject var timerEngine: FocusTimerEngine
    @Environment(\.dismiss) private var dismiss

    @State private var currentIndex: Int = 0

    private var prompt: MicroStepPrompt {
        let list = PulseStore.microStepPrompts
        return list[currentIndex % list.count]
    }

    var body: some View {
        NavigationView {
            ZStack {
                PulseBackgroundView(accent: PulseTheme.amber)

                VStack(spacing: 22) {
                    Spacer(minLength: 8)

                    ZStack {
                        Circle()
                            .fill(prompt.energy.softColor)
                            .frame(width: 96, height: 96)
                            .overlay(
                                Circle()
                                    .stroke(prompt.energy.color.opacity(0.4), lineWidth: 2)
                            )
                        Image(systemName: prompt.iconName)
                            .font(.system(size: 38, weight: .bold))
                            .foregroundColor(prompt.energy.deepColor)
                    }

                    VStack(spacing: 10) {
                        Text(store.t("JUST ONE TINY 2-MIN STEP", "只需 1 个 2 分钟微动作"))
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.amberDeep)
                            .tracking(1.0)

                        Text(store.t(prompt.title))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(PulseTheme.inkPrimary)
                            .multilineTextAlignment(.center)

                        Text(store.t(prompt.subtitle))
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }
                    .tactileCard(cornerRadius: 24, padding: 22)

                    VStack(spacing: 12) {
                        Button {
                            timerEngine.startTwoMinuteIgnition(
                                titleEn: prompt.title.en,
                                titleZh: prompt.title.zh,
                                energy: prompt.energy,
                                blockId: nil
                            )
                            dismiss()
                            store.selectedTab = .focus
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "flame.fill")
                                Text(store.t("Start 2-Min Ignition Now", "立刻启动 2 分钟微专注"))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(TactileButtonStyle(fill: PulseTheme.terracotta, shadow: PulseTheme.terracottaDeep))

                        Button {
                            HapticsManager.shared.dialTick(major: false)
                            SoundManager.shared.playDialTick(major: false)
                            currentIndex = (currentIndex + 1) % PulseStore.microStepPrompts.count
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text(store.t("Pick Another Gentle Step", "换一个更轻松的小步骤"))
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }
                .padding(.horizontal, 22)
            }
            .navigationTitle(store.t("Melt Paralysis", "告别启动卡壳"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.t("Close", "关闭")) {
                        dismiss()
                    }
                    .foregroundColor(PulseTheme.inkSecondary)
                }
            }
        }
    }
}
