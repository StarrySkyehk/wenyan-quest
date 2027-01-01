import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Color Hex & Dynamic Light/Dark Helpers

extension Color {
    /// Initializes a `Color` from a hex string such as `"#58CC02"`, `"58CC02"`, `"FFF"`, or `"8058CC02"`.
    init(hex: String) {
        let cleaned = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (
                255,
                ((value >> 8) & 0xF) * 17,
                ((value >> 4) & 0xF) * 17,
                (value & 0xF) * 17
            )
        case 6: // RGB (24-bit)
            (a, r, g, b) = (
                255,
                (value >> 16) & 0xFF,
                (value >> 8) & 0xFF,
                value & 0xFF
            )
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (
                (value >> 24) & 0xFF,
                (value >> 16) & 0xFF,
                (value >> 8) & 0xFF,
                value & 0xFF
            )
        default:
            (a, r, g, b) = (255, 88, 204, 2) // Fallback to featherGreen
        }

        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }

    /// Creates a color that adapts automatically between Light and Dark mode.
    static func dynamic(light: String, dark: String) -> Color {
        #if canImport(UIKit)
        Color(
            UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(Color(hex: dark))
                    : UIColor(Color(hex: light))
            }
        )
        #else
        Color(hex: light)
        #endif
    }

    /// Convenience initializer for adaptive Light/Dark hex pairs.
    init(lightHex: String, darkHex: String) {
        self = Color.dynamic(light: lightHex, dark: darkHex)
    }

    /// Returns a slightly darker shade useful for 3D bottom lips on arbitrary hex colors.
    func darker(by amount: Double = 0.16) -> Color {
        #if canImport(UIKit)
        let uiColor = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        if uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) {
            let factor = max(0, 1.0 - amount)
            return Color(
                .sRGB,
                red: Double(r) * factor,
                green: Double(g) * factor,
                blue: Double(b) * factor,
                opacity: Double(a)
            )
        }
        #endif
        return self.opacity(0.85)
    }
}

// MARK: - Duolingo High-Saturation Cartoon Palette

enum DuoColor {
    // Primary Brand Colors + 3D Bottom Lip Colors
    static let featherGreen = Color(hex: "#58CC02")
    static let featherGreenLip = Color(hex: "#58A700")
    static let featherGreenSoft = Color.dynamic(light: "#E7F9D6", dark: "#1D3512")
    static let featherGreenText = Color.dynamic(light: "#46A302", dark: "#7BE028")

    static let skyBlue = Color(hex: "#1CB0F6")
    static let skyBlueLip = Color(hex: "#1899D6")
    static let skyBlueSoft = Color.dynamic(light: "#DDF4FF", dark: "#122D3D")
    static let skyBlueText = Color.dynamic(light: "#0F8BC4", dark: "#49C3FF")

    static let sunGold = Color(hex: "#FFC800")
    static let sunGoldLip = Color(hex: "#E5A800")
    static let sunGoldSoft = Color.dynamic(light: "#FFF5D6", dark: "#3B2E08")
    static let sunGoldText = Color.dynamic(light: "#B88400", dark: "#FFD84D")

    static let coralRed = Color(hex: "#FF4B4B")
    static let coralRedLip = Color(hex: "#EA2B2B")
    static let coralRedSoft = Color.dynamic(light: "#FFDFE0", dark: "#3E1718")
    static let coralRedText = Color.dynamic(light: "#D92626", dark: "#FF7070")

    static let royalPurple = Color(hex: "#CE82FF")
    static let royalPurpleLip = Color(hex: "#A568CC")
    static let royalPurpleSoft = Color.dynamic(light: "#F4E4FF", dark: "#2F1B3D")
    static let royalPurpleText = Color.dynamic(light: "#9B4DCA", dark: "#DDA4FF")

    static let flameOrange = Color(hex: "#FF9600")
    static let flameOrangeLip = Color(hex: "#E58000")
    static let flameOrangeSoft = Color.dynamic(light: "#FFEDD5", dark: "#3D240B")
    static let flameOrangeText = Color.dynamic(light: "#CC7000", dark: "#FFAE38")

    static let jadeTeal = Color(hex: "#00C2A8")
    static let jadeTealLip = Color(hex: "#009984")
    static let jadeTealSoft = Color.dynamic(light: "#D9F7F3", dark: "#0D3430")
    static let jadeTealText = Color.dynamic(light: "#008573", dark: "#3BE0CA")

    static let sapphireBlue = Color(hex: "#2B70C9")
    static let sapphireBlueLip = Color(hex: "#1F56A0")
    static let sapphireBlueSoft = Color.dynamic(light: "#DCE9FA", dark: "#142640")
    static let sapphireBlueText = Color.dynamic(light: "#1E5AA8", dark: "#69A5F5")

    // Surfaces & Borders (Light + Dark)
    static let canvasBackground = Color.dynamic(light: "#F7F9FA", dark: "#131F24")
    static let cardSurface = Color.dynamic(light: "#FFFFFF", dark: "#1B2B32")
    static let elevatedSurface = Color.dynamic(light: "#FFFFFF", dark: "#21333B")
    static let subtleSurface = Color.dynamic(light: "#F0F2F5", dark: "#263942")
    static let progressTrack = Color.dynamic(light: "#E5E5E5", dark: "#32444D")

    static let cardBorder = Color.dynamic(light: "#E5E5E5", dark: "#37464F")
    static let cardLip = Color.dynamic(light: "#CECECE", dark: "#0E181C")

