import Foundation

enum EnergyTag: String, Codable, CaseIterable, Identifiable {
    case calm
    case flow
    case spark
    case recharge

    var id: String { rawValue }

    var label: LText {
        switch self {
        case .calm: return LText("Calm", "沉静")
        case .flow: return LText("Flow", "心流")
        case .spark: return LText("Spark", "灵感")
        case .recharge: return LText("Recharge", "回血")
        }
    }

    var subtitle: LText {
        switch self {
        case .calm: return LText("Low friction & steady", "低阻力 · 稳步推进")
        case .flow: return LText("Deep uninterrupted focus", "深度沉浸 · 屏蔽干扰")
        case .spark: return LText("Creative burst & ideation", "创意火花 · 主动输出")
        case .recharge: return LText("Rest, stretch & reset", "舒展回血 · 温柔减速")
        }
    }

    var iconName: String {
        switch self {
        case .calm: return "leaf.fill"
        case .flow: return "sparkles"
        case .spark: return "flame.fill"
        case .recharge: return "sun.max.fill"
        }
    }

    var primaryHex: UInt {
        switch self {
        case .calm: return 0x6A8E78      // Matte Sage
        case .flow: return 0x5E6B9C      // Soft Indigo
        case .spark: return 0xC86B4B     // Matte Terracotta
        case .recharge: return 0xDFA042  // Sunbeam Amber
        }
    }

    var deepHex: UInt {
        switch self {
        case .calm: return 0x4E6E5A
        case .flow: return 0x46517A
        case .spark: return 0x9F4E32
        case .recharge: return 0xB57C26
        }
    }

    var softHex: UInt {
        switch self {
        case .calm: return 0xEAF2EC
        case .flow: return 0xEBEEF7
        case .spark: return 0xF9ECE6
        case .recharge: return 0xFBF3E2
        }
    }
}

struct TimeBlock: Identifiable, Codable, Equatable {
    var id: UUID
    var titleEn: String
    var titleZh: String
    var noteEn: String
    var noteZh: String
    var startMinuteOfDay: Int
    var durationMinutes: Int
    var energy: EnergyTag
    var iconName: String
    var isCompleted: Bool
    var completedAt: Date?
    var actualFocusedMinutes: Int

    init(
        id: UUID = UUID(),
        titleEn: String,
        titleZh: String,
        noteEn: String = "",
        noteZh: String = "",
        startMinuteOfDay: Int,
        durationMinutes: Int,
        energy: EnergyTag,
        iconName: String = "circle.fill",
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        actualFocusedMinutes: Int = 0
    ) {
        self.id = id
        self.titleEn = titleEn
        self.titleZh = titleZh
        self.noteEn = noteEn
        self.noteZh = noteZh
        self.startMinuteOfDay = startMinuteOfDay
        self.durationMinutes = durationMinutes
        self.energy = energy
        self.iconName = iconName
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.actualFocusedMinutes = actualFocusedMinutes
    }

    func displayTitle(_ lang: AppLanguage) -> String {
        lang == .zhHans ? titleZh : titleEn
    }

    func displayNote(_ lang: AppLanguage) -> String {
        lang == .zhHans ? noteZh : noteEn
    }

    var endMinuteOfDay: Int {
        min(23 * 60 + 59, startMinuteOfDay + durationMinutes)
    }

    var startTimeString: String {
        Self.formatMinute(startMinuteOfDay)
    }

    var timeRangeString: String {
        "\(Self.formatMinute(startMinuteOfDay)) – \(Self.formatMinute(endMinuteOfDay))"
    }

    static func formatMinute(_ totalMinutes: Int) -> String {
        let clamped = max(0, min(23 * 60 + 59, totalMinutes))
        let h = clamped / 60
        let m = clamped % 60
        return String(format: "%02d:%02d", h, m)
    }
}

struct ParkedThought: Identifiable, Codable, Equatable {
    var id: UUID
    var text: String
    var createdAt: Date
    var suggestedEnergy: EnergyTag
    var suggestedDuration: Int

    init(
        id: UUID = UUID(),
        text: String,
        createdAt: Date = Date(),
        suggestedEnergy: EnergyTag = .calm,
        suggestedDuration: Int = 15
    ) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.suggestedEnergy = suggestedEnergy
        self.suggestedDuration = suggestedDuration
    }
}

struct RoutineBlockTemplate: Identifiable {
    let id: String
    let title: LText
    let note: LText
    let startMinuteOfDay: Int
    let durationMinutes: Int
    let energy: EnergyTag
    let iconName: String
}

struct RoutinePack: Identifiable {
    let id: String
    let name: LText
    let tagline: LText
    let badge: LText
    let iconName: String
    let accent: EnergyTag
    let blocks: [RoutineBlockTemplate]

    var totalMinutes: Int {
        blocks.reduce(0) { $0 + $1.durationMinutes }
    }
}

enum SoundscapeType: String, Codable, CaseIterable, Identifiable {
    case off
    case pinkRain
    case brownNoise
    case lofiDrone

    var id: String { rawValue }

