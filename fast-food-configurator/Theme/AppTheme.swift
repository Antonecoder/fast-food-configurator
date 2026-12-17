import SwiftUI

struct AppTheme {

    // MARK: - Nested Types

    struct Colors {

        // MARK: - Properties

        let background: Color
        let surface: Color
        let textPrimary: Color
        let textSecondary: Color
        let brand: Color
        let onBrand: Color
        let brandSoft: Color
        let accent: Color
        let fresh: Color
    }

    struct Fonts {

        // MARK: - Properties

        let title: Font
        let body: Font
        let button: Font
        let overline: Font
    }

    // MARK: - Properties

    let colors: Colors
    let fonts: Fonts

    // MARK: - Static Properties

    private static let fonts = Fonts(
        title: .system(.largeTitle, design: .rounded).weight(.heavy),
        body: .body,
        button: .system(.headline, design: .rounded),
        overline: .system(.caption, design: .rounded).weight(.bold)
    )

    static let light = AppTheme(
        colors: Colors(
            background: Color(hex: 0xFFF7EE),
            surface: Color(hex: 0xFFFFFF),
            textPrimary: Color(hex: 0x2B1D16),
            textSecondary: Color(hex: 0x7C6A5F),
            brand: Color(hex: 0xD93B22),
            onBrand: Color(hex: 0xFFFFFF),
            brandSoft: Color(hex: 0xFFE1CC),
            accent: Color(hex: 0xFFC53D),
            fresh: Color(hex: 0x3E9B4F)
        ),
        fonts: fonts
    )

    static let dark = AppTheme(
        colors: Colors(
            background: Color(hex: 0x1A1210),
            surface: Color(hex: 0x261B17),
            textPrimary: Color(hex: 0xFDF3EA),
            textSecondary: Color(hex: 0xB9A79C),
            brand: Color(hex: 0xFF6B4A),
            onBrand: Color(hex: 0x1A1210),
            brandSoft: Color(hex: 0x3A221B),
            accent: Color(hex: 0xFFD166),
            fresh: Color(hex: 0x6BCB77)
        ),
        fonts: fonts
    )
}

// MARK: - Environment

extension EnvironmentValues {
    @Entry var appTheme: AppTheme = .light
}

// MARK: - Color

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