    static let disabledBackground = Color.dynamic(light: "#E5E5E5", dark: "#37464F")
    static let disabledLip = Color.dynamic(light: "#BDBDBD", dark: "#263238")
    static let disabledText = Color.dynamic(light: "#AFAFAF", dark: "#6A7D87")

    // Ink Colors
    static let inkPrimary = Color.dynamic(light: "#3C3C3C", dark: "#F1F7FA")
    static let inkSecondary = Color.dynamic(light: "#777777", dark: "#A3B6C0")
    static let inkTertiary = Color.dynamic(light: "#AFAFAF", dark: "#6E828C")
    static let inkOnColor = Color.white
    static let inkOnGold = Color(hex: "#5C3D00")

    // Scholar Owl Specific Palette
    static let owlBelly = Color(hex: "#FFF8E7")
    static let owlBellyMark = Color(hex: "#E6D5B0")
    static let owlCap = Color(hex: "#2B70C9")
    static let owlCapDark = Color(hex: "#1C4F91")
    static let owlScrollWood = Color(hex: "#E8BA61")
    static let owlScrollPaper = Color(hex: "#FDF3D7")
    static let owlInk = Color(hex: "#2C3539")

    /// Maps known unit hex strings to their exact authentic 3D bottom lip color,
    /// falling back to a programmatically darkened shade for custom hexes.
    static func lipColor(forHex hex: String) -> Color {
        let normalized = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
            .uppercased()

        switch normalized {
        case "58CC02": return featherGreenLip
        case "1CB0F6": return skyBlueLip
        case "FFC800": return sunGoldLip
        case "FF4B4B": return coralRedLip
        case "CE82FF": return royalPurpleLip
        case "FF9600": return flameOrangeLip
        case "00C2A8": return jadeTealLip
        case "2B70C9": return sapphireBlueLip
        default: return Color(hex: normalized).darker(by: 0.16)
        }
    }

    /// Provides a soft tinted background for a given accent hex string.
    static func softColor(forHex hex: String) -> Color {
        let normalized = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
            .uppercased()

        switch normalized {
        case "58CC02": return featherGreenSoft
        case "1CB0F6": return skyBlueSoft
        case "FFC800": return sunGoldSoft
        case "FF4B4B": return coralRedSoft
        case "CE82FF": return royalPurpleSoft
        case "FF9600": return flameOrangeSoft
        case "00C2A8": return jadeTealSoft
        case "2B70C9": return sapphireBlueSoft
        default: return Color(hex: normalized).opacity(0.14)
        }
    }

    /// Provides a deterministic accent pair for classical gloss part-of-speech badges.
    static func color(forPOS pos: String) -> (main: Color, lip: Color, soft: Color, text: Color) {
        if pos.contains("虛") || pos.contains("助") || pos.contains("連") || pos.contains("介") || pos.contains("語氣") {
            return (skyBlue, skyBlueLip, skyBlueSoft, skyBlueText)
        } else if pos.contains("動") {
            return (coralRed, coralRedLip, coralRedSoft, coralRedText)
        } else if pos.contains("形") {
            return (royalPurple, royalPurpleLip, royalPurpleSoft, royalPurpleText)
        } else if pos.contains("代") {
            return (flameOrange, flameOrangeLip, flameOrangeSoft, flameOrangeText)
        } else if pos.contains("副") {
            return (jadeTeal, jadeTealLip, jadeTealSoft, jadeTealText)
        } else {
            return (featherGreen, featherGreenLip, featherGreenSoft, featherGreenText)
        }
    }
}

// MARK: - Typography

enum DuoFont {
    static let hero = Font.system(size: 32, weight: .heavy, design: .rounded)
    static let title = Font.system(size: 26, weight: .heavy, design: .rounded)
    static let sectionTitle = Font.system(size: 20, weight: .heavy, design: .rounded)
    static let headline = Font.system(size: 17, weight: .bold, design: .rounded)
    static let body = Font.system(size: 16, weight: .medium, design: .rounded)
    static let bodyBold = Font.system(size: 16, weight: .bold, design: .rounded)
    static let callout = Font.system(size: 14, weight: .semibold, design: .rounded)
    static let caption = Font.system(size: 13, weight: .medium, design: .rounded)
    static let captionBold = Font.system(size: 13, weight: .bold, design: .rounded)
    static let badge = Font.system(size: 12, weight: .heavy, design: .rounded)
    static let stat = Font.system(size: 15, weight: .heavy, design: .rounded)

    /// Literary serif font for classical Chinese passages & poems.
    static func classical(size: CGFloat = 20, weight: Font.Weight = .medium) -> Font {
        #if canImport(UIKit)
        if UIFont(name: "Songti TC", size: size) != nil {
            return .custom("Songti TC", size: size).weight(weight)
        }
        if UIFont(name: "PingFangTC-Medium", size: size) != nil {
            return .system(size: size, weight: weight, design: .serif)
        }
        #endif
        return .system(size: size, weight: weight, design: .serif)
    }

    static func rounded(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Spacing & Radii Constants

enum DuoLayout {
    static let screenPadding: CGFloat = 16
    static let cardCornerRadius: CGFloat = 18
    static let buttonCornerRadius: CGFloat = 16
    static let pillCornerRadius: CGFloat = 999
    static let cardBorderWidth: CGFloat = 2
    static let cardLipHeight: CGFloat = 4
    static let buttonLipHeight: CGFloat = 4
    static let sectionSpacing: CGFloat = 20
}
