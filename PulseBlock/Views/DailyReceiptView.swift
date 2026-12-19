import SwiftUI
import UIKit

/// Authentic retro thermal paper zig-zag serrated top & bottom edge shape.
struct SerratedReceiptShape: Shape {
    var toothWidth: CGFloat = 12
    var toothHeight: CGFloat = 6

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let count = max(2, Int((rect.width / toothWidth).rounded()))
        let actualWidth = rect.width / CGFloat(count)

        path.move(to: CGPoint(x: rect.minX, y: rect.minY + toothHeight))

        // Top serrated edge
        for i in 0..<count {
            let xMid = rect.minX + (CGFloat(i) + 0.5) * actualWidth
            let xEnd = rect.minX + CGFloat(i + 1) * actualWidth
            path.addLine(to: CGPoint(x: xMid, y: rect.minY))
            path.addLine(to: CGPoint(x: xEnd, y: rect.minY + toothHeight))
        }

        // Right edge
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - toothHeight))

        // Bottom serrated edge (right to left)
        for i in stride(from: count - 1, through: 0, by: -1) {
            let xMid = rect.minX + (CGFloat(i) + 0.5) * actualWidth
            let xStart = rect.minX + CGFloat(i) * actualWidth
            path.addLine(to: CGPoint(x: xMid, y: rect.maxY))
            path.addLine(to: CGPoint(x: xStart, y: rect.maxY - toothHeight))
        }

        path.closeSubpath()
        return path
    }
}

/// Pure value-driven receipt view so SwiftUI ImageRenderer can export high-res PNG cleanly.
struct ThermalReceiptCard: View {
    let language: AppLanguage
    let sessions: [FocusSessionRecord]
    let totalMinutes: Int
    let energyDistribution: [EnergyBreakdownItem]
    let mood: ReceiptMood
    let paperTheme: ReceiptPaperTheme
    let date: Date

    private func t(_ en: String, _ zh: String) -> String {
        language == .zhHans ? zh : en
    }

    private var paperColor: Color { Color(hex: paperTheme.paperHex) }
    private var inkColor: Color { Color(hex: paperTheme.inkHex) }
    private var mutedInk: Color { inkColor.opacity(0.55) }

