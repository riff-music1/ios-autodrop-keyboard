import Foundation

public enum AutoDropMode: String, CaseIterable, Codable {
    case off = "off"
    case abc = "abc"
    case number123 = "123"
    case word = "word"

    public var pillTitle: String {
        switch self {
        case .off: return "OFF"
        case .abc: return "ABC"
        case .number123: return "123"
        case .word: return "WORD"
        }
    }
}

public enum NumberTriggerMode: String, CaseIterable, Codable, Identifiable {
    case pause = "pause"
    case oneDigit = "oneDigit"
    case twoDigits = "twoDigits"
    case threeDigits = "threeDigits"

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .pause: return "Pause"
        case .oneDigit: return "1-Dig"
        case .twoDigits: return "2-Dig"
        case .threeDigits: return "3-Dig"
        }
    }
}

public enum WordTriggerMode: String, CaseIterable, Codable, Identifiable {
    case onPause = "onPause"
    case onSpacebar = "onSpacebar"
    case onBoth = "onBoth"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .onPause: return "On Pause"
        case .onSpacebar: return "On Space"
        case .onBoth: return "On Both"
        }
    }

    public var chipLabel: String {
        switch self {
        case .onPause: return "Pause"
        case .onSpacebar: return "SPC"
        case .onBoth: return "Both"
        }
    }
}

public enum KeyGapMode: String, CaseIterable, Codable, Identifiable {
    case tight = "tight"
    case comfortable = "comfortable"

    public var id: String { rawValue }

    public var spacing: Double {
        switch self {
        case .tight: return 3.0
        case .comfortable: return 6.0
        }
    }

    public var displayName: String {
        switch self {
        case .tight: return "Tight"
        case .comfortable: return "Comfortable"
        }
    }
}

public enum ProfilePreset: String, CaseIterable, Codable, Identifiable {
    case `default` = "default"
    case game = "game"
    case chat = "chat"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .default: return "Default"
        case .game: return "Game"
        case .chat: return "Chat"
        }
    }

    public var chipTitle: String {
        switch self {
        case .default: return "Def"
        case .game: return "Game"
        case .chat: return "Chat"
        }
    }
}

public enum KeyboardThemePreset: String, CaseIterable, Codable, Identifiable {
    case darkPinkPro = "darkPinkPro"
    case amoledBlack = "amoledBlack"
    case cyberNeon = "cyberNeon"
    case midnightPurple = "midnightPurple"
    case emeraldStealth = "emeraldStealth"
    case cleanWhitePink = "cleanWhitePink"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .darkPinkPro: return "Dark Pink Pro"
        case .amoledBlack: return "AMOLED Black"
        case .cyberNeon: return "Cyber Neon"
        case .midnightPurple: return "Midnight Purple"
        case .emeraldStealth: return "Emerald Stealth"
        case .cleanWhitePink: return "Clean White Pink"
        }
    }

    public var palette: AutoDropThemePalette {
        switch self {
        case .darkPinkPro:
            return AutoDropThemePalette(
                backgroundHex: 0x151515,
                toolbarHex: 0x1A1A1A,
                cardHex: 0x202020,
                standardKeyHex: 0x232323,
                specialKeyHex: 0x2C2C2C,
                pressedKeyHex: 0x383838,
                primaryTextHex: 0xFFFFFF,
                secondaryTextHex: 0xA0A0A0,
                accentHex: 0xFF599E,
                isLight: false
            )
        case .amoledBlack:
            return AutoDropThemePalette(
                backgroundHex: 0x000000,
                toolbarHex: 0x080808,
                cardHex: 0x0E0E0E,
                standardKeyHex: 0x141414,
                specialKeyHex: 0x1E1E1E,
                pressedKeyHex: 0x2C2C2C,
                primaryTextHex: 0xFFFFFF,
                secondaryTextHex: 0x9A9A9A,
                accentHex: 0xFF599E,
                isLight: false
            )
        case .cyberNeon:
            return AutoDropThemePalette(
                backgroundHex: 0x0B1020,
                toolbarHex: 0x0F172D,
                cardHex: 0x121C35,
                standardKeyHex: 0x162038,
                specialKeyHex: 0x1E2C4D,
                pressedKeyHex: 0x2A3E6B,
                primaryTextHex: 0xFFFFFF,
                secondaryTextHex: 0x8FA8D6,
                accentHex: 0x00E5FF,
                isLight: false
            )
        case .midnightPurple:
            return AutoDropThemePalette(
                backgroundHex: 0x120D1D,
                toolbarHex: 0x181127,
                cardHex: 0x1D1530,
                standardKeyHex: 0x231938,
                specialKeyHex: 0x2E214A,
                pressedKeyHex: 0x3E2D63,
                primaryTextHex: 0xFFFFFF,
                secondaryTextHex: 0xB3A4CC,
                accentHex: 0xB366FF,
                isLight: false
            )
        case .emeraldStealth:
            return AutoDropThemePalette(
                backgroundHex: 0x0D1714,
                toolbarHex: 0x111F1B,
                cardHex: 0x142520,
                standardKeyHex: 0x182B25,
                specialKeyHex: 0x213B33,
                pressedKeyHex: 0x2E5247,
                primaryTextHex: 0xFFFFFF,
                secondaryTextHex: 0x93B5AA,
                accentHex: 0x00E676,
                isLight: false
            )
        case .cleanWhitePink:
            return AutoDropThemePalette(
                backgroundHex: 0xF5F5F7,
                toolbarHex: 0xEAEAEF,
                cardHex: 0xFFFFFF,
                standardKeyHex: 0xFFFFFF,
                specialKeyHex: 0xE1E1E8,
                pressedKeyHex: 0xD1D1DA,
                primaryTextHex: 0x1A1A1A,
                secondaryTextHex: 0x6E6E78,
                accentHex: 0xFF599E,
                isLight: true
            )
        }
    }
}

