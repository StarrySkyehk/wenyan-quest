import SwiftUI

private enum ClozeLevel: Int, CaseIterable, Identifiable {
    case select = 1
    case hint = 2
    case recall = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .select: return "選詞填空"
        case .hint: return "首字提示"
        case .recall: return "無提示默背"
        }
    }

    var shortLabel: String {
        switch self {
        case .select: return "Lv.1"
        case .hint: return "Lv.2"
        case .recall: return "Lv.3"
        }
    }

    var color: Color {
        switch self {
        case .select: return DuoColor.featherGreen
        case .hint: return DuoColor.skyBlue
        case .recall: return DuoColor.royalPurple
        }
    }

    var lipColor: Color {
        switch self {
        case .select: return DuoColor.featherGreenLip
        case .hint: return DuoColor.skyBlueLip
        case .recall: return DuoColor.royalPurpleLip
        }
    }
}

private struct ClozePracticeSegment: Identifiable {
    let id: Int
    let text: String
    let blankIndex: Int?
}

private struct ClozeBankOption: Identifiable {
    let id: String
    let word: String
}

struct ClozePracticeView: View {
    let text: PrescribedText

    @Environment(\.dismiss) private var dismiss
    private let progress = ProgressStore.shared

    @State private var currentIndex: Int = 0
    @State private var selectedLevel: ClozeLevel = .select

    // Level 1 state (word bank)
    @State private var selectedWords: [Int: String] = [:]
    @State private var selectedBankIds: [Int: String] = [:]
    @State private var bankOptions: [ClozeBankOption] = []

    // Level 2 state (typed input with hint/first-char clue)
    @State private var typedAnswers: [Int: String] = [:]
    @State private var showExtraClue: Bool = false

    // Level 3 state (tap to reveal & self-grade)
    @State private var revealedBlanks: Set<Int> = []
    @State private var showRecallHint: Bool = false

    // Check / Feedback state
    @State private var checkedResult: Bool? = nil
    @State private var sessionMasteredIds: Set<String> = []
    @State private var isCompleted: Bool = false
    @State private var showConfetti: Bool = false

    private var quotes: [ClozeQuote] { text.clozeQuotes }

    private var currentQuote: ClozeQuote? {
        guard quotes.indices.contains(currentIndex) else { return nil }
        return quotes[currentIndex]
    }

    var body: some View {
        let mode = progress.scriptMode

        ZStack {
            DuoColor.canvasBackground.ignoresSafeArea()

            if quotes.isEmpty {
                DuoEmptyState(
                    title: "暫無名句練習".localizedScript(mode),
                    message: "本篇暫時未收錄挖空名句，返回繼續閱讀原文啦！".localizedScript(mode),
                    mood: .thinking,
                    actionTitle: "返回".localizedScript(mode)
                ) {
                    dismiss()
                }
            } else if isCompleted {
                celebrationView(mode: mode)
            } else if let quote = currentQuote {
                practiceView(quote: quote, mode: mode)
            }

            if showConfetti {
                ConfettiView(isActive: showConfetti)
            }
        }
        .navigationTitle("名句挖空背誦".localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            prepareQuote()
        }
    }

    // MARK: - Main Practice View