    private var formattedDate: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: date)
    }

    private var receiptNumber: String {
        let f = DateFormatter()
        f.dateFormat = "MMdd"
        return "#PB-\(f.string(from: date))"
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }

    var body: some View {
        VStack(spacing: 14) {
            // Header
            VStack(spacing: 5) {
                Text("✦  PULSEBLOCK · 慢屿专注  ✦")
                    .font(.system(size: 13, weight: .black, design: .monospaced))
                    .foregroundColor(inkColor)
                    .tracking(1.1)

                Text(t("ANTI-ANXIETY DAILY FOCUS RECEIPT", "零内耗 · 今日专注小票"))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(mutedInk)
                    .tracking(0.8)
            }
            .padding(.top, 10)

            dashedDivider

            // Date & Order metadata
            HStack {
                Text("\(t("DATE", "日期")): \(formattedDate)")
                Spacer()
                Text("\(t("ORDER", "编号")): \(receiptNumber)")
            }
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundColor(mutedInk)

            dashedDivider

            // Line items
            VStack(spacing: 9) {
                HStack {
                    Text(t("ITEM / FOCUS BLOCK", "专注积木项目"))
                    Spacer()
                    Text(t("CALM TIME", "时长"))
                }
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(mutedInk)

                if sessions.isEmpty {
                    HStack {
                        Text(t("Ready for your first gentle block", "随时开始今天第一块温柔积木"))
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(mutedInk)
                        Spacer()
                        Text("0m")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(mutedInk)
                    }
                    .padding(.vertical, 6)
                } else {
                    ForEach(sessions) { rec in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Circle()
                                .fill(rec.energy.color)
                                .frame(width: 7, height: 7)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(rec.displayTitle(language))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(inkColor)
                                    .lineLimit(1)

                                HStack(spacing: 6) {
                                    Text(timeFormatter.string(from: rec.completedAt))
                                    Text("·")
                                    Text(rec.energy.label.value(language))
                                    if rec.wasIgnition {
                                        Text("· 2m⚡")
                                    }
                                }
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundColor(mutedInk)
                            }

                            Spacer(minLength: 8)

                            Text("\(rec.minutes) \(t("MIN", "分"))")
                                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                                .foregroundColor(inkColor)
                        }
                    }
                }
            }

            dashedDivider

            // Total summary + Rubber Mood Stamp
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(t("TOTAL CALM FOCUS", "今日累计安静专注"))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(mutedInk)

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(totalMinutes)")
                            .font(.system(size: 32, weight: .black, design: .monospaced))
                            .foregroundColor(inkColor)
                        Text(t("MIN", "分钟"))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(mutedInk)
                    }

                    Text("\(sessions.count) \(t("blocks logged", "段专注已记录"))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(mutedInk)
                }

                Spacer()

                // Retro rotated rubber mood stamp
                VStack(spacing: 2) {
                    Text(mood.emoji)
                        .font(.system(size: 18))
                    Text(mood.stampText.value(language))
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(PulseTheme.terracottaDeep)
                        .tracking(0.6)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(PulseTheme.terracotta.opacity(0.75), style: StrokeStyle(lineWidth: 1.8, dash: [4, 2]))
                )
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.terracotta.opacity(0.08))
                )
                .rotationEffect(.degrees(-6))
            }

            // Energy Distribution Bar
            VStack(alignment: .leading, spacing: 7) {
                Text(t("ENERGY BALANCE", "今日能量构成"))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(mutedInk)

                energyBar

                HStack(spacing: 10) {
                    ForEach(energyDistribution) { item in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(item.tag.color)
                                .frame(width: 6, height: 6)
                            Text("\(item.tag.label.value(language)) \(item.minutes)m")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundColor(mutedInk)
                        }
                    }
                }
            }

            dashedDivider

            // Gentle affirmation
            Text("“\(mood.affirmation.value(language))”")
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundColor(inkColor.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 6)

            // Retro Barcode Canvas
            Canvas { context, size in
                let pattern: [CGFloat] = [2, 1, 3, 1, 1, 2, 4, 1, 2, 1, 3, 2, 1, 2, 1, 4, 1, 2, 1, 3, 1, 2, 2, 1, 3, 1, 2, 1, 4, 1, 2]
                let totalUnits: CGFloat = pattern.reduce(0, +) + CGFloat(pattern.count) * 1.4
                let unitW: CGFloat = size.width / totalUnits
                var cursorX: CGFloat = 0.0
                for barUnits in pattern {
                    let w: CGFloat = barUnits * unitW
                    let rect = CGRect(x: cursorX, y: 0.0, width: w, height: size.height)
                    context.fill(Path(rect), with: .color(inkColor.opacity(0.82)))
                    cursorX += w + (1.4 * unitW)
                }
            }
            .frame(height: 30)
            .padding(.horizontal, 16)
            .padding(.top, 2)

            Text(t("THANK YOU FOR BEING GENTLE TODAY · PULSEBLOCK", "感谢你今天温柔对待自己 · 慢屿专注"))
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(mutedInk)
                .tracking(0.6)
                .padding(.bottom, 12)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .background(
            SerratedReceiptShape(toothWidth: 13, toothHeight: 6)
                .fill(paperColor)
                .shadow(color: PulseTheme.dialShadow.opacity(0.14), radius: 14, x: 0, y: 8)
        )
    }

    private var dashedDivider: some View {
        Rectangle()
            .fill(Color.clear)
            .frame(height: 1)
            .overlay(
                GeometryReader { geo in
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: 0.5))
                        p.addLine(to: CGPoint(x: geo.size.width, y: 0.5))
                    }
                    .stroke(mutedInk.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }
            )
    }

    private var energyBar: some View {
        let sum = max(1, energyDistribution.reduce(0) { $0 + $1.minutes })
        return GeometryReader { geo in
            HStack(spacing: 3) {
                ForEach(energyDistribution) { item in
                    if item.minutes > 0 {
                        let ratio = CGFloat(item.minutes) / CGFloat(sum)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(item.tag.color)
                            .frame(width: max(8, (geo.size.width - 9) * ratio))
                    }
                }
                if energyDistribution.allSatisfy({ $0.minutes == 0 }) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(mutedInk.opacity(0.2))
                }
            }
        }
        .frame(height: 9)
    }
}

