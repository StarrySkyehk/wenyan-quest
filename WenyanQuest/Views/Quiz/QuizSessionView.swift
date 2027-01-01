import SwiftUI

// MARK: - Reusable Duolingo-Style Quiz Runner

struct QuizSessionView: View {
    let sessionTitle: String
    let lessonId: String?
    let questions: [QuizQuestion]
    let xpReward: Int
    let unitColorHex: String

    @Environment(\.dismiss) private var dismiss
    private let progress = ProgressStore.shared

    // Session navigation
    @State private var currentIndex: Int = 0
    @State private var isFinished: Bool = false
    @State private var hasRecordedLessonCompletion: Bool = false
    @State private var showExitConfirm: Bool = false
    @State private var showOutOfHeartsSheet: Bool = false
    @State private var showAITutor: Bool = false
    @State private var aiTutorContext: String = ""
    @State private var aiTutorPrompt: String = ""

    // Session stats
    @State private var correctFirstTryCount: Int = 0
    @State private var answeredCount: Int = 0
    @State private var mistakeQuestions: [QuizQuestion] = []

    // Answer state
    @State private var answerState: AnswerState = .unanswered

    // Multiple Choice state
    @State private var selectedOptionIndex: Int?

    // Word Order state
    @State private var wordBankTokens: [String] = []
    @State private var chosenWordIndices: [Int] = []

    // Match Pairs state
    @State private var matchLeftItems: [MatchTileItem] = []
    @State private var matchRightItems: [MatchTileItem] = []
    @State private var matchedPairIndices: Set<Int> = []
    @State private var selectedLeftId: String?
    @State private var selectedRightId: String?
    @State private var matchFlashIds: Set<String> = []
    @State private var errorFlashIds: Set<String> = []
    @State private var matchShakeTrigger: CGFloat = 0
    @State private var hadMistakeInCurrentMatch: Bool = false
    @State private var isProcessingMatchPair: Bool = false

    // Cloze Fill state
    @State private var clozeOptions: [String] = []
    @State private var filledOptionIndices: [Int?] = []

    private enum AnswerState: Equatable {
        case unanswered
        case correct
        case wrong
    }

    init(lesson: QuestLesson, unitColorHex: String = "58CC02") {
        self.sessionTitle = lesson.title
        self.lessonId = lesson.id
        self.questions = lesson.questions
        self.xpReward = lesson.xpReward
        self.unitColorHex = unitColorHex
    }

    init(title: String, questions: [QuizQuestion], xpReward: Int = 20, unitColorHex: String = "58CC02") {
        self.sessionTitle = title
        self.lessonId = nil
        self.questions = questions
        self.xpReward = xpReward
        self.unitColorHex = unitColorHex
    }

    private var accentColor: Color { Color(hex: unitColorHex) }
    private var accentLip: Color { DuoColor.lipColor(forHex: unitColorHex) }

