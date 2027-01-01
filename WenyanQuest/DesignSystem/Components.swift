import SwiftUI

// MARK: - Tactile 3D Duolingo Button Style

struct DuoButtonStyle: ButtonStyle {
    let fillColor: Color
    let lipColor: Color
    let textColor: Color
    let borderColor: Color?
    let borderWidth: CGFloat
    let lipHeight: CGFloat
    let cornerRadius: CGFloat
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat
    let fullWidth: Bool
    let playsHaptic: Bool

    @Environment(\.isEnabled) private var isEnabled

    init(
        fillColor: Color = DuoColor.featherGreen,
        lipColor: Color = DuoColor.featherGreenLip,
        textColor: Color = .white,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 0,
        lipHeight: CGFloat = DuoLayout.buttonLipHeight,
        cornerRadius: CGFloat = DuoLayout.buttonCornerRadius,
        horizontalPadding: CGFloat = 20,
        verticalPadding: CGFloat = 14,
        fullWidth: Bool = true,
        playsHaptic: Bool = true
    ) {
        self.fillColor = fillColor
        self.lipColor = lipColor
        self.textColor = textColor
        self.borderColor = borderColor
        self.borderWidth = borderWidth
        self.lipHeight = lipHeight
        self.cornerRadius = cornerRadius
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
        self.fullWidth = fullWidth
        self.playsHaptic = playsHaptic
    }

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && isEnabled
        let activeFill = isEnabled ? fillColor : DuoColor.disabledBackground
        let activeLip = isEnabled ? lipColor : DuoColor.disabledLip
        let activeText = isEnabled ? textColor : DuoColor.disabledText
        let activeBorder = isEnabled ? borderColor : DuoColor.cardBorder
        let offsetY: CGFloat = pressed ? lipHeight : 0

        ZStack {
            // Static 3D bottom lip
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(activeLip)
                .padding(.top, lipHeight)

            // Top pressable face + label sink together
            configuration.label
                .font(DuoFont.headline)
                .foregroundStyle(activeText)
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(activeFill)
                        .overlay {
                            if let activeBorder, borderWidth > 0 {
                                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                    .strokeBorder(activeBorder, lineWidth: borderWidth)
                            }
                        }
                )
                .padding(.bottom, lipHeight)
                .offset(y: offsetY)
        }
        .fixedSize(horizontal: !fullWidth, vertical: true)
        .animation(.spring(response: 0.16, dampingFraction: 0.72), value: pressed)
        .onChange(of: configuration.isPressed) { _, isNowPressed in
            if isNowPressed && isEnabled && playsHaptic {
                FeedbackService.shared.playTap()
            }
        }
    }
}

/// Clean 3D tactile button container that moves BOTH face and label together cleanly.
struct DuoPrimaryButton: View {
    let title: String
    var systemImage: String?
    var color: Color
    var lipColor: Color
    var textColor: Color
    var isFullWidth: Bool
    var isDisabled: Bool
    var verticalPadding: CGFloat
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String? = nil,
        color: Color = DuoColor.featherGreen,
        lipColor: Color = DuoColor.featherGreenLip,
        textColor: Color = .white,
        isFullWidth: Bool = true,
        isDisabled: Bool = false,
        verticalPadding: CGFloat = 14,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.color = color
        self.lipColor = lipColor
        self.textColor = textColor
        self.isFullWidth = isFullWidth
        self.isDisabled = isDisabled
        self.verticalPadding = verticalPadding
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .heavy))
                }
                Text(title)
                    .font(DuoFont.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .buttonStyle(
            DuoTactileButtonStyle(
                fillColor: color,
                lipColor: lipColor,
                textColor: textColor,
                fullWidth: isFullWidth,
                verticalPadding: verticalPadding
            )
        )
        .disabled(isDisabled)
    }
}

/// Secondary outlined 3D button (card surface + crisp 2pt border + lip).
struct DuoSecondaryButton: View {
    let title: String
    var systemImage: String?
    var borderColor: Color
    var lipColor: Color
    var textColor: Color
    var isFullWidth: Bool
    var verticalPadding: CGFloat
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String? = nil,
        borderColor: Color = DuoColor.cardBorder,
        lipColor: Color = DuoColor.cardLip,
        textColor: Color = DuoColor.skyBlueText,
        isFullWidth: Bool = true,
        verticalPadding: CGFloat = 13,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.borderColor = borderColor
        self.lipColor = lipColor
        self.textColor = textColor
        self.isFullWidth = isFullWidth
        self.verticalPadding = verticalPadding
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .bold))
                }
                Text(title)
                    .font(DuoFont.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .buttonStyle(
            DuoTactileButtonStyle(
                fillColor: DuoColor.cardSurface,
                lipColor: lipColor,
                textColor: textColor,
                borderColor: borderColor,
                borderWidth: DuoLayout.cardBorderWidth,
                fullWidth: isFullWidth,
                verticalPadding: verticalPadding
            )
        )
    }
}

