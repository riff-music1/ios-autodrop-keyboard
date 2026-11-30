import UIKit
import UniformTypeIdentifiers

@objc
public final class KeyboardViewController: UIInputViewController {
    private var config: AutoDropConfiguration = AutoDropConfig.loadConfiguration()
    private var resolvedTheme: ResolvedKeyboardTheme = ResolvedKeyboardTheme.resolve(from: .defaultValue)

    private var currentSettings: AutoDropProfileSettings {
        get { config.currentSettings }
        set { config.currentSettings = newValue }
    }

    private var shiftState: KeyboardShiftState = .lowercase
    private var lastShiftTapTime: TimeInterval = 0
    private var isResizerOpen = false
    private var isViewVisible = false
    private var hasBuiltKeyboardUI = false
    private var hasPendingWordChars = false
    private var numpadDigitCounter = 0
    private var wasAutoSwitchedToNumpad = false
    private var manualPageOverride = false
    private var lastDetectedKeyboardType: UIKeyboardType?
    private var abcFlushToken: UInt64 = 0

    private var debounceTimer: Timer?
    private var backspaceDelayTimer: Timer?
    private var backspaceRepeatTimer: Timer?
    private var backspaceRepeatCount = 0

    private let rootContainerView = UIView()
    private let backgroundImageView = UIImageView()
    private let photoDimView = UIView()
    private var heightConstraint: NSLayoutConstraint?

    private var impactLight: UIImpactFeedbackGenerator?
    private var impactMedium: UIImpactFeedbackGenerator?

    private let toolbarView = KeyboardToolbarView()
    private let resizerOverlay = InlineResizerOverlay()
    private var layoutContainer: KeyboardLayoutContainer?

