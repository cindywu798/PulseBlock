import Foundation
import SwiftUI

enum MainTab: Int, CaseIterable, Hashable {
    case timeline
    case focus
    case parking
    case receipt
    case insights
}

private struct PersistedPulseState: Codable {
    var language: AppLanguage
    var blocks: [TimeBlock]
    var parkedThoughts: [ParkedThought]
    var sessionsToday: [FocusSessionRecord]
    var priorHistory: [DailyHistoryEntry]
    var selectedMood: ReceiptMood
    var selectedReceiptTheme: ReceiptPaperTheme
    var streakDays: Int
}

@MainActor
final class PulseStore: ObservableObject {
    private static let storageKey = "PulseBlock.persistedState.v1"

    @Published var language: AppLanguage {
        didSet { save() }
    }
    @Published var blocks: [TimeBlock] {
        didSet { save() }
    }
    @Published var parkedThoughts: [ParkedThought] {
        didSet { save() }
    }
    @Published var sessionsToday: [FocusSessionRecord] {
        didSet { save() }
    }
    @Published var priorHistory: [DailyHistoryEntry] {
        didSet { save() }
    }
    @Published var selectedMood: ReceiptMood {
        didSet { save() }
    }
    @Published var selectedReceiptTheme: ReceiptPaperTheme {
        didSet { save() }
    }
    @Published var streakDays: Int {
        didSet { save() }
    }

    @Published var selectedTab: MainTab = .timeline
    @Published var toastMessage: String? = nil
    @Published var soundEnabled: Bool {
        didSet {
            SoundManager.shared.isMuted = !soundEnabled
        }
    }
    @Published var hapticsEnabled: Bool {
        didSet {
            HapticsManager.shared.isEnabled = hapticsEnabled
        }
    }

    private var toastWorkItem: DispatchWorkItem?
    private var isBootstrapping = true

    init() {
        self.soundEnabled = !SoundManager.shared.isMuted
        self.hapticsEnabled = HapticsManager.shared.isEnabled

        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(PersistedPulseState.self, from: data) {
            self.language = decoded.language
            self.blocks = decoded.blocks
            self.parkedThoughts = decoded.parkedThoughts
            self.sessionsToday = decoded.sessionsToday
            self.priorHistory = decoded.priorHistory
            self.selectedMood = decoded.selectedMood
            self.selectedReceiptTheme = decoded.selectedReceiptTheme
            self.streakDays = decoded.streakDays
        } else {
            self.language = AppLanguage.systemDefault
            self.blocks = Self.makeSampleBlocks()
            self.parkedThoughts = Self.makeSampleThoughts()
            self.sessionsToday = Self.makeSampleSessions()
            self.priorHistory = Self.makeSamplePriorHistory()
            self.selectedMood = .steady
            self.selectedReceiptTheme = .classicCream
            self.streakDays = 5
        }
        isBootstrapping = false
    }

