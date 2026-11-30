import UIKit

final class ThemePreviewView: UIView {
    private let bgImageView = UIImageView()
    private let dimView = UIView()
    private let toolbarBar = UIView()
    private let activeModePill = UILabel()
    private let profilePill = UILabel()
    private var keyLabels: [UILabel] = []
    private var specialLabels: [UILabel] = []
    private let dotAccentLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private func setupUI() {
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 14.0
        layer.cornerCurve = .continuous
        clipsToBounds = true
        layer.borderWidth = 1.0
        layer.borderColor = UIColor(hex: 0x333333).cgColor

        bgImageView.translatesAutoresizingMaskIntoConstraints = false
        bgImageView.contentMode = .scaleAspectFill
        bgImageView.clipsToBounds = true
        bgImageView.isHidden = true

        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.isHidden = true

        toolbarBar.translatesAutoresizingMaskIntoConstraints = false

        activeModePill.font = .systemFont(ofSize: 10.0, weight: .bold)
        activeModePill.textAlignment = .center
        activeModePill.layer.cornerRadius = 5.0
        activeModePill.clipsToBounds = true

        profilePill.font = .systemFont(ofSize: 10.0, weight: .semibold)
        profilePill.textAlignment = .center
        profilePill.layer.cornerRadius = 5.0
        profilePill.clipsToBounds = true

        let tbStack = UIStackView(arrangedSubviews: [activeModePill, UIView(), profilePill])
        tbStack.axis = .horizontal
        tbStack.alignment = .center
        tbStack.spacing = 6.0
        tbStack.translatesAutoresizingMaskIntoConstraints = false
        toolbarBar.addSubview(tbStack)

        NSLayoutConstraint.activate([
            activeModePill.widthAnchor.constraint(equalToConstant: 42.0),
            activeModePill.heightAnchor.constraint(equalToConstant: 18.0),
            profilePill.widthAnchor.constraint(equalToConstant: 42.0),
            profilePill.heightAnchor.constraint(equalToConstant: 18.0),
            tbStack.leadingAnchor.constraint(equalTo: toolbarBar.leadingAnchor, constant: 8.0),
            tbStack.trailingAnchor.constraint(equalTo: toolbarBar.trailingAnchor, constant: -8.0),
            tbStack.topAnchor.constraint(equalTo: toolbarBar.topAnchor),
            tbStack.bottomAnchor.constraint(equalTo: toolbarBar.bottomAnchor)
        ])

        let row1 = UIStackView()
        row1.axis = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 5.0
        for ch in ["Q", "W", "E", "R", "T", "Y"] {
            let lbl = makePreviewKey(ch)
            keyLabels.append(lbl)
            row1.addArrangedSubview(lbl)
        }

        let row2 = UIStackView()
        row2.axis = .horizontal
        row2.distribution = .fill
        row2.spacing = 5.0

        let symbolsKey = makePreviewKey("?123")
        specialLabels.append(symbolsKey)

        let spaceKey = makePreviewKey("space")
        specialLabels.append(spaceKey)

        dotAccentLabel.text = "."
        dotAccentLabel.font = .systemFont(ofSize: 16.0, weight: .bold)
        dotAccentLabel.textAlignment = .center
        dotAccentLabel.layer.cornerRadius = 6.0
        dotAccentLabel.layer.cornerCurve = .continuous
        dotAccentLabel.clipsToBounds = true

        row2.addArrangedSubview(symbolsKey)
        row2.addArrangedSubview(spaceKey)
        row2.addArrangedSubview(dotAccentLabel)

        NSLayoutConstraint.activate([
            symbolsKey.widthAnchor.constraint(equalTo: row2.widthAnchor, multiplier: 0.22),
            dotAccentLabel.widthAnchor.constraint(equalTo: row2.widthAnchor, multiplier: 0.22)
        ])

        let keysStack = UIStackView(arrangedSubviews: [row1, row2])
        keysStack.axis = .vertical
        keysStack.distribution = .fillEqually
        keysStack.spacing = 6.0
        keysStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(bgImageView)
        addSubview(dimView)
        addSubview(toolbarBar)
        addSubview(keysStack)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 118.0),

            bgImageView.topAnchor.constraint(equalTo: topAnchor),
            bgImageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            bgImageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            bgImageView.bottomAnchor.constraint(equalTo: bottomAnchor),

