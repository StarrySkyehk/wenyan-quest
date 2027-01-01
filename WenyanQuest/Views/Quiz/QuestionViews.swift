import SwiftUI

// MARK: - Shared Types & Flow Layout

struct MatchTileItem: Identifiable, Hashable {
    let id: String
    let pairIndex: Int
    let text: String
    let subtitle: String?

    init(id: String, pairIndex: Int, text: String, subtitle: String? = nil) {
        self.id = id
        self.pairIndex = pairIndex
        self.text = text
        self.subtitle = subtitle
    }
}

/// Wrapping flow layout for word bank chips and inline answer trays.
struct ChipFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxUsedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                currentX = 0
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            maxUsedWidth = max(maxUsedWidth, currentX + size.width)
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + horizontalSpacing
        }

        let totalWidth = proposal.width ?? maxUsedWidth
        return CGSize(width: totalWidth, height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            currentX += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Shared Question Header Helpers

struct QuestionHeaderView: View {
    let skillTag: String
    let prompt: String
    let sourceText: String?
    let accentColor: Color
    let mode: ScriptMode

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                DuoBadgeTag(
                    skillTag.localizedScript(mode),
                    color: accentColor,
                    backgroundColor: accentColor.opacity(0.14),
                    systemImage: "sparkles"
                )
                Spacer()
            }

            Text(prompt.localizedScript(mode))
                .font(DuoFont.sectionTitle)
                .foregroundStyle(DuoColor.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)

            if let sourceText, !sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                DuoCard(
                    backgroundColor: DuoColor.cardSurface,
                    borderColor: accentColor.opacity(0.38),
                    lipColor: DuoColor.cardLip,
                    padding: 14
                ) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 8) {
                            Image(systemName: "scroll.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(accentColor)
                            Text("原文句子".localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)
                            Spacer()
                            SpeechButton(
                                text: sourceText,
                                label: "朗讀".localizedScript(mode),
                                tint: accentColor
                            )
                        }

                        Text(sourceText.localizedScript(mode))
                            .font(DuoFont.classical(size: 21, weight: .semibold))
                            .foregroundStyle(DuoColor.inkPrimary)
                            .lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

// MARK: - Shake Geometry Effect

struct DuoShakeEffect: GeometryEffect {
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = sin(shakes * .pi * 2) * 7
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}

// MARK: - 1. Multiple Choice Question View

struct MultipleChoiceQuestionView: View {
    let question: QuizQuestion
    @Binding var selectedIndex: Int?
    let isLocked: Bool
    let isCorrect: Bool?
    let accentColor: Color
    let mode: ScriptMode

    private let optionLetters = ["A", "B", "C", "D", "E", "F"]

    var body: some View {
        let options = question.options ?? []
        let correctIdx = question.correctIndex ?? -1

        VStack(alignment: .leading, spacing: 18) {
            QuestionHeaderView(
                skillTag: question.skillTag,
                prompt: question.prompt,
                sourceText: question.sourceText,
                accentColor: accentColor,
                mode: mode
            )

            VStack(spacing: 12) {
                ForEach(Array(options.enumerated()), id: \.offset) { index, optionText in
                    optionTile(
                        index: index,
                        letter: index < optionLetters.count ? optionLetters[index] : "\(index + 1)",
                        text: optionText,
                        correctIdx: correctIdx
                    )
                }
            }
        }
    }

    private func optionTile(index: Int, letter: String, text: String, correctIdx: Int) -> some View {
        let isSelected = selectedIndex == index
        let isCorrectOption = index == correctIdx

        let visual: (bg: Color, border: Color, lip: Color, badgeBg: Color, badgeText: Color, text: Color, icon: String?) = {
            if isLocked {
                if isCorrectOption {
                    return (
                        DuoColor.featherGreenSoft,
                        DuoColor.featherGreen,
                        DuoColor.featherGreenLip,
                        DuoColor.featherGreen,
                        .white,
                        DuoColor.featherGreenText,
                        "checkmark.circle.fill"
                    )
                }
                if isSelected && !isCorrectOption {
                    return (
                        DuoColor.coralRedSoft,
                        DuoColor.coralRed,
                        DuoColor.coralRedLip,
                        DuoColor.coralRed,
                        .white,
                        DuoColor.coralRedText,
                        "xmark.circle.fill"
                    )
                }
                return (
                    DuoColor.cardSurface.opacity(0.65),
                    DuoColor.cardBorder.opacity(0.7),
                    DuoColor.cardLip.opacity(0.55),
                    DuoColor.subtleSurface,
                    DuoColor.inkTertiary,
                    DuoColor.inkTertiary,
                    nil
                )
            } else if isSelected {
                return (
                    DuoColor.skyBlueSoft,
                    DuoColor.skyBlue,
                    DuoColor.skyBlueLip,
                    DuoColor.skyBlue,
                    .white,
                    DuoColor.skyBlueText,
                    nil
                )
            } else {
                return (
                    DuoColor.cardSurface,
                    DuoColor.cardBorder,
                    DuoColor.cardLip,
                    DuoColor.subtleSurface,
                    DuoColor.inkSecondary,
                    DuoColor.inkPrimary,
                    nil
                )
            }
        }()

        return Button {
            guard !isLocked else { return }
            withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
                selectedIndex = index
            }
        } label: {
            HStack(spacing: 12) {
                Text(letter)
                    .font(DuoFont.captionBold)
                    .foregroundStyle(visual.badgeText)
                    .frame(width: 30, height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(visual.badgeBg)
                    )

                Text(text.localizedScript(mode))
                    .font(DuoFont.bodyBold)
                    .foregroundStyle(visual.text)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 4)

                if let icon = visual.icon {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(visual.border)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
        }
        .buttonStyle(
            DuoTactileButtonStyle(
                fillColor: visual.bg,
                lipColor: visual.lip,
                textColor: visual.text,
                borderColor: visual.border,
                borderWidth: DuoLayout.cardBorderWidth,
                lipHeight: 4,
                cornerRadius: 16,
                fullWidth: true,
                horizontalPadding: 0,
                verticalPadding: 0,
                playsHaptic: !isLocked
            )
        )
        .allowsHitTesting(!isLocked)
    }
}

// MARK: - 2. Word Order Question View

struct WordOrderQuestionView: View {
    let question: QuizQuestion
    let bankTokens: [String]
    @Binding var chosenIndices: [Int]
    let isLocked: Bool
    let isCorrect: Bool?
    let accentColor: Color
    let mode: ScriptMode

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            QuestionHeaderView(
                skillTag: question.skillTag,
                prompt: question.prompt,
                sourceText: question.sourceText,
                accentColor: accentColor,
                mode: mode
            )

            // Answer assembly tray
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("點選詞塊拼出完整句子".localizedScript(mode))
                        .font(DuoFont.captionBold)
                        .foregroundStyle(DuoColor.inkSecondary)
                    Spacer()
                    if !chosenIndices.isEmpty && !isLocked {
                        Button {
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
                                chosenIndices.removeAll()
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.uturn.backward")
                                Text("清空".localizedScript(mode))
                            }
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.skyBlueText)
                        }
                        .buttonStyle(.plain)
                    }
                }

                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(trayBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(
                                    trayBorderColor,
                                    style: StrokeStyle(lineWidth: 2, dash: chosenIndices.isEmpty ? [7, 5] : [])
                                )
                        )

                    if chosenIndices.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "hand.tap.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("從下方點選詞語放入這裏…".localizedScript(mode))
                                .font(DuoFont.callout)
                        }
                        .foregroundStyle(DuoColor.inkTertiary)
                        .frame(maxWidth: .infinity, minHeight: 88, alignment: .center)
                    } else {
                        ChipFlowLayout(horizontalSpacing: 8, verticalSpacing: 10) {
                            ForEach(Array(chosenIndices.enumerated()), id: \.offset) { pos, bankIdx in
                                if bankIdx >= 0 && bankIdx < bankTokens.count {
                                    let token = bankTokens[bankIdx]
                                    wordChip(
                                        text: token,
                                        state: trayChipState
                                    ) {
                                        guard !isLocked else { return }
                                        FeedbackService.shared.playTap()
                                        withAnimation(.spring(response: 0.22, dampingFraction: 0.75)) {
                                            _ = chosenIndices.remove(at: pos)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
                    }
                }
            }

            // Word bank pool
            VStack(alignment: .leading, spacing: 8) {
                Text("詞語庫".localizedScript(mode))
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.inkSecondary)

                ChipFlowLayout(horizontalSpacing: 8, verticalSpacing: 10) {
                    ForEach(Array(bankTokens.enumerated()), id: \.offset) { index, token in
                        let isUsed = chosenIndices.contains(index)
                        wordChip(
                            text: token,
                            state: isUsed ? .placeholder : .available
                        ) {
                            guard !isLocked && !isUsed else { return }
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.75)) {
                                chosenIndices.append(index)
                            }
                        }
                        .disabled(isLocked || isUsed)
                    }
                }
            }

            if isLocked && isCorrect == false, let correctSeq = question.correctSequence, !correctSeq.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(DuoColor.sunGoldLip)
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("參考語譯".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.sunGoldText)
                        Text(correctSeq.joined().localizedScript(mode))
                            .font(DuoFont.bodyBold)
                            .foregroundStyle(DuoColor.inkPrimary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(DuoColor.sunGoldSoft)
                )
            }
        }
    }

    private var trayBackground: Color {
        if isLocked {
            return isCorrect == true ? DuoColor.featherGreenSoft : DuoColor.coralRedSoft
        }
        return DuoColor.subtleSurface.opacity(0.75)
    }

    private var trayBorderColor: Color {
        if isLocked {
            return isCorrect == true ? DuoColor.featherGreen : DuoColor.coralRed
        }
        return chosenIndices.isEmpty ? DuoColor.cardBorder : DuoColor.skyBlue.opacity(0.6)
    }

    private var trayChipState: ChipVisualState {
        if isLocked {
            return isCorrect == true ? .correct : .wrong
        }
        return .selected
    }

    private enum ChipVisualState {
        case available
        case selected
        case placeholder
        case correct
        case wrong
    }

    @ViewBuilder
    private func wordChip(text: String, state: ChipVisualState, action: @escaping () -> Void) -> some View {
        let localized = text.localizedScript(mode)

        switch state {
        case .placeholder:
            Text(localized)
                .font(DuoFont.bodyBold)
                .foregroundStyle(.clear)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DuoColor.progressTrack.opacity(0.7))
                )
                .padding(.bottom, 3)

        case .available:
            Button(action: action) {
                Text(localized)
                    .font(DuoFont.bodyBold)
                    .foregroundStyle(DuoColor.inkPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.cardSurface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(DuoColor.cardBorder, lineWidth: 2)
                            )
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.cardLip)
                            .offset(y: 3)
                    )
                    .padding(.bottom, 3)
            }
            .buttonStyle(.plain)

        case .selected:
            Button(action: action) {
                Text(localized)
                    .font(DuoFont.bodyBold)
                    .foregroundStyle(DuoColor.skyBlueText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.skyBlueSoft)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(DuoColor.skyBlue, lineWidth: 2)
                            )
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.skyBlueLip)
                            .offset(y: 3)
                    )
                    .padding(.bottom, 3)
            }
            .buttonStyle(.plain)

        case .correct:
            Text(localized)
                .font(DuoFont.bodyBold)
                .foregroundStyle(DuoColor.featherGreenText)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DuoColor.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(DuoColor.featherGreen, lineWidth: 2)
                        )
                )
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DuoColor.featherGreenLip)
                        .offset(y: 3)
                )
                .padding(.bottom, 3)

        case .wrong:
            Text(localized)
                .font(DuoFont.bodyBold)
                .foregroundStyle(DuoColor.coralRedText)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DuoColor.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(DuoColor.coralRed, lineWidth: 2)
                        )
                )
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DuoColor.coralRedLip)
                        .offset(y: 3)
                )
                .padding(.bottom, 3)
        }
    }
}

