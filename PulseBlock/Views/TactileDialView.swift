import SwiftUI

struct TactileDialView: View {
    @EnvironmentObject var store: PulseStore

    let selectedMinutes: Int
    let remainingText: String
    let progress: Double
    let isRunning: Bool
    let isPaused: Bool
    let isIgnitionMode: Bool
    let accentColor: Color
    let accentDeepColor: Color
    let onSelectMinutes: (Int) -> Void

    @State private var breatheScale: CGFloat = 1.0
    @State private var lastDraggedMinute: Int = 25

    private let minMinutes: Int = 2
    private let maxMinutes: Int = 90

    private var knobAngleRadians: Double {
        let ratio: Double
        if isRunning || isPaused {
            ratio = max(0.0, min(1.0, 1.0 - progress))
        } else {
            let span = Double(maxMinutes - minMinutes)
            ratio = Double(selectedMinutes - minMinutes) / span
        }
        return ratio * 2.0 * Double.pi - (Double.pi / 2.0)
    }

    private var activeFillFraction: Double {
        if isRunning || isPaused {
            return max(0.0, min(1.0, 1.0 - progress))
        }
        let span = Double(maxMinutes - minMinutes)
        return max(0.02, min(1.0, Double(selectedMinutes - minMinutes) / span))
    }

