import SwiftUI

struct InsightsProTabView: View {
    @EnvironmentObject var store: PulseStore
    @EnvironmentObject var subscriptions: SubscriptionManager

    @State private var selectedPlanId: String = "com.cindy.PulseBlock.plus.yearly"
    @State private var showResetAlert: Bool = false

    private var maxHistoryMinutes: Int {
        max(60, store.sevenDayHistory.map { $0.minutes }.max() ?? 60)
    }

    var body: some View {
        ZStack {
            PulseBackgroundView(accent: PulseTheme.amber)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    PulseTopBar(
                        title: LText("Rhythm & Plus", "节奏统计与设置"),
                        subtitle: LText("Kind metrics · zero streak guilt", "温柔记录轨迹 · 告别断卡焦虑")
                    )

                    heroStatsRow
                    sevenDayChartCard
                    energyDistributionCard
                    pulseBlockPlusCard
                    preferencesCard

                    Spacer(minLength: 28)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .alert(
            store.t("Restore Sample Calm Day?", "恢复默认示例数据？"),
            isPresented: $showResetAlert
        ) {
            Button(store.t("Cancel", "取消"), role: .cancel) {}
            Button(store.t("Reset", "恢复示例"), role: .destructive) {
                store.resetToSampleData()
            }
        } message: {
            Text(store.t("This resets today's blocks, parked thoughts, and receipt log back to the fresh starter set.", "这将把今日积木、暂存箱和今日小票重置为初始温柔示例。"))
        }
    }

    private var heroStatsRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(PulseTheme.terracotta)
                    Text(store.t("CALM STREAK", "温柔连贯"))
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(store.streakDays)")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("days", "天"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }

                Text(store.t("Rest days never punish you", "休息日也不清零价值"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(PulseTheme.inkTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .tactileCard(cornerRadius: 20, padding: 15)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(PulseTheme.sage)
                    Text(store.t("7-DAY FOCUS", "近7日专注"))
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(store.weeklyTotalMinutes)")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(store.t("m", "分"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                }

                Text(store.t("Steady & unhurried", "不疾不徐，稳步积累"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(PulseTheme.inkTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .tactileCard(cornerRadius: 20, padding: 15)
        }
    }

    private var sevenDayChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("7-DAY CALM MINUTES", "7日安静专注曲线"))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundColor(PulseTheme.inkSecondary)
                        .tracking(0.8)
                    Text(store.t("Every focused minute counts equally", "每一分钟不被催促的专注都算数"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(PulseTheme.inkTertiary)
                }
                Spacer()
                Text(store.t("Avg \(store.weeklyTotalMinutes / 7)m", "日均 \(store.weeklyTotalMinutes / 7)分"))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(PulseTheme.sageDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(EnergyTag.calm.softColor))
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(store.sevenDayHistory) { day in
                    let heightFrac = CGFloat(day.minutes) / CGFloat(maxHistoryMinutes)
                    VStack(spacing: 6) {
                        Text("\(day.minutes)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(day.isToday ? PulseTheme.terracottaDeep : PulseTheme.inkTertiary)

                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(
                                day.isToday
                                    ? LinearGradient(colors: [PulseTheme.terracotta, PulseTheme.amber], startPoint: .top, endPoint: .bottom)
                                    : LinearGradient(colors: [PulseTheme.sage.opacity(0.75), PulseTheme.sage.opacity(0.45)], startPoint: .top, endPoint: .bottom)
                            )
                            .frame(height: max(14, heightFrac * 116))
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(day.isToday ? PulseTheme.terracottaDeep.opacity(0.4) : Color.clear, lineWidth: 1.2)
                            )

                        Text(day.weekday(store.language))
                            .font(.system(size: 11, weight: day.isToday ? .heavy : .semibold, design: .rounded))
                            .foregroundColor(day.isToday ? PulseTheme.inkPrimary : PulseTheme.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 162, alignment: .bottom)
        }
        .tactileCard(cornerRadius: 22, padding: 16)
    }

    private var energyDistributionCard: some View {
        let total = max(1, store.energyMinutesDistribution.reduce(0) { $0 + $1.minutes })
        return VStack(alignment: .leading, spacing: 11) {
            Text(store.t("TODAY'S ENERGY MIX", "今日能量分布"))
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(PulseTheme.inkSecondary)
                .tracking(0.8)

            ForEach(store.energyMinutesDistribution) { item in
                let ratio = CGFloat(item.minutes) / CGFloat(total)
                HStack(spacing: 10) {
                    EnergyBadgeView(energy: item.tag)
                        .frame(width: 96, alignment: .leading)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(item.tag.softColor)
                            Capsule()
                                .fill(item.tag.color)
                                .frame(width: item.minutes > 0 ? max(10, geo.size.width * ratio) : 0)
                        }
                    }
                    .frame(height: 10)

                    Text("\(item.minutes)\(store.t("m", "分"))")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.inkSecondary)
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
        .tactileCard(cornerRadius: 22, padding: 16)
    }

    private var pulseBlockPlusCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(PulseTheme.amber.opacity(0.24))
                        .frame(width: 42, height: 42)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.amberDeep)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("PulseBlock Plus", "PulseBlock · 慢屿 Plus"))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.inkPrimary)
                    Text(
                        subscriptions.isPlusActive
                            ? store.t("Active Member · Thank you!", "已解锁高阶版 · 感谢支持独立开发")
                            : store.t("Support calm, ad-free ADHD software", "无广告、无推送打扰，支持温柔工具持续进化")
                    )
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(PulseTheme.inkSecondary)
                }

                Spacer()
            }