    private var currentQuestion: QuizQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }

    private var sessionProgress: Double {
        guard !questions.isEmpty else { return 0 }
        if isFinished { return 1.0 }
        let stepBonus: Double = answerState == .unanswered ? 0 : 1
        return min(1.0, (Double(currentIndex) + stepBonus) / Double(questions.count))
    }

    private var accuracyRatio: Double {
        guard !questions.isEmpty else { return 1.0 }
        return min(max(Double(correctFirstTryCount) / Double(questions.count), 0), 1)
    }

    private var earnedSessionXP: Int {
        let bonus = lessonId != nil ? xpReward : 0
        return bonus + correctFirstTryCount * 2
    }

    var body: some View {
        let mode = progress.scriptMode

        ZStack {
            DuoColor.canvasBackground
                .ignoresSafeArea()

            if questions.isEmpty {
                emptyQuestionsView(mode: mode)
            } else if isFinished {
                celebrationView(mode: mode)
            } else {
                activeQuizView(mode: mode)
            }
        }
        .onAppear {
            if let q = currentQuestion {
                prepareQuestionState(for: q)
            }
        }
        .alert("確定要退出嗎？".localizedScript(mode), isPresented: $showExitConfirm) {
            Button("繼續練習".localizedScript(mode), role: .cancel) {}
            Button("退出".localizedScript(mode), role: .destructive) {
                SpeechService.shared.stop()
                dismiss()
            }
        } message: {
            Text("本關尚未完成，退出後今次闖關進度唔會保存。".localizedScript(mode))
        }
        .sheet(isPresented: $showAITutor) {
            AITutorSheet(
                initialContext: aiTutorContext,
                initialPrompt: aiTutorPrompt
            )
        }
        .sheet(isPresented: $showOutOfHeartsSheet) {
            outOfHeartsSheet(mode: mode)
        }
        .interactiveDismissDisabled(!isFinished && answeredCount > 0)
    }

    // MARK: - Empty Fallback

    private func emptyQuestionsView(mode: ScriptMode) -> some View {
        VStack(spacing: 16) {
            DuoEmptyState(
                title: "暫時未有題目".localizedScript(mode),
                message: "呢個單元暫時未有練習題，先試下其他範文或闖關吧！".localizedScript(mode),
                mood: .thinking,
                actionTitle: "返回".localizedScript(mode)
            ) {
                dismiss()
            }
        }
    }

    // MARK: - Active Quiz Layout

    private func activeQuizView(mode: ScriptMode) -> some View {
        VStack(spacing: 0) {
            topBar(mode: mode)

            if let question = currentQuestion {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        questionContent(for: question, mode: mode)
                            .id(question.id)
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                    }
                    .padding(.horizontal, DuoLayout.screenPadding)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }

                bottomBar(for: question, mode: mode)
            }
        }
    }

    // MARK: - Top Bar

    private func topBar(mode: ScriptMode) -> some View {
        HStack(spacing: 12) {
            Button {
                FeedbackService.shared.playTap()
                if answeredCount > 0 && !isFinished {
                    showExitConfirm = true
                } else {
                    SpeechService.shared.stop()
                    dismiss()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(DuoColor.inkSecondary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(DuoColor.subtleSurface))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("關閉".localizedScript(mode))

            DuoProgressBar(progress: sessionProgress, color: accentColor, height: 15)

            // Hearts pill
            HStack(spacing: 4) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(DuoColor.coralRed)
                if progress.challengeHeartsEnabled {
                    Text("\(progress.hearts)")
                        .font(DuoFont.stat)
                        .foregroundStyle(DuoColor.coralRed)
                        .contentTransition(.numericText())
                } else {
                    Text("∞")
                        .font(DuoFont.rounded(size: 17, weight: .heavy))
                        .foregroundStyle(DuoColor.coralRed)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(DuoColor.coralRedSoft))

            // Quick Cantonese / Mandarin read-aloud toggle
            Button {
                FeedbackService.shared.playTap()
                progress.speechAccent = progress.speechAccent == .cantonese ? .mandarin : .cantonese
            } label: {
                Text(progress.speechAccent.shortLabel)
                    .font(DuoFont.captionBold)
                    .foregroundStyle(DuoColor.skyBlueText)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(DuoColor.skyBlueSoft)
                            .overlay(Circle().strokeBorder(DuoColor.skyBlue.opacity(0.45), lineWidth: 1.5))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progress.speechAccent.displayName.localizedScript(mode))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(DuoColor.cardSurface)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    // MARK: - Question Content Switcher

    @ViewBuilder
    private func questionContent(for question: QuizQuestion, mode: ScriptMode) -> some View {
        let isLocked = answerState != .unanswered
        let correctFlag: Bool? = answerState == .unanswered ? nil : (answerState == .correct)

        switch question.type {
        case .multipleChoice:
            MultipleChoiceQuestionView(
                question: question,
                selectedIndex: $selectedOptionIndex,
                isLocked: isLocked,
                isCorrect: correctFlag,
                accentColor: accentColor,
                mode: mode
            )

        case .wordOrder:
            WordOrderQuestionView(
                question: question,
                bankTokens: wordBankTokens,
                chosenIndices: $chosenWordIndices,
                isLocked: isLocked,
                isCorrect: correctFlag,
                accentColor: accentColor,
                mode: mode
            )

        case .matchPairs:
            MatchPairsQuestionView(
                question: question,
                leftItems: matchLeftItems,
                rightItems: matchRightItems,
                matchedPairIndices: matchedPairIndices,
                selectedLeftId: selectedLeftId,
                selectedRightId: selectedRightId,
                matchFlashIds: matchFlashIds,
                errorFlashIds: errorFlashIds,
                shakeTrigger: matchShakeTrigger,
                accentColor: accentColor,
                mode: mode,
                onTapLeft: { item in handleTapMatchLeft(item, question: question) },
                onTapRight: { item in handleTapMatchRight(item, question: question) }
            )

        case .clozeFill:
            ClozeFillQuestionView(
                question: question,
                options: clozeOptions,
                filledOptionIndices: $filledOptionIndices,
                isLocked: isLocked,
                isCorrect: correctFlag,
                accentColor: accentColor,
                mode: mode
            )
        }
    }

    // MARK: - Bottom Action / Feedback Drawer

    @ViewBuilder
    private func bottomBar(for question: QuizQuestion, mode: ScriptMode) -> some View {
        switch answerState {
        case .unanswered:
            VStack(spacing: 10) {
                if question.type == .matchPairs {
                    HStack(spacing: 8) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(accentColor)
                        Text("已配對 \(matchedPairIndices.count) / \(matchLeftItems.count) 組，配齊自動過關！".localizedScript(mode))
                            .font(DuoFont.callout)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(DuoColor.subtleSurface)
                    )
                } else {
                    let canCheck = isReadyToCheck(question: question)
                    DuoPrimaryButton(
                        "檢查答案".localizedScript(mode),
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip,
                        isDisabled: !canCheck
                    ) {
                        checkAnswer(for: question)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 14)
            .background(DuoColor.cardSurface)
            .overlay(alignment: .top) { Divider() }

        case .correct:
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(DuoColor.featherGreen)
                    Text((mode == .simplified ? "答对了！" : "答啱咗！"))
                        .font(DuoFont.sectionTitle)
                        .foregroundStyle(DuoColor.featherGreenText)
                    Spacer()
                    DuoBadgeTag(
                        "+2 XP",
                        color: DuoColor.featherGreenText,
                        backgroundColor: DuoColor.cardSurface.opacity(0.85),
                        systemImage: "sparkles"
                    )
                }

                if !question.explanation.isEmpty {
                    Text(question.explanation.localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                DuoPrimaryButton(
                    (currentIndex + 1 >= questions.count ? "完成結算" : "繼續").localizedScript(mode),
                    color: DuoColor.featherGreen,
                    lipColor: DuoColor.featherGreenLip
                ) {
                    advanceAfterFeedback()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 16)
            .background(DuoColor.featherGreenSoft)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(DuoColor.featherGreen.opacity(0.5))
                    .frame(height: 2)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))

        case .wrong:
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(DuoColor.coralRed)
                    Text("差少少，記住呢個陷阱！".localizedScript(mode))
                        .font(DuoFont.headline)
                        .foregroundStyle(DuoColor.coralRedText)
                    Spacer()
                }

                let correctText = formattedCorrectAnswer(for: question)
                if !correctText.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("正確答案：".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.coralRedText)
                        Text(correctText.localizedScript(mode))
                            .font(DuoFont.bodyBold)
                            .foregroundStyle(DuoColor.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.cardSurface.opacity(0.85))
                    )
                }

                if !question.explanation.isEmpty {
                    Text(question.explanation.localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 10) {
                    DuoSecondaryButton(
                        "問 AI 助教".localizedScript(mode),
                        systemImage: "sparkles",
                        borderColor: DuoColor.coralRed.opacity(0.45),
                        lipColor: DuoColor.coralRed.opacity(0.35),
                        textColor: DuoColor.coralRedText,
                        isFullWidth: false
                    ) {
                        openAITutor(for: question, mode: mode)
                    }

                    DuoPrimaryButton(
                        "知道了".localizedScript(mode),
                        color: DuoColor.coralRed,
                        lipColor: DuoColor.coralRedLip
                    ) {
                        advanceAfterFeedback()
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 16)
            .background(DuoColor.coralRedSoft)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(DuoColor.coralRed.opacity(0.5))
                    .frame(height: 2)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: - Out of Hearts Sheet

    private func outOfHeartsSheet(mode: ScriptMode) -> some View {
        VStack(spacing: 16) {
            MascotView(mood: .sad, size: 108)
                .padding(.top, 16)

            Text("體力用完啦！".localizedScript(mode))
                .font(DuoFont.title)
                .foregroundStyle(DuoColor.inkPrimary)

            Text("唔使灰心，每錯一題都係幫你避開 DSE 陷阱！你可以補滿體力或者切回無限體力繼續溫習。".localizedScript(mode))
                .font(DuoFont.body)
                .foregroundStyle(DuoColor.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            VStack(spacing: 10) {
                DuoPrimaryButton(
                    "做複習補心".localizedScript(mode),
                    systemImage: "heart.fill",
                    color: DuoColor.featherGreen,
                    lipColor: DuoColor.featherGreenLip
                ) {
                    progress.refillHearts()
                    showOutOfHeartsSheet = false
                    dismiss()
                }

                DuoSecondaryButton(
                    "切回無限體力".localizedScript(mode),
                    systemImage: "infinity",
                    borderColor: DuoColor.skyBlue,
                    lipColor: DuoColor.skyBlueLip,
                    textColor: DuoColor.skyBlueText
                ) {
                    progress.challengeHeartsEnabled = false
                    progress.refillHearts()
                    showOutOfHeartsSheet = false
                    if answerState != .unanswered {
                        moveToNextQuestion()
                    }
                }

                Button {
                    showOutOfHeartsSheet = false
                    dismiss()
                } label: {
                    Text("退出".localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(DuoColor.canvasBackground)
        .presentationDetents([.height(440)])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Celebration Screen

    private func celebrationView(mode: ScriptMode) -> some View {
        let accuracyPercent = Int((accuracyRatio * 100).rounded())

        return ZStack {
            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 16)

                    MascotView(mood: .celebrate, size: 138)

                    VStack(spacing: 6) {
                        Text((lessonId != nil ? "闖關完成！" : "練習完成！").localizedScript(mode))
                            .font(DuoFont.hero)
                            .foregroundStyle(DuoColor.sunGoldText)

                        Text(sessionTitle.localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .multilineTextAlignment(.center)
                    }

                    // 3 Stat Cards
                    HStack(spacing: 10) {
                        celebrationStatCard(
                            title: "獲得 XP".localizedScript(mode),
                            value: "+\(earnedSessionXP)",
                            icon: "sparkles",
                            color: DuoColor.sunGold,
                            lip: DuoColor.sunGoldLip,
                            soft: DuoColor.sunGoldSoft
                        )

                        celebrationStatCard(
                            title: "正確率".localizedScript(mode),
                            value: "\(accuracyPercent)%",
                            icon: "target",
                            color: DuoColor.featherGreen,
                            lip: DuoColor.featherGreenLip,
                            soft: DuoColor.featherGreenSoft
                        )

                        celebrationStatCard(
                            title: "連勝火焰".localizedScript(mode),
                            value: "\(progress.streakDays)日".localizedScript(mode),
                            icon: "flame.fill",
                            color: DuoColor.flameOrange,
                            lip: DuoColor.flameOrangeLip,
                            soft: DuoColor.flameOrangeSoft
                        )
                    }

                    // Encouragement bubble
                    MascotSpeechBubble(
                        encouragementMessage(accuracy: accuracyRatio, mode: mode),
                        mood: .happy,
                        mascotSize: 54,
                        accentColor: DuoColor.featherGreen.opacity(0.45)
                    )

                    // Mistakes summary if any
                    if !mistakeQuestions.isEmpty {
                        DuoCard(
                            backgroundColor: DuoColor.cardSurface,
                            borderColor: DuoColor.coralRed.opacity(0.45),
                            lipColor: DuoColor.cardLip
                        ) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(DuoColor.coralRed)
                                    Text("本關錯題回顧（\(mistakeQuestions.count)）".localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                }

                                ForEach(mistakeQuestions) { q in
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(q.prompt.localizedScript(mode))
                                            .font(DuoFont.callout)
                                            .foregroundStyle(DuoColor.inkPrimary)

                                        Text("正解：\(formattedCorrectAnswer(for: q))".localizedScript(mode))
                                            .font(DuoFont.captionBold)
                                            .foregroundStyle(DuoColor.featherGreenText)

                                        HStack {
                                            Text(q.explanation.localizedScript(mode))
                                                .font(DuoFont.caption)
                                                .foregroundStyle(DuoColor.inkSecondary)
                                            Spacer(minLength: 4)
                                            Button {
                                                openAITutor(for: q, mode: mode)
                                            } label: {
                                                Image(systemName: "sparkles")
                                                    .font(.system(size: 13, weight: .bold))
                                                    .foregroundStyle(DuoColor.skyBlueText)
                                                    .padding(6)
                                                    .background(Circle().fill(DuoColor.skyBlueSoft))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(DuoColor.coralRedSoft.opacity(0.55))
                                    )
                                }
                            }
                        }
                    }

                    DuoPrimaryButton(
                        "返回".localizedScript(mode),
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip
                    ) {
                        SpeechService.shared.stop()
                        dismiss()
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, DuoLayout.screenPadding)
            }

            ConfettiView(isActive: true, particleCount: 84, duration: 3.4)
        }
    }

    private func celebrationStatCard(
        title: String,
        value: String,
        icon: String,
        color: Color,
        lip: Color,
        soft: Color
    ) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(DuoFont.badge)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .heavy))
                Text(value)
                    .font(DuoFont.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(soft)
            )
        }
        .padding(4)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(color)
        )
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(lip)
                .offset(y: 4)
        )
        .padding(.bottom, 4)
    }

    private func encouragementMessage(accuracy: Double, mode: ScriptMode) -> String {
        let raw: String
        if accuracy >= 1.0 {
            raw = "滿分通關！你離 2027 DSE 中文穩 3 又近一大步！"
        } else if accuracy >= 0.75 {
            raw = "表現好穩！錯嗰一兩題已經自動收錄入「錯題本」，記得返去溫多一次！"
        } else {
            raw = "唔緊要，文言文最怕唔練！每次拆穿一個陷阱，考試就多拿一分！"
        }
        return raw.localizedScript(mode)
    }

    // MARK: - Question Logic

    private func prepareQuestionState(for question: QuizQuestion) {
        answerState = .unanswered
        selectedOptionIndex = nil
        chosenWordIndices = []
        selectedLeftId = nil
        selectedRightId = nil
        matchedPairIndices = []
        matchFlashIds = []
        errorFlashIds = []
        matchShakeTrigger = 0
        hadMistakeInCurrentMatch = false
        isProcessingMatchPair = false

        switch question.type {
        case .multipleChoice:
            wordBankTokens = []
            matchLeftItems = []
            matchRightItems = []
            clozeOptions = []
            filledOptionIndices = []

        case .wordOrder:
            let baseBank = question.wordBank ?? question.correctSequence ?? []
            wordBankTokens = baseBank.shuffled()
            matchLeftItems = []
            matchRightItems = []
            clozeOptions = []
            filledOptionIndices = []

        case .matchPairs:
            let pairs = question.pairs ?? []
            matchLeftItems = pairs.enumerated().map { idx, pair in
                MatchTileItem(id: "L_\(idx)", pairIndex: idx, text: pair.left)
            }.shuffled()
            matchRightItems = pairs.enumerated().map { idx, pair in
                MatchTileItem(id: "R_\(idx)", pairIndex: idx, text: pair.right)
            }.shuffled()
            wordBankTokens = []
            clozeOptions = []
            filledOptionIndices = []

        case .clozeFill:
            let blanks = question.blanks ?? []
            let opts: [String]
            if let rawOpts = question.options, !rawOpts.isEmpty {
                opts = rawOpts
            } else {
                opts = blanks
            }
            clozeOptions = opts.shuffled()
            filledOptionIndices = Array(repeating: nil, count: blanks.count)
            wordBankTokens = []
            matchLeftItems = []
            matchRightItems = []
        }
    }

    private func isReadyToCheck(question: QuizQuestion) -> Bool {
        switch question.type {
        case .multipleChoice:
            return selectedOptionIndex != nil
        case .wordOrder:
            return !chosenWordIndices.isEmpty
        case .matchPairs:
            return matchedPairIndices.count == (question.pairs?.count ?? 0)
        case .clozeFill:
            guard !filledOptionIndices.isEmpty else { return false }
            return filledOptionIndices.allSatisfy { $0 != nil }
        }
    }

    private func checkAnswer(for question: QuizQuestion) {
        let isCorrect: Bool
        switch question.type {
        case .multipleChoice:
            isCorrect = selectedOptionIndex == question.correctIndex

        case .wordOrder:
            let expected = question.correctSequence ?? []
            let chosen = chosenWordIndices.compactMap { idx in
                idx >= 0 && idx < wordBankTokens.count ? wordBankTokens[idx] : nil
            }
            isCorrect = (chosen == expected)

        case .clozeFill:
            let expected = question.blanks ?? []
            let chosen = filledOptionIndices.compactMap { optIdx -> String? in
                guard let optIdx, optIdx >= 0 && optIdx < clozeOptions.count else { return nil }
                return clozeOptions[optIdx]
            }
            isCorrect = (chosen == expected)

        case .matchPairs:
            isCorrect = !hadMistakeInCurrentMatch
        }

        answeredCount += 1
        progress.recordQuestionAttempt(question: question, correct: isCorrect)

        if isCorrect {
            correctFirstTryCount += 1
            FeedbackService.shared.playCorrect()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                answerState = .correct
            }
        } else {
            mistakeQuestions.append(question)
            FeedbackService.shared.playWrong()
            progress.consumeHeartIfNeeded()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                answerState = .wrong
            }
        }
    }

    private func handleTapMatchLeft(_ item: MatchTileItem, question: QuizQuestion) {
        guard answerState == .unanswered, !isProcessingMatchPair, !matchedPairIndices.contains(item.pairIndex) else { return }
        FeedbackService.shared.playTap()
        if selectedLeftId == item.id {
            selectedLeftId = nil
        } else {
            selectedLeftId = item.id
            evaluateMatchPairIfReady(question: question)
        }
    }

    private func handleTapMatchRight(_ item: MatchTileItem, question: QuizQuestion) {
        guard answerState == .unanswered, !isProcessingMatchPair, !matchedPairIndices.contains(item.pairIndex) else { return }
        FeedbackService.shared.playTap()
        if selectedRightId == item.id {
            selectedRightId = nil
        } else {
            selectedRightId = item.id
            evaluateMatchPairIfReady(question: question)
        }
    }

    private func evaluateMatchPairIfReady(question: QuizQuestion) {
        guard let leftId = selectedLeftId,
              let rightId = selectedRightId,
              let leftItem = matchLeftItems.first(where: { $0.id == leftId }),
              let rightItem = matchRightItems.first(where: { $0.id == rightId }) else {
            return
        }

        isProcessingMatchPair = true

        if leftItem.pairIndex == rightItem.pairIndex {
            FeedbackService.shared.playMatch()
            let flashSet: Set<String> = [leftItem.id, rightItem.id]
            withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                matchFlashIds = flashSet
            }

            Task {
                try? await Task.sleep(for: .milliseconds(320))
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        matchedPairIndices.insert(leftItem.pairIndex)
                        matchFlashIds.removeAll()
                        selectedLeftId = nil
                        selectedRightId = nil
                        isProcessingMatchPair = false
                    }

                    // Auto-complete when all pairs are matched!
                    if matchedPairIndices.count == matchLeftItems.count && !matchLeftItems.isEmpty {
                        completeMatchPairsQuestion(question)
                    }
                }
            }
        } else {
            FeedbackService.shared.playWrong()
            if !hadMistakeInCurrentMatch {
                hadMistakeInCurrentMatch = true
                mistakeQuestions.append(question)
                progress.consumeHeartIfNeeded()
            }

            let errSet: Set<String> = [leftItem.id, rightItem.id]
            errorFlashIds = errSet
            withAnimation(.easeInOut(duration: 0.36)) {
                matchShakeTrigger += 1
            }

            Task {
                try? await Task.sleep(for: .milliseconds(460))
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        errorFlashIds.removeAll()
                        selectedLeftId = nil
                        selectedRightId = nil
                        isProcessingMatchPair = false
                    }
                }
            }
        }
    }

    private func completeMatchPairsQuestion(_ question: QuizQuestion) {
        let firstTryClean = !hadMistakeInCurrentMatch
        answeredCount += 1
        progress.recordQuestionAttempt(question: question, correct: firstTryClean)
        if firstTryClean {
            correctFirstTryCount += 1
        }
        FeedbackService.shared.playCorrect()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            answerState = .correct
        }
    }

    private func advanceAfterFeedback() {
        if progress.challengeHeartsEnabled && progress.hearts <= 0 {
            showOutOfHeartsSheet = true
            return
        }
        moveToNextQuestion()
    }

    private func moveToNextQuestion() {
        SpeechService.shared.stop()
        if currentIndex + 1 >= questions.count {
            finishSession()
        } else {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                currentIndex += 1
                if let q = currentQuestion {
                    prepareQuestionState(for: q)
                }
            }
        }
    }

    private func finishSession() {
        if let lessonId, !hasRecordedLessonCompletion {
            hasRecordedLessonCompletion = true
            progress.completeLesson(
                lessonId: lessonId,
                xpEarned: xpReward,
                accuracy: accuracyRatio
            )
        }
        FeedbackService.shared.playLessonComplete()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
            isFinished = true
        }
    }

    private func formattedCorrectAnswer(for question: QuizQuestion) -> String {
        switch question.type {
        case .multipleChoice:
            if let idx = question.correctIndex,
               let options = question.options,
               idx >= 0 && idx < options.count {
                return options[idx]
            }
            return ""
        case .wordOrder:
            return (question.correctSequence ?? []).joined()
        case .clozeFill:
            return (question.blanks ?? []).joined(separator: " / ")
        case .matchPairs:
            return (question.pairs ?? []).map { "\($0.left) → \($0.right)" }.joined(separator: "；")
        }
    }

    private func openAITutor(for question: QuizQuestion, mode: ScriptMode) {
        let sourcePart = question.sourceText.map { "原文：\($0)\n" } ?? ""
        let correctPart = formattedCorrectAnswer(for: question)
        aiTutorContext = "\(sourcePart)題目：\(question.prompt)\n正確答案：\(correctPart)"
        aiTutorPrompt = "我呢題答錯咗，請用最易明嘅方法解釋點解正確答案係「\(correctPart)」，同埋點樣避開陷阱。".localizedScript(mode)
        showAITutor = true
    }
}