    private func save() {
        guard !isBootstrapping else { return }
        let state = PersistedPulseState(
            language: language,
            blocks: blocks,
            parkedThoughts: parkedThoughts,
            sessionsToday: sessionsToday,
            priorHistory: priorHistory,
            selectedMood: selectedMood,
            selectedReceiptTheme: selectedReceiptTheme,
            streakDays: streakDays
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    // MARK: - Localization Helpers

    func t(_ en: String, _ zh: String) -> String {
        language == .zhHans ? zh : en
    }

    func t(_ text: LText) -> String {
        text.value(language)
    }

    func toggleLanguage() {
        language = language.toggled
        HapticsManager.shared.softTap()
        SoundManager.shared.playSoftTap()
    }

    func showToast(_ en: String, _ zh: String) {
        toastWorkItem?.cancel()
        toastMessage = t(en, zh)
        let work = DispatchWorkItem { [weak self] in
            self?.toastMessage = nil
        }
        toastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4, execute: work)
    }

    // MARK: - Derived Today Metrics

    var sortedBlocks: [TimeBlock] {
        blocks.sorted { $0.startMinuteOfDay < $1.startMinuteOfDay }
    }

    var completedBlockCount: Int {
        blocks.filter { $0.isCompleted }.count
    }

    var totalCalmMinutesToday: Int {
        let fromSessions = sessionsToday.reduce(0) { $0 + $1.minutes }
        if fromSessions > 0 {
            return fromSessions
        }
        return blocks.filter { $0.isCompleted }.reduce(0) { $0 + max($1.actualFocusedMinutes, $1.durationMinutes) }
    }

    var energyMinutesDistribution: [EnergyBreakdownItem] {
        var totals: [EnergyTag: Int] = [:]
        for tag in EnergyTag.allCases {
            totals[tag] = 0
        }
        for session in sessionsToday {
            totals[session.energy, default: 0] += session.minutes
        }
        return EnergyTag.allCases.map { EnergyBreakdownItem(tag: $0, minutes: totals[$0] ?? 0) }
    }

    var sevenDayHistory: [DailyHistoryEntry] {
        let todayEntry = DailyHistoryEntry(
            id: "today",
            weekdayEn: "Today",
            weekdayZh: "今日",
            minutes: totalCalmMinutesToday,
            blocksCompleted: completedBlockCount,
            isToday: true
        )
        return priorHistory + [todayEntry]
    }

    var weeklyTotalMinutes: Int {
        sevenDayHistory.reduce(0) { $0 + $1.minutes }
    }

    // MARK: - Time Block CRUD

    func addBlock(
        title: String,
        note: String,
        startMinuteOfDay: Int,
        durationMinutes: Int,
        energy: EnergyTag,
        iconName: String
    ) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return }
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let block = TimeBlock(
            titleEn: cleanTitle,
            titleZh: cleanTitle,
            noteEn: cleanNote,
            noteZh: cleanNote,
            startMinuteOfDay: startMinuteOfDay,
            durationMinutes: durationMinutes,
            energy: energy,
            iconName: iconName
        )
        blocks.append(block)
        HapticsManager.shared.tap()
        SoundManager.shared.playParkPop()
        showToast("Block added to today's rhythm", "已将积木放入今日节奏")
    }

    func updateBlock(_ updated: TimeBlock) {
        if let idx = blocks.firstIndex(where: { $0.id == updated.id }) {
            blocks[idx] = updated
            HapticsManager.shared.softTap()
            showToast("Block updated", "积木已更新")
        }
    }

    func deleteBlock(_ id: UUID) {
        blocks.removeAll { $0.id == id }
        HapticsManager.shared.softTap()
        showToast("Block removed gently", "已轻轻移除该积木")
    }

    func toggleBlockCompletion(_ id: UUID) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[idx].isCompleted.toggle()
        if blocks[idx].isCompleted {
            blocks[idx].completedAt = Date()
            let mins = max(blocks[idx].actualFocusedMinutes, blocks[idx].durationMinutes)
            blocks[idx].actualFocusedMinutes = mins
            let alreadyLogged = sessionsToday.contains {
                $0.titleEn == blocks[idx].titleEn && $0.minutes == mins
            }
            if !alreadyLogged {
                sessionsToday.append(
                    FocusSessionRecord(
                        titleEn: blocks[idx].titleEn,
                        titleZh: blocks[idx].titleZh,
                        minutes: mins,
                        energy: blocks[idx].energy,
                        completedAt: Date(),
                        wasIgnition: mins <= 2
                    )
                )
            }
            HapticsManager.shared.success()
            SoundManager.shared.playGentleComplete()
            showToast("Nice! Added to your Daily Receipt", "太棒了！已印入今日专注小票")
        } else {
            blocks[idx].completedAt = nil
            HapticsManager.shared.softTap()
            SoundManager.shared.playSoftTap()
        }
    }

    func recordCompletedFocus(
        titleEn: String,
        titleZh: String,
        minutes: Int,
        energy: EnergyTag,
        blockId: UUID?,
        wasIgnition: Bool
    ) {
        let loggedMins = max(1, minutes)
        sessionsToday.append(
            FocusSessionRecord(
                titleEn: titleEn,
                titleZh: titleZh,
                minutes: loggedMins,
                energy: energy,
                completedAt: Date(),
                wasIgnition: wasIgnition
            )
        )
        if let bid = blockId, let idx = blocks.firstIndex(where: { $0.id == bid }) {
            blocks[idx].isCompleted = true
            blocks[idx].completedAt = Date()
            blocks[idx].actualFocusedMinutes += loggedMins
        }
        HapticsManager.shared.success()
        SoundManager.shared.playGentleComplete()
        showToast("+\(loggedMins)m logged to your Daily Receipt", "+\(loggedMins)分钟 已写入今日小票")
    }

    // MARK: - Thought Parking Lot

    func parkThought(_ text: String, energy: EnergyTag = .calm, duration: Int = 15) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        let item = ParkedThought(
            text: cleaned,
            createdAt: Date(),
            suggestedEnergy: energy,
            suggestedDuration: duration
        )
        parkedThoughts.insert(item, at: 0)
        HapticsManager.shared.tap()
        SoundManager.shared.playParkPop()
        showToast("Parked safely — mind stays clear", "已安全暂存，大脑恢复轻盈")
    }

    func convertThoughtToBlock(_ thought: ParkedThought) {
        let nextStart: Int
        if let lastEnd = sortedBlocks.last?.endMinuteOfDay {
            nextStart = min(22 * 60, ((lastEnd + 14) / 15) * 15)
        } else {
            nextStart = 10 * 60
        }
        let block = TimeBlock(
            titleEn: thought.text,
            titleZh: thought.text,
            noteEn: "From Parking Lot",
            noteZh: "来自灵感暂存箱",
            startMinuteOfDay: nextStart,
            durationMinutes: thought.suggestedDuration,
            energy: thought.suggestedEnergy,
            iconName: thought.suggestedEnergy.iconName
        )
        blocks.append(block)
        parkedThoughts.removeAll { $0.id == thought.id }
        HapticsManager.shared.success()
        SoundManager.shared.playParkPop()
        showToast("Turned into a time block!", "已转为今日时间积木！")
    }

    func dismissThought(_ id: UUID) {
        parkedThoughts.removeAll { $0.id == id }
        HapticsManager.shared.softTap()
        SoundManager.shared.playSoftTap()
        showToast("Let go gently", "已轻轻放下")
    }

    // MARK: - Routine Packs

    func applyRoutinePack(_ pack: RoutinePack, replaceToday: Bool) {
        let newBlocks = pack.blocks.map { tpl in
            TimeBlock(
                titleEn: tpl.title.en,
                titleZh: tpl.title.zh,
                noteEn: tpl.note.en,
                noteZh: tpl.note.zh,
                startMinuteOfDay: tpl.startMinuteOfDay,
                durationMinutes: tpl.durationMinutes,
                energy: tpl.energy,
                iconName: tpl.iconName
            )
        }
        if replaceToday {
            blocks = newBlocks
        } else {
            blocks.append(contentsOf: newBlocks)
        }
        HapticsManager.shared.success()
        SoundManager.shared.playGentleComplete()
        selectedTab = .timeline
        showToast(
            "Loaded \"\(pack.name.en)\" into Today",
            "已将「\(pack.name.zh)」铺入今日积木"
        )
    }

    func resetToSampleData() {
        blocks = Self.makeSampleBlocks()
        parkedThoughts = Self.makeSampleThoughts()
        sessionsToday = Self.makeSampleSessions()
        priorHistory = Self.makeSamplePriorHistory()
        selectedMood = .steady
        selectedReceiptTheme = .classicCream
        streakDays = 5
        HapticsManager.shared.tap()
        SoundManager.shared.playSoftTap()
        showToast("Fresh calm sample day restored", "已恢复默认示例与清净节奏")
    }

    // MARK: - Static Curated Libraries

    static let curatedRoutinePacks: [RoutinePack] = [
        RoutinePack(
            id: "adhd-gentle-morning",
            name: LText("ADHD Gentle Morning", "ADHD 温柔晨间启动"),
            tagline: LText("Zero-friction runway from wake-up to first focus win", "低阻力丝滑开机，摆脱早起拖延与大脑卡壳"),
            badge: LText("4 Blocks · 65m", "4块积木 · 65分钟"),
            iconName: "sun.max.fill",
            accent: .recharge,
            blocks: [
                RoutineBlockTemplate(
                    id: "gm-1",
                    title: LText("Water & Sunlight", "喝水与晒光 5 分钟"),
                    note: LText("Open curtains, 1 glass of water, no scrolling", "拉开窗帘，喝一杯温水，先不刷手机"),
                    startMinuteOfDay: 8 * 60 + 30,
                    durationMinutes: 5,
                    energy: .recharge,
                    iconName: "sun.max.fill"
                ),
                RoutineBlockTemplate(
                    id: "gm-2",
                    title: LText("Desk Reset & Coffee", "清理桌面与泡杯热饮"),
                    note: LText("Clear 3 items so your eyes feel calm", "只需移走桌上 3 件杂物，给视线留白"),
                    startMinuteOfDay: 8 * 60 + 40,
                    durationMinutes: 15,
                    energy: .calm,
                    iconName: "cup.and.saucer.fill"
                ),
                RoutineBlockTemplate(
                    id: "gm-3",
                    title: LText("One Ugly First Draft", "允许不完美的初稿冲刺"),
                    note: LText("Start with 2-min ignition; messy is magic", "用2分钟无痛启动，写得乱也算赢"),
                    startMinuteOfDay: 9 * 60 + 5,
                    durationMinutes: 25,
                    energy: .spark,
                    iconName: "paintbrush.fill"
                ),
                RoutineBlockTemplate(
                    id: "gm-4",
                    title: LText("Quick Inbox Triage", "轻量清空收件箱"),
                    note: LText("Reply to 3 urgent messages, park the rest", "只回3条重要消息，其余丢进暂存箱"),
                    startMinuteOfDay: 9 * 60 + 40,
                    durationMinutes: 20,
                    energy: .calm,
                    iconName: "envelope.fill"
                )
            ]
        ),
        RoutinePack(
            id: "deep-work-90",
            name: LText("Deep Work 90m", "90分钟深度创作流"),
            tagline: LText("Two sculpted focus blocks cushioned by a true brain breather", "两段黄金沉浸块，中间嵌入呼吸回血"),
            badge: LText("3 Blocks · 105m", "3块积木 · 105分钟"),
            iconName: "sparkles",
            accent: .flow,
            blocks: [
                RoutineBlockTemplate(
                    id: "dw-1",
                    title: LText("Deep Flow Block I", "深度创作第一段"),
                    note: LText("Single tab open + Warm Brown Noise", "只留一个窗口 + 开启暖褐白噪"),
                    startMinuteOfDay: 10 * 60,
                    durationMinutes: 45,
                    energy: .flow,
                    iconName: "sparkles"
                ),
                RoutineBlockTemplate(
                    id: "dw-2",
                    title: LText("Screen-Free Walk", "离屏散步与远眺"),
                    note: LText("Let diffuse thinking connect the dots", "让大脑发呆 15 分钟，灵感会自动连线"),
                    startMinuteOfDay: 10 * 60 + 50,
                    durationMinutes: 15,
                    energy: .recharge,
                    iconName: "figure.walk"
                ),
                RoutineBlockTemplate(
                    id: "dw-3",
                    title: LText("Deep Flow Block II", "深度打磨第二段"),
                    note: LText("Wrap & polish one tangible milestone", "收尾打磨，产出一个看得见的小成果"),
                    startMinuteOfDay: 11 * 60 + 10,
                    durationMinutes: 45,
                    energy: .flow,
                    iconName: "paintbrush.fill"
                )
            ]
        ),
        RoutinePack(
            id: "exam-study-sprint",
            name: LText("Exam Study Sprint", "考试复习轻冲刺"),
            tagline: LText("Active recall cycles paced to avoid study fatigue", "主动回忆短节奏，告别久坐走神与焦虑"),
            badge: LText("4 Blocks · 85m", "4块积木 · 85分钟"),
            iconName: "book.fill",
            accent: .spark,
            blocks: [
                RoutineBlockTemplate(
                    id: "es-1",
                    title: LText("Chapter Skim & Map", "章节速览画框架"),
                    note: LText("Highlight 5 anchor concepts first", "先圈出 5 个核心锚点概念"),
                    startMinuteOfDay: 14 * 60,
                    durationMinutes: 15,
                    energy: .calm,
                    iconName: "book.fill"
                ),
                RoutineBlockTemplate(
                    id: "es-2",
                    title: LText("Practice Problem Set", "真题手感实战"),
                    note: LText("Close notes, test recall without judgement", "合上笔记做题，做错就是发现宝藏"),
                    startMinuteOfDay: 14 * 60 + 20,
                    durationMinutes: 30,
                    energy: .spark,
                    iconName: "flame.fill"
                ),
                RoutineBlockTemplate(
                    id: "es-3",
                    title: LText("Stretch & Hydrate", "起身拉伸与补水"),
                    note: LText("Roll shoulders, breathe slowly 5 times", "活动肩颈，慢慢做 5 次深呼吸"),
                    startMinuteOfDay: 14 * 60 + 55,
                    durationMinutes: 15,
                    energy: .recharge,
                    iconName: "figure.walk"
                ),
                RoutineBlockTemplate(
                    id: "es-4",
                    title: LText("Error Review Flash", "错题复盘与口述总结"),
                    note: LText("Explain tough ideas out loud simply", "试着用大白话把难点讲给自己听"),
                    startMinuteOfDay: 15 * 60 + 15,
                    durationMinutes: 25,
                    energy: .flow,
                    iconName: "lightbulb.fill"
                )
            ]
        ),
        RoutinePack(
            id: "evening-unwind",
            name: LText("Evening Unwind", "夜间减速卸压仪式"),
            tagline: LText("Close open mental loops and print your daily receipt", "清空大脑待办缓存，印好小票安心入眠"),
            badge: LText("3 Blocks · 45m", "3块积木 · 45分钟"),
            iconName: "moon.stars.fill",
            accent: .calm,
            blocks: [
                RoutineBlockTemplate(
                    id: "eu-1",
                    title: LText("Brain Dump & Receipt", "大脑清仓与今日小票"),
                    note: LText("Park tomorrow's worries; celebrate today", "把明天的杂念丢进暂存箱，夸夸今天的自己"),
                    startMinuteOfDay: 20 * 60 + 30,
                    durationMinutes: 15,
                    energy: .calm,
                    iconName: "doc.text.fill"
                ),
                RoutineBlockTemplate(
                    id: "eu-2",
                    title: LText("Warm Shower & Tea", "热水澡与无咖啡因热茶"),
                    note: LText("Signal your nervous system it is safe to rest", "给神经系统发送「可以下班了」的信号"),
                    startMinuteOfDay: 20 * 60 + 50,
                    durationMinutes: 15,
                    energy: .recharge,
                    iconName: "cup.and.saucer.fill"
                ),
                RoutineBlockTemplate(
                    id: "eu-3",
                    title: LText("Paper Book & Soft Light", "暖灯纸质阅读"),
                    note: LText("10 cozy pages with Pink Rain soundscape", "伴着粉噪细雨，安安静静翻 10 页书"),
                    startMinuteOfDay: 21 * 60 + 15,
                    durationMinutes: 15,
                    energy: .calm,
                    iconName: "moon.stars.fill"
                )
            ]
        )
    ]

    static let microStepPrompts: [MicroStepPrompt] = [
        MicroStepPrompt(
            id: "ms-1",
            title: LText("Open Just One Tab & Title It", "只打开一个页面，写下标题"),
            subtitle: LText("You don't need to finish—just touch the starting line for 2 minutes.", "不需要做完，只要轻轻触碰起跑线 2 分钟就好。"),
            iconName: "sparkles",
            energy: .spark
        ),
        MicroStepPrompt(
            id: "ms-2",
            title: LText("Drink 3 Sips of Water & Breathe", "喝三口温水，放慢呼吸"),
            subtitle: LText("Reset a racing nervous system before picking your tiniest block.", "先把紧绷的神经松下来，再选最小的一块积木。"),
            iconName: "leaf.fill",
            energy: .calm
        ),
        MicroStepPrompt(
            id: "ms-3",
            title: LText("Write One Intentionally Messy Sentence", "故意写一句粗糙的草稿"),
            subtitle: LText("Perfectionism causes paralysis. A bad draft beats a blank page every time.", "完美主义最容易卡壳，先写一句“丑草稿”就赢了。"),
            iconName: "pencil",
            energy: .flow
        ),
        MicroStepPrompt(
            id: "ms-4",
            title: LText("Clear 3 Items From Your Desk", "把桌面上的 3 件杂物归位"),
            subtitle: LText("Visual clutter drains ADHD working memory. Create a tiny calm island.", "视线里的杂乱会消耗工作记忆，先清出一小片留白。"),
            iconName: "sun.max.fill",
            energy: .recharge
        ),
        MicroStepPrompt(
            id: "ms-5",
            title: LText("Reply to Just One Short Message", "只回复一条最短的消息"),
            subtitle: LText("Close one small open loop to earn an instant hit of calm relief.", "关掉一个微小的待办循环，立刻收获轻松感。"),
            iconName: "envelope.fill",
            energy: .calm
        ),
        MicroStepPrompt(
            id: "ms-6",
            title: LText("Stand Up & Roll Your Shoulders", "站起来轻轻转动双肩"),
            subtitle: LText("Unlock frozen posture for 120 seconds, then decide gently what's next.", "帮僵住的身体解冻 120 秒，再温和地决定下一步。"),
            iconName: "figure.walk",
            energy: .recharge
        )
    ]

    // MARK: - Sample Data Builders

    static func makeSampleBlocks() -> [TimeBlock] {
        [
            TimeBlock(
                titleEn: "Morning Ritual",
                titleZh: "晨间慢启仪式",
                noteEn: "Warm water, open blinds, set 1 kind intention",
                noteZh: "一杯温水、拉开窗帘，定下一个温柔的今日意图",
                startMinuteOfDay: 8 * 60 + 30,
                durationMinutes: 15,
                energy: .calm,
                iconName: "cup.and.saucer.fill",
                isCompleted: true,
                completedAt: Date().addingTimeInterval(-7200),
                actualFocusedMinutes: 15
            ),
            TimeBlock(
                titleEn: "Deep Creative Sprint",
                titleZh: "深度创作冲刺",
                noteEn: "Single focus tab + Warm Brown Noise blanket",
                noteZh: "单窗口沉浸 + 开启暖褐白噪屏蔽杂念",
                startMinuteOfDay: 9 * 60 + 15,
                durationMinutes: 45,
                energy: .flow,
                iconName: "paintbrush.fill",
                isCompleted: true,
                completedAt: Date().addingTimeInterval(-3600),
                actualFocusedMinutes: 45
            ),
            TimeBlock(
                titleEn: "Walk & Stretch",
                titleZh: "午间漫步与拉伸",
                noteEn: "Step away from screens for fresh sunlight",
                noteZh: "离开屏幕 15 分钟，晒晒太阳松松肩膀",
                startMinuteOfDay: 11 * 60 + 30,
                durationMinutes: 15,
                energy: .recharge,
                iconName: "figure.walk",
                isCompleted: false
            ),
            TimeBlock(
                titleEn: "Inbox Sweep",
                titleZh: "轻量清空收件箱",
                noteEn: "Clear top 5 messages; park the rest for later",
                noteZh: "只处理最紧要的 5 条消息，其余放入暂存箱",
                startMinuteOfDay: 14 * 60,
                durationMinutes: 25,
                energy: .spark,
                iconName: "envelope.fill",
                isCompleted: false
            ),
            TimeBlock(
                titleEn: "Wind-Down",
                titleZh: "晚间减速放空",
                noteEn: "Review your daily thermal receipt & exhale",
                noteZh: "打印今日专注小票，温柔合上这一天",
                startMinuteOfDay: 20 * 60 + 30,
                durationMinutes: 20,
                energy: .calm,
                iconName: "moon.stars.fill",
                isCompleted: false
            )
        ]
    }

    static func makeSampleThoughts() -> [ParkedThought] {
        [
            ParkedThought(
                text: "Buy oat milk & ceremonial matcha / 周末补货燕麦奶和抹茶粉",
                createdAt: Date().addingTimeInterval(-5400),
                suggestedEnergy: .calm,
                suggestedDuration: 15
            ),
            ParkedThought(
                text: "Sketch minimal poster idea for studio / 画一张工作室极简海报草图",
                createdAt: Date().addingTimeInterval(-2800),
                suggestedEnergy: .spark,
                suggestedDuration: 25
            ),
            ParkedThought(
                text: "Reply to Maya's coffee invite / 回复朋友约咖啡的留言",
                createdAt: Date().addingTimeInterval(-900),
                suggestedEnergy: .recharge,
                suggestedDuration: 5
            )
        ]
    }

    static func makeSampleSessions() -> [FocusSessionRecord] {
        [
            FocusSessionRecord(
                titleEn: "Morning Ritual",
                titleZh: "晨间慢启仪式",
                minutes: 15,
                energy: .calm,
                completedAt: Date().addingTimeInterval(-7200),
                wasIgnition: false
            ),
            FocusSessionRecord(
                titleEn: "Deep Creative Sprint",
                titleZh: "深度创作冲刺",
                minutes: 45,
                energy: .flow,
                completedAt: Date().addingTimeInterval(-3600),
                wasIgnition: false
            )
        ]
    }

    static func makeSamplePriorHistory() -> [DailyHistoryEntry] {
        [
            DailyHistoryEntry(id: "d-6", weekdayEn: "Mon", weekdayZh: "周一", minutes: 45, blocksCompleted: 3, isToday: false),
            DailyHistoryEntry(id: "d-5", weekdayEn: "Tue", weekdayZh: "周二", minutes: 70, blocksCompleted: 4, isToday: false),
            DailyHistoryEntry(id: "d-4", weekdayEn: "Wed", weekdayZh: "周三", minutes: 55, blocksCompleted: 3, isToday: false),
            DailyHistoryEntry(id: "d-3", weekdayEn: "Thu", weekdayZh: "周四", minutes: 90, blocksCompleted: 5, isToday: false),
            DailyHistoryEntry(id: "d-2", weekdayEn: "Fri", weekdayZh: "周五", minutes: 65, blocksCompleted: 4, isToday: false),
            DailyHistoryEntry(id: "d-1", weekdayEn: "Sat", weekdayZh: "周六", minutes: 50, blocksCompleted: 3, isToday: false)
        ]
    }
}
