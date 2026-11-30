import UIKit

struct ResolvedKeyboardTheme {
    let background: UIColor
    let toolbarBackground: UIColor
    let standardKey: UIColor
    let specialKey: UIColor
    let pressedKey: UIColor
    let accent: UIColor
    let accentPressed: UIColor
    let accentFlash: UIColor
    let accentText: UIColor
    let primaryText: UIColor
    let secondaryText: UIColor
    let pillInactive: UIColor
    let divider: UIColor
    let keyBorderColor: UIColor?
    let photoDimAlpha: CGFloat
    let hasBackgroundPhoto: Bool

    static func resolve(from settings: AutoDropThemeSettings) -> ResolvedKeyboardTheme {
        let palette = settings.preset.palette
        let accentHex = settings.resolvedAccentHex
        let accentColor = UIColor(hex: accentHex)

        let opacity = CGFloat(AutoDropConfig.clamp(settings.keyOpacityPercent, to: AutoDropConfig.keyOpacityRange) / 100.0)
        let keyAlpha: CGFloat = settings.hasBackgroundPhoto ? opacity : max(0.35, opacity)
        let toolbarAlpha: CGFloat = settings.hasBackgroundPhoto ? max(0.28, opacity * 0.92) : 1.0

        let resolvedPrimaryText: UIColor
        switch settings.keyTextColorMode {
        case .auto:
            resolvedPrimaryText = settings.hasBackgroundPhoto ? .white : UIColor(hex: palette.primaryTextHex)
        case .white:
            resolvedPrimaryText = .white
        case .black:
            resolvedPrimaryText = UIColor(hex: 0x151515)
        }

        let resolvedSecondaryText: UIColor = settings.hasBackgroundPhoto
            ? UIColor.white.withAlphaComponent(0.75)
            : UIColor(hex: palette.secondaryTextHex)

        let baseStandardKey = UIColor(hex: palette.standardKeyHex)
        let baseSpecialKey = UIColor(hex: palette.specialKeyHex)
        let baseToolbar = UIColor(hex: palette.toolbarHex)
        let basePressed = UIColor(hex: palette.pressedKeyHex)

        let accentTextColor: UIColor = accentColor.isLightColor ? UIColor(hex: 0x151515) : .white

        let borderColor: UIColor?
        if settings.showKeyBorders {
            if palette.isLight && !settings.hasBackgroundPhoto {
                borderColor = UIColor.black.withAlphaComponent(0.14)
            } else {
                borderColor = UIColor.white.withAlphaComponent(0.22)
            }
        } else {
            borderColor = nil
        }

        return ResolvedKeyboardTheme(
            background: UIColor(hex: palette.backgroundHex),
            toolbarBackground: baseToolbar.withAlphaComponent(toolbarAlpha),
            standardKey: baseStandardKey.withAlphaComponent(keyAlpha),
            specialKey: baseSpecialKey.withAlphaComponent(keyAlpha),
            pressedKey: basePressed.withAlphaComponent(min(1.0, keyAlpha + 0.12)),
            accent: accentColor,
            accentPressed: accentColor.withAlphaComponent(0.78),
            accentFlash: accentColor.isLightColor ? UIColor.white : accentColor.withAlphaComponent(0.65),
            accentText: accentTextColor,
            primaryText: resolvedPrimaryText,
            secondaryText: resolvedSecondaryText,
            pillInactive: baseSpecialKey.withAlphaComponent(settings.hasBackgroundPhoto ? max(0.45, keyAlpha) : 1.0),
            divider: palette.isLight ? UIColor.black.withAlphaComponent(0.12) : UIColor.white.withAlphaComponent(0.10),
            keyBorderColor: borderColor,
            photoDimAlpha: CGFloat(AutoDropConfig.clamp(settings.photoDimPercent, to: AutoDropConfig.photoDimRange) / 100.0),
            hasBackgroundPhoto: settings.hasBackgroundPhoto
        )
    }
}
