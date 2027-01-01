import SwiftUI

// MARK: - Mascot Mood

enum MascotMood: String, CaseIterable, Identifiable {
    case happy
    case celebrate
    case thinking
    case sad
    case wave
    case study

    var id: String { rawValue }
}

// MARK: - 墨羽小書生 (Scholar Owl Vector Mascot)

struct MascotView: View {
    let mood: MascotMood
    var size: CGFloat
    var animated: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBlinking = false
    @State private var breathe = false
    @State private var waveAngle: Double = 0
    @State private var bounceY: CGFloat = 0
    @State private var tasselSwing: Double = 0

    init(mood: MascotMood = .happy, size: CGFloat = 100, animated: Bool = true) {
        self.mood = mood
        self.size = size
        self.animated = animated
    }

    var body: some View {
        let scale = size / 120.0
        let shouldAnimate = animated && !reduceMotion

        ZStack {
            // Ground shadow
            Ellipse()
                .fill(Color.black.opacity(0.12))
                .frame(width: 72 * scale, height: 12 * scale)
                .offset(y: 50 * scale)
                .scaleEffect(x: breathe ? 0.94 : 1.0, y: 1.0)

            // Main Owl Character
            ZStack {
                // Feet
                feetView(scale: scale)
                    .offset(y: 44 * scale)

                // Back/Side Wings
                leftWing(scale: scale)
                rightWing(scale: scale)

                // Plump Emerald Body
                bodySilhouette(scale: scale)

                // Cream Belly + Feather Chevrons
                bellyView(scale: scale)

                // Big Expressive Eyes
                eyesView(scale: scale)

                // Round Scholar Spectacles for Study Mood
                if mood == .study {
                    spectaclesView(scale: scale)
                }

                // Bright Orange Beak
                beakView(scale: scale)

                // Blue Scholar Cap (儒巾) + Gold Band + Swaying Tassel
                scholarCapView(scale: scale)

                // Golden Bamboo Scroll (竹簡)
                if mood == .study || mood == .happy || mood == .celebrate {
                    bambooScrollView(scale: scale)
                }

                // Mood Accents (sparkles, tear, thought dots)
                moodAccents(scale: scale)
            }
            .scaleEffect(
                x: shouldAnimate && breathe ? 1.015 : 1.0,
                y: shouldAnimate && breathe ? 0.985 : 1.0,
                anchor: .bottom
            )
            .offset(y: shouldAnimate ? bounceY : 0)
        }
        .frame(width: size, height: size)
        .task(id: "\(mood.rawValue)-\(shouldAnimate)") {
            guard shouldAnimate else { return }
            startIdleLoops()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 2.2...4.0)))
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.1)) {
                    isBlinking = true
                }
                try? await Task.sleep(for: .milliseconds(130))
                withAnimation(.easeInOut(duration: 0.12)) {
                    isBlinking = false
                }
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Subparts

    private func feetView(scale: CGFloat) -> some View {
        HStack(spacing: 16 * scale) {
            Capsule()
                .fill(DuoColor.flameOrange)
                .frame(width: 18 * scale, height: 9 * scale)
                .overlay(
                    Capsule()
                        .fill(DuoColor.flameOrangeLip)
                        .frame(width: 18 * scale, height: 3 * scale),
                    alignment: .bottom
                )
            Capsule()
                .fill(DuoColor.flameOrange)
                .frame(width: 18 * scale, height: 9 * scale)
                .overlay(
                    Capsule()
                        .fill(DuoColor.flameOrangeLip)
                        .frame(width: 18 * scale, height: 3 * scale),
                    alignment: .bottom
                )
        }
    }

    private func bodySilhouette(scale: CGFloat) -> some View {
        ZStack {
            // Subtle darker lip rim beneath plump body
            RoundedRectangle(cornerRadius: 42 * scale, style: .continuous)
                .fill(DuoColor.featherGreenLip)
                .frame(width: 78 * scale, height: 82 * scale)
                .offset(y: 7 * scale)

            // Main plump emerald body
            RoundedRectangle(cornerRadius: 40 * scale, style: .continuous)
                .fill(DuoColor.featherGreen)
                .frame(width: 78 * scale, height: 80 * scale)
                .offset(y: 4 * scale)

            // Cheek tuft highlights
            Circle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 14 * scale, height: 10 * scale)
                .offset(x: -25 * scale, y: 8 * scale)
            Circle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 14 * scale, height: 10 * scale)
                .offset(x: 25 * scale, y: 8 * scale)
        }
    }

    private func bellyView(scale: CGFloat) -> some View {
        ZStack {
            Ellipse()
                .fill(DuoColor.owlBelly)
                .frame(width: 52 * scale, height: 42 * scale)
                .offset(y: 22 * scale)

            // Tiny cute feather chevrons
            VStack(spacing: 4 * scale) {
                HStack(spacing: 7 * scale) {
                    featherMark(scale: scale)
                    featherMark(scale: scale)
                }
                HStack(spacing: 7 * scale) {
                    featherMark(scale: scale)
                    featherMark(scale: scale)
                    featherMark(scale: scale)
                }
            }
            .offset(y: 24 * scale)
        }
    }

    private func featherMark(scale: CGFloat) -> some View {
        Path { p in
            p.move(to: CGPoint(x: 0, y: 0))
            p.addQuadCurve(
                to: CGPoint(x: 8 * scale, y: 0),
                control: CGPoint(x: 4 * scale, y: 4.5 * scale)
            )
        }
        .stroke(DuoColor.owlBellyMark, style: StrokeStyle(lineWidth: 2 * scale, lineCap: .round))
        .frame(width: 8 * scale, height: 5 * scale)
    }

    private func leftWing(scale: CGFloat) -> some View {
        let angle: Double = {
            switch mood {
            case .celebrate: return -48
            case .sad: return 14
            case .study: return -12
            default: return -6
            }
        }()

        return Ellipse()
            .fill(DuoColor.featherGreenLip)
            .frame(width: 24 * scale, height: 40 * scale)
            .rotationEffect(.degrees(angle + (mood == .celebrate ? -waveAngle * 0.45 : 0)), anchor: .top)
            .offset(x: -38 * scale, y: 8 * scale)
    }

    private func rightWing(scale: CGFloat) -> some View {
        let baseAngle: Double = {
            switch mood {
            case .wave: return -68
            case .celebrate: return 48
            case .thinking: return 36
            case .sad: return -14
            case .study: return 14
            default: return 6
            }
        }()
        let dynamicAngle: Double = {
            switch mood {
            case .wave: return waveAngle
            case .celebrate: return waveAngle * 0.45
            default: return 0
            }
        }()
        let offsetY: CGFloat = mood == .wave ? -2 * scale : (mood == .thinking ? 2 * scale : 8 * scale)

        return Ellipse()
            .fill(DuoColor.featherGreenLip)
            .frame(width: 24 * scale, height: 40 * scale)
            .rotationEffect(.degrees(baseAngle + dynamicAngle), anchor: .top)
            .offset(x: 38 * scale, y: offsetY)
    }

    private func eyesView(scale: CGFloat) -> some View {
        let pupilOffsetX: CGFloat = mood == .thinking ? 2.5 * scale : 0
        let pupilOffsetY: CGFloat = mood == .thinking ? -2.2 * scale : (mood == .sad ? 1.5 * scale : 0)

        return HStack(spacing: 4 * scale) {
            singleEye(scale: scale, pupilX: pupilOffsetX, pupilY: pupilOffsetY, isRight: false)
            singleEye(scale: scale, pupilX: pupilOffsetX, pupilY: pupilOffsetY, isRight: true)
        }
        .offset(y: -8 * scale)
    }

    private func singleEye(scale: CGFloat, pupilX: CGFloat, pupilY: CGFloat, isRight: Bool) -> some View {
        ZStack {
            // Soft outer eye mask
            Circle()
                .fill(DuoColor.owlBelly)
                .frame(width: 28 * scale, height: 28 * scale)

            if mood == .celebrate {
                // Joyful crescent eyes
                Path { p in
                    p.move(to: CGPoint(x: 4 * scale, y: 15 * scale))
                    p.addQuadCurve(
                        to: CGPoint(x: 20 * scale, y: 15 * scale),
                        control: CGPoint(x: 12 * scale, y: 4 * scale)
                    )
                }
                .stroke(DuoColor.owlInk, style: StrokeStyle(lineWidth: 3.4 * scale, lineCap: .round))
                .frame(width: 24 * scale, height: 20 * scale)
            } else if isBlinking {
                Capsule()
                    .fill(DuoColor.owlInk)
                    .frame(width: 16 * scale, height: 3.2 * scale)
            } else {
                // White sclera + dark pupil + double catchlight
                Circle()
                    .fill(Color.white)
                    .frame(width: 22 * scale, height: 22 * scale)

                Circle()
                    .fill(DuoColor.owlInk)
                    .frame(width: 12.5 * scale, height: 12.5 * scale)
                    .offset(x: pupilX, y: pupilY)

                // Large catchlight
                Circle()
                    .fill(Color.white)
                    .frame(width: 4.5 * scale, height: 4.5 * scale)
                    .offset(x: pupilX - 2.6 * scale, y: pupilY - 3 * scale)

                // Tiny secondary catchlight
                Circle()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: 2.2 * scale, height: 2.2 * scale)
                    .offset(x: pupilX + 3.2 * scale, y: pupilY + 2.6 * scale)
            }

            // Sad eyebrows
            if mood == .sad {
                Capsule()
                    .fill(DuoColor.featherGreenLip)
                    .frame(width: 18 * scale, height: 3.5 * scale)
                    .rotationEffect(.degrees(isRight ? 20 : -20))
                    .offset(y: -12 * scale)
            }
        }
    }

    private func spectaclesView(scale: CGFloat) -> some View {
        HStack(spacing: 4 * scale) {
            Circle()
                .stroke(DuoColor.sunGoldLip, lineWidth: 2.4 * scale)
                .frame(width: 25 * scale, height: 25 * scale)
            Circle()
                .stroke(DuoColor.sunGoldLip, lineWidth: 2.4 * scale)
                .frame(width: 25 * scale, height: 25 * scale)
        }
        .overlay(
            Rectangle()
                .fill(DuoColor.sunGoldLip)
                .frame(width: 6 * scale, height: 2.4 * scale)
        )
        .offset(y: -8 * scale)
    }

    private func beakView(scale: CGFloat) -> some View {
        ZStack {
            if mood == .celebrate {
                // Happy open beak
                TriangleShape()
                    .fill(DuoColor.flameOrangeLip)
                    .frame(width: 14 * scale, height: 12 * scale)
                    .rotationEffect(.degrees(180))
            } else {
                TriangleShape()
                    .fill(DuoColor.sunGold)
                    .frame(width: 14 * scale, height: 11 * scale)
                    .rotationEffect(.degrees(180))
                    .overlay(
                        TriangleShape()
                            .fill(DuoColor.flameOrange)
                            .frame(width: 10 * scale, height: 5 * scale)
                            .rotationEffect(.degrees(180))
                            .offset(y: 2 * scale)
                    )
            }
        }
        .offset(y: mood == .sad ? 6 * scale : 4 * scale)
    }

    private func scholarCapView(scale: CGFloat) -> some View {
        ZStack {
            // Back folded crown of 儒巾 (blue scholar cap)
            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .fill(DuoColor.owlCapDark)
                .frame(width: 58 * scale, height: 22 * scale)
                .offset(y: -40 * scale)

            // Main curved cloth cap body
            Path { p in
                p.move(to: CGPoint(x: 10 * scale, y: 26 * scale))
                p.addQuadCurve(
                    to: CGPoint(x: 68 * scale, y: 26 * scale),
                    control: CGPoint(x: 39 * scale, y: -2 * scale)
                )
                p.closeSubpath()
            }
            .fill(DuoColor.owlCap)
            .frame(width: 78 * scale, height: 28 * scale)
            .offset(y: -36 * scale)

            // Gold Scholar Trim Band
            Capsule()
                .fill(DuoColor.sunGold)
                .frame(width: 64 * scale, height: 8 * scale)
                .overlay(
                    Capsule()
                        .fill(DuoColor.sunGoldLip)
                        .frame(width: 64 * scale, height: 2.5 * scale),
                    alignment: .bottom
                )
                .offset(y: -27 * scale)

            // Top button knot
            Circle()
                .fill(DuoColor.sunGold)
                .frame(width: 10 * scale, height: 10 * scale)
                .offset(y: -49 * scale)

            // Swaying Tassel
            VStack(spacing: 0) {
                Rectangle()
                    .fill(DuoColor.sunGoldLip)
                    .frame(width: 2.2 * scale, height: 16 * scale)
                Circle()
                    .fill(DuoColor.sunGold)
                    .frame(width: 6 * scale, height: 6 * scale)
            }
            .rotationEffect(.degrees(tasselSwing - 10), anchor: .top)
            .offset(x: 30 * scale, y: -24 * scale)
        }
        .rotationEffect(.degrees(mood == .thinking ? -5 : (mood == .celebrate ? 3 : 0)))
    }

    private func bambooScrollView(scale: CGFloat) -> some View {
        let scrollOffsetX: CGFloat = mood == .study ? 0 : -26 * scale
        let scrollOffsetY: CGFloat = mood == .study ? 24 * scale : 24 * scale
        let scrollWidth: CGFloat = mood == .study ? 46 * scale : 18 * scale
        let scrollHeight: CGFloat = mood == .study ? 28 * scale : 32 * scale
        let rotation: Double = mood == .study ? 0 : -22

        return HStack(spacing: 0) {
            // Left bamboo dowel
            Capsule()
                .fill(DuoColor.owlScrollWood)
                .frame(width: 6 * scale, height: scrollHeight + 4 * scale)
                .overlay(Capsule().stroke(DuoColor.flameOrangeLip, lineWidth: 1 * scale))

            // Paper / Bamboo slats
            if mood == .study {
                ZStack {
                    Rectangle()
                        .fill(DuoColor.owlScrollPaper)
                        .frame(width: scrollWidth - 12 * scale, height: scrollHeight)
                    HStack(spacing: 5 * scale) {
                        ForEach(0..<4, id: \.self) { _ in
                            VStack(spacing: 2 * scale) {
                                Rectangle().fill(DuoColor.owlInk.opacity(0.65)).frame(width: 1.8 * scale, height: 5 * scale)
                                Rectangle().fill(DuoColor.owlInk.opacity(0.55)).frame(width: 1.8 * scale, height: 6 * scale)
                                Rectangle().fill(DuoColor.owlInk.opacity(0.65)).frame(width: 1.8 * scale, height: 4 * scale)
                            }
                        }
                    }
                }
                // Right bamboo dowel
                Capsule()
                    .fill(DuoColor.owlScrollWood)
                    .frame(width: 6 * scale, height: scrollHeight + 4 * scale)
                    .overlay(Capsule().stroke(DuoColor.flameOrangeLip, lineWidth: 1 * scale))
            } else {
                // Rolled golden bamboo scroll tucked at side
                RoundedRectangle(cornerRadius: 3 * scale)
                    .fill(DuoColor.owlScrollPaper)
                    .frame(width: 10 * scale, height: scrollHeight - 6 * scale)
                    .overlay(
                        Rectangle()
                            .fill(DuoColor.coralRed)
                            .frame(width: 10 * scale, height: 3.5 * scale)
                    )
            }
        }
        .rotationEffect(.degrees(rotation))
        .offset(x: scrollOffsetX, y: scrollOffsetY)
    }

    @ViewBuilder
    private func moodAccents(scale: CGFloat) -> some View {
        switch mood {
        case .celebrate:
            // Golden sparkles
            Image(systemName: "sparkle")
                .font(.system(size: 16 * scale, weight: .bold))
                .foregroundStyle(DuoColor.sunGold)
                .offset(x: -46 * scale, y: -34 * scale)
            Image(systemName: "sparkle")
                .font(.system(size: 13 * scale, weight: .bold))
                .foregroundStyle(DuoColor.skyBlue)
                .offset(x: 46 * scale, y: -38 * scale)
        case .thinking:
            // Thought bubble dots
            Circle()
                .fill(DuoColor.skyBlue)
                .frame(width: 5 * scale, height: 5 * scale)
                .offset(x: 42 * scale, y: -22 * scale)
            Circle()
                .fill(DuoColor.skyBlue.opacity(0.8))
                .frame(width: 8 * scale, height: 8 * scale)
                .offset(x: 48 * scale, y: -32 * scale)
            Circle()
                .fill(DuoColor.skyBlue.opacity(0.6))
                .frame(width: 11 * scale, height: 11 * scale)
                .offset(x: 44 * scale, y: -44 * scale)
        case .sad:
            // Small blue teardrop
            Capsule()
                .fill(DuoColor.skyBlue)
                .frame(width: 6 * scale, height: 10 * scale)
                .offset(x: 18 * scale, y: 2 * scale)
        default:
            EmptyView()
        }
    }

    private func startIdleLoops() {
        withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
            breathe = true
        }
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
            tasselSwing = 16
        }
        switch mood {
        case .wave:
            withAnimation(.easeInOut(duration: 0.42).repeatForever(autoreverses: true)) {
                waveAngle = 28
            }
        case .celebrate:
            withAnimation(.easeInOut(duration: 0.35).repeatForever(autoreverses: true)) {
                waveAngle = 24
                bounceY = -6 * (size / 120.0)
            }
        case .happy:
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                bounceY = -2.5 * (size / 120.0)
            }
        default:
            bounceY = 0
        }
    }
}

private struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - MascotSpeechBubble

struct MascotSpeechBubble: View {
    let text: String
    var mood: MascotMood
    var mascotSize: CGFloat
    var accentColor: Color

    init(
        _ text: String,
        mood: MascotMood = .happy,
        mascotSize: CGFloat = 68,
        accentColor: Color = DuoColor.cardBorder
    ) {
        self.text = text
        self.mood = mood
        self.mascotSize = mascotSize
        self.accentColor = accentColor
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            MascotView(mood: mood, size: mascotSize)

            Text(text)
                .font(DuoFont.callout)
                .foregroundStyle(DuoColor.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(DuoColor.cardSurface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(accentColor, lineWidth: 2)
                            )

                        // Speech bubble tail pointing left toward Scholar Owl
                        BubbleTailShape()
                            .fill(DuoColor.cardSurface)
                            .frame(width: 10, height: 14)
                            .overlay(
                                BubbleTailBorderShape()
                                    .stroke(accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                            )
                            .offset(x: -8)
                    }
                )
        }
    }
}

private struct BubbleTailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct BubbleTailBorderShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}
