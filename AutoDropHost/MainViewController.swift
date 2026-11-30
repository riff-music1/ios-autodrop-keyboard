import PhotosUI
import UIKit
import UniformTypeIdentifiers

final class MainViewController: UIViewController, UITextViewDelegate, PHPickerViewControllerDelegate {
    private let bgColor = UIColor(hex: 0x151515)
    private let cardColor = UIColor(hex: 0x202020)
    private let borderColor = UIColor(hex: 0x2C2C2C)
    private let specialKeyColor = UIColor(hex: 0x2C2C2C)
    private let accentColor = UIColor(hex: 0xFF599E)
    private let secondaryTextColor = UIColor(hex: 0xA0A0A0)

    private var config: AutoDropConfiguration = AutoDropConfig.loadConfiguration()
    private var cachedPhoto: UIImage?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // Diagnostics Card
    private let enabledStatusPill = UILabel()
    private let fullAccessHintLabel = UILabel()

    // Live Tester Card
    private let testerTextView = UITextView()
    private let testerPlaceholderLabel = UILabel()
    private let dropBadgeLabel = UILabel()
    private let doneEditingButton = UIButton(type: .system)
    private var previousTextLength = 0
    private var previousNewlineCount = 0
    private var dotOnlyDropCount = 0

    // Speed & Profile Card Controls
    private let profileSegmented = UISegmentedControl(items: ProfilePreset.allCases.map { $0.displayName })
    private let modeSegmented = UISegmentedControl(items: AutoDropMode.allCases.map { $0.pillTitle })
    private let abcDelaySlider = UISlider()
    private let abcDelayValueLabel = UILabel()
    private let numTriggerSegmented = UISegmentedControl(items: NumberTriggerMode.allCases.map { $0.shortTitle })
    private let numDelaySlider = UISlider()
    private let numDelayValueLabel = UILabel()
    private let wordTriggerSegmented = UISegmentedControl(items: WordTriggerMode.allCases.map { $0.displayName })
    private let wordDelaySlider = UISlider()
    private let wordDelayValueLabel = UILabel()

    private let autoDotSwitch = UISwitch()
    private let dotOnlySwitch = UISwitch()
    private let autoDetectSwitch = UISwitch()
    private let hapticsSwitch = UISwitch()

    private let heightSlider = UISlider()
    private let heightValueLabel = UILabel()
    private let fontSlider = UISlider()
    private let fontValueLabel = UILabel()
    private let gapSegmented = UISegmentedControl(items: KeyGapMode.allCases.map { $0.displayName })

    // Theme & Photo Studio Card Controls
    private let themePreview = ThemePreviewView()
    private var themePresetButtons: [KeyboardThemePreset: UIButton] = [:]
    private var swatchButtons: [(hex: UInt32, button: UIButton)] = []
    private let textColorSegmented = UISegmentedControl(items: KeyTextColorMode.allCases.map { $0.displayName })
    private let photoDimSlider = UISlider()
    private let photoDimValueLabel = UILabel()
    private let keyOpacitySlider = UISlider()
    private let keyOpacityValueLabel = UILabel()
    private let keyBordersSwitch = UISwitch()

    // Sync Card
    private let syncStatusLabel = UILabel()

    override var preferredStatusBarStyle: UIStatusBarStyle {
        .lightContent
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = bgColor

        configureSegmentedAppearance()
        loadInitialPhoto()
        setupLayout()
        observeNotifications()
        refreshDiagnostics()
        refreshAllControls()
    }

    private func configureSegmentedAppearance() {
        let seg = UISegmentedControl.appearance()
        seg.selectedSegmentTintColor = accentColor
        seg.backgroundColor = bgColor
        seg.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        seg.setTitleTextAttributes([.foregroundColor: secondaryTextColor], for: .normal)
    }

    private func loadInitialPhoto() {
        if config.theme.hasBackgroundPhoto {
            cachedPhoto = KeyboardImageHelper.loadBackgroundImage()
            if cachedPhoto == nil {
                config.theme.hasBackgroundPhoto = false
                AutoDropConfig.saveConfiguration(config)
            }
        }
    }