            VStack(alignment: .leading, spacing: 6) {
                plusPerkRow(store.t("Unlimited custom routine packs & block presets", "无限自定义日常积木模板库"))
                plusPerkRow(store.t("All thermal receipt papers & seasonal mood stamps", "解锁全部热敏小票纸质与季节印章"))
                plusPerkRow(store.t("Extended 30-day calm archive & soundscape mixer", "30天安静专注档案与多轨环境音"))
            }

            if !subscriptions.isPlusActive {
                VStack(spacing: 8) {
                    ForEach(SubscriptionManager.fallbackPlans) { plan in
                        let selected = selectedPlanId == plan.id
                        let livePrice = subscriptions.products.first(where: { $0.id == plan.id })?.displayPrice
                        let displayPrice = livePrice ?? store.t(plan.priceEn, plan.priceZh)

                        Button {
                            selectedPlanId = plan.id
                            HapticsManager.shared.dialTick(major: false)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18))
                                    .foregroundColor(selected ? PulseTheme.terracotta : PulseTheme.inkTertiary)

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(store.t(plan.title))
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(PulseTheme.inkPrimary)
                                        if let badge = plan.badge {
                                            Text(store.t(badge))
                                                .font(.system(size: 9, weight: .black, design: .rounded))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(PulseTheme.terracotta))
                                        }
                                    }
                                    Text(store.t(plan.subtitle))
                                        .font(.system(size: 11, weight: .medium, design: .rounded))
                                        .foregroundColor(PulseTheme.inkSecondary)
                                }

                                Spacer()

                                Text(displayPrice)
                                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                                    .foregroundColor(PulseTheme.inkPrimary)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(selected ? PulseTheme.card : PulseTheme.cream)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(selected ? PulseTheme.terracotta : PulseTheme.border, lineWidth: selected ? 1.6 : 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    Task {
                        await subscriptions.purchase(productId: selectedPlanId)
                    }
                } label: {
                    HStack(spacing: 8) {
                        if subscriptions.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "sparkles")
                            Text(store.t("Unlock PulseBlock Plus", "开启慢屿 Plus 会员"))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: PulseTheme.terracotta, shadow: PulseTheme.terracottaDeep))
                .disabled(subscriptions.isLoading)

                HStack {
                    Spacer()
                    Button {
                        Task {
                            await subscriptions.restorePurchases()
                        }
                    } label: {
                        Text(store.t("Restore Purchases", "恢复已购项目"))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }

            if let note = subscriptions.statusNote {
                Text(store.t(note))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(PulseTheme.amberDeep)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(EnergyTag.recharge.softColor)
                    )
            }
        }
        .tactileCard(
            cornerRadius: 24,
            padding: 18,
            fill: Color(hex: 0xFDF8EE),
            borderColor: PulseTheme.amber.opacity(0.45)
        )
    }

    private func plusPerkRow(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13))
                .foregroundColor(PulseTheme.sage)
            Text(text)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(PulseTheme.inkPrimary)
        }
    }

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(store.t("PREFERENCES", "偏好设置"))
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(PulseTheme.inkSecondary)
                .tracking(0.8)

            HStack {
                Label(store.t("Language / 语言", "界面语言 / Language"), systemImage: "globe")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(PulseTheme.inkPrimary)
                Spacer()
                LanguageTogglePill()
            }

            Divider()

            Toggle(isOn: $store.soundEnabled) {
                Label(store.t("Mechanical Clicks & Soundscapes", "旋钮机械声与白噪环境音"), systemImage: "speaker.wave.2.fill")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(PulseTheme.inkPrimary)
            }
            .tint(PulseTheme.terracotta)

            Divider()

            Toggle(isOn: $store.hapticsEnabled) {
                Label(store.t("Tactile Dial Haptics", "拟物旋钮触感振动"), systemImage: "iphone.radiowaves.left.and.right")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(PulseTheme.inkPrimary)
            }
            .tint(PulseTheme.terracotta)

            Divider()

            Button {
                showResetAlert = true
            } label: {
                HStack {
                    Label(store.t("Reset to Calm Sample Data", "恢复默认示例数据"), systemImage: "arrow.counterclockwise")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(PulseTheme.terracottaDeep)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(PulseTheme.inkTertiary)
                }
            }
            .buttonStyle(.plain)
        }
        .tactileCard(cornerRadius: 22, padding: 16)
    }
}