/// Authentic Duolingo tactile button style where the label physically sinks with the top plate.
struct DuoTactileButtonStyle: ButtonStyle {
    let fillColor: Color
    let lipColor: Color
    let textColor: Color
    let borderColor: Color?
    let borderWidth: CGFloat
    let lipHeight: CGFloat
    let cornerRadius: CGFloat
    let fullWidth: Bool
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat
    let playsHaptic: Bool

    @Environment(\.isEnabled) private var isEnabled

    init(
        fillColor: Color = DuoColor.featherGreen,
        lipColor: Color = DuoColor.featherGreenLip,
        textColor: Color = .white,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 0,
        lipHeight: CGFloat = DuoLayout.buttonLipHeight,
        cornerRadius: CGFloat = DuoLayout.buttonCornerRadius,
        fullWidth: Bool = true,
        horizontalPadding: CGFloat = 20,
        verticalPadding: CGFloat = 14,
        playsHaptic: Bool = true
    ) {
        self.fillColor = fillColor
        self.lipColor = lipColor
        self.textColor = textColor
        self.borderColor = borderColor
        self.borderWidth = borderWidth
        self.lipHeight = lipHeight
        self.cornerRadius = cornerRadius
        self.fullWidth = fullWidth
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
        self.playsHaptic = playsHaptic
    }

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && isEnabled
        let activeFill = isEnabled ? fillColor : DuoColor.disabledBackground
        let activeLip = isEnabled ? lipColor : DuoColor.disabledLip
        let activeText = isEnabled ? textColor : DuoColor.disabledText
        let activeBorder = isEnabled ? borderColor : DuoColor.cardBorder

        ZStack {
            // Static bottom lip layer
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(activeLip)
                .padding(.top, lipHeight)

            // Moving top plate + label
            configuration.label
                .font(DuoFont.headline)
                .foregroundStyle(activeText)
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(activeFill)
                        .overlay {
                            if let activeBorder, borderWidth > 0 {
                                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                    .strokeBorder(activeBorder, lineWidth: borderWidth)
                            }
                        }
                )
                .padding(.bottom, lipHeight)
                .offset(y: pressed ? lipHeight : 0)
        }
        .fixedSize(horizontal: !fullWidth, vertical: true)
        .animation(.spring(response: 0.14, dampingFraction: 0.72), value: pressed)
        .onChange(of: configuration.isPressed) { _, isNowPressed in
            if isNowPressed && isEnabled && playsHaptic {
                FeedbackService.shared.playTap()
            }
        }
    }
}

// MARK: - DuoCard

struct DuoCard<Content: View>: View {
    let backgroundColor: Color
    let borderColor: Color
    let lipColor: Color
    let borderWidth: CGFloat
    let lipHeight: CGFloat
    let cornerRadius: CGFloat
    let padding: CGFloat
    @ViewBuilder let content: () -> Content

    init(
        backgroundColor: Color = DuoColor.cardSurface,
        borderColor: Color = DuoColor.cardBorder,
        lipColor: Color = DuoColor.cardLip,
        borderWidth: CGFloat = DuoLayout.cardBorderWidth,
        lipHeight: CGFloat = DuoLayout.cardLipHeight,
        cornerRadius: CGFloat = DuoLayout.cardCornerRadius,
        padding: CGFloat = 16,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.backgroundColor = backgroundColor
        self.borderColor = borderColor
        self.lipColor = lipColor
        self.borderWidth = borderWidth
        self.lipHeight = lipHeight
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: borderWidth)
                    )
            )
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(lipColor)
                    .offset(y: lipHeight)
            )
            .padding(.bottom, lipHeight)
    }
}

// MARK: - DuoProgressBar (with Glossy Highlight)

struct DuoProgressBar: View {
    let progress: Double
    var color: Color
    var trackColor: Color
    var height: CGFloat

    init(
        progress: Double,
        color: Color = DuoColor.featherGreen,
        trackColor: Color = DuoColor.progressTrack,
        height: CGFloat = 16
    ) {
        self.progress = min(max(progress, 0), 1)
        self.color = color
        self.trackColor = trackColor
        self.height = height
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let fillWidth = progress > 0 ? max(height, width * CGFloat(progress)) : 0

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(trackColor)

                if fillWidth > 0 {
                    Capsule()
                        .fill(color)
                        .frame(width: min(width, fillWidth))
                        .overlay(alignment: .top) {
                            Capsule()
                                .fill(Color.white.opacity(0.32))
                                .frame(
                                    width: max(0, min(width, fillWidth) - height * 0.8),
                                    height: max(3, height * 0.28)
                                )
                                .padding(.top, height * 0.2)
                        }
                        .animation(.spring(response: 0.42, dampingFraction: 0.8), value: progress)
                }
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityValue("\(Int(progress * 100))%")
    }
}

// MARK: - DuoStatPill