public enum KeyTextColorMode: String, CaseIterable, Codable, Identifiable {
    case auto = "auto"
    case white = "white"
    case black = "black"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto: return "Auto"
        case .white: return "White"
        case .black: return "Black"
        }
    }
}

public struct AutoDropThemePalette: Equatable {
    public let backgroundHex: UInt32
    public let toolbarHex: UInt32
    public let cardHex: UInt32
    public let standardKeyHex: UInt32
    public let specialKeyHex: UInt32
    public let pressedKeyHex: UInt32
    public let primaryTextHex: UInt32
    public let secondaryTextHex: UInt32
    public let accentHex: UInt32
    public let isLight: Bool
}

public struct AutoDropProfileSettings: Codable, Equatable {
    public var mode: AutoDropMode
    public var abcFlushDelayMs: Int
    public var numberTrigger: NumberTriggerMode
    public var numberPauseDelayMs: Int
    public var wordTrigger: WordTriggerMode
    public var wordPauseDelayMs: Int
    public var autoDotBeforeDrop: Bool
    public var dotOnlyNoNewline: Bool
    public var autoDetectLayout: Bool
    public var keyboardHeightPt: Double
    public var keyFontSize: Double
    public var keyGapMode: KeyGapMode
    public var hapticsEnabled: Bool

    public init(
        mode: AutoDropMode,
        abcFlushDelayMs: Int,
        numberTrigger: NumberTriggerMode,
        numberPauseDelayMs: Int,
        wordTrigger: WordTriggerMode,
        wordPauseDelayMs: Int,
        autoDotBeforeDrop: Bool,
        dotOnlyNoNewline: Bool,
        autoDetectLayout: Bool,
        keyboardHeightPt: Double,
        keyFontSize: Double,
        keyGapMode: KeyGapMode,
        hapticsEnabled: Bool
    ) {
        self.mode = mode
        self.abcFlushDelayMs = abcFlushDelayMs
        self.numberTrigger = numberTrigger
        self.numberPauseDelayMs = numberPauseDelayMs
        self.wordTrigger = wordTrigger
        self.wordPauseDelayMs = wordPauseDelayMs
        self.autoDotBeforeDrop = autoDotBeforeDrop
        self.dotOnlyNoNewline = dotOnlyNoNewline
        self.autoDetectLayout = autoDetectLayout
        self.keyboardHeightPt = keyboardHeightPt
        self.keyFontSize = keyFontSize
        self.keyGapMode = keyGapMode
        self.hapticsEnabled = hapticsEnabled
    }