    deinit {
        cancelAllTimers()
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        performSafeShellInitialization()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        isViewVisible = true
        manualPageOverride = false
        lastDetectedKeyboardType = nil
        if hasBuiltKeyboardUI {
            reloadConfigurationFromDisk(layoutNow: false)
            layoutContainer?.updateGlobeVisibility(needsInputModeSwitchKey)
            updateKeyboardHeight(layoutNow: false)
            applyContextAutoDetection()
        } else {
            config = AutoDropConfig.loadConfiguration()
            ensureKeyboardUIBuiltIfReady()
        }
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isViewVisible = true
        ensureKeyboardUIBuiltIfReady()
        layoutContainer?.updateGlobeVisibility(needsInputModeSwitchKey)
        updateKeyboardHeight(layoutNow: true)
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isViewVisible = false
        cancelAllTimers()
        layoutContainer?.resetAllTouchStates()
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ensureKeyboardUIBuiltIfReady()
        layoutContainer?.updateGlobeVisibility(needsInputModeSwitchKey)
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            self?.updateKeyboardHeight(layoutNow: true)
        })
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateKeyboardHeight(layoutNow: false)
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        layoutContainer?.updateGlobeVisibility(needsInputModeSwitchKey)
        if textDocumentProxy.documentContextBeforeInput != nil && !hasNonEmptyLineBeforeCursor() {
            hasPendingWordChars = false
            numpadDigitCounter = 0
            cancelDebounceTimer()
        }
        applyContextAutoDetection()
    }

    // MARK: - Setup

    private func performSafeShellInitialization() {
        let fallbackBg = UIColor(hex: AutoDropPalette.backgroundHex)
        view.backgroundColor = fallbackBg
        rootContainerView.backgroundColor = fallbackBg
        inputView?.allowsSelfSizing = true

        resolvedTheme = ResolvedKeyboardTheme.resolve(from: config.theme)
        view.backgroundColor = resolvedTheme.background
        rootContainerView.backgroundColor = resolvedTheme.background

        setupRootContainer()
        ensureKeyboardUIBuiltIfReady()
    }

    private func ensureKeyboardUIBuiltIfReady() {
        guard !hasBuiltKeyboardUI, view.bounds.width > 0 else { return }
        hasBuiltKeyboardUI = true

        setupViews()
        setupHeightConstraint()
        applyFullConfiguration(syncPageForMode: true, layoutNow: false)
        applyContextAutoDetection()
        loadBackgroundPhotoAsync()
    }

    private func setupRootContainer() {
        rootContainerView.translatesAutoresizingMaskIntoConstraints = false
        rootContainerView.clipsToBounds = true
        view.addSubview(rootContainerView)

        backgroundImageView.translatesAutoresizingMaskIntoConstraints = false
        backgroundImageView.contentMode = .scaleAspectFill
        backgroundImageView.clipsToBounds = true
        backgroundImageView.isHidden = true

        photoDimView.translatesAutoresizingMaskIntoConstraints = false
        photoDimView.isUserInteractionEnabled = false
        photoDimView.isHidden = true

        rootContainerView.addSubview(backgroundImageView)
        rootContainerView.addSubview(photoDimView)

        let rootBottom = rootContainerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        rootBottom.priority = UILayoutPriority(999)

        let bgBottom = backgroundImageView.bottomAnchor.constraint(equalTo: rootContainerView.bottomAnchor)
        bgBottom.priority = UILayoutPriority(998)
        let bgTrailing = backgroundImageView.trailingAnchor.constraint(equalTo: rootContainerView.trailingAnchor)
        bgTrailing.priority = UILayoutPriority(998)

        let dimBottom = photoDimView.bottomAnchor.constraint(equalTo: rootContainerView.bottomAnchor)
        dimBottom.priority = UILayoutPriority(998)
        let dimTrailing = photoDimView.trailingAnchor.constraint(equalTo: rootContainerView.trailingAnchor)
        dimTrailing.priority = UILayoutPriority(998)

        NSLayoutConstraint.activate([
            rootContainerView.topAnchor.constraint(equalTo: view.topAnchor),
            rootContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            rootContainerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            rootBottom,

            backgroundImageView.topAnchor.constraint(equalTo: rootContainerView.topAnchor),
            backgroundImageView.leadingAnchor.constraint(equalTo: rootContainerView.leadingAnchor),
            bgTrailing,
            bgBottom,

            photoDimView.topAnchor.constraint(equalTo: rootContainerView.topAnchor),
            photoDimView.leadingAnchor.constraint(equalTo: rootContainerView.leadingAnchor),
            dimTrailing,
            dimBottom
        ])
    }

    private func setupViews() {
        toolbarView.onSelectMode = { [weak self] mode in
            self?.selectMode(mode)
        }
        toolbarView.onTapProfileChip = { [weak self] in
            self?.cycleProfilePreset()
        }
        toolbarView.onTapQuickChip = { [weak self] in
            self?.cycleQuickChip()
        }
        toolbarView.onTapSettings = { [weak self] in
            self?.toggleResizerOverlay()
        }

        let container = KeyboardLayoutContainer(
            fontSize: CGFloat(currentSettings.keyFontSize),
            gap: CGFloat(currentSettings.keyGapMode.spacing),
            needsGlobe: needsInputModeSwitchKey
        ) { [weak self] button in
            self?.wireKeyButton(button)
        }
        layoutContainer = container

        resizerOverlay.isHidden = true
        resizerOverlay.alpha = 0.0
        wireOverlayCallbacks()

        rootContainerView.addSubview(toolbarView)
        rootContainerView.addSubview(container.rootView)
        rootContainerView.addSubview(resizerOverlay)

        let safeGuide = rootContainerView.safeAreaLayoutGuide

        let toolbarLeading = toolbarView.leadingAnchor.constraint(equalTo: rootContainerView.leadingAnchor)
        toolbarLeading.priority = UILayoutPriority(998)
        let toolbarTrailing = toolbarView.trailingAnchor.constraint(equalTo: rootContainerView.trailingAnchor)
        toolbarTrailing.priority = UILayoutPriority(998)

        let gridTop = container.rootView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor, constant: 6.0)
        gridTop.priority = UILayoutPriority(998)
        let gridLeading = container.rootView.leadingAnchor.constraint(equalTo: safeGuide.leadingAnchor, constant: 4.0)
        gridLeading.priority = UILayoutPriority(998)
        let gridTrailing = container.rootView.trailingAnchor.constraint(equalTo: safeGuide.trailingAnchor, constant: -4.0)
        gridTrailing.priority = UILayoutPriority(998)
        let gridBottom = container.rootView.bottomAnchor.constraint(equalTo: rootContainerView.bottomAnchor, constant: -4.0)
        gridBottom.priority = UILayoutPriority(998)

        let overlayTop = resizerOverlay.topAnchor.constraint(equalTo: rootContainerView.topAnchor, constant: 4.0)
        overlayTop.priority = UILayoutPriority(998)
        let overlayLeading = resizerOverlay.leadingAnchor.constraint(equalTo: safeGuide.leadingAnchor, constant: 4.0)
        overlayLeading.priority = UILayoutPriority(998)
        let overlayTrailing = resizerOverlay.trailingAnchor.constraint(equalTo: safeGuide.trailingAnchor, constant: -4.0)
        overlayTrailing.priority = UILayoutPriority(998)
        let overlayBottomLimit = resizerOverlay.bottomAnchor.constraint(lessThanOrEqualTo: rootContainerView.bottomAnchor, constant: -4.0)
        overlayBottomLimit.priority = UILayoutPriority(998)

        NSLayoutConstraint.activate([
            toolbarView.topAnchor.constraint(equalTo: rootContainerView.topAnchor),
            toolbarLeading,
            toolbarTrailing,

            gridTop,
            gridLeading,
            gridTrailing,
            gridBottom,

            overlayTop,
            overlayLeading,
            overlayTrailing,
            overlayBottomLimit
        ])
    }

    private func wireOverlayCallbacks() {
        resizerOverlay.onPasteSyncTapped = { [weak self] in
            self?.handlePasteSyncFromClipboard()
        }
        resizerOverlay.onProfileChanged = { [weak self] preset in
            self?.selectProfile(preset)
        }
        resizerOverlay.onModeChanged = { [weak self] mode in
            self?.selectMode(mode)
        }
        resizerOverlay.onAbcFlushDelayChanged = { [weak self] ms in
            guard let self = self else { return }
            self.currentSettings.abcFlushDelayMs = AutoDropConfig.clampInt(ms, to: AutoDropConfig.abcFlushDelayRange)
            self.saveAndRefreshToolbar()
        }
        resizerOverlay.onNumberTriggerChanged = { [weak self] trigger in
            guard let self = self else { return }
            self.playHaptic(.light)
            self.currentSettings.numberTrigger = trigger
            self.numpadDigitCounter = 0
            self.cancelDebounceTimer()
            self.saveAndRefreshAllUI()
        }
        resizerOverlay.onNumberPauseDelayChanged = { [weak self] ms in
            guard let self = self else { return }
            self.currentSettings.numberPauseDelayMs = AutoDropConfig.clampInt(ms, to: AutoDropConfig.numberPauseDelayRange)
            self.saveAndRefreshToolbar()
        }
        resizerOverlay.onWordTriggerChanged = { [weak self] trigger in
            guard let self = self else { return }
            self.playHaptic(.light)
            self.currentSettings.wordTrigger = trigger
            self.cancelDebounceTimer()
            self.saveAndRefreshAllUI()
        }
        resizerOverlay.onWordPauseDelayChanged = { [weak self] ms in
            guard let self = self else { return }
            self.currentSettings.wordPauseDelayMs = AutoDropConfig.clampInt(ms, to: AutoDropConfig.wordPauseDelayRange)
            self.saveAndRefreshToolbar()
        }
        resizerOverlay.onAutoDotChanged = { [weak self] enabled in
            guard let self = self else { return }
            self.currentSettings.autoDotBeforeDrop = enabled
            AutoDropConfig.saveConfiguration(self.config)
        }
        resizerOverlay.onDotOnlyChanged = { [weak self] enabled in
            guard let self = self else { return }
            self.currentSettings.dotOnlyNoNewline = enabled
            AutoDropConfig.saveConfiguration(self.config)
        }
        resizerOverlay.onAutoDetectChanged = { [weak self] enabled in
            guard let self = self else { return }
            self.currentSettings.autoDetectLayout = enabled
            AutoDropConfig.saveConfiguration(self.config)
            self.applyContextAutoDetection()
        }
        resizerOverlay.onHeightPtChanged = { [weak self] heightPt in
            guard let self = self else { return }
            self.currentSettings.keyboardHeightPt = AutoDropConfig.clamp(heightPt, to: AutoDropConfig.heightPtRange)
            self.updateKeyboardHeight(layoutNow: true)
            AutoDropConfig.saveConfiguration(self.config)
        }
        resizerOverlay.onFontSizeChanged = { [weak self] fontSize in
            guard let self = self else { return }
            let clamped = AutoDropConfig.clamp(fontSize, to: AutoDropConfig.fontSizeRange)
            let previousPt = Int(self.currentSettings.keyFontSize.rounded())
            let nextPt = Int(clamped.rounded())
            self.currentSettings.keyFontSize = Double(nextPt)
            if previousPt != nextPt {
                self.layoutContainer?.updateFontSize(
                    CGFloat(nextPt),
                    shiftState: self.shiftState,
                    theme: self.resolvedTheme
                )
            }
            AutoDropConfig.saveConfiguration(self.config)
        }
        resizerOverlay.onGapModeChanged = { [weak self] gapMode in
            guard let self = self else { return }
            self.playHaptic(.light)
            self.currentSettings.keyGapMode = gapMode
            self.layoutContainer?.updateGap(CGFloat(gapMode.spacing))
            self.saveAndRefreshAllUI()
        }
        resizerOverlay.onHapticsChanged = { [weak self] enabled in
            guard let self = self else { return }
            self.currentSettings.hapticsEnabled = enabled
            AutoDropConfig.saveConfiguration(self.config)
            if enabled {
                self.playHaptic(.light)
            }
        }
        resizerOverlay.onReset = { [weak self] in
            self?.resetActiveProfileSettings()
        }
        resizerOverlay.onDone = { [weak self] in
            self?.setResizerOverlayVisible(false)
        }
    }

    private func setupHeightConstraint() {
        let constraint = rootContainerView.heightAnchor.constraint(equalToConstant: targetKeyboardHeight())
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint
    }

    private func targetKeyboardHeight() -> CGFloat {
        let portraitPt = CGFloat(AutoDropConfig.clamp(currentSettings.keyboardHeightPt, to: AutoDropConfig.heightPtRange))
        if isLandscapeOrientation() {
            let screenHeight = view.window?.windowScene?.screen.bounds.height ?? 390.0
            let scaled = (portraitPt * 0.68).rounded()
            let maxLandscape = max(160.0, (screenHeight * 0.56).rounded())
            return min(max(150.0, scaled), maxLandscape)
        }
        return portraitPt.rounded()
    }

    private func isLandscapeOrientation() -> Bool {
        if traitCollection.verticalSizeClass == .compact {
            return true
        }
        if let orientation = view.window?.windowScene?.interfaceOrientation {
            return orientation.isLandscape
        }
        if let screenBounds = view.window?.windowScene?.screen.bounds {
            return screenBounds.width > screenBounds.height
        }
        if view.bounds.width > 0 && view.bounds.height > 0 {
            return view.bounds.width > view.bounds.height * 1.6
        }
        return false
    }

    private func updateKeyboardHeight(layoutNow: Bool) {
        let newHeight = targetKeyboardHeight()
        if let constraint = heightConstraint, abs(constraint.constant - newHeight) > 0.5 {
            constraint.constant = newHeight
            if layoutNow && view.window != nil && view.bounds.width > 0 && view.bounds.height > 0 {
                view.layoutIfNeeded()
            }
        }
    }

    // MARK: - Configuration & Theme Application

    private func reloadConfigurationFromDisk(layoutNow: Bool) {
        let loaded = AutoDropConfig.loadConfiguration()
        let modeChanged = (loaded.currentSettings.mode != currentSettings.mode)
        let photoChanged = (loaded.theme.hasBackgroundPhoto != config.theme.hasBackgroundPhoto)
        config = loaded
        applyFullConfiguration(syncPageForMode: modeChanged, layoutNow: layoutNow)
        if photoChanged {
            loadBackgroundPhotoAsync()
        }
    }

    private func applyFullConfiguration(syncPageForMode: Bool, layoutNow: Bool) {
        resolvedTheme = ResolvedKeyboardTheme.resolve(from: config.theme)
        let settings = currentSettings

        view.backgroundColor = resolvedTheme.background
        rootContainerView.backgroundColor = resolvedTheme.background

        photoDimView.backgroundColor = UIColor.black.withAlphaComponent(resolvedTheme.photoDimAlpha)
        photoDimView.isHidden = !config.theme.hasBackgroundPhoto
        backgroundImageView.isHidden = !config.theme.hasBackgroundPhoto

        guard hasBuiltKeyboardUI else { return }

        let skipLettersAnim = (settings.mode == .abc)
        layoutContainer?.applyTheme(
            resolvedTheme,
            shiftState: shiftState,
            fontSize: CGFloat(settings.keyFontSize),
            skipPressAnimationForLetters: skipLettersAnim
        )
        layoutContainer?.updateFontSize(CGFloat(settings.keyFontSize), shiftState: shiftState, theme: resolvedTheme)
        layoutContainer?.updateGap(CGFloat(settings.keyGapMode.spacing))

        toolbarView.update(with: config, theme: resolvedTheme, isDrawerOpen: isResizerOpen)
        resizerOverlay.update(with: config, theme: resolvedTheme)
        updateKeyboardHeight(layoutNow: layoutNow)

        if syncPageForMode {
            if settings.mode == .number123 {
                layoutContainer?.showPage(.numpad)
            } else {
                layoutContainer?.showPage(.qwerty)
            }
        }
    }

    private func loadBackgroundPhotoAsync() {
        guard config.theme.hasBackgroundPhoto else {
            backgroundImageView.image = nil
            backgroundImageView.isHidden = true
            photoDimView.isHidden = true
            return
        }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let loadedImage = KeyboardImageHelper.loadBackgroundImage()
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                if self.config.theme.hasBackgroundPhoto, let image = loadedImage {
                    self.backgroundImageView.image = image
                    self.backgroundImageView.isHidden = false
                    self.photoDimView.isHidden = false
                } else {
                    self.backgroundImageView.image = nil
                    self.backgroundImageView.isHidden = true
                    self.photoDimView.isHidden = true
                    if self.config.theme.hasBackgroundPhoto {
                        self.config.theme.hasBackgroundPhoto = false
                        AutoDropConfig.saveConfiguration(self.config)
                        self.applyFullConfiguration(syncPageForMode: false, layoutNow: false)
                    }
                }
            }
        }
    }

    private func saveAndRefreshToolbar() {
        AutoDropConfig.saveConfiguration(config)
        toolbarView.update(with: config, theme: resolvedTheme, isDrawerOpen: isResizerOpen)
    }

    private func saveAndRefreshAllUI() {
        AutoDropConfig.saveConfiguration(config)
        toolbarView.update(with: config, theme: resolvedTheme, isDrawerOpen: isResizerOpen)
        resizerOverlay.update(with: config, theme: resolvedTheme)
    }

    // MARK: - Smart Context Auto-Detection

    private func isNumericKeyboardType(_ kType: UIKeyboardType) -> Bool {
        switch kType {
        case .numberPad, .phonePad, .decimalPad, .asciiCapableNumberPad:
            return true
        default:
            return false
        }
    }

    private func applyContextAutoDetection() {
        let kType = textDocumentProxy.keyboardType ?? .default
        if lastDetectedKeyboardType != kType {
            lastDetectedKeyboardType = kType
            manualPageOverride = false
        }
        guard currentSettings.autoDetectLayout else { return }

        if isNumericKeyboardType(kType) {
            if !manualPageOverride && layoutContainer?.currentPage != .numpad {
                wasAutoSwitchedToNumpad = true
                layoutContainer?.showPage(.numpad)
            }
        } else if wasAutoSwitchedToNumpad {
            wasAutoSwitchedToNumpad = false
            if currentSettings.mode == .number123 {
                layoutContainer?.showPage(.numpad)
            } else {
                layoutContainer?.showPage(.qwerty)
            }
        }
    }

    // MARK: - Key Wiring (Strict 1-Character Touch-Down)

    private func wireKeyButton(_ button: KeyButton) {
        switch button.action {
        case .globe:
            button.addTarget(self, action: #selector(handleGlobeTouch(_:forEvent:)), for: .allTouchEvents)
            button.addTarget(self, action: #selector(handleGlobeTouchDownHaptic), for: .touchDown)
        case .backspace:
            button.onTouchDownTrigger = { [weak self] _ in
                self?.handleBackspaceTouchDown()
            }
            button.onTouchEndNotify = { [weak self] _ in
                self?.cancelBackspaceTimers()
            }
        default:
            button.onTouchDownTrigger = { [weak self] keyButton in
                self?.handleKeyTouchDown(keyButton)
            }
        }
    }

    @objc private func handleGlobeTouch(_ sender: UIView, forEvent event: UIEvent?) {
        if let event = event {
            handleInputModeList(from: sender, with: event)
        } else {
            advanceToNextInputMode()
        }
    }

    @objc private func handleGlobeTouchDownHaptic() {
        playHaptic(.light)
    }

    // MARK: - Toolbar & Sync Actions

    private func selectProfile(_ preset: ProfilePreset) {
        playHaptic(.light)
        cancelAllTimers()
        hasPendingWordChars = false
        numpadDigitCounter = 0
        wasAutoSwitchedToNumpad = false
        manualPageOverride = false

        config.activeProfile = preset
        AutoDropConfig.saveConfiguration(config)
        applyFullConfiguration(syncPageForMode: true, layoutNow: true)
    }

    private func cycleProfilePreset() {
        let all = ProfilePreset.allCases
        guard let idx = all.firstIndex(of: config.activeProfile) else { return }
        let next = all[(idx + 1) % all.count]
        selectProfile(next)
    }

    private func selectMode(_ mode: AutoDropMode) {
        playHaptic(.light)
        cancelAllTimers()
        hasPendingWordChars = false
        numpadDigitCounter = 0
        wasAutoSwitchedToNumpad = false
        manualPageOverride = isNumericKeyboardType(textDocumentProxy.keyboardType ?? .default) && (mode != .number123)

        currentSettings.mode = mode
        AutoDropConfig.saveConfiguration(config)

        applyFullConfiguration(syncPageForMode: true, layoutNow: false)
    }

    private func cycleQuickChip() {
        playHaptic(.light)
        switch currentSettings.mode {
        case .off, .abc:
            let next = AutoDropConfig.nextIntPreset(
                after: currentSettings.abcFlushDelayMs,
                in: AutoDropConfig.abcFlushPresets
            )
            currentSettings.abcFlushDelayMs = next
        case .number123:
            let triggers = NumberTriggerMode.allCases
            if let idx = triggers.firstIndex(of: currentSettings.numberTrigger) {
                currentSettings.numberTrigger = triggers[(idx + 1) % triggers.count]
            }
            numpadDigitCounter = 0
            cancelDebounceTimer()
        case .word:
            let triggers = WordTriggerMode.allCases
            if let idx = triggers.firstIndex(of: currentSettings.wordTrigger) {
                currentSettings.wordTrigger = triggers[(idx + 1) % triggers.count]
            }
            cancelDebounceTimer()
        }
        saveAndRefreshAllUI()
    }

    private func toggleResizerOverlay() {
        playHaptic(.light)
        setResizerOverlayVisible(!isResizerOpen)
    }

    private func setResizerOverlayVisible(_ visible: Bool) {
        isResizerOpen = visible
        toolbarView.update(with: config, theme: resolvedTheme, isDrawerOpen: isResizerOpen)
        resizerOverlay.layer.removeAllAnimations()

        if visible {
            resizerOverlay.update(with: config, theme: resolvedTheme)
            resizerOverlay.isHidden = false
            resizerOverlay.transform = CGAffineTransform(translationX: 0, y: -6.0)
            UIView.animate(
                withDuration: 0.16,
                delay: 0,
                options: [.curveEaseOut, .allowUserInteraction, .beginFromCurrentState]
            ) { [weak self] in
                self?.resizerOverlay.alpha = 1.0
                self?.resizerOverlay.transform = .identity
            }
        } else {
            UIView.animate(
                withDuration: 0.14,
                delay: 0,
                options: [.curveEaseIn, .allowUserInteraction, .beginFromCurrentState]
            ) { [weak self] in
                self?.resizerOverlay.alpha = 0.0
                self?.resizerOverlay.transform = CGAffineTransform(translationX: 0, y: -6.0)
            } completion: { [weak self] _ in
                guard let self = self, !self.isResizerOpen else { return }
                self.resizerOverlay.isHidden = true
                self.resizerOverlay.transform = .identity
            }
        }
    }

    private func resetActiveProfileSettings() {
        cancelAllTimers()
        hasPendingWordChars = false
        numpadDigitCounter = 0
        wasAutoSwitchedToNumpad = false
        manualPageOverride = false

        let preset = config.activeProfile
        config.profiles[preset.rawValue] = AutoDropProfileSettings.defaultSettings(for: preset)
        AutoDropConfig.saveConfiguration(config)
        playHaptic(.medium)
        applyFullConfiguration(syncPageForMode: true, layoutNow: true)
    }

    private func handlePasteSyncFromClipboard() {
        guard hasFullAccess else {
            resizerOverlay.setSyncStatusMessage("Enable Allow Full Access in Settings to paste sync or photos.", isError: true)
            return
        }

        let pasteboard = UIPasteboard.general
        if pasteboard.hasStrings,
           let raw = pasteboard.string,
           let payload = AutoDropConfig.decodeSyncCode(raw) {
            cancelAllTimers()
            hasPendingWordChars = false
            numpadDigitCounter = 0
            wasAutoSwitchedToNumpad = false
            manualPageOverride = false

            config = payload.configuration
            if let base64 = payload.photoBase64,
               let jpegData = Data(base64Encoded: base64),
               KeyboardImageHelper.saveJPEGData(jpegData) {
                config.theme.hasBackgroundPhoto = true
            } else {
                config.theme.hasBackgroundPhoto = false
                KeyboardImageHelper.deleteBackgroundImage()
            }
            AutoDropConfig.saveConfiguration(config)
            applyFullConfiguration(syncPageForMode: true, layoutNow: true)
            loadBackgroundPhotoAsync()
            resizerOverlay.setSyncStatusMessage("Synced theme, photo & profiles from AutoDrop Host!")
            playHaptic(.medium)
            return
        }

        if pasteboard.hasImages {
            let compressedJPEG = pasteboardImageData(from: pasteboard)
                .flatMap { KeyboardImageHelper.downsampleAndCompress(imageData: $0) }
                ?? pasteboard.image.flatMap { KeyboardImageHelper.downsampleAndCompress(image: $0) }

            if let jpegData = compressedJPEG, KeyboardImageHelper.saveJPEGData(jpegData) {
                config.theme.hasBackgroundPhoto = true
                AutoDropConfig.saveConfiguration(config)
                applyFullConfiguration(syncPageForMode: false, layoutNow: false)
                loadBackgroundPhotoAsync()
                resizerOverlay.setSyncStatusMessage("Applied clipboard photo as keyboard background!")
                playHaptic(.medium)
                return
            }
        }

        resizerOverlay.setSyncStatusMessage("No AutoDrop sync code or image found in clipboard.", isError: true)
    }

    private func pasteboardImageData(from pasteboard: UIPasteboard) -> Data? {
        let candidateTypes = [UTType.jpeg.identifier, UTType.png.identifier, UTType.image.identifier]
        for typeId in candidateTypes {
            if let data = pasteboard.data(forPasteboardType: typeId), !data.isEmpty {
                return data
            }
        }
        return nil
    }

    // MARK: - Key Input Handling (Touch-Down)

    private func handleKeyTouchDown(_ button: KeyButton) {
        switch button.action {
        case .character(let char):
            if currentSettings.mode != .abc {
                playHaptic(.light)
            }
            handleCharacterInput(char)
        case .shift:
            playHaptic(.light)
            handleShiftTap()
        case .space:
            playHaptic(.light)
            handleSpaceTap()
        case .dotKey:
            playHaptic(.medium)
            handleDotKeyTap()
        case .switchToSymbols:
            playHaptic(.light)
            cancelBackspaceTimers()
            wasAutoSwitchedToNumpad = false
            manualPageOverride = true
            layoutContainer?.showPage(.symbols)
        case .switchToSecondarySymbols:
            playHaptic(.light)
            cancelBackspaceTimers()
            wasAutoSwitchedToNumpad = false
            manualPageOverride = true
            layoutContainer?.showPage(.secondarySymbols)
        case .switchToLetters:
            playHaptic(.light)
            cancelBackspaceTimers()
            handleSwitchToLetters()
        case .backspace, .globe:
            break
        }
    }

    private func handleCharacterInput(_ char: String) {
        // Strict 1-character insert first
        textDocumentProxy.insertText(char)

        if shiftState == .uppercase && layoutContainer?.currentPage == .qwerty {
            shiftState = .lowercase
            layoutContainer?.updateShiftState(
                .lowercase,
                fontSize: CGFloat(currentSettings.keyFontSize),
                theme: resolvedTheme
            )
        }

        switch currentSettings.mode {
        case .off:
            break

        case .abc:
            if isAsciiLetter(char) {
                hasPendingWordChars = false
                numpadDigitCounter = 0
                let flushMs = AutoDropConfig.clampInt(currentSettings.abcFlushDelayMs, to: AutoDropConfig.abcFlushDelayRange)
                if flushMs == 0 {
                    triggerAutoDrop()
                } else {
                    abcFlushToken &+= 1
                    let scheduledToken = abcFlushToken
                    DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(flushMs)) { [weak self] in
                        guard let self = self,
                              self.isViewVisible,
                              self.currentSettings.mode == .abc,
                              self.abcFlushToken == scheduledToken else { return }
                        self.triggerAutoDrop()
                    }
                }
            } else {
                playHaptic(.light)
            }

        case .number123:
            if isAsciiDigit(char) {
                numpadDigitCounter += 1
                switch currentSettings.numberTrigger {
                case .pause:
                    resetDebounceTimer(delayMs: currentSettings.numberPauseDelayMs)
                case .oneDigit:
                    if numpadDigitCounter >= 1 {
                        numpadDigitCounter = 0
                        triggerAutoDrop()
                    }
                case .twoDigits:
                    if numpadDigitCounter >= 2 {
                        numpadDigitCounter = 0
                        triggerAutoDrop()
                    }
                case .threeDigits:
                    if numpadDigitCounter >= 3 {
                        numpadDigitCounter = 0
                        triggerAutoDrop()
                    }
                }
            } else if currentSettings.numberTrigger == .pause && numpadDigitCounter > 0 {
                resetDebounceTimer(delayMs: currentSettings.numberPauseDelayMs)
            }

        case .word:
            hasPendingWordChars = true
            if currentSettings.wordTrigger == .onPause || currentSettings.wordTrigger == .onBoth {
                resetDebounceTimer(delayMs: currentSettings.wordPauseDelayMs)
            }
        }
    }

    private func handleShiftTap() {
        let now = Date.timeIntervalSinceReferenceDate
        switch shiftState {
        case .lowercase:
            shiftState = .uppercase
        case .uppercase:
            if (now - lastShiftTapTime) <= 0.35 {
                shiftState = .capsLock
            } else {
                shiftState = .lowercase
            }
        case .capsLock:
            shiftState = .lowercase
        }
        lastShiftTapTime = now
        layoutContainer?.updateShiftState(
            shiftState,
            fontSize: CGFloat(currentSettings.keyFontSize),
            theme: resolvedTheme
        )
    }

    private func handleSpaceTap() {
        switch currentSettings.mode {
        case .word:
            if currentSettings.wordTrigger == .onSpacebar || currentSettings.wordTrigger == .onBoth {
                if hasWordBeforeCursor() {
                    cancelDebounceTimer()
                    hasPendingWordChars = false
                    triggerAutoDrop()
                } else {
                    textDocumentProxy.insertText(" ")
                }
            } else {
                textDocumentProxy.insertText(" ")
                if hasPendingWordChars || hasNonEmptyLineBeforeCursor() {
                    resetDebounceTimer(delayMs: currentSettings.wordPauseDelayMs)
                }
            }
        case .number123:
            textDocumentProxy.insertText(" ")
            numpadDigitCounter = 0
            if currentSettings.numberTrigger == .pause && hasNonEmptyLineBeforeCursor() {
                resetDebounceTimer(delayMs: currentSettings.numberPauseDelayMs)
            }
        case .off, .abc:
            textDocumentProxy.insertText(" ")
        }
    }

    private func handleDotKeyTap() {
        // Dedicated bottom-right Dot (.) key replaces Return/Enter: inserts "." without moving to a new line.
        cancelDebounceTimer()
        abcFlushToken &+= 1
        hasPendingWordChars = false
        numpadDigitCounter = 0
        textDocumentProxy.insertText(".")
    }

    private func handleSwitchToLetters() {
        wasAutoSwitchedToNumpad = false
        manualPageOverride = isNumericKeyboardType(textDocumentProxy.keyboardType ?? .default)
        if currentSettings.mode == .number123 && layoutContainer?.currentPage == .numpad {
            cancelDebounceTimer()
            hasPendingWordChars = false
            numpadDigitCounter = 0
            currentSettings.mode = .off
            AutoDropConfig.saveConfiguration(config)
            applyFullConfiguration(syncPageForMode: true, layoutNow: false)
        } else {
            layoutContainer?.showPage(.qwerty)
        }
    }

    // MARK: - Backspace & Hold-to-Delete

    private func handleBackspaceTouchDown() {
        abcFlushToken &+= 1
        playHaptic(.light)
        performBackspaceStep()

        cancelBackspaceTimers()
        backspaceRepeatCount = 0

        backspaceDelayTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.backspaceRepeatCount += 1
                self.performBackspaceStep()
                if self.backspaceRepeatCount == 12 {
                    self.accelerateBackspaceRepeat()
                }
            }
        }
    }

    private func accelerateBackspaceRepeat() {
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.045, repeats: true) { [weak self] _ in
            self?.performBackspaceStep()
        }
    }

    private func performBackspaceStep() {
        textDocumentProxy.deleteBackward()
        if numpadDigitCounter > 0 {
            numpadDigitCounter -= 1
        }

        if textDocumentProxy.documentContextBeforeInput != nil && !hasNonEmptyLineBeforeCursor() {
            hasPendingWordChars = false
            numpadDigitCounter = 0
            cancelDebounceTimer()
        } else if debounceTimer != nil {
            switch currentSettings.mode {
            case .number123 where currentSettings.numberTrigger == .pause:
                resetDebounceTimer(delayMs: currentSettings.numberPauseDelayMs)
            case .word where currentSettings.wordTrigger == .onPause || currentSettings.wordTrigger == .onBoth:
                resetDebounceTimer(delayMs: currentSettings.wordPauseDelayMs)
            default:
                break
            }
        }
    }

    // MARK: - Auto-Drop Execution

    func triggerAutoDrop() {
        cancelDebounceTimer()
        hasPendingWordChars = false
        numpadDigitCounter = 0

        if currentSettings.dotOnlyNoNewline {
            textDocumentProxy.insertText(".")
        } else {
            if currentSettings.autoDotBeforeDrop {
                textDocumentProxy.insertText(".")
            }
            textDocumentProxy.insertText("\n")
        }

        toolbarView.flashActiveModePill()
    }

    private func resetDebounceTimer(delayMs: Int) {
        cancelDebounceTimer()
        let clampedSec = max(0.02, Double(delayMs) / 1000.0)
        debounceTimer = Timer.scheduledTimer(withTimeInterval: clampedSec, repeats: false) { [weak self] _ in
            self?.triggerAutoDrop()
        }
    }

    private func cancelDebounceTimer() {
        debounceTimer?.invalidate()
        debounceTimer = nil
    }

    private func cancelBackspaceTimers() {
        backspaceDelayTimer?.invalidate()
        backspaceDelayTimer = nil
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
        backspaceRepeatCount = 0
    }

    private func cancelAllTimers() {
        abcFlushToken &+= 1
        cancelDebounceTimer()
        cancelBackspaceTimers()
    }

    // MARK: - Helpers

    private func isAsciiLetter(_ text: String) -> Bool {
        guard text.unicodeScalars.count == 1, let scalar = text.unicodeScalars.first else {
            return false
        }
        return (65...90).contains(scalar.value) || (97...122).contains(scalar.value)
    }

    private func isAsciiDigit(_ text: String) -> Bool {
        guard text.unicodeScalars.count == 1, let scalar = text.unicodeScalars.first else {
            return false
        }
        return (48...57).contains(scalar.value)
    }

    private func hasWordBeforeCursor() -> Bool {
        if let before = textDocumentProxy.documentContextBeforeInput, let lastChar = before.last {
            return !lastChar.isWhitespace && !lastChar.isNewline
        }
        return hasPendingWordChars
    }

    private func hasNonEmptyLineBeforeCursor() -> Bool {
        guard let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty else {
            return false
        }
        let currentLine = before.split(separator: "\n", omittingEmptySubsequences: false).last ?? ""
        return !currentLine.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func playHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard currentSettings.hapticsEnabled, hasFullAccess else { return }
        switch style {
        case .medium:
            let generator = impactMedium ?? UIImpactFeedbackGenerator(style: .medium)
            impactMedium = generator
            generator.prepare()
            generator.impactOccurred()
        default:
            let generator = impactLight ?? UIImpactFeedbackGenerator(style: .light)
            impactLight = generator
            generator.prepare()
            generator.impactOccurred()
        }
    }
}
