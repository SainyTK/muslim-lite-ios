import SwiftUI
import UIKit

enum AppearanceStyle: String, CaseIterable, Identifiable {
    case pureNative
    case softNature
    case premiumCalm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pureNative: "Pure Native"
        case .softNature: "Soft Nature"
        case .premiumCalm: "Premium Calm"
        }
    }

    var description: String {
        switch self {
        case .pureNative: "Warm cream minimal"
        case .softNature: "Sunrise forest palette"
        case .premiumCalm: "Night forest palette"
        }
    }

    var wallpaperName: String {
        switch self {
        case .pureNative: "wallpaper-pure-native"
        case .softNature: "wallpaper-soft-nature"
        case .premiumCalm: "wallpaper-premium-calm"
        }
    }

    var primaryText: Color {
        switch self {
        case .pureNative: Color(red: 0.18, green: 0.15, blue: 0.10)
        case .softNature: Color(red: 0.12, green: 0.16, blue: 0.08)
        case .premiumCalm: Color(red: 0.92, green: 0.98, blue: 0.96)
        }
    }

    var secondaryText: Color {
        switch self {
        case .pureNative: Color(red: 0.33, green: 0.28, blue: 0.20).opacity(0.72)
        case .softNature: Color(red: 0.16, green: 0.22, blue: 0.11).opacity(0.72)
        case .premiumCalm: Color(red: 0.78, green: 0.90, blue: 0.89).opacity(0.76)
        }
    }

    var divider: Color {
        switch self {
        case .pureNative: Color(red: 0.45, green: 0.34, blue: 0.18).opacity(0.12)
        case .softNature: Color(red: 0.20, green: 0.30, blue: 0.12).opacity(0.16)
        case .premiumCalm: Color(red: 0.66, green: 0.86, blue: 0.84).opacity(0.18)
        }
    }

    var border: Color {
        switch self {
        case .pureNative: Color(red: 0.55, green: 0.42, blue: 0.22).opacity(0.14)
        case .softNature: Color(red: 0.20, green: 0.30, blue: 0.12).opacity(0.22)
        case .premiumCalm: Color(red: 0.68, green: 0.92, blue: 0.91).opacity(0.22)
        }
    }

    var tabTint: Color {
        switch self {
        case .pureNative: Color(red: 0.28, green: 0.22, blue: 0.13)
        case .softNature: Color(red: 0.78, green: 0.39, blue: 0.08)
        case .premiumCalm: Color(red: 0.90, green: 1.00, blue: 0.98)
        }
    }

    var tabUnselectedTint: Color {
        switch self {
        case .pureNative: Color(red: 1.00, green: 0.98, blue: 0.90).opacity(0.88)
        case .softNature: Color(red: 1.00, green: 0.98, blue: 0.90).opacity(0.88)
        case .premiumCalm: Color(red: 0.74, green: 0.86, blue: 0.84).opacity(0.82)
        }
    }

    var buttonTint: Color {
        switch self {
        case .pureNative: Color(red: 0.37, green: 0.27, blue: 0.15)
        case .softNature: Color(red: 0.28, green: 0.35, blue: 0.12)
        case .premiumCalm: Color(red: 0.77, green: 0.95, blue: 0.93)
        }
    }

    var buttonText: Color {
        switch self {
        case .premiumCalm: Color(red: 0.02, green: 0.09, blue: 0.10)
        default: .white
        }
    }

    var isDarkPalette: Bool {
        self == .premiumCalm
    }

    var surface: some ShapeStyle {
        switch self {
        case .pureNative:
            return AnyShapeStyle(Color(red: 1.00, green: 0.97, blue: 0.90).opacity(0.88))
        case .softNature:
            return AnyShapeStyle(Color(red: 0.98, green: 0.88, blue: 0.68).opacity(0.58))
        case .premiumCalm:
            return AnyShapeStyle(Color(red: 0.03, green: 0.12, blue: 0.13).opacity(0.70))
        }
    }

    var heroSurface: some ShapeStyle {
        switch self {
        case .pureNative:
            return AnyShapeStyle(Color(red: 1.00, green: 0.98, blue: 0.93).opacity(0.92))
        case .softNature:
            return AnyShapeStyle(Color(red: 0.98, green: 0.74, blue: 0.36).opacity(0.42))
        case .premiumCalm:
            return AnyShapeStyle(Color(red: 0.04, green: 0.16, blue: 0.18).opacity(0.78))
        }
    }

    var overlayColors: [Color] {
        switch self {
        case .pureNative:
            [
                Color(red: 1.00, green: 0.97, blue: 0.90).opacity(0.52),
                Color(red: 0.98, green: 0.91, blue: 0.76).opacity(0.18)
            ]
        case .softNature:
            [
                Color(red: 1.00, green: 0.82, blue: 0.48).opacity(0.22),
                Color(red: 0.18, green: 0.25, blue: 0.10).opacity(0.28)
            ]
        case .premiumCalm:
            [
                Color(red: 0.01, green: 0.06, blue: 0.08).opacity(0.34),
                Color(red: 0.00, green: 0.03, blue: 0.04).opacity(0.58)
            ]
        }
    }

    @ViewBuilder
    var background: some View {
        GeometryReader { proxy in
            wallpaperImage(named: wallpaperName)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: overlayColors,
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
    }
}

extension UIImage {
    static func wallpaper(named name: String) -> UIImage? {
        if let image = UIImage(named: name) {
            return image
        }

        let path = Bundle.main.path(forResource: name, ofType: "png")
            ?? Bundle.main.path(forResource: name, ofType: "png", inDirectory: "Wallpapers")

        guard let path else {
            return nil
        }

        return UIImage(contentsOfFile: path)
    }
}

func wallpaperImage(named name: String) -> Image {
    if let image = UIImage.wallpaper(named: name) {
        return Image(uiImage: image)
    }

    return Image(systemName: "photo")
}
