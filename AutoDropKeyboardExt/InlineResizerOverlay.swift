import UIKit

final class InlineResizerOverlay: UIView {
    var onPasteSyncTapped: (() -> Void)?
    var onProfileChanged: ((ProfilePreset) -> Void)?
    var onModeChanged: ((AutoDropMode) -> Void)?
    var onAbcFlushDelayChanged: ((Int) -> Void)?
    var onNumberTriggerChanged: ((NumberTriggerMode) -> Void)?
    var onNumberPauseDelayChanged: ((Int) -> Void)?
    var onWordTriggerChanged: ((WordTriggerMode) -> Void)?
    var onWordPauseDelayChanged: ((Int) -> Void)?
    var onAutoDotChanged: ((Bool) -> Void)?
    var onDotOnlyChanged: ((Bool) -> Void)?
    var onAutoDetectChanged: ((Bool) -> Void)?
    var onHeightPtChanged: ((Double) -> Void)?
    var onFontSizeChanged: ((Double) -> Void)?
    var onGapModeChanged: ((KeyGapMode) -> Void)?
    var onHapticsChanged: ((Bool) -> Void)?
    var onReset: (() -> Void)?
    var onDone: (() -> Void)?

    private let titleLabel = UILabel()
    private let syncStatusLabel = UILabel()
    private let pasteSyncButton = UIButton(type: .system)
    private let resetButton = UIButton(type: .system)
    private let doneButton = UIButton(type: .system)

    private var profileButtons: [ProfilePreset: UIButton] = [:]
    private var modeButtons: [AutoDropMode: UIButton] = [:]
    private var numberTriggerButtons: [NumberTriggerMode: UIButton] = [:]
    private var wordTriggerButtons: [WordTriggerMode: UIButton] = [:]

    private let abcDelaySlider = UISlider()
    private let abcDelayValueLabel = UILabel()

    private let numberDelaySlider = UISlider()
    private let numberDelayValueLabel = UILabel()

    private let wordDelaySlider = UISlider()
    private let wordDelayValueLabel = UILabel()

    private let autoDotSwitch = UISwitch()
    private let dotOnlySwitch = UISwitch()
    private let autoDetectSwitch = UISwitch()

    private let heightSlider = UISlider()
    private let heightValueLabel = UILabel()

    private let fontSlider = UISlider()
    private let fontValueLabel = UILabel()

    private let tightButton = UIButton(type: .custom)
    private let comfortableButton = UIButton(type: .custom)

    private let hapticsSwitch = UISwitch()
    private let hapticsValueLabel = UILabel()

    private var allRowTitleLabels: [UILabel] = []
    private var allValueLabels: [UILabel] = []
    private var allSliders: [UISlider] = []
    private var allSwitches: [UISwitch] = []

    private let scrollView = UIScrollView()
    private let controlsStack = UIStackView()