            dimView.topAnchor.constraint(equalTo: topAnchor),
            dimView.leadingAnchor.constraint(equalTo: leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: trailingAnchor),
            dimView.bottomAnchor.constraint(equalTo: bottomAnchor),

            toolbarBar.topAnchor.constraint(equalTo: topAnchor),
            toolbarBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            toolbarBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            toolbarBar.heightAnchor.constraint(equalToConstant: 28.0),

            keysStack.topAnchor.constraint(equalTo: toolbarBar.bottomAnchor, constant: 6.0),
            keysStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6.0),
            keysStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6.0),
            keysStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6.0)
        ])
    }

    private func makePreviewKey(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = .systemFont(ofSize: 13.0, weight: .medium)
        lbl.textAlignment = .center
        lbl.layer.cornerRadius = 6.0
        lbl.layer.cornerCurve = .continuous
        lbl.clipsToBounds = true
        return lbl
    }

    func update(with config: AutoDropConfiguration, photo: UIImage?) {
        let themeSettings = config.theme
        let palette = themeSettings.preset.palette
        let accent = UIColor(hex: themeSettings.resolvedAccentHex)
        let accentText: UIColor = accent.isLightColor ? UIColor(hex: 0x151515) : .white

        let hasPhoto = themeSettings.hasBackgroundPhoto && photo != nil
        let opacity = CGFloat(AutoDropConfig.clamp(themeSettings.keyOpacityPercent, to: AutoDropConfig.keyOpacityRange) / 100.0)
        let keyAlpha = hasPhoto ? opacity : max(0.35, opacity)
        let toolbarAlpha = hasPhoto ? max(0.28, opacity * 0.92) : 1.0

        backgroundColor = UIColor(hex: palette.backgroundHex)
        bgImageView.image = photo
        bgImageView.isHidden = !hasPhoto
        dimView.isHidden = !hasPhoto
        dimView.backgroundColor = UIColor.black.withAlphaComponent(
            CGFloat(AutoDropConfig.clamp(themeSettings.photoDimPercent, to: AutoDropConfig.photoDimRange) / 100.0)
        )

        toolbarBar.backgroundColor = UIColor(hex: palette.toolbarHex).withAlphaComponent(toolbarAlpha)

        let textColor: UIColor
        switch themeSettings.keyTextColorMode {
        case .auto:
            textColor = hasPhoto ? .white : UIColor(hex: palette.primaryTextHex)
        case .white:
            textColor = .white
        case .black:
            textColor = UIColor(hex: 0x151515)
        }

        let borderColor: CGColor?
        if themeSettings.showKeyBorders {
            borderColor = (palette.isLight && !hasPhoto)
                ? UIColor.black.withAlphaComponent(0.14).cgColor
                : UIColor.white.withAlphaComponent(0.22).cgColor
        } else {
            borderColor = nil
        }

        activeModePill.text = config.currentSettings.mode.pillTitle
        activeModePill.backgroundColor = accent
        activeModePill.textColor = accentText

        profilePill.text = config.activeProfile.chipTitle
        profilePill.backgroundColor = UIColor(hex: palette.specialKeyHex).withAlphaComponent(hasPhoto ? max(0.45, keyAlpha) : 1.0)
        profilePill.textColor = textColor

        let stdBg = UIColor(hex: palette.standardKeyHex).withAlphaComponent(keyAlpha)
        let spcBg = UIColor(hex: palette.specialKeyHex).withAlphaComponent(keyAlpha)

        for lbl in keyLabels {
            lbl.backgroundColor = stdBg
            lbl.textColor = textColor
            lbl.layer.borderWidth = (borderColor != nil) ? 1.0 : 0.0
            lbl.layer.borderColor = borderColor
        }

        for lbl in specialLabels {
            lbl.backgroundColor = spcBg
            lbl.textColor = textColor
            lbl.layer.borderWidth = (borderColor != nil) ? 1.0 : 0.0
            lbl.layer.borderColor = borderColor
        }

        dotAccentLabel.backgroundColor = accent
        dotAccentLabel.textColor = accentText
        dotAccentLabel.layer.borderWidth = (borderColor != nil) ? 1.0 : 0.0
        dotAccentLabel.layer.borderColor = borderColor
    }
}
