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
    static let calCarb    = Color(hex: 0x5AA0E8)
    static let calFat     = Color(hex: 0xEDB63F)

    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

extension View {
    func calCard() -> some View {
        self.padding(16)
            .background(Color.calSurface)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.calLine, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 16))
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
