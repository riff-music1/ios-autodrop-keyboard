import UIKit

enum KeyboardShiftState {
    case lowercase
    case uppercase
    case capsLock

    var isUppercase: Bool {
        self != .lowercase
    }
}

enum KeyAction {
    case character(String)
    case shift
    case backspace
    case space
    case dotKey
    case switchToSymbols
    case switchToSecondarySymbols
    case switchToLetters
    case globe
}

enum KeyVisualStyle {
    case standard
    case numpadDigit
    case special
    case accent
}

final class KeyButton: UIButton {
    var action: KeyAction
    let style: KeyVisualStyle
    let lowercaseChar: String?
    let uppercaseChar: String?
    private var symbolName: String?

    var onTouchDownTrigger: ((KeyButton) -> Void)?
    var onTouchEndNotify: ((KeyButton) -> Void)?
    var skipPressAnimation: Bool = false

    private var normalBgColor: UIColor = UIColor(hex: 0x232323)
    private var pressedBgColor: UIColor = UIColor(hex: 0x383838)
    private var isKeyPressed = false
    private var hasFiredCurrentTouch = false

    init(
        action: KeyAction,
        style: KeyVisualStyle,
        title: String? = nil,
        lowercaseChar: String? = nil,
        uppercaseChar: String? = nil,
        symbolName: String? = nil,
        fontSize: CGFloat = 19.0
    ) {
        self.action = action
        self.style = style
        self.lowercaseChar = lowercaseChar
        self.uppercaseChar = uppercaseChar
        self.symbolName = symbolName

        super.init(frame: .zero)
        setupAppearance(title: title, symbolName: symbolName, fontSize: fontSize)
        setupTouchHandling()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private func setupAppearance(title: String?, symbolName: String?, fontSize: CGFloat) {
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 8.0
        layer.cornerCurve = .continuous
        clipsToBounds = true
        isMultipleTouchEnabled = false
        isExclusiveTouch = false

        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.6
        titleLabel?.lineBreakMode = .byClipping
        titleLabel?.textAlignment = .center

        if let title = title {
            setTitle(title, for: .normal)
        }

        updateFontSize(fontSize)
        if let symbolName = symbolName {
            setSymbol(symbolName, fontSize: fontSize)
        }
    }

    private func setupTouchHandling() {
        if case .globe = action {
            // Globe touch visuals only; KeyboardViewController binds handleGlobeTouch to .allTouchEvents
            addTarget(self, action: #selector(handleGlobeVisualDown), for: .touchDown)
            addTarget(self, action: #selector(handleTouchUpOrCancel), for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
            return
        }

        addTarget(self, action: #selector(handleTouchDown), for: .touchDown)
        addTarget(self, action: #selector(handleTouchDragExit), for: .touchDragExit)
        addTarget(self, action: #selector(handleTouchUpOrCancel), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    }

    func applyTheme(_ theme: ResolvedKeyboardTheme) {
        switch style {
        case .standard, .numpadDigit:
            normalBgColor = theme.standardKey
            pressedBgColor = theme.pressedKey
            setTitleColor(theme.primaryText, for: .normal)
            tintColor = theme.primaryText
        case .special:
            normalBgColor = theme.specialKey
            pressedBgColor = theme.pressedKey
            setTitleColor(theme.primaryText, for: .normal)
            tintColor = theme.primaryText
        case .accent:
            normalBgColor = theme.accent
            pressedBgColor = theme.accentPressed
            setTitleColor(theme.accentText, for: .normal)
            tintColor = theme.accentText
        }

        if let borderColor = theme.keyBorderColor {
            layer.borderWidth = 1.0
            layer.borderColor = borderColor.cgColor
        } else {
            layer.borderWidth = 0.0
            layer.borderColor = nil
        }

        if !isKeyPressed {
            backgroundColor = normalBgColor
        }
    }

    func applyCase(uppercase: Bool) {
        guard let lower = lowercaseChar, let upper = uppercaseChar else { return }
        let char = uppercase ? upper : lower
        action = .character(char)
        setTitle(char, for: .normal)
    }

    func applyShiftVisualState(_ state: KeyboardShiftState, fontSize: CGFloat, theme: ResolvedKeyboardTheme) {
        switch state {
        case .lowercase:
            normalBgColor = theme.specialKey
            pressedBgColor = theme.pressedKey
            tintColor = theme.primaryText
            setSymbol("shift", fontSize: fontSize)
        case .uppercase:
            normalBgColor = theme.pressedKey
            pressedBgColor = theme.specialKey
            tintColor = theme.accent
            setSymbol("shift.fill", fontSize: fontSize)
        case .capsLock:
            normalBgColor = theme.accent
            pressedBgColor = theme.accentPressed
            tintColor = theme.accentText
            setSymbol("capslock.fill", fontSize: fontSize)
        }
        if !isKeyPressed {
            layer.removeAllAnimations()
            backgroundColor = normalBgColor
            transform = .identity
        }
    }

    func updateFontSize(_ pointSize: CGFloat) {
        switch style {
        case .standard:
            titleLabel?.font = .systemFont(ofSize: pointSize, weight: .regular)
        case .numpadDigit:
            titleLabel?.font = .systemFont(ofSize: pointSize, weight: .medium)
        case .special:
            let scaled = max(11.0, (pointSize * 0.72).rounded())
            titleLabel?.font = .systemFont(ofSize: scaled, weight: .medium)
        case .accent:
            let scaled = min(28.0, max(16.0, (pointSize * 1.15).rounded()))
            titleLabel?.font = .systemFont(ofSize: scaled, weight: .bold)
        }

        if let symbolName = symbolName {
            setSymbol(symbolName, fontSize: pointSize)
        }
    }

    private func setSymbol(_ name: String, fontSize: CGFloat) {
        self.symbolName = name
        let symbolPointSize = max(14.0, (fontSize * 0.90).rounded())
        let config = UIImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .medium)
        setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
    }

    func resetTouchState() {
        hasFiredCurrentTouch = false
        isKeyPressed = false
        layer.removeAllAnimations()
        backgroundColor = normalBgColor
        transform = .identity
    }

    @objc private func handleGlobeVisualDown() {
        applyPressVisuals()
    }

    @objc private func handleTouchDown() {
        guard !hasFiredCurrentTouch else { return }
        hasFiredCurrentTouch = true
        applyPressVisuals()
        onTouchDownTrigger?(self)
    }

    @objc private func handleTouchDragExit() {
        // Release visual highlight only; keep hasFiredCurrentTouch = true so re-entry cannot double-fire.
        releasePressVisuals()
    }

    @objc private func handleTouchUpOrCancel() {
        hasFiredCurrentTouch = false
        releasePressVisuals()
        onTouchEndNotify?(self)
    }

    private func applyPressVisuals() {
        guard !isKeyPressed else { return }
        isKeyPressed = true
        if skipPressAnimation {
            backgroundColor = pressedBgColor
            return
        }
        UIView.animate(
            withDuration: 0.04,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState]
        ) {
            self.backgroundColor = self.pressedBgColor
            self.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
        }
    }

    private func releasePressVisuals() {
        guard isKeyPressed else { return }
        isKeyPressed = false
        if skipPressAnimation {
            backgroundColor = normalBgColor
            transform = .identity
            return
        }
        UIView.animate(
            withDuration: 0.09,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState]
        ) {
            self.backgroundColor = self.normalBgColor
            self.transform = .identity
        }
    }
}