    // MARK: - Layout

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.backgroundColor = bgColor
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 16.0
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safe.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12.0),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 16.0),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -16.0),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -28.0),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32.0)
        ])

        contentStack.addArrangedSubview(buildHeaderView())
        contentStack.addArrangedSubview(buildDiagnosticsCard())
        contentStack.addArrangedSubview(buildLiveTesterCard())
        contentStack.addArrangedSubview(buildSpeedAndProfileCard())
        contentStack.addArrangedSubview(buildThemeStudioCard())
        contentStack.addArrangedSubview(buildSyncCard())
    }

    private func buildHeaderView() -> UIView {
        let iconContainer = UIView()
        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.backgroundColor = accentColor.withAlphaComponent(0.18)
        iconContainer.layer.cornerRadius = 12.0
        iconContainer.layer.cornerCurve = .continuous

        let iconView = UIImageView(
            image: UIImage(
                systemName: "keyboard",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 20.0, weight: .semibold)
            )
        )
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.tintColor = accentColor
        iconView.contentMode = .scaleAspectFit
        iconContainer.addSubview(iconView)

        NSLayoutConstraint.activate([
            iconContainer.widthAnchor.constraint(equalToConstant: 44.0),
            iconContainer.heightAnchor.constraint(equalToConstant: 44.0),
            iconView.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor)
        ])

        let titleLabel = UILabel()
        titleLabel.text = "AutoDrop Pro"
        titleLabel.font = .systemFont(ofSize: 24.0, weight: .bold)
        titleLabel.textColor = .white

        let subtitleLabel = UILabel()
        subtitleLabel.text = "Zero-latency auto-drop, themes & photo studio"
        subtitleLabel.font = .systemFont(ofSize: 13.0, weight: .medium)
        subtitleLabel.textColor = secondaryTextColor
        subtitleLabel.numberOfLines = 0

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2.0

        let headerStack = UIStackView(arrangedSubviews: [iconContainer, textStack])
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 12.0
        return headerStack
    }

    // MARK: - 1. Diagnostics Card

    private func buildDiagnosticsCard() -> UIView {
        let headerLeft = makeCardHeader(iconName: "checkmark.shield.fill", title: "Keyboard Status & Setup")

        enabledStatusPill.font = .systemFont(ofSize: 11.0, weight: .bold)
        enabledStatusPill.textAlignment = .center
        enabledStatusPill.layer.cornerRadius = 10.0
        enabledStatusPill.clipsToBounds = true
        enabledStatusPill.heightAnchor.constraint(greaterThanOrEqualToConstant: 22.0).isActive = true
        enabledStatusPill.setContentHuggingPriority(.required, for: .horizontal)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        spacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let topRow = UIStackView(arrangedSubviews: [headerLeft, spacer, enabledStatusPill])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 8.0

        fullAccessHintLabel.font = .systemFont(ofSize: 12.0, weight: .medium)
        fullAccessHintLabel.textColor = secondaryTextColor
        fullAccessHintLabel.numberOfLines = 0

        let stepsStack = UIStackView()
        stepsStack.axis = .vertical
        stepsStack.spacing = 7.0
        let steps = [
            "Open Settings > General > Keyboard > Keyboards",
            "Tap Add New Keyboard and choose AutoDrop",
            "Tap AutoDrop and turn ON Allow Full Access",
            "Tap Sync to Keyboard below, then Paste Sync inside the Gear drawer"
        ]
        for (idx, text) in steps.enumerated() {
            stepsStack.addArrangedSubview(makeStepRow(number: "\(idx + 1)", text: text))
        }

        let openSettingsBtn = makePrimaryButton(title: "  Open Settings", iconName: "arrow.up.right.square.fill")
        openSettingsBtn.addTarget(self, action: #selector(handleOpenSettings), for: .touchUpInside)

        let bodyStack = UIStackView(arrangedSubviews: [topRow, fullAccessHintLabel, stepsStack, openSettingsBtn])
        bodyStack.axis = .vertical
        bodyStack.spacing = 12.0
        return makeCardContainer(with: bodyStack)
    }

    // MARK: - 2. Live Tester Card

    private func buildLiveTesterCard() -> UIView {
        let headerLeft = makeCardHeader(iconName: "text.cursor", title: "Live Tester")

        dropBadgeLabel.text = "0 drops"
        dropBadgeLabel.font = .monospacedDigitSystemFont(ofSize: 11.0, weight: .bold)
        dropBadgeLabel.textColor = accentColor
        dropBadgeLabel.textAlignment = .center
        dropBadgeLabel.backgroundColor = accentColor.withAlphaComponent(0.16)
        dropBadgeLabel.layer.cornerRadius = 11.0
        dropBadgeLabel.clipsToBounds = true
        dropBadgeLabel.isHidden = true
        dropBadgeLabel.setContentHuggingPriority(.required, for: .horizontal)
        dropBadgeLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 22.0).isActive = true

        doneEditingButton.setTitle("Done", for: .normal)
        doneEditingButton.titleLabel?.font = .systemFont(ofSize: 13.0, weight: .semibold)
        doneEditingButton.setTitleColor(secondaryTextColor, for: .normal)
        doneEditingButton.backgroundColor = specialKeyColor
        doneEditingButton.layer.cornerRadius = 8.0
        doneEditingButton.layer.cornerCurve = .continuous
        doneEditingButton.isHidden = true
        doneEditingButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 54.0).isActive = true
        doneEditingButton.heightAnchor.constraint(equalToConstant: 28.0).isActive = true
        doneEditingButton.addTarget(self, action: #selector(handleDismissKeyboard), for: .touchUpInside)

        let clearButton = UIButton(type: .system)
        clearButton.setTitle("Clear", for: .normal)
        clearButton.titleLabel?.font = .systemFont(ofSize: 13.0, weight: .semibold)
        clearButton.setTitleColor(accentColor, for: .normal)
        clearButton.backgroundColor = accentColor.withAlphaComponent(0.16)
        clearButton.layer.cornerRadius = 8.0
        clearButton.layer.cornerCurve = .continuous
        clearButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 56.0).isActive = true
        clearButton.heightAnchor.constraint(equalToConstant: 28.0).isActive = true
        clearButton.addTarget(self, action: #selector(handleClearTester), for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        spacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let headerRow = UIStackView(arrangedSubviews: [headerLeft, dropBadgeLabel, spacer, doneEditingButton, clearButton])
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        headerRow.spacing = 8.0

        testerTextView.translatesAutoresizingMaskIntoConstraints = false
        testerTextView.backgroundColor = bgColor
        testerTextView.textColor = .white
        testerTextView.tintColor = accentColor
        testerTextView.font = .systemFont(ofSize: 15.0, weight: .regular)
        testerTextView.keyboardAppearance = .dark
        testerTextView.layer.cornerRadius = 12.0
        testerTextView.layer.cornerCurve = .continuous
        testerTextView.layer.borderWidth = 1.4
        testerTextView.layer.borderColor = UIColor(hex: 0x303030).cgColor
        testerTextView.textContainerInset = UIEdgeInsets(top: 12.0, left: 10.0, bottom: 12.0, right: 10.0)
        testerTextView.delegate = self
        testerTextView.heightAnchor.constraint(equalToConstant: 136.0).isActive = true

        testerPlaceholderLabel.translatesAutoresizingMaskIntoConstraints = false
        testerPlaceholderLabel.text = "Test Your Keyboard Here"
        testerPlaceholderLabel.font = .systemFont(ofSize: 15.0, weight: .regular)
        testerPlaceholderLabel.textColor = secondaryTextColor.withAlphaComponent(0.75)

        let editorWrapper = UIView()
        editorWrapper.translatesAutoresizingMaskIntoConstraints = false
        editorWrapper.addSubview(testerTextView)
        editorWrapper.addSubview(testerPlaceholderLabel)

        NSLayoutConstraint.activate([
            testerTextView.topAnchor.constraint(equalTo: editorWrapper.topAnchor),
            testerTextView.leadingAnchor.constraint(equalTo: editorWrapper.leadingAnchor),
            testerTextView.trailingAnchor.constraint(equalTo: editorWrapper.trailingAnchor),
            testerTextView.bottomAnchor.constraint(equalTo: editorWrapper.bottomAnchor),

            testerPlaceholderLabel.topAnchor.constraint(equalTo: testerTextView.topAnchor, constant: 12.0),
            testerPlaceholderLabel.leadingAnchor.constraint(equalTo: testerTextView.leadingAnchor, constant: 15.0),
            testerPlaceholderLabel.trailingAnchor.constraint(lessThanOrEqualTo: testerTextView.trailingAnchor, constant: -15.0)
        ])

        let bodyStack = UIStackView(arrangedSubviews: [headerRow, editorWrapper])
        bodyStack.axis = .vertical
        bodyStack.spacing = 12.0
        return makeCardContainer(with: bodyStack)
    }

    // MARK: - 3. Speed & Profile Controls Card

    private func buildSpeedAndProfileCard() -> UIView {
        let header = makeCardHeader(iconName: "bolt.fill", title: "Overdrive Speed & Profiles")

        profileSegmented.addTarget(self, action: #selector(handleProfileChanged), for: .valueChanged)
        modeSegmented.addTarget(self, action: #selector(handleModeChanged), for: .valueChanged)
        numTriggerSegmented.addTarget(self, action: #selector(handleNumTriggerChanged), for: .valueChanged)
        wordTriggerSegmented.addTarget(self, action: #selector(handleWordTriggerChanged), for: .valueChanged)
        gapSegmented.addTarget(self, action: #selector(handleGapChanged), for: .valueChanged)

        configureHostSlider(abcDelaySlider, min: 0, max: 40)
        abcDelaySlider.addTarget(self, action: #selector(handleAbcDelayChanged), for: .valueChanged)

        configureHostSlider(numDelaySlider, min: 40, max: 1000)
        numDelaySlider.addTarget(self, action: #selector(handleNumDelayChanged), for: .valueChanged)

        configureHostSlider(wordDelaySlider, min: 150, max: 2000)
        wordDelaySlider.addTarget(self, action: #selector(handleWordDelayChanged), for: .valueChanged)

        configureHostSlider(heightSlider, min: 180, max: 340)
        heightSlider.addTarget(self, action: #selector(handleHeightChanged), for: .valueChanged)

        configureHostSlider(fontSlider, min: 14, max: 24)
        fontSlider.addTarget(self, action: #selector(handleFontChanged), for: .valueChanged)

        autoDotSwitch.onTintColor = accentColor
        autoDotSwitch.addTarget(self, action: #selector(handleSwitchesChanged), for: .valueChanged)

        dotOnlySwitch.onTintColor = accentColor
        dotOnlySwitch.addTarget(self, action: #selector(handleSwitchesChanged), for: .valueChanged)

        autoDetectSwitch.onTintColor = accentColor
        autoDetectSwitch.addTarget(self, action: #selector(handleSwitchesChanged), for: .valueChanged)

        hapticsSwitch.onTintColor = accentColor
        hapticsSwitch.addTarget(self, action: #selector(handleSwitchesChanged), for: .valueChanged)

        let stack = UIStackView(arrangedSubviews: [
            header,
            makeLabeledControl("Profile Preset", control: profileSegmented),
            makeLabeledControl("Active Mode", control: modeSegmented),
            makeSliderBlock(title: "ABC Flush Delay (0–40ms)", slider: abcDelaySlider, valueLabel: abcDelayValueLabel),
            makeLabeledControl("123 Mode Trigger", control: numTriggerSegmented),
            makeSliderBlock(title: "123 Pause Delay (40–1000ms)", slider: numDelaySlider, valueLabel: numDelayValueLabel),
            makeLabeledControl("WORD Mode Trigger", control: wordTriggerSegmented),
            makeSliderBlock(title: "WORD Pause Delay (150–2000ms)", slider: wordDelaySlider, valueLabel: wordDelayValueLabel),
            makeSwitchRow(title: "Auto-Dot Before Drop", toggle: autoDotSwitch),
            makeSwitchRow(title: "Dot-Only Mode (No Newline)", toggle: dotOnlySwitch),
            makeSwitchRow(title: "Auto-Detect Numpad Fields", toggle: autoDetectSwitch),
            makeSwitchRow(title: "Key Press Haptics", toggle: hapticsSwitch),
            makeSliderBlock(title: "Keyboard Height (180–340pt)", slider: heightSlider, valueLabel: heightValueLabel),
            makeSliderBlock(title: "Key Font Size (14–24pt)", slider: fontSlider, valueLabel: fontValueLabel),
            makeLabeledControl("Key Gap Spacing", control: gapSegmented)
        ])
        stack.axis = .vertical
        stack.spacing = 14.0
        return makeCardContainer(with: stack)
    }

    // MARK: - 4. Theme & Gallery Photo Studio Card

    private func buildThemeStudioCard() -> UIView {
        let header = makeCardHeader(iconName: "paintpalette.fill", title: "Theme & Photo Studio")

        // 6 Theme Preset Grid (2 rows x 3 columns)
        let themeRowsStack = UIStackView()
        themeRowsStack.axis = .vertical
        themeRowsStack.spacing = 8.0

        let presets = KeyboardThemePreset.allCases
        for rowStart in stride(from: 0, to: presets.count, by: 3) {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 8.0
            for idx in rowStart..<min(rowStart + 3, presets.count) {
                let preset = presets[idx]
                let btn = UIButton(type: .system)
                btn.setTitle(preset.displayName, for: .normal)
                btn.titleLabel?.font = .systemFont(ofSize: 11.5, weight: .semibold)
                btn.titleLabel?.adjustsFontSizeToFitWidth = true
                btn.titleLabel?.minimumScaleFactor = 0.7
                btn.layer.cornerRadius = 9.0
                btn.layer.cornerCurve = .continuous
                btn.layer.borderWidth = 1.5
                btn.heightAnchor.constraint(equalToConstant: 34.0).isActive = true
                btn.tag = idx
                btn.addTarget(self, action: #selector(handleThemePresetTapped(_:)), for: .touchUpInside)
                themePresetButtons[preset] = btn
                row.addArrangedSubview(btn)
            }
            themeRowsStack.addArrangedSubview(row)
        }

        // Accent Swatches
        let swatchStack = UIStackView()
        swatchStack.axis = .horizontal
        swatchStack.distribution = .equalSpacing
        swatchStack.alignment = .center
        for (idx, swatch) in AutoDropConfig.accentSwatches.enumerated() {
            let btn = UIButton(type: .custom)
            btn.backgroundColor = UIColor(hex: swatch.hex)
            btn.layer.cornerRadius = 15.0
            btn.layer.borderWidth = 2.0
            btn.tag = idx
            btn.addTarget(self, action: #selector(handleAccentSwatchTapped(_:)), for: .touchUpInside)
            NSLayoutConstraint.activate([
                btn.widthAnchor.constraint(equalToConstant: 30.0),
                btn.heightAnchor.constraint(equalToConstant: 30.0)
            ])
            swatchButtons.append((hex: swatch.hex, button: btn))
            swatchStack.addArrangedSubview(btn)
        }

        textColorSegmented.addTarget(self, action: #selector(handleTextColorChanged), for: .valueChanged)

        let pickPhotoBtn = makePrimaryButton(title: "  Pick Photo from Gallery", iconName: "photo.on.rectangle.angled")
        pickPhotoBtn.addTarget(self, action: #selector(handlePickPhoto), for: .touchUpInside)

        configureHostSlider(photoDimSlider, min: 0, max: 85)
        photoDimSlider.addTarget(self, action: #selector(handlePhotoDimChanged), for: .valueChanged)

        configureHostSlider(keyOpacitySlider, min: 15, max: 100)
        keyOpacitySlider.addTarget(self, action: #selector(handleKeyOpacityChanged), for: .valueChanged)

        keyBordersSwitch.onTintColor = accentColor
        keyBordersSwitch.addTarget(self, action: #selector(handleKeyBordersChanged), for: .valueChanged)

        let removePhotoBtn = makeSecondaryButton(title: "Remove Photo")
        removePhotoBtn.addTarget(self, action: #selector(handleRemovePhoto), for: .touchUpInside)

        let resetThemeBtn = makeSecondaryButton(title: "Reset Theme")
        resetThemeBtn.addTarget(self, action: #selector(handleResetTheme), for: .touchUpInside)

        let buttonPair = UIStackView(arrangedSubviews: [removePhotoBtn, resetThemeBtn])
        buttonPair.axis = .horizontal
        buttonPair.distribution = .fillEqually
        buttonPair.spacing = 8.0

        let stack = UIStackView(arrangedSubviews: [
            header,
            themePreview,
            makeLabeledControl("Preset Themes", control: themeRowsStack),
            makeLabeledControl("Accent Color Swatches", control: swatchStack),
            makeLabeledControl("Key Text Color", control: textColorSegmented),
            pickPhotoBtn,
            makeSliderBlock(title: "Photo Dim Overlay (0–85%)", slider: photoDimSlider, valueLabel: photoDimValueLabel),
            makeSliderBlock(title: "Key Opacity (15–100%)", slider: keyOpacitySlider, valueLabel: keyOpacityValueLabel),
            makeSwitchRow(title: "Key Borders", toggle: keyBordersSwitch),
            buttonPair
        ])
        stack.axis = .vertical
        stack.spacing = 14.0
        return makeCardContainer(with: stack)
    }

    // MARK: - 5. Sync Card

    private func buildSyncCard() -> UIView {
        let header = makeCardHeader(iconName: "arrow.triangle.2.circlepath", title: "Sync to Keyboard")

        let syncBtn = makePrimaryButton(title: "  Sync Settings & Theme to Keyboard", iconName: "doc.on.clipboard.fill")
        syncBtn.addTarget(self, action: #selector(handleSyncToKeyboard), for: .touchUpInside)

        let applyClipBtn = makeSecondaryButton(title: "Import Sync Code from Clipboard")
        applyClipBtn.addTarget(self, action: #selector(handleImportSyncFromClipboard), for: .touchUpInside)

        syncStatusLabel.text = "Tap Sync above, then open the keyboard Gear panel and tap 'Paste Sync / Photo from Clipboard'."
        syncStatusLabel.font = .systemFont(ofSize: 12.0, weight: .medium)
        syncStatusLabel.textColor = secondaryTextColor
        syncStatusLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [header, syncBtn, applyClipBtn, syncStatusLabel])
        stack.axis = .vertical
        stack.spacing = 10.0
        return makeCardContainer(with: stack)
    }

    // MARK: - Component Builders

    private func makeCardContainer(with innerView: UIView) -> UIView {
        let card = UIView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = cardColor
        card.layer.cornerRadius = 16.0
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 1.0
        card.layer.borderColor = borderColor.cgColor

        innerView.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(innerView)

        NSLayoutConstraint.activate([
            innerView.topAnchor.constraint(equalTo: card.topAnchor, constant: 16.0),
            innerView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16.0),
            innerView.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16.0),
            innerView.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16.0)
        ])
        return card
    }

    private func makeCardHeader(iconName: String, title: String) -> UIStackView {
        let icon = UIImageView(
            image: UIImage(
                systemName: iconName,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 14.0, weight: .semibold)
            )
        )
        icon.tintColor = accentColor
        icon.contentMode = .scaleAspectFit
        icon.setContentHuggingPriority(.required, for: .horizontal)

        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 16.0, weight: .bold)
        label.textColor = .white

        let stack = UIStackView(arrangedSubviews: [icon, label])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8.0
        return stack
    }

    private func makeStepRow(number: String, text: String) -> UIStackView {
        let badge = UILabel()
        badge.text = number
        badge.font = .systemFont(ofSize: 12.0, weight: .bold)
        badge.textColor = accentColor
        badge.textAlignment = .center
        badge.backgroundColor = accentColor.withAlphaComponent(0.18)
        badge.layer.cornerRadius = 11.0
        badge.clipsToBounds = true
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 22.0),
            badge.heightAnchor.constraint(equalToConstant: 22.0)
        ])

        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 13.0, weight: .medium)
        label.textColor = secondaryTextColor
        label.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [badge, label])
        stack.axis = .horizontal
        stack.alignment = .top
        stack.spacing = 10.0
        return stack
    }

    private func makePrimaryButton(title: String, iconName: String) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.setImage(
            UIImage(
                systemName: iconName,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 14.0, weight: .semibold)
            ),
            for: .normal
        )
        btn.titleLabel?.font = .systemFont(ofSize: 14.5, weight: .bold)
        btn.tintColor = .white
        btn.setTitleColor(.white, for: .normal)
        btn.backgroundColor = accentColor
        btn.layer.cornerRadius = 11.0
        btn.layer.cornerCurve = .continuous
        btn.heightAnchor.constraint(equalToConstant: 42.0).isActive = true
        return btn
    }

    private func makeSecondaryButton(title: String) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 13.0, weight: .semibold)
        btn.setTitleColor(.white, for: .normal)
        btn.backgroundColor = specialKeyColor
        btn.layer.cornerRadius = 10.0
        btn.layer.cornerCurve = .continuous
        btn.heightAnchor.constraint(equalToConstant: 38.0).isActive = true
        return btn
    }

    private func makeLabeledControl(_ title: String, control: UIView) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 13.0, weight: .semibold)
        label.textColor = .white
        let stack = UIStackView(arrangedSubviews: [label, control])
        stack.axis = .vertical
        stack.spacing = 6.0
        return stack
    }

    private func configureHostSlider(_ slider: UISlider, min: Float, max: Float) {
        slider.minimumValue = min
        slider.maximumValue = max
        slider.minimumTrackTintColor = accentColor
        slider.maximumTrackTintColor = UIColor(hex: 0x383838)
        slider.thumbTintColor = .white
    }

    private func makeSliderBlock(title: String, slider: UISlider, valueLabel: UILabel) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 13.0, weight: .semibold)
        label.textColor = .white

        valueLabel.font = .monospacedDigitSystemFont(ofSize: 12.5, weight: .bold)
        valueLabel.textColor = accentColor
        valueLabel.textAlignment = .right

        let top = UIStackView(arrangedSubviews: [label, valueLabel])
        top.axis = .horizontal
        top.alignment = .center

        let stack = UIStackView(arrangedSubviews: [top, slider])
        stack.axis = .vertical
        stack.spacing = 4.0
        return stack
    }

    private func makeSwitchRow(title: String, toggle: UISwitch) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 13.5, weight: .medium)
        label.textColor = .white

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [label, spacer, toggle])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8.0
        return row
    }

    // MARK: - Refresh State

    private func refreshDiagnostics() {
        let keyboards = UserDefaults.standard.object(forKey: "AppleKeyboards") as? [String] ?? []
        let isEnabled = keyboards.contains { $0.contains("com.autodrop.keyboard.ext") }
        let inputModesCount = UITextInputMode.activeInputModes.count

        if isEnabled {
            enabledStatusPill.text = "  Enabled: YES  "
            enabledStatusPill.backgroundColor = UIColor(hex: 0x00E676).withAlphaComponent(0.18)
            enabledStatusPill.textColor = UIColor(hex: 0x00E676)
            fullAccessHintLabel.text = "AutoDrop is enabled (\(inputModesCount) active input modes). Ensure Allow Full Access is ON for Photo Sync & Haptics."
        } else {
            enabledStatusPill.text = "  Enabled: NO  "
            enabledStatusPill.backgroundColor = UIColor(hex: 0xFF9800).withAlphaComponent(0.18)
            enabledStatusPill.textColor = UIColor(hex: 0xFFB800)
            fullAccessHintLabel.text = "Keyboard not yet enabled in iOS Settings. Follow the steps below to add AutoDrop."
        }
    }

    private func refreshAllControls() {
        let settings = config.currentSettings

        profileSegmented.selectedSegmentIndex = ProfilePreset.allCases.firstIndex(of: config.activeProfile) ?? 0
        modeSegmented.selectedSegmentIndex = AutoDropMode.allCases.firstIndex(of: settings.mode) ?? 0

        abcDelaySlider.value = Float(settings.abcFlushDelayMs)
        abcDelayValueLabel.text = "\(settings.abcFlushDelayMs) ms"

        numTriggerSegmented.selectedSegmentIndex = NumberTriggerMode.allCases.firstIndex(of: settings.numberTrigger) ?? 0
        numDelaySlider.value = Float(settings.numberPauseDelayMs)
        numDelayValueLabel.text = "\(settings.numberPauseDelayMs) ms"

        wordTriggerSegmented.selectedSegmentIndex = WordTriggerMode.allCases.firstIndex(of: settings.wordTrigger) ?? 0
        wordDelaySlider.value = Float(settings.wordPauseDelayMs)
        wordDelayValueLabel.text = "\(settings.wordPauseDelayMs) ms"

        autoDotSwitch.isOn = settings.autoDotBeforeDrop
        dotOnlySwitch.isOn = settings.dotOnlyNoNewline
        autoDetectSwitch.isOn = settings.autoDetectLayout
        hapticsSwitch.isOn = settings.hapticsEnabled

        heightSlider.value = Float(settings.keyboardHeightPt)
        heightValueLabel.text = "\(Int(settings.keyboardHeightPt.rounded())) pt"

        fontSlider.value = Float(settings.keyFontSize)
        fontValueLabel.text = "\(Int(settings.keyFontSize.rounded())) pt"

        gapSegmented.selectedSegmentIndex = KeyGapMode.allCases.firstIndex(of: settings.keyGapMode) ?? 1

        refreshThemeControls()
    }

    private func refreshThemeControls() {
        let theme = config.theme
        let activeAccent = UIColor(hex: theme.resolvedAccentHex)

        for (preset, btn) in themePresetButtons {
            let isSelected = (preset == theme.preset)
            let p = preset.palette
            btn.backgroundColor = UIColor(hex: p.standardKeyHex)
            btn.setTitleColor(UIColor(hex: p.primaryTextHex), for: .normal)
            btn.layer.borderColor = isSelected ? activeAccent.cgColor : UIColor(hex: 0x353535).cgColor
        }

        let currentAccentHex = theme.resolvedAccentHex
        for entry in swatchButtons {
            let selected = (entry.hex == currentAccentHex)
            entry.button.layer.borderColor = selected ? UIColor.white.cgColor : UIColor(hex: 0x383838).cgColor
            entry.button.transform = selected ? CGAffineTransform(scaleX: 1.15, y: 1.15) : .identity
        }

        textColorSegmented.selectedSegmentIndex = KeyTextColorMode.allCases.firstIndex(of: theme.keyTextColorMode) ?? 0
        photoDimSlider.value = Float(theme.photoDimPercent)
        photoDimValueLabel.text = "\(Int(theme.photoDimPercent.rounded()))%"
        keyOpacitySlider.value = Float(theme.keyOpacityPercent)
        keyOpacityValueLabel.text = "\(Int(theme.keyOpacityPercent.rounded()))%"
        keyBordersSwitch.isOn = theme.showKeyBorders

        themePreview.update(with: config, photo: cachedPhoto)
    }

    private func saveConfig() {
        AutoDropConfig.saveConfiguration(config)
    }

    // MARK: - Actions

    @objc private func handleOpenSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    @objc private func handleClearTester() {
        testerTextView.text = ""
        previousTextLength = 0
        previousNewlineCount = 0
        dotOnlyDropCount = 0
        updateTesterState(flashDrop: false)
    }

    @objc private func handleDismissKeyboard() {
        testerTextView.resignFirstResponder()
    }

    @objc private func handleProfileChanged() {
        let idx = profileSegmented.selectedSegmentIndex
        guard idx >= 0, idx < ProfilePreset.allCases.count else { return }
        config.activeProfile = ProfilePreset.allCases[idx]
        saveConfig()
        refreshAllControls()
    }

    @objc private func handleModeChanged() {
        let idx = modeSegmented.selectedSegmentIndex
        guard idx >= 0, idx < AutoDropMode.allCases.count else { return }
        config.currentSettings.mode = AutoDropMode.allCases[idx]
        saveConfig()
        themePreview.update(with: config, photo: cachedPhoto)
    }

    @objc private func handleAbcDelayChanged() {
        let val = Int(abcDelaySlider.value.rounded())
        config.currentSettings.abcFlushDelayMs = val
        abcDelayValueLabel.text = "\(val) ms"
        saveConfig()
    }

    @objc private func handleNumTriggerChanged() {
        let idx = numTriggerSegmented.selectedSegmentIndex
        guard idx >= 0, idx < NumberTriggerMode.allCases.count else { return }
        config.currentSettings.numberTrigger = NumberTriggerMode.allCases[idx]
        saveConfig()
    }

    @objc private func handleNumDelayChanged() {
        let val = Int((Double(numDelaySlider.value) / 10.0).rounded() * 10.0)
        config.currentSettings.numberPauseDelayMs = val
        numDelayValueLabel.text = "\(val) ms"
        saveConfig()
    }

    @objc private func handleWordTriggerChanged() {
        let idx = wordTriggerSegmented.selectedSegmentIndex
        guard idx >= 0, idx < WordTriggerMode.allCases.count else { return }
        config.currentSettings.wordTrigger = WordTriggerMode.allCases[idx]
        saveConfig()
    }

    @objc private func handleWordDelayChanged() {
        let val = Int((Double(wordDelaySlider.value) / 25.0).rounded() * 25.0)
        config.currentSettings.wordPauseDelayMs = val
        wordDelayValueLabel.text = "\(val) ms"
        saveConfig()
    }

    @objc private func handleSwitchesChanged() {
        config.currentSettings.autoDotBeforeDrop = autoDotSwitch.isOn
        config.currentSettings.dotOnlyNoNewline = dotOnlySwitch.isOn
        config.currentSettings.autoDetectLayout = autoDetectSwitch.isOn
        config.currentSettings.hapticsEnabled = hapticsSwitch.isOn
        saveConfig()
    }

    @objc private func handleHeightChanged() {
        let val = Double(heightSlider.value.rounded())
        config.currentSettings.keyboardHeightPt = val
        heightValueLabel.text = "\(Int(val)) pt"
        saveConfig()
    }

    @objc private func handleFontChanged() {
        let val = Double(fontSlider.value.rounded())
        config.currentSettings.keyFontSize = val
        fontValueLabel.text = "\(Int(val)) pt"
        saveConfig()
    }

    @objc private func handleGapChanged() {
        let idx = gapSegmented.selectedSegmentIndex
        guard idx >= 0, idx < KeyGapMode.allCases.count else { return }
        config.currentSettings.keyGapMode = KeyGapMode.allCases[idx]
        saveConfig()
    }

    @objc private func handleThemePresetTapped(_ sender: UIButton) {
        let presets = KeyboardThemePreset.allCases
        guard sender.tag >= 0, sender.tag < presets.count else { return }
        config.theme.preset = presets[sender.tag]
        config.theme.customAccentHex = nil
        saveConfig()
        refreshThemeControls()
    }

    @objc private func handleAccentSwatchTapped(_ sender: UIButton) {
        let swatches = AutoDropConfig.accentSwatches
        guard sender.tag >= 0, sender.tag < swatches.count else { return }
        config.theme.customAccentHex = swatches[sender.tag].hex
        saveConfig()
        refreshThemeControls()
    }

    @objc private func handleTextColorChanged() {
        let idx = textColorSegmented.selectedSegmentIndex
        guard idx >= 0, idx < KeyTextColorMode.allCases.count else { return }
        config.theme.keyTextColorMode = KeyTextColorMode.allCases[idx]
        saveConfig()
        refreshThemeControls()
    }

    @objc private func handlePhotoDimChanged() {
        let val = Double(photoDimSlider.value.rounded())
        config.theme.photoDimPercent = val
        photoDimValueLabel.text = "\(Int(val))%"
        saveConfig()
        themePreview.update(with: config, photo: cachedPhoto)
    }

    @objc private func handleKeyOpacityChanged() {
        let val = Double(keyOpacitySlider.value.rounded())
        config.theme.keyOpacityPercent = val
        keyOpacityValueLabel.text = "\(Int(val))%"
        saveConfig()
        themePreview.update(with: config, photo: cachedPhoto)
    }

    @objc private func handleKeyBordersChanged() {
        config.theme.showKeyBorders = keyBordersSwitch.isOn
        saveConfig()
        themePreview.update(with: config, photo: cachedPhoto)
    }

    @objc private func handlePickPhoto() {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    @objc private func handleRemovePhoto() {
        KeyboardImageHelper.deleteBackgroundImage()
        cachedPhoto = nil
        config.theme.hasBackgroundPhoto = false
        saveConfig()
        refreshThemeControls()
    }

    @objc private func handleResetTheme() {
        KeyboardImageHelper.deleteBackgroundImage()
        cachedPhoto = nil
        config.theme = .defaultValue
        saveConfig()
        refreshThemeControls()
    }

    @objc private func handleSyncToKeyboard() {
        let photoData = config.theme.hasBackgroundPhoto ? KeyboardImageHelper.loadJPEGData() : nil
        guard let code = AutoDropConfig.encodeSyncCode(configuration: config, photoJPEGData: photoData) else {
            syncStatusLabel.text = "Failed to encode sync payload."
            syncStatusLabel.textColor = UIColor(hex: 0xFF6B6B)
            return
        }
        UIPasteboard.general.string = code
        syncStatusLabel.text = "Sync payload copied! Open the keyboard Gear panel and tap 'Paste Sync / Photo from Clipboard'."
        syncStatusLabel.textColor = UIColor(hex: 0x00E676)
    }

    @objc private func handleImportSyncFromClipboard() {
        guard let raw = UIPasteboard.general.string,
              let payload = AutoDropConfig.decodeSyncCode(raw) else {
            syncStatusLabel.text = "No valid AUTODROP1 sync code found in clipboard."
            syncStatusLabel.textColor = UIColor(hex: 0xFF6B6B)
            return
        }
        config = payload.configuration
        if let b64 = payload.photoBase64,
           let jpegData = Data(base64Encoded: b64),
           KeyboardImageHelper.saveJPEGData(jpegData) {
            cachedPhoto = UIImage(data: jpegData)
            config.theme.hasBackgroundPhoto = true
        } else {
            KeyboardImageHelper.deleteBackgroundImage()
            cachedPhoto = nil
            config.theme.hasBackgroundPhoto = false
        }
        saveConfig()
        refreshAllControls()
        syncStatusLabel.text = "Imported settings & theme from clipboard!"
        syncStatusLabel.textColor = UIColor(hex: 0x00E676)
    }

    // MARK: - PHPickerViewControllerDelegate

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else {
            return
        }

        provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { [weak self] data, _ in
            guard let self = self else { return }
            if let rawData = data,
               let compressed = KeyboardImageHelper.downsampleAndCompress(imageData: rawData),
               KeyboardImageHelper.saveJPEGData(compressed),
               let previewImg = UIImage(data: compressed) {
                DispatchQueue.main.async {
                    self.cachedPhoto = previewImg
                    self.config.theme.hasBackgroundPhoto = true
                    self.saveConfig()
                    self.refreshThemeControls()
                }
                return
            }

            provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                guard let self = self,
                      let img = object as? UIImage,
                      let compressed = KeyboardImageHelper.downsampleAndCompress(image: img),
                      KeyboardImageHelper.saveJPEGData(compressed),
                      let previewImg = UIImage(data: compressed) else {
                    return
                }
                DispatchQueue.main.async {
                    self.cachedPhoto = previewImg
                    self.config.theme.hasBackgroundPhoto = true
                    self.saveConfig()
                    self.refreshThemeControls()
                }
            }
        }
    }

    // MARK: - UITextViewDelegate & Drop Flash

    func textViewDidBeginEditing(_ textView: UITextView) {
        doneEditingButton.isHidden = false
        testerTextView.layer.borderColor = accentColor.cgColor
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        doneEditingButton.isHidden = true
        testerTextView.layer.borderColor = UIColor(hex: 0x303030).cgColor
    }

    func textViewDidChange(_ textView: UITextView) {
        let text = textView.text ?? ""
        let newlineCount = text.filter { $0 == "\n" }.count
        let droppedNewline = newlineCount > previousNewlineCount
        let droppedDotOnly = config.currentSettings.dotOnlyNoNewline && text.count > previousTextLength && text.hasSuffix(".")
        if droppedDotOnly {
            dotOnlyDropCount += 1
        }
        previousTextLength = text.count
        previousNewlineCount = newlineCount
        updateTesterState(flashDrop: droppedNewline || droppedDotOnly)
    }

    private func updateTesterState(flashDrop: Bool) {
        let text = testerTextView.text ?? ""
        testerPlaceholderLabel.isHidden = !text.isEmpty
        let drops = text.filter { $0 == "\n" }.count + dotOnlyDropCount
        dropBadgeLabel.isHidden = (drops == 0)
        let noun = (drops == 1) ? "drop" : "drops"
        dropBadgeLabel.text = "  \(drops) \(noun)  "

        if flashDrop {
            flashTesterBox()
        }
    }

    private func flashTesterBox() {
        testerTextView.layer.removeAllAnimations()
        UIView.animate(withDuration: 0.08, animations: { [weak self] in
            guard let self = self else { return }
            self.testerTextView.backgroundColor = self.accentColor.withAlphaComponent(0.18)
            self.testerTextView.layer.borderColor = self.accentColor.cgColor
        }) { [weak self] _ in
            UIView.animate(withDuration: 0.16) {
                guard let self = self else { return }
                self.testerTextView.backgroundColor = self.bgColor
                self.testerTextView.layer.borderColor = self.testerTextView.isFirstResponder
                    ? self.accentColor.cgColor
                    : UIColor(hex: 0x303030).cgColor
            }
        }
    }

    // MARK: - Lifecycle & Keyboard Avoidance

    private func observeNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleKeyboardWillChangeFrame(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleKeyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    @objc private func handleAppDidBecomeActive() {
        refreshDiagnostics()
    }

    @objc private func handleKeyboardWillChangeFrame(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let endFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }
        let converted = view.convert(endFrame, from: nil)
        let isDockedAtBottom = converted.maxY >= view.bounds.maxY - 1.0 && converted.width >= view.bounds.width * 0.8
        let overlap = isDockedAtBottom ? max(0.0, view.bounds.maxY - converted.minY) : 0.0
        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval) ?? 0.25

        UIView.animate(withDuration: duration) { [weak self] in
            self?.scrollView.contentInset.bottom = overlap
            self?.scrollView.verticalScrollIndicatorInsets.bottom = overlap
        }

        if testerTextView.isFirstResponder && overlap > 0 {
            let targetRect = testerTextView.convert(testerTextView.bounds, to: scrollView)
            scrollView.scrollRectToVisible(targetRect.insetBy(dx: 0, dy: -12), animated: true)
        }
    }

    @objc private func handleKeyboardWillHide(_ notification: Notification) {
        let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval) ?? 0.25
        UIView.animate(withDuration: duration) { [weak self] in
            self?.scrollView.contentInset.bottom = 0.0
            self?.scrollView.verticalScrollIndicatorInsets.bottom = 0.0
        }
    }
}
