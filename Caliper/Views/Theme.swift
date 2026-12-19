import SwiftUI

// Orange & black identity. Dark-first; colors adapt for light too.
extension Color {
    static let calBG      = Color(hex: 0x0A0908)
    static let calSurface = Color(hex: 0x161311)
    static let calSurface2 = Color(hex: 0x201B17)
    static let calInk     = Color(hex: 0xF6F1EA)
    static let calMuted   = Color(hex: 0xA79D93)
    static let calFaint   = Color(hex: 0x6F665D)
    static let calLine    = Color(hex: 0x2A241F)
    static let calAccent  = Color(hex: 0xFF6A1A)
    static let calAccent2 = Color(hex: 0xFF8C3A)
    static let calGood    = Color(hex: 0x38C27A)
    static let calWarn    = Color(hex: 0xE3AD44)
    static let calOver    = Color(hex: 0xEF6246)
    static let calProtein = Color(hex: 0xFF6A1A)
    static let calCarb    = Color(hex: 0x5AA0E8)
    static let calFat     = Color(hex: 0xEDB63F)

    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

// Accent gradient reused across rings, buttons, highlights.
extension LinearGradient {
    static let calFlame = LinearGradient(colors: [.calAccent, .calAccent2],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension View {
    func calCard(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .background(Color.calSurface)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.calLine, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Haptics
enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func rigid() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
}

// MARK: - Buttons
struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button { Haptic.tap(); action() } label: {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.system(size: 16, weight: .heavy))
            .frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(LinearGradient.calFlame).foregroundStyle(.black)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button { Haptic.tap(); action() } label: {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.system(size: 16, weight: .bold))
            .padding(.horizontal, 18).padding(.vertical, 15)
            .background(Color.calSurface).foregroundStyle(Color.calInk)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.calLine))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

struct SectionHeader: View {
    let title: String; var action: String? = nil; var onTap: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(title.uppercased()).font(.system(size: 13, weight: .bold)).tracking(0.8).foregroundStyle(Color.calMuted)
            Spacer()
            if let action, let onTap {
                Button(action, action: onTap).font(.system(size: 13, weight: .bold)).foregroundStyle(Color.calAccent)
            }
        }
    }
}

// Small rounded pill — used for tags, confidence badges, muscle chips.
struct Pill: View {
    let text: String
    var color: Color = .calAccent
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .heavy)).tracking(0.5)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(color.opacity(0.18)).foregroundStyle(color)
            .clipShape(Capsule())
    }
}