    private var currentTheme = ResolvedKeyboardTheme.resolve(from: .defaultValue)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private func setupUI() {
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 12.0
        layer.cornerCurve = .continuous
        layer.borderWidth = 1.0
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 10.0
        layer.shadowOpacity = 0.45

        titleLabel.text = "Pro Settings"
        titleLabel.font = .systemFont(ofSize: 13.0, weight: .bold)

        resetButton.setTitle("Reset", for: .normal)
        resetButton.titleLabel?.font = .systemFont(ofSize: 11.5, weight: .semibold)
        resetButton.layer.cornerRadius = 7.0
        resetButton.layer.cornerCurve = .continuous
        resetButton.addTarget(self, action: #selector(handleReset), for: .touchUpInside)
        let resetWidth = resetButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 50.0)
        resetWidth.priority = UILayoutPriority(998)
        let resetHeight = resetButton.heightAnchor.constraint(equalToConstant: 26.0)
        resetHeight.priority = UILayoutPriority(998)
        NSLayoutConstraint.activate([resetWidth, resetHeight])

        doneButton.setTitle("Done", for: .normal)
        doneButton.titleLabel?.font = .systemFont(ofSize: 11.5, weight: .bold)
        doneButton.layer.cornerRadius = 7.0
        doneButton.layer.cornerCurve = .continuous
        doneButton.addTarget(self, action: #selector(handleDone), for: .touchUpInside)
        let doneWidth = doneButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 52.0)
        doneWidth.priority = UILayoutPriority(998)
        let doneHeight = doneButton.heightAnchor.constraint(equalToConstant: 26.0)
        doneHeight.priority = UILayoutPriority(998)
        NSLayoutConstraint.activate([doneWidth, doneHeight])

        let headerSpacer = UIView()
        headerSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let headerStack = UIStackView(arrangedSubviews: [titleLabel, headerSpacer, resetButton, doneButton])
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 6.0
        headerStack.translatesAutoresizingMaskIntoConstraints = false

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = true
        scrollView.indicatorStyle = .white
        scrollView.alwaysBounceVertical = true
        scrollView.delaysContentTouches = false

        controlsStack.axis = .vertical
        controlsStack.alignment = .fill
        controlsStack.distribution = .fill
        controlsStack.spacing = 8.0
        controlsStack.translatesAutoresizingMaskIntoConstraints = false

        // 0. Paste Sync / Photo from Host App
        pasteSyncButton.setTitle("Paste Sync / Photo from Clipboard", for: .normal)
        pasteSyncButton.titleLabel?.font = .systemFont(ofSize: 11.5, weight: .bold)
        pasteSyncButton.layer.cornerRadius = 8.0
        pasteSyncButton.layer.cornerCurve = .continuous
        let pasteHeight = pasteSyncButton.heightAnchor.constraint(equalToConstant: 30.0)
        pasteHeight.priority = UILayoutPriority(998)
        pasteHeight.isActive = true
        pasteSyncButton.addTarget(self, action: #selector(handlePasteSyncTapped), for: .touchUpInside)

        syncStatusLabel.font = .systemFont(ofSize: 10.5, weight: .medium)
        syncStatusLabel.numberOfLines = 0
        syncStatusLabel.text = "Use 'Sync to Keyboard' in AutoDrop Host or copy any image."

        // 1. Profile Preset Selector
        let profileStack = makeSegmentedStack(spacing: 4.0)
        for (idx, preset) in ProfilePreset.allCases.enumerated() {
            let btn = makePillButton(title: preset.displayName, tag: idx)
            btn.addTarget(self, action: #selector(handleProfileTapped(_:)), for: .touchUpInside)
            profileButtons[preset] = btn
            profileStack.addArrangedSubview(btn)
        }
        let profileRow = makeTitledSegmentedRow(title: "Profile", stack: profileStack)

        // 2. Mode Selector
        let modeStack = makeSegmentedStack(spacing: 4.0)
        for (idx, mode) in AutoDropMode.allCases.enumerated() {
            let btn = makePillButton(title: mode.pillTitle, tag: idx)
            btn.addTarget(self, action: #selector(handleModeTapped(_:)), for: .touchUpInside)
            modeButtons[mode] = btn
            modeStack.addArrangedSubview(btn)
        }
        let modeRow = makeTitledSegmentedRow(title: "Mode", stack: modeStack)

        // 3. ABC Flush Delay (0ms - 40ms)
        configureSlider(
            abcDelaySlider,
            min: Float(AutoDropConfig.abcFlushDelayRange.lowerBound),
            max: Float(AutoDropConfig.abcFlushDelayRange.upperBound)
        )
        abcDelaySlider.addTarget(self, action: #selector(handleAbcDelayChanged), for: .valueChanged)
        let abcDelayRow = makeSliderRow(title: "ABC Flush", slider: abcDelaySlider, valueLabel: abcDelayValueLabel)

        // 4. 123 Trigger Selector (Pause / 1-Dig / 2-Dig / 3-Dig)
        let numTriggerStack = makeSegmentedStack(spacing: 4.0)
        for (idx, trigger) in NumberTriggerMode.allCases.enumerated() {
            let btn = makePillButton(title: trigger.shortTitle, tag: idx)
            btn.addTarget(self, action: #selector(handleNumberTriggerTapped(_:)), for: .touchUpInside)
            numberTriggerButtons[trigger] = btn
            numTriggerStack.addArrangedSubview(btn)
        }
        let numTriggerRow = makeTitledSegmentedRow(title: "123 Trig", stack: numTriggerStack)

        // 5. 123 Pause Delay (40ms - 1000ms)
        configureSlider(
            numberDelaySlider,
            min: Float(AutoDropConfig.numberPauseDelayRange.lowerBound),
            max: Float(AutoDropConfig.numberPauseDelayRange.upperBound)
        )
        numberDelaySlider.addTarget(self, action: #selector(handleNumberDelayChanged), for: .valueChanged)
        let numDelayRow = makeSliderRow(title: "123 Pause", slider: numberDelaySlider, valueLabel: numberDelayValueLabel)

        // 6. Word Trigger Selector (On Pause / On Space / On Both)
        let wordTriggerStack = makeSegmentedStack(spacing: 4.0)
        for (idx, trigger) in WordTriggerMode.allCases.enumerated() {
            let btn = makePillButton(title: trigger.displayName, tag: idx)
            btn.addTarget(self, action: #selector(handleWordTriggerTapped(_:)), for: .touchUpInside)
            wordTriggerButtons[trigger] = btn
            wordTriggerStack.addArrangedSubview(btn)
        }
        let wordTriggerRow = makeTitledSegmentedRow(title: "Word Trig", stack: wordTriggerStack)

        // 7. Word Pause Delay (150ms - 2000ms)
        configureSlider(
            wordDelaySlider,
            min: Float(AutoDropConfig.wordPauseDelayRange.lowerBound),
            max: Float(AutoDropConfig.wordPauseDelayRange.upperBound)
        )
        wordDelaySlider.addTarget(self, action: #selector(handleWordDelayChanged), for: .valueChanged)
        let wordDelayRow = makeSliderRow(title: "Word Pause", slider: wordDelaySlider, valueLabel: wordDelayValueLabel)

        // 8. Auto-Dot Before Drop / Dot-Only / Auto-Detect
        autoDotSwitch.addTarget(self, action: #selector(handleAutoDotToggled), for: .valueChanged)
        let autoDotRow = makeSwitchRow(title: "Auto-Dot Before Drop", toggle: autoDotSwitch)

        dotOnlySwitch.addTarget(self, action: #selector(handleDotOnlyToggled), for: .valueChanged)
        let dotOnlyRow = makeSwitchRow(title: "Dot-Only (No Newline)", toggle: dotOnlySwitch)

        autoDetectSwitch.addTarget(self, action: #selector(handleAutoDetectToggled), for: .valueChanged)
        let autoDetectRow = makeSwitchRow(title: "Auto-Detect Numpad", toggle: autoDetectSwitch)

        // 9. Height (180pt - 340pt) & Font (14pt - 24pt)
        configureSlider(
            heightSlider,
            min: Float(AutoDropConfig.heightPtRange.lowerBound),
            max: Float(AutoDropConfig.heightPtRange.upperBound)
        )
        heightSlider.addTarget(self, action: #selector(handleHeightChanged), for: .valueChanged)
        let heightRow = makeSliderRow(title: "Height", slider: heightSlider, valueLabel: heightValueLabel)

        configureSlider(
            fontSlider,
            min: Float(AutoDropConfig.fontSizeRange.lowerBound),
            max: Float(AutoDropConfig.fontSizeRange.upperBound)
        )
        fontSlider.addTarget(self, action: #selector(handleFontChanged), for: .valueChanged)
        fontSlider.addTarget(self, action: #selector(handleFontEnded), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        let fontRow = makeSliderRow(title: "Font Size", slider: fontSlider, valueLabel: fontValueLabel)

        // 10. Key Gap
        configurePillButton(tightButton, title: "Tight (3pt)", tag: 0)
        configurePillButton(comfortableButton, title: "Comfortable (6pt)", tag: 1)
        tightButton.addTarget(self, action: #selector(handleGapTapped(_:)), for: .touchUpInside)
        comfortableButton.addTarget(self, action: #selector(handleGapTapped(_:)), for: .touchUpInside)
        let gapStack = makeSegmentedStack(spacing: 6.0)
        gapStack.addArrangedSubview(tightButton)
        gapStack.addArrangedSubview(comfortableButton)
        let gapRow = makeTitledSegmentedRow(title: "Key Gap", stack: gapStack)

        // 11. Haptics
        hapticsSwitch.addTarget(self, action: #selector(handleHapticsToggled), for: .valueChanged)
        allSwitches.append(hapticsSwitch)
        configureValueLabel(hapticsValueLabel)
        let hapticsTitle = makeRowTitleLabel("Haptics", width: 72.0)
        let hapticsSpacer = UIView()
        hapticsSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let hapticsRow = UIStackView(arrangedSubviews: [hapticsTitle, hapticsSpacer, hapticsSwitch, hapticsValueLabel])
        hapticsRow.axis = .horizontal
        hapticsRow.alignment = .center
        hapticsRow.spacing = 8.0
        let hapticsHeight = hapticsRow.heightAnchor.constraint(equalToConstant: 32.0)
        hapticsHeight.priority = UILayoutPriority(998)
        hapticsHeight.isActive = true

        [
            pasteSyncButton,
            syncStatusLabel,
            profileRow,
            modeRow,
            abcDelayRow,
            numTriggerRow,
            numDelayRow,
            wordTriggerRow,
            wordDelayRow,
            autoDotRow,
            dotOnlyRow,
            autoDetectRow,
            heightRow,
            fontRow,
            gapRow,
            hapticsRow
        ].forEach { controlsStack.addArrangedSubview($0) }

        addSubview(headerStack)
        addSubview(scrollView)
        scrollView.addSubview(controlsStack)

        let desiredScrollHeight = scrollView.heightAnchor.constraint(equalToConstant: 152.0)
        desiredScrollHeight.priority = UILayoutPriority(750)

        let headerTop = headerStack.topAnchor.constraint(equalTo: topAnchor, constant: 8.0)
        headerTop.priority = UILayoutPriority(998)
        let headerLeading = headerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10.0)
        headerLeading.priority = UILayoutPriority(998)
        let headerTrailing = headerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10.0)
        headerTrailing.priority = UILayoutPriority(998)
        let headerHeight = headerStack.heightAnchor.constraint(equalToConstant: 28.0)
        headerHeight.priority = UILayoutPriority(998)

        let scrollTop = scrollView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 6.0)
        scrollTop.priority = UILayoutPriority(998)
        let scrollLeading = scrollView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10.0)
        scrollLeading.priority = UILayoutPriority(998)
        let scrollTrailing = scrollView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10.0)
        scrollTrailing.priority = UILayoutPriority(998)
        let scrollBottom = scrollView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8.0)
        scrollBottom.priority = UILayoutPriority(998)

        let controlsWidth = controlsStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        controlsWidth.priority = UILayoutPriority(998)

        NSLayoutConstraint.activate([
            headerTop,
            headerLeading,
            headerTrailing,
            headerHeight,

            scrollTop,
            scrollLeading,
            scrollTrailing,
            scrollBottom,
            desiredScrollHeight,

            controlsStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            controlsStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            controlsStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            controlsStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -4.0),
            controlsWidth
        ])
    }

    // MARK: - Component Builders

    private func makeRowTitleLabel(_ text: String, width: CGFloat = 72.0) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 11.5, weight: .medium)
        let w = label.widthAnchor.constraint(equalToConstant: width)
        w.priority = UILayoutPriority(998)
        w.isActive = true
        allRowTitleLabels.append(label)
        return label
    }

    private func configureValueLabel(_ label: UILabel) {
        label.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold)
        label.textAlignment = .right
        let w = label.widthAnchor.constraint(equalToConstant: 48.0)
        w.priority = UILayoutPriority(998)
        w.isActive = true
        allValueLabels.append(label)
    }

    private func configureSlider(_ slider: UISlider, min: Float, max: Float) {
        slider.minimumValue = min
        slider.maximumValue = max
        slider.isContinuous = true
        allSliders.append(slider)
    }

    private func makeSegmentedStack(spacing: CGFloat) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = spacing
        return stack
    }

    private func makePillButton(title: String, tag: Int) -> UIButton {
        let btn = UIButton(type: .custom)
        configurePillButton(btn, title: title, tag: tag)
        return btn
    }

    private func configurePillButton(_ button: UIButton, title: String, tag: Int) {
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 10.5, weight: .semibold)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.7
        button.layer.cornerRadius = 7.0
        button.layer.cornerCurve = .continuous
        button.tag = tag
        let btnHeight = button.heightAnchor.constraint(equalToConstant: 26.0)
        btnHeight.priority = UILayoutPriority(998)
        btnHeight.isActive = true
    }

    private func makeTitledSegmentedRow(title: String, stack: UIStackView) -> UIStackView {
        let label = makeRowTitleLabel(title)
        let row = UIStackView(arrangedSubviews: [label, stack])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 6.0
        let rowHeight = row.heightAnchor.constraint(equalToConstant: 28.0)
        rowHeight.priority = UILayoutPriority(998)
        rowHeight.isActive = true
        return row
    }

    private func makeSliderRow(title: String, slider: UISlider, valueLabel: UILabel) -> UIStackView {
        let label = makeRowTitleLabel(title)
        configureValueLabel(valueLabel)
        let row = UIStackView(arrangedSubviews: [label, slider, valueLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 6.0
        let rowHeight = row.heightAnchor.constraint(equalToConstant: 28.0)
        rowHeight.priority = UILayoutPriority(998)
        rowHeight.isActive = true
        return row
    }

    private func makeSwitchRow(title: String, toggle: UISwitch) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 11.5, weight: .medium)
        allRowTitleLabels.append(label)
        allSwitches.append(toggle)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [label, spacer, toggle])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8.0
        let rowHeight = row.heightAnchor.constraint(equalToConstant: 32.0)
        rowHeight.priority = UILayoutPriority(998)
        rowHeight.isActive = true
        return row
    }

    // MARK: - State & Theme Updates

    func setSyncStatusMessage(_ text: String, isError: Bool = false) {
        syncStatusLabel.text = text
        syncStatusLabel.textColor = isError ? UIColor(hex: 0xFF6B6B) : currentTheme.secondaryText
    }

    func update(with config: AutoDropConfiguration, theme: ResolvedKeyboardTheme) {
        currentTheme = theme
        let settings = config.currentSettings

        backgroundColor = theme.toolbarBackground.withAlphaComponent(0.97)
        layer.borderColor = theme.divider.cgColor
        scrollView.indicatorStyle = (config.theme.preset.palette.isLight && !theme.hasBackgroundPhoto) ? .black : .white
        titleLabel.textColor = theme.primaryText
        syncStatusLabel.textColor = theme.secondaryText

        resetButton.backgroundColor = theme.specialKey
        resetButton.setTitleColor(theme.secondaryText, for: .normal)
        doneButton.backgroundColor = theme.accent
        doneButton.setTitleColor(theme.accentText, for: .normal)

        pasteSyncButton.backgroundColor = theme.accent.withAlphaComponent(0.18)
        pasteSyncButton.setTitleColor(theme.accent, for: .normal)

        for label in allRowTitleLabels {
            label.textColor = theme.primaryText
        }
        for label in allValueLabels {
            label.textColor = theme.accent
        }
        for slider in allSliders {
            slider.minimumTrackTintColor = theme.accent
            slider.maximumTrackTintColor = theme.pressedKey
            slider.thumbTintColor = theme.primaryText
        }
        for toggle in allSwitches {
            toggle.onTintColor = theme.accent
        }

        for (preset, btn) in profileButtons {
            let selected = (preset == config.activeProfile)
            btn.backgroundColor = selected ? theme.accent : theme.standardKey
            btn.setTitleColor(selected ? theme.accentText : theme.secondaryText, for: .normal)
        }

        for (mode, btn) in modeButtons {
            let selected = (mode == settings.mode)
            btn.backgroundColor = selected ? theme.accent : theme.standardKey
            btn.setTitleColor(selected ? theme.accentText : theme.secondaryText, for: .normal)
        }

        for (trigger, btn) in numberTriggerButtons {
            let selected = (trigger == settings.numberTrigger)
            btn.backgroundColor = selected ? theme.accent : theme.standardKey
            btn.setTitleColor(selected ? theme.accentText : theme.secondaryText, for: .normal)
        }

        for (trigger, btn) in wordTriggerButtons {
            let selected = (trigger == settings.wordTrigger)
            btn.backgroundColor = selected ? theme.accent : theme.standardKey
            btn.setTitleColor(selected ? theme.accentText : theme.secondaryText, for: .normal)
        }

        abcDelaySlider.value = Float(settings.abcFlushDelayMs)
        abcDelayValueLabel.text = "\(settings.abcFlushDelayMs)ms"

        numberDelaySlider.value = Float(settings.numberPauseDelayMs)
        numberDelayValueLabel.text = "\(settings.numberPauseDelayMs)ms"

        wordDelaySlider.value = Float(settings.wordPauseDelayMs)
        wordDelayValueLabel.text = "\(settings.wordPauseDelayMs)ms"

        autoDotSwitch.isOn = settings.autoDotBeforeDrop
        dotOnlySwitch.isOn = settings.dotOnlyNoNewline
        autoDetectSwitch.isOn = settings.autoDetectLayout

        heightSlider.value = Float(settings.keyboardHeightPt)
        heightValueLabel.text = "\(Int(settings.keyboardHeightPt.rounded()))pt"

        fontSlider.value = Float(settings.keyFontSize)
        fontValueLabel.text = "\(Int(settings.keyFontSize.rounded()))pt"

        let isTight = (settings.keyGapMode == .tight)
        tightButton.backgroundColor = isTight ? theme.accent : theme.standardKey
        tightButton.setTitleColor(isTight ? theme.accentText : theme.secondaryText, for: .normal)
        comfortableButton.backgroundColor = isTight ? theme.standardKey : theme.accent
        comfortableButton.setTitleColor(isTight ? theme.secondaryText : theme.accentText, for: .normal)

        hapticsSwitch.isOn = settings.hapticsEnabled
        hapticsValueLabel.text = settings.hapticsEnabled ? "ON" : "OFF"
        hapticsValueLabel.textColor = settings.hapticsEnabled ? theme.accent : theme.secondaryText
    }

    // MARK: - Actions

    @objc private func handlePasteSyncTapped() {
        onPasteSyncTapped?()
    }

    @objc private func handleProfileTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < ProfilePreset.allCases.count else { return }
        onProfileChanged?(ProfilePreset.allCases[sender.tag])
    }

    @objc private func handleModeTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < AutoDropMode.allCases.count else { return }
        onModeChanged?(AutoDropMode.allCases[sender.tag])
    }

    @objc private func handleAbcDelayChanged() {
        let value = Int(abcDelaySlider.value.rounded())
        abcDelayValueLabel.text = "\(value)ms"
        onAbcFlushDelayChanged?(value)
    }

    @objc private func handleNumberTriggerTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < NumberTriggerMode.allCases.count else { return }
        onNumberTriggerChanged?(NumberTriggerMode.allCases[sender.tag])
    }

    @objc private func handleNumberDelayChanged() {
        let stepped = Int((Double(numberDelaySlider.value) / 10.0).rounded() * 10.0)
        numberDelayValueLabel.text = "\(stepped)ms"
        onNumberPauseDelayChanged?(stepped)
    }

    @objc private func handleWordTriggerTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < WordTriggerMode.allCases.count else { return }
        onWordTriggerChanged?(WordTriggerMode.allCases[sender.tag])
    }