// MARK: - 3. Match Pairs Question View

struct MatchPairsQuestionView: View {
    let question: QuizQuestion
    let leftItems: [MatchTileItem]
    let rightItems: [MatchTileItem]
    let matchedPairIndices: Set<Int>
    let selectedLeftId: String?
    let selectedRightId: String?
    let matchFlashIds: Set<String>
    let errorFlashIds: Set<String>
    let shakeTrigger: CGFloat
    let accentColor: Color
    let mode: ScriptMode
    let onTapLeft: (MatchTileItem) -> Void
    let onTapRight: (MatchTileItem) -> Void

    var body: some View {
        let totalPairs = leftItems.count

        VStack(alignment: .leading, spacing: 16) {
            QuestionHeaderView(
                skillTag: question.skillTag,
                prompt: question.prompt,
                sourceText: question.sourceText,
                accentColor: accentColor,
                mode: mode
            )

            HStack(spacing: 8) {
                Image(systemName: "link")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accentColor)
                Text("點選左右兩欄配對".localizedScript(mode))
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.inkSecondary)
                Spacer()
                Text("\(matchedPairIndices.count) / \(totalPairs)")
                    .font(DuoFont.captionBold)
                    .foregroundStyle(matchedPairIndices.count == totalPairs && totalPairs > 0 ? DuoColor.featherGreenText : DuoColor.inkSecondary)
                    .contentTransition(.numericText())
            }

            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 10) {
                    Text("文言".localizedScript(mode))
                        .font(DuoFont.badge)
                        .foregroundStyle(DuoColor.inkTertiary)
                        .frame(maxWidth: .infinity, alignment: .center)

                    ForEach(leftItems) { item in
                        MatchPairTileButton(
                            item: item,
                            isMatched: matchedPairIndices.contains(item.pairIndex),
                            isSelected: selectedLeftId == item.id,
                            isMatchFlashing: matchFlashIds.contains(item.id),
                            isErrorFlashing: errorFlashIds.contains(item.id),
                            shakeTrigger: errorFlashIds.contains(item.id) ? shakeTrigger : 0,
                            useClassicalFont: true,
                            mode: mode
                        ) {
                            onTapLeft(item)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 10) {
                    Text("解釋".localizedScript(mode))
                        .font(DuoFont.badge)
                        .foregroundStyle(DuoColor.inkTertiary)
                        .frame(maxWidth: .infinity, alignment: .center)

                    ForEach(rightItems) { item in
                        MatchPairTileButton(
                            item: item,
                            isMatched: matchedPairIndices.contains(item.pairIndex),
                            isSelected: selectedRightId == item.id,
                            isMatchFlashing: matchFlashIds.contains(item.id),
                            isErrorFlashing: errorFlashIds.contains(item.id),
                            shakeTrigger: errorFlashIds.contains(item.id) ? shakeTrigger : 0,
                            useClassicalFont: false,
                            mode: mode
                        ) {
                            onTapRight(item)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct MatchPairTileButton: View {
    let item: MatchTileItem
    let isMatched: Bool
    let isSelected: Bool
    let isMatchFlashing: Bool
    let isErrorFlashing: Bool
    let shakeTrigger: CGFloat
    var useClassicalFont: Bool = false
    let mode: ScriptMode
    let action: () -> Void

    var body: some View {
        let visual: (bg: Color, border: Color, lip: Color, text: Color) = {
            if isMatchFlashing {
                return (DuoColor.featherGreenSoft, DuoColor.featherGreen, DuoColor.featherGreenLip, DuoColor.featherGreenText)
            } else if isErrorFlashing {
                return (DuoColor.coralRedSoft, DuoColor.coralRed, DuoColor.coralRedLip, DuoColor.coralRedText)
            } else if isMatched {
                return (DuoColor.subtleSurface.opacity(0.55), DuoColor.cardBorder.opacity(0.5), DuoColor.cardLip.opacity(0.35), DuoColor.inkTertiary)
            } else if isSelected {
                return (DuoColor.skyBlueSoft, DuoColor.skyBlue, DuoColor.skyBlueLip, DuoColor.skyBlueText)
            } else {
                return (DuoColor.cardSurface, DuoColor.cardBorder, DuoColor.cardLip, DuoColor.inkPrimary)
            }
        }()

        Button(action: action) {
            VStack(spacing: 3) {
                HStack(spacing: 5) {
                    if isMatched && !isMatchFlashing {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(DuoColor.featherGreen.opacity(0.65))
                    }
                    Text(item.text.localizedScript(mode))
                        .font(useClassicalFont ? DuoFont.classical(size: 18, weight: .semibold) : DuoFont.callout)
                        .foregroundStyle(visual.text)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.75)
                }

                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle.localizedScript(mode))
                        .font(DuoFont.badge)
                        .foregroundStyle(isMatched ? DuoColor.inkTertiary.opacity(0.7) : DuoColor.inkSecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 58)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(visual.bg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .strokeBorder(visual.border, lineWidth: isSelected || isMatchFlashing || isErrorFlashing ? 2.5 : 2)
                    )
            )
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(visual.lip)
                    .offset(y: isMatched && !isMatchFlashing ? 1.5 : 3.5)
            )
            .padding(.bottom, 3.5)
            .scaleEffect(isMatchFlashing ? 1.04 : (isSelected ? 1.02 : 1.0))
            .opacity(isMatched && !isMatchFlashing ? 0.58 : 1.0)
            .modifier(DuoShakeEffect(shakes: shakeTrigger))
        }
        .buttonStyle(.plain)
        .disabled(isMatched && !isMatchFlashing)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isSelected)
        .animation(.spring(response: 0.24, dampingFraction: 0.68), value: isMatchFlashing)
        .animation(.easeInOut(duration: 0.22), value: isMatched)
    }
}

// MARK: - 4. Cloze Fill Question View

enum ClozeSegment: Identifiable {
    case text(id: String, value: String)
    case blank(id: String, index: Int, expected: String)

    var id: String {
        switch self {
        case .text(let id, _): return id
        case .blank(let id, _, _): return id
        }
    }
}

func splitClozeSentence(_ sentence: String, blanks: [String]) -> [ClozeSegment] {
    var segments: [ClozeSegment] = []
    var cursor = sentence.startIndex
    var segCount = 0

    for (blankIdx, blank) in blanks.enumerated() {
        guard !blank.isEmpty else { continue }
        let searchRange = cursor..<sentence.endIndex
        if let found = sentence.range(of: blank, range: searchRange) {
            if found.lowerBound > cursor {
                let prefix = String(sentence[cursor..<found.lowerBound])
                segments.append(.text(id: "t_\(segCount)", value: prefix))
                segCount += 1
            }
            segments.append(.blank(id: "b_\(blankIdx)", index: blankIdx, expected: blank))
            cursor = found.upperBound
        } else {
            // Fallback: append blank marker later if substring not found in order.
            continue
        }
    }

    if cursor < sentence.endIndex {
        segments.append(.text(id: "t_\(segCount)", value: String(sentence[cursor..<sentence.endIndex])))
    }

    // If none of the blanks matched sequentially, append raw sentence + blank slots cleanly.
    let matchedCount = segments.filter {
        if case .blank = $0 { return true }
        return false
    }.count

    if matchedCount < blanks.count {
        var existingBlanks = Set<Int>()
        for seg in segments {
            if case .blank(_, let idx, _) = seg { existingBlanks.insert(idx) }
        }
        if matchedCount == 0 {
            segments = [.text(id: "t_raw", value: sentence)]
        }
        for (idx, blank) in blanks.enumerated() where !existingBlanks.contains(idx) {
            segments.append(.blank(id: "b_fallback_\(idx)", index: idx, expected: blank))
        }
    }

    return segments
}

struct ClozeFillQuestionView: View {
    let question: QuizQuestion
    let options: [String]
    @Binding var filledOptionIndices: [Int?]
    let isLocked: Bool
    let isCorrect: Bool?
    let accentColor: Color
    let mode: ScriptMode

    var body: some View {
        let sentence = question.sentence ?? question.sourceText ?? ""
        let blanks = question.blanks ?? []
        let segments = splitClozeSentence(sentence, blanks: blanks)

        VStack(alignment: .leading, spacing: 18) {
            QuestionHeaderView(
                skillTag: question.skillTag,
                prompt: question.prompt,
                sourceText: nil,
                accentColor: accentColor,
                mode: mode
            )

            // Sentence card with inline fillable blank pills + SpeechButton
            DuoCard(
                backgroundColor: DuoColor.cardSurface,
                borderColor: cardBorderColor,
                lipColor: DuoColor.cardLip,
                padding: 16
            ) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "text.badge.plus")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(accentColor)
                            Text("點選詞語填入空格（點擊已填空格可清除）".localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)
                        }
                        Spacer(minLength: 6)
                        if !sentence.isEmpty {
                            SpeechButton(
                                text: sentence,
                                label: "朗讀全句".localizedScript(mode),
                                tint: accentColor
                            )
                        }
                    }

                    ChipFlowLayout(horizontalSpacing: 4, verticalSpacing: 10) {
                        ForEach(segments) { segment in
                            switch segment {
                            case .text(_, let value):
                                let localizedText = value.localizedScript(mode)
                                ForEach(Array(localizedText.enumerated()), id: \.offset) { _, ch in
                                    Text(String(ch))
                                        .font(DuoFont.classical(size: 21, weight: .semibold))
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .frame(minHeight: 34)
                                }
                            case .blank(_, let index, let expected):
                                blankPill(index: index, expected: expected)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            // Options bank
            VStack(alignment: .leading, spacing: 8) {
                Text("選項字詞".localizedScript(mode))
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.inkSecondary)

                ChipFlowLayout(horizontalSpacing: 10, verticalSpacing: 10) {
                    ForEach(Array(options.enumerated()), id: \.offset) { optIdx, word in
                        let isUsed = filledOptionIndices.contains(optIdx)
                        Button {
                            guard !isLocked && !isUsed else { return }
                            guard let nextEmpty = filledOptionIndices.firstIndex(where: { $0 == nil }) else { return }
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
                                filledOptionIndices[nextEmpty] = optIdx
                            }
                        } label: {
                            Text(word.localizedScript(mode))
                                .font(DuoFont.classical(size: 19, weight: .bold))
                                .foregroundStyle(isUsed ? .clear : DuoColor.inkPrimary)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(isUsed ? DuoColor.progressTrack.opacity(0.65) : DuoColor.cardSurface)
                                        .overlay {
                                            if !isUsed {
                                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                    .strokeBorder(DuoColor.cardBorder, lineWidth: 2)
                                            }
                                        }
                                )
                                .background {
                                    if !isUsed {
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(DuoColor.cardLip)
                                            .offset(y: 3)
                                    }
                                }
                                .padding(.bottom, 3)
                        }
                        .buttonStyle(.plain)
                        .disabled(isLocked || isUsed)
                    }
                }
            }

            if isLocked && isCorrect == false && !blanks.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(DuoColor.featherGreen)
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("正確填寫".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.featherGreenText)
                        Text(blanks.map { $0.localizedScript(mode) }.joined(separator: " / "))
                            .font(DuoFont.classical(size: 18, weight: .bold))
                            .foregroundStyle(DuoColor.inkPrimary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(DuoColor.featherGreenSoft)
                )
            }
        }
    }

    private var cardBorderColor: Color {
        if isLocked {
            return isCorrect == true ? DuoColor.featherGreen : DuoColor.coralRed
        }
        return accentColor.opacity(0.4)
    }

    private func blankPill(index: Int, expected: String) -> some View {
        let optIdx = index < filledOptionIndices.count ? filledOptionIndices[index] : nil
        let filledWord: String? = optIdx.flatMap { i in
            i >= 0 && i < options.count ? options[i] : nil
        }

        let isSlotCorrect: Bool = {
            guard isLocked, let filledWord else { return false }
            return filledWord == expected
        }()

        let bg: Color = {
            if isLocked {
                return isSlotCorrect ? DuoColor.featherGreenSoft : DuoColor.coralRedSoft
            }
            return filledWord != nil ? DuoColor.skyBlueSoft : DuoColor.subtleSurface
        }()

        let border: Color = {
            if isLocked {
                return isSlotCorrect ? DuoColor.featherGreen : DuoColor.coralRed
            }
            return filledWord != nil ? DuoColor.skyBlue : accentColor.opacity(0.55)
        }()

        let textColor: Color = {
            if isLocked {
                return isSlotCorrect ? DuoColor.featherGreenText : DuoColor.coralRedText
            }
            return filledWord != nil ? DuoColor.skyBlueText : DuoColor.inkTertiary
        }()

        let minWidth = max(54, CGFloat(max(expected.count, 1)) * 28 + 18)

        return Button {
            guard !isLocked, index < filledOptionIndices.count, filledOptionIndices[index] != nil else { return }
            FeedbackService.shared.playTap()
            withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
                filledOptionIndices[index] = nil
            }
        } label: {
            Text((filledWord ?? "？").localizedScript(mode))
                .font(DuoFont.classical(size: 19, weight: .bold))
                .foregroundStyle(textColor)
                .padding(.horizontal, 10)
                .frame(minWidth: minWidth, minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(bg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(
                                    border,
                                    style: StrokeStyle(lineWidth: 2, dash: filledWord == nil ? [5, 3] : [])
                                )
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(isLocked || filledWord == nil)
    }
}