struct DuoStatPill: View {
    let icon: String
    let value: String
    var label: String?
    var color: Color
    var backgroundColor: Color

    init(
        icon: String,
        value: String,
        label: String? = nil,
        color: Color = DuoColor.flameOrange,
        backgroundColor: Color = DuoColor.cardSurface
    ) {
        self.icon = icon
        self.value = value
        self.label = label
        self.color = color
        self.backgroundColor = backgroundColor
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(color)

            Text(value)
                .font(DuoFont.stat)
                .foregroundStyle(color)
                .contentTransition(.numericText())

            if let label {
                Text(label)
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.inkSecondary)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(backgroundColor)
                .overlay(
                    Capsule()
                        .strokeBorder(DuoColor.cardBorder, lineWidth: 1.5)
                )
        )
    }
}

// MARK: - DuoBadgeTag

struct DuoBadgeTag: View {
    let text: String
    var color: Color
    var backgroundColor: Color
    var systemImage: String?

    init(
        _ text: String,
        color: Color = DuoColor.skyBlueText,
        backgroundColor: Color = DuoColor.skyBlueSoft,
        systemImage: String? = nil
    ) {
        self.text = text
        self.color = color
        self.backgroundColor = backgroundColor
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .heavy))
            }
            Text(text)
                .font(DuoFont.badge)
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(backgroundColor)
        )
    }
}

// MARK: - DuoSectionHeader

struct DuoSectionHeader: View {
    let title: String
    var subtitle: String?
    var actionTitle: String?
    var action: (() -> Void)?

    init(
        _ title: String,
        subtitle: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DuoFont.sectionTitle)
                    .foregroundStyle(DuoColor.inkPrimary)

                if let subtitle {
                    Text(subtitle)
                        .font(DuoFont.caption)
                        .foregroundStyle(DuoColor.inkSecondary)
                }
            }

            Spacer(minLength: 8)

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.skyBlueText)
                }
            }
        }
    }
}

// MARK: - DuoEmptyState

struct DuoEmptyState: View {
    let title: String
    let message: String
    var mood: MascotMood
    var actionTitle: String?
    var action: (() -> Void)?

    init(
        title: String,
        message: String,
        mood: MascotMood = .thinking,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.mood = mood
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: 14) {
            MascotView(mood: mood, size: 108)

            Text(title)
                .font(DuoFont.sectionTitle)
                .foregroundStyle(DuoColor.inkPrimary)
                .multilineTextAlignment(.center)

            Text(message)
                .font(DuoFont.body)
                .foregroundStyle(DuoColor.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            if let actionTitle, let action {
                DuoPrimaryButton(
                    actionTitle,
                    color: DuoColor.skyBlue,
                    lipColor: DuoColor.skyBlueLip,
                    isFullWidth: false,
                    action: action
                )
                .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - SpeechButton (Offline AVSpeechSynthesizer Cantonese/Mandarin)

struct SpeechButton: View {
    let text: String
    var label: String?
    var accent: SpeechAccent?
    var rate: Float?
    var tint: Color
    var compact: Bool

    @State private var isPlayingThis = false
    private let progress = ProgressStore.shared
    private let speech = SpeechService.shared

    init(
        text: String,
        label: String? = nil,
        accent: SpeechAccent? = nil,
        rate: Float? = nil,
        tint: Color = DuoColor.skyBlue,
        compact: Bool = false
    ) {
        self.text = text
        self.label = label
        self.accent = accent
        self.rate = rate
        self.tint = tint
        self.compact = compact
    }

    var body: some View {
        let mode = progress.scriptMode
        let isActive = isPlayingThis && speech.isSpeaking
        let displayLabel = label ?? (accent == .cantonese ? "粵語" : (accent == .mandarin ? "普通話" : "朗讀")).localizedScript(mode)

        Button {
            FeedbackService.shared.playTap()
            if isActive {
                speech.stop()
                isPlayingThis = false
            } else {
                isPlayingThis = true
                speech.speak(text, accent: accent, rate: rate)
            }
        } label: {
            if compact {
                Image(systemName: isActive ? "stop.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isActive ? .white : tint)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle()
                            .fill(isActive ? tint : tint.opacity(0.14))
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(tint.opacity(0.35), lineWidth: 1.5)
                    )
            } else {
                HStack(spacing: 6) {
                    Image(systemName: isActive ? "stop.circle.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text(isActive ? "停止".localizedScript(mode) : displayLabel)
                        .font(DuoFont.captionBold)
                }
                .foregroundStyle(isActive ? .white : tint)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isActive ? tint : tint.opacity(0.13))
                )
                .overlay(
                    Capsule()
                        .strokeBorder(tint.opacity(0.35), lineWidth: 1.5)
                )
            }
        }
        .buttonStyle(.plain)
        .onChange(of: speech.isSpeaking) { _, speaking in
            if !speaking {
                isPlayingThis = false
            }
        }
        .accessibilityLabel(displayLabel)
    }
}