/// Framed high-res export poster canvas wrapping the ThermalReceiptCard for Xiaohongshu / TikTok sharing.
private struct ExportableReceiptPoster: View {
    let language: AppLanguage
    let sessions: [FocusSessionRecord]
    let totalMinutes: Int
    let energyDistribution: [EnergyBreakdownItem]
    let mood: ReceiptMood
    let paperTheme: ReceiptPaperTheme
    let date: Date

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0xF5EDE0), Color(hex: 0xE7EFE9)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            ThermalReceiptCard(
                language: language,
                sessions: sessions,
                totalMinutes: totalMinutes,
                energyDistribution: energyDistribution,
                mood: mood,
                paperTheme: paperTheme,
                date: date
            )
            .padding(28)
        }
        .frame(width: 400)
    }
}

private struct ShareImageItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let image: UIImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct DailyReceiptView: View {
    @EnvironmentObject var store: PulseStore

    @State private var shareItem: ShareImageItem? = nil

    var body: some View {
        ZStack {
            PulseBackgroundView(accent: PulseTheme.sage)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    PulseTopBar(
                        title: LText("Daily Receipt", "今日小票复盘"),
                        subtitle: LText("Print & share your calm wins", "打印今日专注小票 · 温柔留念")
                    )

                    // Mood stamp selector
                    VStack(alignment: .leading, spacing: 8) {
                        Text(store.t("MOOD STAMP", "选择今日印章"))
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                            .tracking(0.8)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ReceiptMood.allCases) { mood in
                                    let active = store.selectedMood == mood
                                    Button {
                                        store.selectedMood = mood
                                        HapticsManager.shared.dialTick(major: false)
                                        SoundManager.shared.playDialTick(major: false)
                                    } label: {
                                        HStack(spacing: 5) {
                                            Text(mood.emoji)
                                            Text(store.t(mood.stampText))
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundColor(active ? .white : PulseTheme.inkPrimary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(active ? PulseTheme.terracotta : PulseTheme.card)
                                                .overlay(
                                                    Capsule()
                                                        .stroke(active ? PulseTheme.terracottaDeep : PulseTheme.border, lineWidth: 1.1)
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Paper texture selector
                    HStack(spacing: 8) {
                        ForEach(ReceiptPaperTheme.allCases) { paper in
                            let active = store.selectedReceiptTheme == paper
                            Button {
                                store.selectedReceiptTheme = paper
                                HapticsManager.shared.softTap()
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(Color(hex: paper.paperHex))
                                        .frame(width: 14, height: 14)
                                        .overlay(Circle().stroke(PulseTheme.border, lineWidth: 1))
                                    Text(store.t(paper.label))
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(active ? PulseTheme.inkPrimary : PulseTheme.inkSecondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(active ? PulseTheme.card : PulseTheme.cardMuted.opacity(0.6))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(active ? PulseTheme.terracotta : PulseTheme.border, lineWidth: active ? 1.5 : 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // The iconic serrated thermal paper receipt
                    ThermalReceiptCard(
                        language: store.language,
                        sessions: store.sessionsToday,
                        totalMinutes: store.totalCalmMinutesToday,
                        energyDistribution: store.energyMinutesDistribution,
                        mood: store.selectedMood,
                        paperTheme: store.selectedReceiptTheme,
                        date: Date()
                    )
                    .padding(.vertical, 4)

                    // 1-Tap High-Res Export Action
                    Button {
                        exportHighResReceipt()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                            Text(store.t("Export High-Res Receipt PNG", "一键导出高清小票图片"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: PulseTheme.terracotta, shadow: PulseTheme.terracottaDeep))

                    Text(store.t("Rendered at 3x retina clarity — ready for Photos, Stories & Xiaohongshu.", "3倍超清热敏纸质感导出，可直接存相册或分享小红书 / 朋友圈。"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                        .multilineTextAlignment(.center)

                    Spacer(minLength: 26)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .sheet(item: $shareItem) { item in
            ActivityShareSheet(image: item.image)
        }
    }

    @MainActor
    private func exportHighResReceipt() {
        let poster = ExportableReceiptPoster(
            language: store.language,
            sessions: store.sessionsToday,
            totalMinutes: store.totalCalmMinutesToday,
            energyDistribution: store.energyMinutesDistribution,
            mood: store.selectedMood,
            paperTheme: store.selectedReceiptTheme,
            date: Date()
        )
        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3.0
        if let image = renderer.uiImage {
            HapticsManager.shared.success()
            SoundManager.shared.playParkPop()
            shareItem = ShareImageItem(image: image)
        } else {
            store.showToast("Could not render receipt image", "暂时无法生成小票图片")
        }
    }
}