    var label: LText {
        switch self {
        case .off: return LText("Silence", "静音")
        case .pinkRain: return LText("Pink Rain", "粉噪细雨")
        case .brownNoise: return LText("Brown Noise", "暖褐噪")
        case .lofiDrone: return LText("Lo-Fi Drone", "柔光低音")
        }
    }

    var subtitle: LText {
        switch self {
        case .off: return LText("Natural room quiet", "保留自然环境静谧")
        case .pinkRain: return LText("Soft textured rainfall", "轻柔雨滴与粉红噪声")
        case .brownNoise: return LText("Warm ADHD brain blanket", "低频包裹感，抚平思绪")
        case .lofiDrone: return LText("Gentle breathing synth pad", "柔和缓慢的模拟合成呼吸音")
        }
    }

    var iconName: String {
        switch self {
        case .off: return "speaker.slash.fill"
        case .pinkRain: return "cloud.rain.fill"
        case .brownNoise: return "wind"
        case .lofiDrone: return "waveform"
        }
    }

    var accent: EnergyTag {
        switch self {
        case .off: return .calm
        case .pinkRain: return .flow
        case .brownNoise: return .spark
        case .lofiDrone: return .recharge
        }
    }
}

enum ReceiptMood: String, Codable, CaseIterable, Identifiable {
    case steady
    case gentle
    case sparked
    case softLanding

    var id: String { rawValue }

    var stampText: LText {
        switch self {
        case .steady: return LText("STEADY FLOW", "稳步推进")
        case .gentle: return LText("GENTLE PACE", "温柔慢行")
        case .sparked: return LText("CREATIVE SPARK", "灵感在线")
        case .softLanding: return LText("SOFT LANDING", "平安着陆")
        }
    }

    var emoji: String {
        switch self {
        case .steady: return "🌿"
        case .gentle: return "☀️"
        case .sparked: return "✨"
        case .softLanding: return "🌙"
        }
    }

    var affirmation: LText {
        switch self {
        case .steady:
            return LText(
                "You showed up block by block. Progress counts even when it feels quiet.",
                "你一块一块稳稳搭好了今天。安静的前进，同样熠熠生辉。"
            )
        case .gentle:
            return LText(
                "Zero guilt today. Moving gently is still moving forward.",
                "今天零内耗。温柔地往前挪一步，也是了不起的推进。"
            )
        case .sparked:
            return LText(
                "Your curious mind lit up today. Rest well so tomorrow stays bright.",
                "今天的好奇心点亮了好多瞬间。好好休息，让明天继续发光。"
            )
        case .softLanding:
            return LText(
                "You made it through the day. Put down the rest—you did enough.",
                "你稳稳度过了今天。把没做完的先放下，你已经足够棒了。"
            )
        }
    }
}

enum ReceiptPaperTheme: String, Codable, CaseIterable, Identifiable {
    case classicCream
    case sageTint
    case warmKraft

    var id: String { rawValue }

    var label: LText {
        switch self {
        case .classicCream: return LText("Ivory Thermal", "经典热敏白")
        case .sageTint: return LText("Sage Paper", "清浅鼠尾草")
        case .warmKraft: return LText("Warm Sand", "复古暖米纸")
        }
    }

    var paperHex: UInt {
        switch self {
        case .classicCream: return 0xFFFDF8
        case .sageTint: return 0xF3F8F4
        case .warmKraft: return 0xFBF4E7
        }
    }

    var inkHex: UInt {
        switch self {
        case .classicCream: return 0x2C2621
        case .sageTint: return 0x233329
        case .warmKraft: return 0x3A2B1F
        }
    }
}

struct FocusSessionRecord: Identifiable, Codable, Equatable {
    var id: UUID
    var titleEn: String
    var titleZh: String
    var minutes: Int
    var energy: EnergyTag
    var completedAt: Date
    var wasIgnition: Bool

    init(
        id: UUID = UUID(),
        titleEn: String,
        titleZh: String,
        minutes: Int,
        energy: EnergyTag,
        completedAt: Date = Date(),
        wasIgnition: Bool = false
    ) {
        self.id = id
        self.titleEn = titleEn
        self.titleZh = titleZh
        self.minutes = minutes
        self.energy = energy
        self.completedAt = completedAt
        self.wasIgnition = wasIgnition
    }

    func displayTitle(_ lang: AppLanguage) -> String {
        lang == .zhHans ? titleZh : titleEn
    }
}

struct DailyHistoryEntry: Identifiable, Codable, Equatable {
    var id: String
    var weekdayEn: String
    var weekdayZh: String
    var minutes: Int
    var blocksCompleted: Int
    var isToday: Bool

    func weekday(_ lang: AppLanguage) -> String {
        lang == .zhHans ? weekdayZh : weekdayEn
    }
}

struct EnergyBreakdownItem: Identifiable, Equatable {
    let tag: EnergyTag
    let minutes: Int

    var id: String { tag.id }
}

struct MicroStepPrompt: Identifiable {
    let id: String
    let title: LText
    let subtitle: LText
    let iconName: String
    let energy: EnergyTag
}