    private func practiceView(quote: ClozeQuote, mode: ScriptMode) -> some View {
        let segments = splitSentence(quote.sentence, blanks: quote.blanks)
        let isAlreadyMastered = progress.masteredClozeIds.contains(quote.id)

        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Progress Header
                    VStack(spacing: 8) {
                        HStack {
                            Text(text.title.localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)

                            Spacer()

                            if isAlreadyMastered {
                                DuoBadgeTag(
                                    "已掌握".localizedScript(mode),
                                    color: DuoColor.featherGreenText,
                                    backgroundColor: DuoColor.featherGreenSoft,
                                    systemImage: "checkmark.seal.fill"
                                )
                            }

                            Text("\(currentIndex + 1) / \(quotes.count)")
                                .font(DuoFont.stat)
                                .foregroundStyle(selectedLevel.color)
                        }

                        DuoProgressBar(
                            progress: Double(currentIndex + 1) / Double(max(quotes.count, 1)),
                            color: selectedLevel.color,
                            height: 12
                        )

                        // Quote selector dots
                        if quotes.count > 1 {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(Array(quotes.enumerated()), id: \.element.id) { idx, q in
                                        let isMastered = progress.masteredClozeIds.contains(q.id)
                                        let isCurrent = idx == currentIndex
                                        Button {
                                            FeedbackService.shared.playTap()
                                            currentIndex = idx
                                            prepareQuote()
                                        } label: {
                                            HStack(spacing: 3) {
                                                if isMastered {
                                                    Image(systemName: "checkmark")
                                                        .font(.system(size: 10, weight: .heavy))
                                                }
                                                Text("\(idx + 1)")
                                                    .font(DuoFont.badge)
                                            }
                                            .foregroundStyle(isCurrent ? .white : (isMastered ? DuoColor.featherGreenText : DuoColor.inkSecondary))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(
                                                Capsule()
                                                    .fill(isCurrent ? selectedLevel.color : (isMastered ? DuoColor.featherGreenSoft : DuoColor.cardSurface))
                                                    .overlay(
                                                        Capsule()
                                                            .strokeBorder(isCurrent ? selectedLevel.lipColor : DuoColor.cardBorder, lineWidth: 1.5)
                                                    )
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    // 3-Level Mode Switcher
                    levelSwitcher(mode: mode)

                    // Sentence Card
                    DuoCard(
                        borderColor: selectedLevel.color.opacity(0.55),
                        lipColor: selectedLevel.lipColor.opacity(0.45),
                        padding: 18
                    ) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                DuoBadgeTag(
                                    "\(selectedLevel.shortLabel) · \(selectedLevel.title.localizedScript(mode))",
                                    color: selectedLevel.color,
                                    backgroundColor: selectedLevel.color.opacity(0.14)
                                )
                                Spacer()
                                SpeechButton(
                                    text: quote.sentence,
                                    label: "聽原句".localizedScript(mode),
                                    accent: progress.speechAccent,
                                    tint: selectedLevel.color
                                )
                            }

                            // Interactive Masked Sentence Flow
                            ClozeSentenceFlowLayout(lineSpacing: 12, itemSpacing: 2) {
                                ForEach(segments) { segment in
                                    if let bIdx = segment.blankIndex {
                                        blankSlotView(
                                            quote: quote,
                                            blankIndex: bIdx,
                                            answer: quote.blanks[bIdx],
                                            mode: mode
                                        )
                                    } else {
                                        ForEach(Array(segment.text.enumerated()), id: \.offset) { _, ch in
                                            Text(String(ch).localizedScript(mode))
                                                .font(DuoFont.classical(size: 23, weight: .semibold))
                                                .foregroundStyle(DuoColor.inkPrimary)
                                                .padding(.vertical, 4)
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            // Hint Box
                            if let hint = quote.hint, !hint.isEmpty {
                                if selectedLevel == .recall && !showRecallHint {
                                    Button {
                                        FeedbackService.shared.playTap()
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                            showRecallHint = true
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "lightbulb")
                                                .font(.system(size: 13, weight: .bold))
                                            Text("需要小提示？".localizedScript(mode))
                                                .font(DuoFont.captionBold)
                                        }
                                        .foregroundStyle(DuoColor.sunGoldText)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(DuoColor.sunGoldSoft))
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    HStack(alignment: .top, spacing: 7) {
                                        Image(systemName: "lightbulb.fill")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(DuoColor.sunGoldText)
                                            .padding(.top, 1)
                                        Text("\("提示：".localizedScript(mode))\(hint.localizedScript(mode))")
                                            .font(DuoFont.callout)
                                            .foregroundStyle(DuoColor.inkPrimary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(DuoColor.sunGoldSoft)
                                    )
                                }
                            }
                        }
                    }

                    // Level-Specific Interactive Controls
                    switch selectedLevel {
                    case .select:
                        level1WordBank(quote: quote, mode: mode)
                    case .hint:
                        level2TypedInputs(quote: quote, mode: mode)
                    case .recall:
                        level3RecallGuide(quote: quote, mode: mode)
                    }
                }
                .padding(DuoLayout.screenPadding)
                .padding(.bottom, 24)
            }

            // Bottom Action Drawer
            bottomActionDrawer(quote: quote, mode: mode)
        }
    }

    // MARK: - Level Switcher

    private func levelSwitcher(mode: ScriptMode) -> some View {
        HStack(spacing: 6) {
            ForEach(ClozeLevel.allCases) { level in
                let isSelected = selectedLevel == level
                Button {
                    FeedbackService.shared.playTap()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        selectedLevel = level
                        prepareQuote()
                    }
                } label: {
                    VStack(spacing: 2) {
                        Text(level.shortLabel)
                            .font(DuoFont.badge)
                        Text(level.title.localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    .foregroundStyle(isSelected ? .white : DuoColor.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? level.color : .clear)
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? level.lipColor : .clear)
                            .offset(y: isSelected ? 2.5 : 0)
                    )
                    .padding(.bottom, isSelected ? 2.5 : 0)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DuoColor.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(DuoColor.cardBorder, lineWidth: 2)
                )
        )
    }

    // MARK: - Blank Slot Rendering

    @ViewBuilder
    private func blankSlotView(quote: ClozeQuote, blankIndex: Int, answer: String, mode: ScriptMode) -> some View {
        switch selectedLevel {
        case .select:
            let filled = selectedWords[blankIndex]
            let isCorrect = checkedResult.map { _ in matchesBlank(filled ?? "", expected: answer, mode: mode) }
            let bgColor: Color = {
                guard checkedResult != nil, filled != nil else {
                    return filled != nil ? DuoColor.featherGreenSoft : DuoColor.subtleSurface
                }
                return isCorrect == true ? DuoColor.featherGreenSoft : DuoColor.coralRedSoft
            }()
            let borderColor: Color = {
                guard checkedResult != nil else {
                    return filled != nil ? DuoColor.featherGreen : DuoColor.cardBorder
                }
                return isCorrect == true ? DuoColor.featherGreen : DuoColor.coralRed
            }()

            Button {
                guard checkedResult == nil, filled != nil else { return }
                FeedbackService.shared.playTap()
                withAnimation(.spring(response: 0.2, dampingFraction: 0.78)) {
                    selectedWords.removeValue(forKey: blankIndex)
                    selectedBankIds.removeValue(forKey: blankIndex)
                }
            } label: {
                Text(filled.map { $0.localizedScript(mode) } ?? String(repeating: "＿", count: max(answer.count, 2)))
                    .font(DuoFont.classical(size: 21, weight: .bold))
                    .foregroundStyle(filled != nil ? borderColor : DuoColor.inkTertiary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(bgColor)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(borderColor, lineWidth: 2)
                            )
                    )
            }
            .buttonStyle(.plain)

        case .hint:
            let typed = typedAnswers[blankIndex] ?? ""
            let firstChar = answer.prefix(1)
            let placeholder = showExtraClue
                ? "\(String(firstChar).localizedScript(mode))\(String(repeating: "○", count: max(0, answer.count - 1)))"
                : "\(answer.count)\("字".localizedScript(mode))"
            let isCorrect = checkedResult != nil ? matchesBlank(typed, expected: answer, mode: mode) : nil

            Text(typed.isEmpty ? placeholder : typed.localizedScript(mode))
                .font(DuoFont.classical(size: 21, weight: .bold))
                .foregroundStyle(
                    isCorrect == true ? DuoColor.featherGreenText
                        : (isCorrect == false ? DuoColor.coralRedText : DuoColor.skyBlueText)
                )
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            isCorrect == true ? DuoColor.featherGreenSoft
                                : (isCorrect == false ? DuoColor.coralRedSoft : DuoColor.skyBlueSoft)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(
                                    isCorrect == true ? DuoColor.featherGreen
                                        : (isCorrect == false ? DuoColor.coralRed : DuoColor.skyBlue),
                                    lineWidth: 2
                                )
                        )
                )

        case .recall:
            let isRevealed = revealedBlanks.contains(blankIndex)
            Button {
                FeedbackService.shared.playTap()
                withAnimation(.spring(response: 0.24, dampingFraction: 0.72)) {
                    if isRevealed {
                        revealedBlanks.remove(blankIndex)
                    } else {
                        revealedBlanks.insert(blankIndex)
                    }
                }
            } label: {
                Text(isRevealed ? answer.localizedScript(mode) : String(repeating: "？", count: max(answer.count, 1)))
                    .font(DuoFont.classical(size: 21, weight: .bold))
                    .foregroundStyle(isRevealed ? DuoColor.royalPurpleText : .white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isRevealed ? DuoColor.royalPurpleSoft : DuoColor.royalPurple)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(isRevealed ? DuoColor.royalPurple : DuoColor.royalPurpleLip, lineWidth: 2)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Level 1: Word Bank

    private func level1WordBank(quote: ClozeQuote, mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("點擊詞語填入空格（點擊已填空格可移除）".localizedScript(mode))
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.inkSecondary)
                Spacer()
            }

            let usedIds = Set(selectedBankIds.values)
            ClozeSentenceFlowLayout(lineSpacing: 10, itemSpacing: 10) {
                ForEach(bankOptions) { option in
                    let isUsed = usedIds.contains(option.id)
                    Button {
                        guard checkedResult == nil, !isUsed else { return }
                        if let nextBlank = (0..<quote.blanks.count).first(where: { selectedWords[$0] == nil }) {
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.78)) {
                                selectedWords[nextBlank] = option.word
                                selectedBankIds[nextBlank] = option.id
                            }
                        }
                    } label: {
                        Text(option.word.localizedScript(mode))
                            .font(DuoFont.classical(size: 20, weight: .semibold))
                            .foregroundStyle(isUsed ? DuoColor.disabledText : DuoColor.inkPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isUsed ? DuoColor.disabledBackground : DuoColor.cardSurface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(DuoColor.cardBorder, lineWidth: 2)
                                    )
                            )
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isUsed ? DuoColor.disabledBackground : DuoColor.cardLip)
                                    .offset(y: isUsed ? 0 : 3.5)
                            )
                            .padding(.bottom, 3.5)
                    }
                    .buttonStyle(.plain)
                    .disabled(isUsed || checkedResult != nil)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Level 2: Hint & Typed Inputs

    private func level2TypedInputs(quote: ClozeQuote, mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("輸入缺少嘅字詞".localizedScript(mode))
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.inkSecondary)

                Spacer()

                Button {
                    FeedbackService.shared.playTap()
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
                        showExtraClue.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: showExtraClue ? "eye.fill" : "eye")
                            .font(.system(size: 12, weight: .bold))
                        Text((showExtraClue ? "已顯示首字" : "顯示首字提示").localizedScript(mode))
                            .font(DuoFont.badge)
                    }
                    .foregroundStyle(DuoColor.skyBlueText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(DuoColor.skyBlueSoft))
                }
                .buttonStyle(.plain)
            }

            ForEach(Array(quote.blanks.enumerated()), id: \.offset) { idx, answer in
                let binding = Binding<String>(
                    get: { typedAnswers[idx] ?? "" },
                    set: { typedAnswers[idx] = $0 }
                )
                let clue = showExtraClue
                    ? "\("首字：".localizedScript(mode))\(String(answer.prefix(1)).localizedScript(mode)) · \(answer.count)\("字".localizedScript(mode))"
                    : "\(answer.count) \("個字".localizedScript(mode))"
                let isCorrect = checkedResult != nil ? matchesBlank(binding.wrappedValue, expected: answer, mode: mode) : nil

                HStack(spacing: 10) {
                    Text("#\(idx + 1)")
                        .font(DuoFont.badge)
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle().fill(
                                isCorrect == true ? DuoColor.featherGreen
                                    : (isCorrect == false ? DuoColor.coralRed : DuoColor.skyBlue)
                            )
                        )

                    TextField(clue, text: binding)
                        .font(DuoFont.classical(size: 19, weight: .semibold))
                        .foregroundStyle(DuoColor.inkPrimary)
                        .disabled(checkedResult != nil)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(DuoColor.cardSurface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(
                                            isCorrect == true ? DuoColor.featherGreen
                                                : (isCorrect == false ? DuoColor.coralRed : DuoColor.cardBorder),
                                            lineWidth: 2
                                        )
                                )
                        )

                    if isCorrect == false {
                        Text(answer.localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.featherGreenText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(DuoColor.featherGreenSoft))
                    }
                }
            }
        }
    }

    // MARK: - Level 3: Recall Self-Grade Guide

    private func level3RecallGuide(quote: ClozeQuote, mode: ScriptMode) -> some View {
        let allRevealed = revealedBlanks.count >= quote.blanks.count

        return DuoCard(
            backgroundColor: DuoColor.royalPurpleSoft,
            borderColor: DuoColor.royalPurple.opacity(0.55),
            lipColor: DuoColor.royalPurpleLip.opacity(0.45)
        ) {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    MascotView(mood: allRevealed ? .happy : .thinking, size: 54)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("默背挑戰！".localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(DuoColor.inkPrimary)
                        Text("先喺心入面背一次，再逐格點擊紫色方塊核對，最後誠實評分！".localizedScript(mode))
                            .font(DuoFont.callout)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if !allRevealed {
                    DuoSecondaryButton(
                        "全部揭曉答案".localizedScript(mode),
                        systemImage: "eye.fill",
                        borderColor: DuoColor.royalPurple.opacity(0.6),
                        lipColor: DuoColor.royalPurpleLip.opacity(0.45),
                        textColor: DuoColor.royalPurpleText
                    ) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                            revealedBlanks = Set(0..<quote.blanks.count)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Bottom Action Drawer

    private func bottomActionDrawer(quote: ClozeQuote, mode: ScriptMode) -> some View {
        VStack(spacing: 10) {
            if let passed = checkedResult {
                // Feedback Banner
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(passed ? DuoColor.featherGreen : DuoColor.coralRed)

                    VStack(alignment: .leading, spacing: 3) {
                        Text((passed ? "全中！+5 XP 背誦獎勵" : "差少少，記住正確名句！").localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(passed ? DuoColor.featherGreenText : DuoColor.coralRedText)

                        if !passed {
                            Text("\("正解：".localizedScript(mode))\(quote.blanks.joined(separator: "、").localizedScript(mode))")
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkPrimary)
                        }
                    }
                    Spacer()
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(passed ? DuoColor.featherGreenSoft : DuoColor.coralRedSoft)
                )

                if passed {
                    DuoPrimaryButton(
                        (currentIndex + 1 < quotes.count ? "下一句" : "完成本輪背誦").localizedScript(mode),
                        systemImage: "arrow.right",
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip
                    ) {
                        advanceOrFinish()
                    }
                } else {
                    HStack(spacing: 10) {
                        DuoSecondaryButton(
                            "再試一次".localizedScript(mode),
                            textColor: DuoColor.coralRedText,
                            isFullWidth: true
                        ) {
                            prepareQuote()
                        }
                        DuoPrimaryButton(
                            (currentIndex + 1 < quotes.count ? "下一句" : "完成").localizedScript(mode),
                            color: DuoColor.coralRed,
                            lipColor: DuoColor.coralRedLip
                        ) {
                            advanceOrFinish()
                        }
                    }
                }
            } else if selectedLevel == .recall {
                // Self-grading buttons
                HStack(spacing: 10) {
                    DuoSecondaryButton(
                        "再來一次".localizedScript(mode),
                        systemImage: "arrow.counterclockwise",
                        borderColor: DuoColor.coralRed.opacity(0.6),
                        lipColor: DuoColor.coralRedLip.opacity(0.45),
                        textColor: DuoColor.coralRedText
                    ) {
                        FeedbackService.shared.playWrong()
                        prepareQuote()
                    }

                    DuoPrimaryButton(
                        "記住了！".localizedScript(mode),
                        systemImage: "checkmark.circle.fill",
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip
                    ) {
                        FeedbackService.shared.playCorrect()
                        progress.markClozeMastered(quote.id)
                        sessionMasteredIds.insert(quote.id)
                        advanceOrFinish()
                    }
                }
            } else {
                let canCheck: Bool = {
                    if selectedLevel == .select {
                        return selectedWords.count == quote.blanks.count
                    } else {
                        return (0..<quote.blanks.count).allSatisfy {
                            !(typedAnswers[$0] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        }
                    }
                }()

                DuoPrimaryButton(
                    "核對答案".localizedScript(mode),
                    systemImage: "checkmark",
                    color: selectedLevel.color,
                    lipColor: selectedLevel.lipColor,
                    isDisabled: !canCheck
                ) {
                    checkCurrentAnswer(quote: quote, mode: mode)
                }
            }
        }
        .padding(.horizontal, DuoLayout.screenPadding)
        .padding(.vertical, 12)
        .background(DuoColor.cardSurface)
        .overlay(alignment: .top) {
            Divider()
        }
    }

    // MARK: - Celebration View

    private func celebrationView(mode: ScriptMode) -> some View {
        let masteredCount = sessionMasteredIds.count
        let xpBonus = masteredCount * 5

        return VStack(spacing: 20) {
            Spacer()

            MascotView(mood: .celebrate, size: 144)

            Text("名句背誦完成！".localizedScript(mode))
                .font(DuoFont.hero)
                .foregroundStyle(DuoColor.featherGreenText)
                .multilineTextAlignment(.center)

            Text("《\(text.title.localizedScript(mode))》\("已溫習".localizedScript(mode)) \(quotes.count) \("句精華名句！".localizedScript(mode))")
                .font(DuoFont.body)
                .foregroundStyle(DuoColor.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)

            HStack(spacing: 12) {
                DuoCard(
                    backgroundColor: DuoColor.sunGoldSoft,
                    borderColor: DuoColor.sunGold,
                    lipColor: DuoColor.sunGoldLip,
                    padding: 14
                ) {
                    VStack(spacing: 4) {
                        Text("+\(xpBonus) XP")
                            .font(DuoFont.title)
                            .foregroundStyle(DuoColor.sunGoldText)
                        Text("背誦獎勵".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }

                DuoCard(
                    backgroundColor: DuoColor.featherGreenSoft,
                    borderColor: DuoColor.featherGreen,
                    lipColor: DuoColor.featherGreenLip,
                    padding: 14
                ) {
                    VStack(spacing: 4) {
                        Text("\(masteredCount)/\(quotes.count)")
                            .font(DuoFont.title)
                            .foregroundStyle(DuoColor.featherGreenText)
                        Text("本次掌握".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)

            Spacer()

            VStack(spacing: 10) {
                if selectedLevel != .recall {
                    DuoPrimaryButton(
                        "\("升級挑戰".localizedScript(mode)) \(ClozeLevel(rawValue: selectedLevel.rawValue + 1)?.title.localizedScript(mode) ?? "")",
                        systemImage: "arrow.up.circle.fill",
                        color: DuoColor.royalPurple,
                        lipColor: DuoColor.royalPurpleLip
                    ) {
                        if let next = ClozeLevel(rawValue: selectedLevel.rawValue + 1) {
                            selectedLevel = next
                        }
                        restartSession()
                    }
                }

                DuoSecondaryButton(
                    "再練一輪".localizedScript(mode),
                    systemImage: "arrow.clockwise",
                    textColor: DuoColor.skyBlueText
                ) {
                    restartSession()
                }

                DuoPrimaryButton(
                    "返回範文詳情".localizedScript(mode),
                    color: DuoColor.featherGreen,
                    lipColor: DuoColor.featherGreenLip
                ) {
                    dismiss()
                }
            }
        }
        .padding(DuoLayout.screenPadding)
    }

    // MARK: - Logic Helpers

    private func prepareQuote() {
        selectedWords = [:]
        selectedBankIds = [:]
        typedAnswers = [:]
        revealedBlanks = []
        showExtraClue = false
        showRecallHint = false
        checkedResult = nil

        if let quote = currentQuote {
            var options: [ClozeBankOption] = []
            for (idx, word) in quote.blanks.enumerated() {
                options.append(ClozeBankOption(id: "b_\(idx)_\(word)", word: word))
            }
            for (idx, word) in quote.distractors.enumerated() {
                options.append(ClozeBankOption(id: "d_\(idx)_\(word)", word: word))
            }
            bankOptions = options.shuffled()
        } else {
            bankOptions = []
        }
    }

    private func checkCurrentAnswer(quote: ClozeQuote, mode: ScriptMode) {
        let allCorrect: Bool
        if selectedLevel == .select {
            allCorrect = quote.blanks.enumerated().allSatisfy { idx, expected in
                matchesBlank(selectedWords[idx] ?? "", expected: expected, mode: mode)
            }
        } else {
            allCorrect = quote.blanks.enumerated().allSatisfy { idx, expected in
                matchesBlank(typedAnswers[idx] ?? "", expected: expected, mode: mode)
            }
        }

        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            checkedResult = allCorrect
        }

        if allCorrect {
            FeedbackService.shared.playCorrect()
            progress.markClozeMastered(quote.id)
            sessionMasteredIds.insert(quote.id)
        } else {
            FeedbackService.shared.playWrong()
        }
    }

    private func matchesBlank(_ input: String, expected: String, mode: ScriptMode) -> Bool {
        let cleaned = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let expectedTrad = expected.trimmingCharacters(in: .whitespacesAndNewlines)
        let expectedLocal = expectedTrad.localizedScript(mode)
        return cleaned == expectedTrad || cleaned == expectedLocal
    }

    private func advanceOrFinish() {
        if currentIndex + 1 < quotes.count {
            withAnimation(.easeInOut(duration: 0.22)) {
                currentIndex += 1
                prepareQuote()
            }
        } else {
            FeedbackService.shared.playLessonComplete()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                isCompleted = true
                showConfetti = true
            }
        }
    }

    private func restartSession() {
        currentIndex = 0
        sessionMasteredIds = []
        isCompleted = false
        showConfetti = false
        prepareQuote()
    }

    private func splitSentence(_ sentence: String, blanks: [String]) -> [ClozePracticeSegment] {
        guard !blanks.isEmpty else {
            return [ClozePracticeSegment(id: 0, text: sentence, blankIndex: nil)]
        }

        // Find non-overlapping ranges for each blank in order
        var matched: [(range: Range<String.Index>, blankIndex: Int)] = []
        var searchStart = sentence.startIndex

        for (idx, blank) in blanks.enumerated() {
            guard !blank.isEmpty else { continue }
            if let range = sentence.range(of: blank, range: searchStart..<sentence.endIndex) {
                matched.append((range: range, blankIndex: idx))
                searchStart = range.upperBound
            } else if let fallback = sentence.range(of: blank),
                      !matched.contains(where: { $0.range.overlaps(fallback) }) {
                matched.append((range: fallback, blankIndex: idx))
            }
        }

        matched.sort { $0.range.lowerBound < $1.range.lowerBound }

        var segments: [ClozePracticeSegment] = []
        var cursor = sentence.startIndex
        var nextId = 0

        for item in matched {
            if cursor < item.range.lowerBound {
                let prefix = String(sentence[cursor..<item.range.lowerBound])
                segments.append(ClozePracticeSegment(id: nextId, text: prefix, blankIndex: nil))
                nextId += 1
            }
            segments.append(ClozePracticeSegment(id: nextId, text: blanks[item.blankIndex], blankIndex: item.blankIndex))
            nextId += 1
            cursor = item.range.upperBound
        }

        if cursor < sentence.endIndex {
            let tail = String(sentence[cursor..<sentence.endIndex])
            segments.append(ClozePracticeSegment(id: nextId, text: tail, blankIndex: nil))
        }

        return segments
    }
}

// MARK: - Wrapping Flow Layout for Cloze Sentences & Word Bank

private struct ClozeSentenceFlowLayout: Layout {
    var lineSpacing: CGFloat = 10
    var itemSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = computeRows(maxWidth: maxWidth, subviews: subviews)
        var totalHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0
        for (idx, row) in rows.enumerated() {
            totalHeight += row.height
            if idx < rows.count - 1 { totalHeight += lineSpacing }
            maxRowWidth = max(maxRowWidth, row.width)
        }
        return CGSize(width: proposal.width ?? maxRowWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(maxWidth: bounds.width, subviews: subviews)
        var currentY = bounds.minY
        for row in rows {
            var currentX = bounds.minX
            for item in row.items {
                let yOffset = (row.height - item.size.height) / 2
                subviews[item.index].place(
                    at: CGPoint(x: currentX, y: currentY + yOffset),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(item.size)
                )
                currentX += item.size.width + itemSpacing
            }
            currentY += row.height + lineSpacing
        }
    }

    private struct Item {
        let index: Int
        let size: CGSize
    }

    private struct Row {
        var items: [Item] = []
        var width: CGFloat = 0
        var height: CGFloat = 0

        mutating func add(_ item: Item, spacing: CGFloat) {
            let gap = items.isEmpty ? 0 : spacing
            items.append(item)
            width += gap + item.size.width
            height = max(height, item.size.height)
        }
    }

    private func computeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for idx in subviews.indices {
            let size = subviews[idx].sizeThatFits(.unspecified)
            let needed = current.items.isEmpty ? size.width : current.width + itemSpacing + size.width
            if !current.items.isEmpty && needed > maxWidth {
                rows.append(current)
                current = Row()
            }
            current.add(Item(index: idx, size: size), spacing: itemSpacing)
        }
        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}