    @objc private func handleWordDelayChanged() {
        let stepped = Int((Double(wordDelaySlider.value) / 25.0).rounded() * 25.0)
        wordDelayValueLabel.text = "\(stepped)ms"
        onWordPauseDelayChanged?(stepped)
    }

    @objc private func handleAutoDotToggled() {
        onAutoDotChanged?(autoDotSwitch.isOn)
    }

    @objc private func handleDotOnlyToggled() {
        onDotOnlyChanged?(dotOnlySwitch.isOn)
    }

    @objc private func handleAutoDetectToggled() {
        onAutoDetectChanged?(autoDetectSwitch.isOn)
    }

    @objc private func handleHeightChanged() {
        let value = Double(heightSlider.value.rounded())
        heightValueLabel.text = "\(Int(value))pt"
        onHeightPtChanged?(value)
    }

    @objc private func handleFontChanged() {
        let value = Double(fontSlider.value.rounded())
        fontValueLabel.text = "\(Int(value))pt"
        onFontSizeChanged?(value)
    }

    @objc private func handleFontEnded() {
        let value = Double(fontSlider.value.rounded())
        fontSlider.setValue(Float(value), animated: true)
        fontValueLabel.text = "\(Int(value))pt"
        onFontSizeChanged?(value)
    }

    @objc private func handleGapTapped(_ sender: UIButton) {
        let mode: KeyGapMode = (sender.tag == 0) ? .tight : .comfortable
        onGapModeChanged?(mode)
    }

    @objc private func handleHapticsToggled() {
        let enabled = hapticsSwitch.isOn
        hapticsValueLabel.text = enabled ? "ON" : "OFF"
        hapticsValueLabel.textColor = enabled ? currentTheme.accent : currentTheme.secondaryText
        onHapticsChanged?(enabled)
    }

    @objc private func handleReset() {
        onReset?()
    }

    @objc private func handleDone() {
        onDone?()
    }
}