    public static func defaultSettings(for preset: ProfilePreset) -> AutoDropProfileSettings {
        switch preset {
        case .default:
            return AutoDropProfileSettings(
                mode: .off,
                abcFlushDelayMs: 10,
                numberTrigger: .pause,
                numberPauseDelayMs: 160,
                wordTrigger: .onPause,
                wordPauseDelayMs: 400,
                autoDotBeforeDrop: false,
                dotOnlyNoNewline: false,
                autoDetectLayout: true,
                keyboardHeightPt: 260.0,
                keyFontSize: 19.0,
                keyGapMode: .comfortable,
                hapticsEnabled: true
            )
        case .game:
            return AutoDropProfileSettings(
                mode: .abc,
                abcFlushDelayMs: 5,
                numberTrigger: .oneDigit,
                numberPauseDelayMs: 120,
                wordTrigger: .onSpacebar,
                wordPauseDelayMs: 250,
                autoDotBeforeDrop: false,
                dotOnlyNoNewline: false,
                autoDetectLayout: false,
                keyboardHeightPt: 230.0,
                keyFontSize: 19.0,
                keyGapMode: .tight,
                hapticsEnabled: false
            )
        case .chat:
            return AutoDropProfileSettings(
                mode: .word,
                abcFlushDelayMs: 10,
                numberTrigger: .pause,
                numberPauseDelayMs: 160,
                wordTrigger: .onBoth,
                wordPauseDelayMs: 400,
                autoDotBeforeDrop: false,
                dotOnlyNoNewline: false,
                autoDetectLayout: true,
                keyboardHeightPt: 260.0,
                keyFontSize: 19.0,
                keyGapMode: .comfortable,
                hapticsEnabled: true
            )
        }
    }
}

public struct AutoDropThemeSettings: Codable, Equatable {
    public var preset: KeyboardThemePreset
    public var customAccentHex: UInt32?
    public var photoDimPercent: Double
    public var keyOpacityPercent: Double
    public var showKeyBorders: Bool
    public var keyTextColorMode: KeyTextColorMode
    public var hasBackgroundPhoto: Bool

    public init(
        preset: KeyboardThemePreset,
        customAccentHex: UInt32?,
        photoDimPercent: Double,
        keyOpacityPercent: Double,
        showKeyBorders: Bool,
        keyTextColorMode: KeyTextColorMode,
        hasBackgroundPhoto: Bool
    ) {
        self.preset = preset
        self.customAccentHex = customAccentHex
        self.photoDimPercent = photoDimPercent
        self.keyOpacityPercent = keyOpacityPercent
        self.showKeyBorders = showKeyBorders
        self.keyTextColorMode = keyTextColorMode
        self.hasBackgroundPhoto = hasBackgroundPhoto
    }

    public static let defaultValue = AutoDropThemeSettings(
        preset: .darkPinkPro,
        customAccentHex: nil,
        photoDimPercent: 35.0,
        keyOpacityPercent: 85.0,
        showKeyBorders: false,
        keyTextColorMode: .auto,
        hasBackgroundPhoto: false
    )

    public var resolvedAccentHex: UInt32 {
        customAccentHex ?? preset.palette.accentHex
    }
}

public struct AutoDropConfiguration: Codable, Equatable {
    public var activeProfile: ProfilePreset
    public var profiles: [String: AutoDropProfileSettings]
    public var theme: AutoDropThemeSettings

    public init(
        activeProfile: ProfilePreset,
        profiles: [String: AutoDropProfileSettings],
        theme: AutoDropThemeSettings
    ) {
        self.activeProfile = activeProfile
        self.profiles = profiles
        self.theme = theme
    }

    public static let defaultValue = AutoDropConfiguration(
        activeProfile: .default,
        profiles: [
            ProfilePreset.default.rawValue: AutoDropProfileSettings.defaultSettings(for: .default),
            ProfilePreset.game.rawValue: AutoDropProfileSettings.defaultSettings(for: .game),
            ProfilePreset.chat.rawValue: AutoDropProfileSettings.defaultSettings(for: .chat)
        ],
        theme: .defaultValue
    )

    public var currentSettings: AutoDropProfileSettings {
        get {
            profiles[activeProfile.rawValue] ?? AutoDropProfileSettings.defaultSettings(for: activeProfile)
        }
        set {
            profiles[activeProfile.rawValue] = AutoDropConfig.sanitized(newValue)
        }
    }
}

public struct AutoDropSyncPayload: Codable {
    public var version: Int
    public var configuration: AutoDropConfiguration
    public var photoBase64: String?

    public init(version: Int = 1, configuration: AutoDropConfiguration, photoBase64: String?) {
        self.version = version
        self.configuration = configuration
        self.photoBase64 = photoBase64
    }
}

public enum AutoDropConfig {
    public static let abcFlushDelayRange: ClosedRange<Int> = 0...40
    public static let numberPauseDelayRange: ClosedRange<Int> = 40...1000
    public static let wordPauseDelayRange: ClosedRange<Int> = 150...2000
    public static let heightPtRange: ClosedRange<Double> = 180.0...340.0
    public static let fontSizeRange: ClosedRange<Double> = 14.0...24.0
    public static let photoDimRange: ClosedRange<Double> = 0.0...85.0
    public static let keyOpacityRange: ClosedRange<Double> = 15.0...100.0

