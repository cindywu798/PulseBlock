import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension EnergyTag {
    var color: Color { Color(hex: primaryHex) }
    var deepColor: Color { Color(hex: deepHex) }
    var softColor: Color { Color(hex: softHex) }
}

/// Warm Tactile Cream, Matte Terracotta, Sage, Soft Indigo & Sunbeam Amber design system.
enum PulseTheme {
    static let cream = Color(hex: 0xFAF5EC)
    static let creamSoft = Color(hex: 0xF1E8DA)
    static let card = Color(hex: 0xFFFDF8)
    static let cardMuted = Color(hex: 0xF4ECE0)
    static let border = Color(hex: 0xE5D9C7)

    static let inkPrimary = Color(hex: 0x2C2621)
    static let inkSecondary = Color(hex: 0x766A5E)
    static let inkTertiary = Color(hex: 0xA19486)

    static let terracotta = Color(hex: 0xC86B4B)
    static let terracottaDeep = Color(hex: 0x9F4E32)
    static let sage = Color(hex: 0x6A8E78)
    static let sageDeep = Color(hex: 0x4E6E5A)
    static let indigo = Color(hex: 0x5E6B9C)
    static let indigoDeep = Color(hex: 0x46517A)
    static let amber = Color(hex: 0xDFA042)
    static let amberDeep = Color(hex: 0xB57C26)

    static let dialShell = Color(hex: 0xF3ECE1)
    static let dialBezel = Color(hex: 0xE2D6C3)
    static let dialShadow = Color(hex: 0x3D2D20)
}

/// Physical matte keycap button inspired by Braun & Teenage Engineering tactile hardware.
struct TactileButtonStyle: ButtonStyle {
    let fill: Color
    let shadow: Color
    var foreground: Color = .white
    var cornerRadius: CGFloat = 16
    var depth: CGFloat = 4
    var verticalPadding: CGFloat = 12
    var horizontalPadding: CGFloat = 18

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundColor(foreground)
            .padding(.vertical, verticalPadding)
            .padding(.horizontal, horizontalPadding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(shadow)
                        .offset(y: configuration.isPressed ? 1 : depth)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(fill)
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .stroke(Color.white.opacity(0.24), lineWidth: 1)
                        )
                        .offset(y: configuration.isPressed ? depth - 1 : 0)
                }
            )
            .padding(.bottom, depth)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct TactileCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 16
    var fill: Color = PulseTheme.card
    var borderColor: Color = PulseTheme.border

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(borderColor, lineWidth: 1.2)
                    )
                    .shadow(color: PulseTheme.dialShadow.opacity(0.06), radius: 10, x: 0, y: 4)
            )
    }
}

extension View {
    func tactileCard(
        cornerRadius: CGFloat = 22,
        padding: CGFloat = 16,
        fill: Color = PulseTheme.card,
        borderColor: Color = PulseTheme.border
    ) -> some View {
        modifier(TactileCardModifier(cornerRadius: cornerRadius, padding: padding, fill: fill, borderColor: borderColor))
    }
}

struct PulseBackgroundView: View {
    var accent: Color = PulseTheme.terracotta

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [PulseTheme.cream, PulseTheme.creamSoft.opacity(0.85), PulseTheme.cream],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            GeometryReader { geo in
                Circle()
                    .fill(accent.opacity(0.08))
                    .frame(width: 260, height: 260)
                    .blur(radius: 26)
                    .offset(x: geo.size.width - 150, y: -60)

                Circle()
                    .fill(PulseTheme.sage.opacity(0.09))
                    .frame(width: 220, height: 220)
                    .blur(radius: 24)
                    .offset(x: -70, y: geo.size.height - 230)
            }
            .ignoresSafeArea()
        }
    }
}

struct LanguageTogglePill: View {
    @EnvironmentObject var store: PulseStore

    var body: some View {
        Button {
            store.toggleLanguage()
        } label: {
            HStack(spacing: 4) {
                Text("EN")
                    .font(.system(size: 11, weight: store.language == .en ? .heavy : .semibold, design: .rounded))
                    .foregroundColor(store.language == .en ? .white : PulseTheme.inkSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(store.language == .en ? PulseTheme.terracotta : Color.clear)
                    )

                Text("中")
                    .font(.system(size: 11, weight: store.language == .zhHans ? .heavy : .semibold, design: .rounded))
                    .foregroundColor(store.language == .zhHans ? .white : PulseTheme.inkSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(store.language == .zhHans ? PulseTheme.terracotta : Color.clear)
                    )
            }
            .padding(3)
            .background(
                Capsule()
                    .fill(PulseTheme.card)
                    .overlay(
                        Capsule()
                            .stroke(PulseTheme.border, lineWidth: 1.2)
                    )
                    .shadow(color: PulseTheme.dialShadow.opacity(0.05), radius: 4, y: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Switch Language EN / 中文")
    }
}

struct PulseTopBar: View {
    @EnvironmentObject var store: PulseStore
    let title: LText
    let subtitle: LText

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(store.t(title))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(PulseTheme.inkPrimary)
                Text(store.t(subtitle))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(PulseTheme.inkSecondary)
            }
            Spacer(minLength: 8)
            LanguageTogglePill()
        }
    }
}

struct EnergyBadgeView: View {
    @EnvironmentObject var store: PulseStore
    let energy: EnergyTag

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: energy.iconName)
                .font(.system(size: 10, weight: .bold))
            Text(store.t(energy.label))
                .font(.system(size: 11, weight: .bold, design: .rounded))
        }
        .foregroundColor(energy.deepColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(energy.softColor)
                .overlay(
                    Capsule()
                        .stroke(energy.color.opacity(0.35), lineWidth: 1)
                )
        )
    }
}