    var body: some View {
        ZStack {
            // Live breathing halo ring when actively focusing
            Circle()
                .stroke(
                    accentColor.opacity(isRunning ? 0.28 : 0.08),
                    lineWidth: isRunning ? 14 : 4
                )
                .frame(width: 284, height: 284)
                .scaleEffect(isRunning ? breatheScale : 1.0)
                .opacity(isRunning ? 0.9 : 0.4)

            // Outer matte ceramic shell
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xFDF9F1), Color(hex: 0xEAE0CE)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 268, height: 268)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.8), lineWidth: 2)
                )
                .shadow(color: PulseTheme.dialShadow.opacity(0.14), radius: 18, x: 0, y: 12)
                .shadow(color: Color.white.opacity(0.85), radius: 8, x: -4, y: -4)

            // Precision radial tick marks & active arc drawn in Canvas
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2.0, y: size.height / 2.0)
                let tickOuter: CGFloat = 120.0
                let tickCount: Int = 60
                let fillFrac: Double = activeFillFraction

                // Subtle recessed track ring
                var trackPath = Path()
                trackPath.addArc(
                    center: center,
                    radius: 105.0,
                    startAngle: .degrees(0),
                    endAngle: .degrees(360),
                    clockwise: false
                )
                context.stroke(
                    trackPath,
                    with: .color(PulseTheme.border.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 5.0, lineCap: .round)
                )

                // Active progress / selected minutes arc
                let endDeg: Double = -90.0 + (360.0 * fillFrac)
                var activePath = Path()
                activePath.addArc(
                    center: center,
                    radius: 105.0,
                    startAngle: .degrees(-90.0),
                    endAngle: .degrees(endDeg),
                    clockwise: false
                )
                context.stroke(
                    activePath,
                    with: .color(accentColor),
                    style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                )

                // 60 Braun-style radial debossed ticks
                for index in 0..<tickCount {
                    let frac: Double = Double(index) / Double(tickCount)
                    let angle: Double = frac * 2.0 * Double.pi - (Double.pi / 2.0)
                    let isMajor: Bool = (index % 5 == 0)
                    let length: CGFloat = isMajor ? 11.0 : 6.0
                    let innerR: CGFloat = tickOuter - length

                    let x1: CGFloat = center.x + CGFloat(cos(angle)) * innerR
                    let y1: CGFloat = center.y + CGFloat(sin(angle)) * innerR
                    let x2: CGFloat = center.x + CGFloat(cos(angle)) * tickOuter
                    let y2: CGFloat = center.y + CGFloat(sin(angle)) * tickOuter

                    var tick = Path()
                    tick.move(to: CGPoint(x: x1, y: y1))
                    tick.addLine(to: CGPoint(x: x2, y: y2))

                    let isLit: Bool = frac <= fillFrac + 0.005
                    let strokeColor: Color = isLit
                        ? (isMajor ? accentDeepColor : accentColor.opacity(0.85))
                        : PulseTheme.inkTertiary.opacity(isMajor ? 0.55 : 0.30)
                    let width: CGFloat = isMajor ? 2.2 : 1.2
                    context.stroke(tick, with: .color(strokeColor), style: StrokeStyle(lineWidth: width, lineCap: .round))
                }
            }
            .frame(width: 268, height: 268)

            // Center tactile matte rotary puck
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xFFFDF8), Color(hex: 0xEFE5D4)],
                            center: .topLeading,
                            startRadius: 16,
                            endRadius: 120
                        )
                    )
                    .frame(width: 184, height: 184)
                    .overlay(
                        Circle()
                            .stroke(PulseTheme.border.opacity(0.9), lineWidth: 1.5)
                    )
                    .shadow(color: PulseTheme.dialShadow.opacity(0.11), radius: 10, x: 0, y: 6)

                // Tactile brass/terracotta indicator pip on the rotary rim
                let notchRadius: CGFloat = 78.0
                let notchX = CGFloat(cos(knobAngleRadians)) * notchRadius
                let notchY = CGFloat(sin(knobAngleRadians)) * notchRadius

                Circle()
                    .fill(accentColor)
                    .frame(width: 14, height: 14)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.85), lineWidth: 2)
                    )
                    .shadow(color: accentDeepColor.opacity(0.45), radius: 3, y: 1)
                    .offset(x: notchX, y: notchY)

                // Digital readout in the center of the physical dial
                VStack(spacing: 4) {
                    if isIgnitionMode {
                        Text(store.t("2-MIN IGNITION", "2分钟无痛启动"))
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.amberDeep)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(EnergyTag.recharge.softColor))
                    } else if isRunning {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(accentColor)
                                .frame(width: 6, height: 6)
                            Text(store.t("IN FOCUS", "专注中"))
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundColor(accentDeepColor)
                                .tracking(0.8)
                        }
                    } else if isPaused {
                        Text(store.t("PAUSED", "已暂停"))
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.inkSecondary)
                            .tracking(0.8)
                    } else {
                        Text(store.t("TWIST DIAL", "拖动旋转刻度"))
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.inkTertiary)
                            .tracking(0.8)
                    }

                    Text(isRunning || isPaused ? remainingText : String(format: "%02d:00", selectedMinutes))
                        .font(.system(size: 40, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.inkPrimary)

                    Text(
                        isRunning
                            ? store.t("Breathe gently", "跟着光环缓慢呼吸")
                            : store.t("\(selectedMinutes) min block", "\(selectedMinutes) 分钟专注块")
                    )
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(PulseTheme.inkSecondary)
                }
            }
        }
        .frame(width: 292, height: 292)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !isRunning && !isPaused else { return }
                    let center = CGPoint(x: 146.0, y: 146.0)
                    let dx = Double(value.location.x - center.x)
                    let dy = Double(value.location.y - center.y)
                    let distance = hypot(dx, dy)
                    guard distance > 24.0 else { return }

                    var angle = atan2(dy, dx) + (Double.pi / 2.0)
                    if angle < 0 {
                        angle += 2.0 * Double.pi
                    }
                    let frac = angle / (2.0 * Double.pi)
                    let span = Double(maxMinutes - minMinutes)
                    let rawMinute = minMinutes + Int((frac * span).rounded())
                    let clamped = max(minMinutes, min(maxMinutes, rawMinute))

                    if clamped != lastDraggedMinute {
                        lastDraggedMinute = clamped
                        let isMajor = (clamped % 5 == 0)
                        HapticsManager.shared.dialTick(major: isMajor)
                        SoundManager.shared.playDialTick(major: isMajor)
                        onSelectMinutes(clamped)
                    }
                }
        )
        .onAppear {
            lastDraggedMinute = selectedMinutes
            updateBreathing(active: isRunning)
        }
        .onChange(of: isRunning) { running in
            updateBreathing(active: running)
        }
        .onChange(of: selectedMinutes) { newVal in
            lastDraggedMinute = newVal
        }
    }

    private func updateBreathing(active: Bool) {
        if active {
            breatheScale = 1.0
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                breatheScale = 1.07
            }
        } else {
            withAnimation(.easeOut(duration: 0.35)) {
                breatheScale = 1.0
            }
        }
    }
}