    public static let accentSwatches: [(name: String, hex: UInt32)] = [
        ("Hot Pink", 0xFF599E),
        ("Cyan", 0x00E5FF),
        ("Red", 0xFF3B5C),
        ("Gold", 0xFFB800),
        ("Green", 0x00E676),
        ("Purple", 0xB366FF),
        ("White", 0xFFFFFF)
    ]

    public static let abcFlushPresets: [Int] = [0, 5, 10, 20, 30, 40]
    public static let numberPausePresets: [Int] = [80, 120, 160, 250, 400, 600]
    public static let wordPausePresets: [Int] = [200, 300, 400, 600, 900, 1200]

    private static let configStorageKey = "autodrop.configuration.v2"
    private static let syncPrefix = "AUTODROP1:"

    public static func loadConfiguration() -> AutoDropConfiguration {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: configStorageKey),
           var decoded = try? JSONDecoder().decode(AutoDropConfiguration.self, from: data) {
            for preset in ProfilePreset.allCases {
                let existing = decoded.profiles[preset.rawValue] ?? AutoDropProfileSettings.defaultSettings(for: preset)
                decoded.profiles[preset.rawValue] = sanitized(existing)
            }
            decoded.theme = sanitizedTheme(decoded.theme)
            return decoded
        }
        return .defaultValue
    }

    public static func saveConfiguration(_ config: AutoDropConfiguration) {
        var clean = config
        for preset in ProfilePreset.allCases {
            let entry = clean.profiles[preset.rawValue] ?? AutoDropProfileSettings.defaultSettings(for: preset)
            clean.profiles[preset.rawValue] = sanitized(entry)
        }
        clean.theme = sanitizedTheme(clean.theme)

        if let data = try? JSONEncoder().encode(clean) {
            UserDefaults.standard.set(data, forKey: configStorageKey)
        }
    }

    public static func sanitized(_ settings: AutoDropProfileSettings) -> AutoDropProfileSettings {
        var copy = settings
        copy.abcFlushDelayMs = clampInt(copy.abcFlushDelayMs, to: abcFlushDelayRange)
        copy.numberPauseDelayMs = clampInt(copy.numberPauseDelayMs, to: numberPauseDelayRange)
        copy.wordPauseDelayMs = clampInt(copy.wordPauseDelayMs, to: wordPauseDelayRange)
        copy.keyboardHeightPt = clamp(copy.keyboardHeightPt, to: heightPtRange)
        copy.keyFontSize = clamp(copy.keyFontSize, to: fontSizeRange)
        return copy
    }

    public static func sanitizedTheme(_ theme: AutoDropThemeSettings) -> AutoDropThemeSettings {
        var copy = theme
        copy.photoDimPercent = clamp(copy.photoDimPercent, to: photoDimRange)
        copy.keyOpacityPercent = clamp(copy.keyOpacityPercent, to: keyOpacityRange)
        return copy
    }

    public static func encodeSyncCode(configuration: AutoDropConfiguration, photoJPEGData: Data?) -> String? {
        var cleanConfig = configuration
        cleanConfig.theme.hasBackgroundPhoto = (photoJPEGData != nil)
        let payload = AutoDropSyncPayload(
            configuration: cleanConfig,
            photoBase64: photoJPEGData?.base64EncodedString()
        )
        guard let data = try? JSONEncoder().encode(payload) else { return nil }
        return syncPrefix + data.base64EncodedString()
    }

    public static func decodeSyncCode(_ raw: String) -> AutoDropSyncPayload? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix(syncPrefix) else { return nil }
        let base64Body = String(trimmed.dropFirst(syncPrefix.count))
        guard let data = Data(base64Encoded: base64Body),
              var payload = try? JSONDecoder().decode(AutoDropSyncPayload.self, from: data) else {
            return nil
        }
        for preset in ProfilePreset.allCases {
            let entry = payload.configuration.profiles[preset.rawValue] ?? AutoDropProfileSettings.defaultSettings(for: preset)
            payload.configuration.profiles[preset.rawValue] = sanitized(entry)
        }
        payload.configuration.theme = sanitizedTheme(payload.configuration.theme)
        return payload
    }

    public static func nextIntPreset(after current: Int, in presets: [Int]) -> Int {
        guard let first = presets.first else { return current }
        for preset in presets where preset > current {
            return preset
        }
        return first
    }

    public static func clamp(_ value: Double, to range: ClosedRange<Double>) -> Double {
        guard value.isFinite else { return range.lowerBound }
        return min(max(value, range.lowerBound), range.upperBound)
    }

    public static func clampInt(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
