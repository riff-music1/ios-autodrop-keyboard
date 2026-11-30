import UIKit

private final class ToolbarPillButton: UIButton {
    var horizontalPadding: CGFloat = 8.0

    override var intrinsicContentSize: CGSize {
        let base = super.intrinsicContentSize
        return CGSize(width: base.width + horizontalPadding * 2.0, height: 28.0)
    }
}

final class KeyboardToolbarView: UIView {
    var onSelectMode: ((AutoDropMode) -> Void)?
    var onTapProfileChip: (() -> Void)?
    var onTapQuickChip: (() -> Void)?
    var onTapSettings: (() -> Void)?

    private var modeButtons: [AutoDropMode: ToolbarPillButton] = [:]
    private let profileChipButton = ToolbarPillButton(type: .custom)
    private let quickChipButton = ToolbarPillButton(type: .custom)
    private let settingsButton = UIButton(type: .system)
    private let bottomHairline = UIView()

    private var activeMode: AutoDropMode = .off
    private var currentAccentColor: UIColor = UIColor(hex: 0xFF599E)
    private var currentAccentFlash: UIColor = UIColor(hex: 0xFF8EC0)
    private var currentInactiveColor: UIColor = UIColor(hex: 0x262626)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private func setupUI() {
        translatesAutoresizingMaskIntoConstraints = false

        let heightConstraint = heightAnchor.constraint(equalToConstant: 42.0)
        heightConstraint.priority = UILayoutPriority(998)
        heightConstraint.isActive = true

        let modesStack = UIStackView()
        modesStack.axis = .horizontal
        modesStack.alignment = .center
        modesStack.distribution = .fill
        modesStack.spacing = 3.0
        modesStack.translatesAutoresizingMaskIntoConstraints = false

        for (index, mode) in AutoDropMode.allCases.enumerated() {
            let button = ToolbarPillButton(type: .custom)
            button.horizontalPadding = 7.0
            button.setTitle(mode.pillTitle, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 11.0, weight: .bold)
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.titleLabel?.minimumScaleFactor = 0.75
            button.layer.cornerRadius = 8.0
            button.layer.cornerCurve = .continuous
            button.tag = index
            button.setContentHuggingPriority(.defaultHigh, for: .horizontal)
            button.setContentCompressionResistancePriority(UILayoutPriority(998), for: .horizontal)
            button.addTarget(self, action: #selector(handleModeTapped(_:)), for: .touchDown)
            modeButtons[mode] = button
            modesStack.addArrangedSubview(button)
        }

        configureChip(profileChipButton, horizontalPadding: 7.0)
        profileChipButton.addTarget(self, action: #selector(handleProfileTapped), for: .touchDown)

        configureChip(quickChipButton, horizontalPadding: 7.0)
        quickChipButton.addTarget(self, action: #selector(handleQuickChipTapped), for: .touchDown)
        let quickMinWidth = quickChipButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 40.0)
        quickMinWidth.priority = UILayoutPriority(998)
        quickMinWidth.isActive = true

        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        settingsButton.layer.cornerRadius = 8.0
        settingsButton.layer.cornerCurve = .continuous
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 13.0, weight: .semibold)
        settingsButton.setImage(UIImage(systemName: "gearshape.fill", withConfiguration: iconConfig), for: .normal)
        settingsButton.addTarget(self, action: #selector(handleSettingsTapped), for: .touchUpInside)
        let settingsWidth = settingsButton.widthAnchor.constraint(equalToConstant: 28.0)
        settingsWidth.priority = UILayoutPriority(998)
        let settingsHeight = settingsButton.heightAnchor.constraint(equalToConstant: 28.0)
        settingsHeight.priority = UILayoutPriority(998)
        NSLayoutConstraint.activate([settingsWidth, settingsHeight])

        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        spacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let rightStack = UIStackView(arrangedSubviews: [profileChipButton, quickChipButton, settingsButton])
        rightStack.axis = .horizontal
        rightStack.alignment = .center
        rightStack.spacing = 4.0
        rightStack.translatesAutoresizingMaskIntoConstraints = false

        let mainStack = UIStackView(arrangedSubviews: [modesStack, spacer, rightStack])
        mainStack.axis = .horizontal
        mainStack.alignment = .center
        mainStack.distribution = .fill
        mainStack.spacing = 4.0
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        bottomHairline.translatesAutoresizingMaskIntoConstraints = false

        addSubview(mainStack)
        addSubview(bottomHairline)

        let safeGuide = safeAreaLayoutGuide
        let mainLeading = mainStack.leadingAnchor.constraint(equalTo: safeGuide.leadingAnchor, constant: 6.0)
        mainLeading.priority = UILayoutPriority(998)
        let mainTrailing = mainStack.trailingAnchor.constraint(equalTo: safeGuide.trailingAnchor, constant: -6.0)
        mainTrailing.priority = UILayoutPriority(998)
        let mainTop = mainStack.topAnchor.constraint(equalTo: topAnchor)
        mainTop.priority = UILayoutPriority(998)
        let mainBottom = mainStack.bottomAnchor.constraint(equalTo: bottomAnchor)
        mainBottom.priority = UILayoutPriority(998)
        let hairlineHeight = bottomHairline.heightAnchor.constraint(equalToConstant: 0.5)
        hairlineHeight.priority = UILayoutPriority(998)
        let hairlineLeading = bottomHairline.leadingAnchor.constraint(equalTo: leadingAnchor)
        hairlineLeading.priority = UILayoutPriority(998)
        let hairlineTrailing = bottomHairline.trailingAnchor.constraint(equalTo: trailingAnchor)
        hairlineTrailing.priority = UILayoutPriority(998)
        let hairlineBottom = bottomHairline.bottomAnchor.constraint(equalTo: bottomAnchor)
        hairlineBottom.priority = UILayoutPriority(998)

        NSLayoutConstraint.activate([
            mainLeading,
            mainTrailing,
            mainTop,
            mainBottom,
            hairlineLeading,
            hairlineTrailing,
            hairlineBottom,
            hairlineHeight
        ])
    }

    private func configureChip(_ button: ToolbarPillButton, horizontalPadding: CGFloat) {
        button.horizontalPadding = horizontalPadding
        button.titleLabel?.font = .monospacedDigitSystemFont(ofSize: 11.0, weight: .semibold)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.75
        button.layer.cornerRadius = 8.0
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 1.0
        button.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        button.setContentCompressionResistancePriority(UILayoutPriority(998), for: .horizontal)
    }

    func update(
        with config: AutoDropConfiguration,
        theme: ResolvedKeyboardTheme,
        isDrawerOpen: Bool
    ) {
        let settings = config.currentSettings
        activeMode = settings.mode
        currentAccentColor = theme.accent
        currentAccentFlash = theme.accentFlash
        currentInactiveColor = theme.pillInactive

        backgroundColor = theme.toolbarBackground
        bottomHairline.backgroundColor = theme.divider

        for (mode, button) in modeButtons {
            let isSelected = (mode == settings.mode)
            button.backgroundColor = isSelected ? theme.accent : theme.pillInactive
            button.setTitleColor(isSelected ? theme.accentText : theme.secondaryText, for: .normal)
        }

        profileChipButton.setTitle(config.activeProfile.chipTitle, for: .normal)
        profileChipButton.backgroundColor = theme.pillInactive
        profileChipButton.setTitleColor(theme.primaryText, for: .normal)
        profileChipButton.layer.borderColor = theme.divider.cgColor

        quickChipButton.backgroundColor = theme.pillInactive
        quickChipButton.layer.borderColor = theme.divider.cgColor

        switch settings.mode {
        case .off:
            quickChipButton.setTitle("\(settings.abcFlushDelayMs)ms", for: .normal)
            quickChipButton.setTitleColor(theme.secondaryText, for: .normal)
            quickChipButton.alpha = 0.7
        case .abc:
            quickChipButton.setTitle("\(settings.abcFlushDelayMs)ms", for: .normal)
            quickChipButton.setTitleColor(theme.accent, for: .normal)
            quickChipButton.alpha = 1.0
        case .number123:
            let label = (settings.numberTrigger == .pause)
                ? "\(settings.numberPauseDelayMs)ms"
                : settings.numberTrigger.shortTitle
            quickChipButton.setTitle(label, for: .normal)
            quickChipButton.setTitleColor(theme.accent, for: .normal)
            quickChipButton.alpha = 1.0
        case .word:
            let label = (settings.wordTrigger == .onPause)
                ? "\(settings.wordPauseDelayMs)ms"
                : settings.wordTrigger.chipLabel
            quickChipButton.setTitle(label, for: .normal)
            quickChipButton.setTitleColor(theme.accent, for: .normal)
            quickChipButton.alpha = 1.0
        }

        settingsButton.backgroundColor = isDrawerOpen ? theme.accent : theme.pillInactive
        settingsButton.tintColor = isDrawerOpen ? theme.accentText : theme.primaryText
    }

    func flashActiveModePill() {
        let flashedMode = activeMode
        guard let pill = modeButtons[flashedMode] else { return }
        pill.layer.removeAllAnimations()
        pill.layer.shadowColor = currentAccentColor.cgColor
        pill.layer.shadowOffset = .zero
        pill.layer.shadowRadius = 8.0
        pill.layer.shadowOpacity = 0.9
        pill.layer.masksToBounds = false

        UIView.animate(
            withDuration: 0.06,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState]
        ) { [weak self] in
            guard let self = self else { return }
            pill.backgroundColor = self.currentAccentFlash
            pill.transform = CGAffineTransform(scaleX: 1.08, y: 1.08)
        } completion: { [weak self] finished in
            guard finished else { return }
            UIView.animate(
                withDuration: 0.08,
                delay: 0,
                options: [.allowUserInteraction, .beginFromCurrentState]
            ) { [weak self] in
                guard let self = self else { return }
                let isStillActive = (self.activeMode == flashedMode)
                pill.backgroundColor = isStillActive ? self.currentAccentColor : self.currentInactiveColor
                pill.transform = .identity
                pill.layer.shadowOpacity = 0.0
            }
        }
    }

    @objc private func handleModeTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < AutoDropMode.allCases.count else { return }
        onSelectMode?(AutoDropMode.allCases[sender.tag])
    }

    @objc private func handleProfileTapped() {
        onTapProfileChip?()
    }

    @objc private func handleQuickChipTapped() {
        onTapQuickChip?()
    }

    @objc private func handleSettingsTapped() {
        onTapSettings?()
    }
}
