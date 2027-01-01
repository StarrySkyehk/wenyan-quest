import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Review View (Tab 4: 溫習鞏固)

private struct ReviewQuizPayload: Identifiable {
    let id = UUID()
    let title: String
    let questions: [QuizQuestion]
    let xpReward: Int
    let unitColorHex: String
}

private struct ReviewTutorPayload: Identifiable {
    let id = UUID()
    let context: String
    let prompt: String
}

private enum BookmarkTab: String, CaseIterable, Identifiable {
    case texts
    case lexicon
    case quotes

    var id: String { rawValue }

    var label: String {
        switch self {
        case .texts: return "範文"
        case .lexicon: return "字詞"
        case .quotes: return "金句"
        }
    }

    var icon: String {
        switch self {
        case .texts: return "books.vertical.fill"
        case .lexicon: return "character.book.closed.fill"
        case .quotes: return "quote.bubble.fill"
        }
    }
}

struct ReviewView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    @State private var activeQuiz: ReviewQuizPayload?
    @State private var activeTutor: ReviewTutorPayload?
    @State private var showSettings = false
    @State private var expandedMistakeIds: Set<String> = []
    @State private var selectedBookmarkTab: BookmarkTab = .texts
    @State private var copiedQuoteId: String?

    private var dueQuestions: [QuizQuestion] {
        progress.dueSRSQuestions(allQuestions: content.allQuestionsById)
    }

    private var mistakeQuestions: [QuizQuestion] {
        progress.mistakeQuestions(allQuestions: content.allQuestionsById)
    }

    private var functionWordBlitzQuestions: [QuizQuestion] {
        var pool: [QuizQuestion] = []

        if let unit01 = content.units.first(where: { $0.id == "unit_01" }) {
            pool.append(contentsOf: unit01.lessons.flatMap(\.questions))
        }

        let extraFunctionWords = content.allQuestionsById.values.filter { q in
            q.skillTag.contains("虛詞") || q.skillTag.contains("配對")
        }

        var seen = Set<String>()
        var combined: [QuizQuestion] = []
        for q in (pool + extraFunctionWords) {
            if seen.insert(q.id).inserted {
                combined.append(q)
            }
        }

        if combined.isEmpty {
            return Array(content.allQuestionsById.values.shuffled().prefix(8))
        }
        return Array(combined.shuffled().prefix(8))
    }

    private var averageAccuracyText: String {
        let mode = progress.scriptMode
        let values = Array(progress.lessonBestAccuracy.values)
        if !values.isEmpty {
            let avg = values.reduce(0, +) / Double(values.count)
            return "\(Int((avg * 100).rounded()))%"
        }
        let srsCount = progress.srsItems.count
        if srsCount > 0 {
            let unresolved = progress.mistakeRecords.values.filter { !$0.resolved }.count
            let ratio = max(0, Double(srsCount - unresolved) / Double(srsCount))
            return "\(Int((ratio * 100).rounded()))%"
        }
        return "待測".localizedScript(mode)
    }

    private var bookmarkedTexts: [PrescribedText] {
        content.prescribedTexts.filter { progress.bookmarkedTextIds.contains($0.id) }
    }

    private var bookmarkedLexicon: [LexiconEntry] {
        content.lexicon.filter { progress.bookmarkedLexiconIds.contains($0.id) }
    }

    private var bookmarkedQuotes: [WritingQuote] {
        content.writingLibrary.quotes.filter { progress.bookmarkedQuoteIds.contains($0.id) }
    }

    private var totalBookmarks: Int {
        bookmarkedTexts.count + bookmarkedLexicon.count + bookmarkedQuotes.count
    }

    var body: some View {
        let mode = progress.scriptMode

        NavigationStack {
            ScrollView {
                VStack(spacing: DuoLayout.sectionSpacing) {
                    headerBanner(mode: mode)
                    srsReviewCard(mode: mode)
                    quickGamesSection(mode: mode)
                    mistakeNotebookSection(mode: mode)
                    bookmarksSection(mode: mode)
                }
                .padding(.horizontal, DuoLayout.screenPadding)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(DuoColor.canvasBackground)
            .navigationTitle("溫習鞏固".localizedScript(mode))
            .navigationBarTitleDisplayMode(.large)
            .fullScreenCover(item: $activeQuiz) { payload in
                QuizSessionView(
                    title: payload.title,
                    questions: payload.questions,
                    xpReward: payload.xpReward,
                    unitColorHex: payload.unitColorHex
                )
            }
            .sheet(item: $activeTutor) { payload in
                AITutorSheet(
                    initialContext: payload.context,
                    initialPrompt: payload.prompt,
                    onOpenSettings: {
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(320))
                            showSettings = true
                        }
                    }
                )
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("完成".localizedScript(mode)) {
                                    showSettings = false
                                }
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.skyBlueText)
                            }
                        }
                }
            }
        }
    }

    // MARK: - Header Mascot Banner

    private func headerBanner(mode: ScriptMode) -> some View {
        let dueCount = dueQuestions.count
        let mood: MascotMood = dueCount == 0 ? .celebrate : (dueCount <= 5 ? .happy : .study)
        let message: String = {
            if dueCount == 0 {
                return "今日待溫習已全部清空！玩個小遊戲或者重溫錯題保持手感啦～"
            } else {
                return "今日待溫習 \(dueCount) 題，趁記憶新鮮一鼓作氣清掉佢！"
            }
        }()

        return VStack(spacing: 12) {
            MascotSpeechBubble(
                message.localizedScript(mode),
                mood: mood,
                mascotSize: 78,
                accentColor: dueCount == 0 ? DuoColor.featherGreen.opacity(0.6) : DuoColor.skyBlue.opacity(0.55)
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    DuoStatPill(
                        icon: "flame.fill",
                        value: "\(progress.streakDays)",
                        label: "連勝".localizedScript(mode),
                        color: DuoColor.flameOrange
                    )
                    DuoStatPill(
                        icon: "target",
                        value: averageAccuracyText,
                        label: "正確率".localizedScript(mode),
                        color: DuoColor.skyBlueText
                    )
                    DuoStatPill(
                        icon: "rectangle.stack.fill",
                        value: "\(progress.srsItems.count)",
                        label: "溫習卡".localizedScript(mode),
                        color: DuoColor.royalPurpleText
                    )
                }
            }
        }
    }

    // MARK: - Smart SM-2 SRS Card

    private func srsReviewCard(mode: ScriptMode) -> some View {
        let due = dueQuestions
        let hasDue = !due.isEmpty

        return DuoCard(
            backgroundColor: hasDue ? DuoColor.featherGreenSoft : DuoColor.cardSurface,
            borderColor: hasDue ? DuoColor.featherGreen : DuoColor.cardBorder,
            lipColor: hasDue ? DuoColor.featherGreenLip : DuoColor.cardLip,
            lipHeight: 5,
            padding: 18
        ) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(hasDue ? DuoColor.featherGreen : DuoColor.skyBlue)
                            .frame(width: 52, height: 52)
                        Image(systemName: hasDue ? "brain.head.profile" : "checkmark.seal.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text("智能間隔重複 (SM-2)".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                        }
                        Text(
                            (hasDue
                             ? "根據遺忘曲線自動排期，今日待溫習 \(due.count) 題"
                             : "目前冇到期溫習卡，可以隨機加練保持 Level 3 語感！").localizedScript(mode)
                        )
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }

                if hasDue {
                    HStack(spacing: 8) {
                        DuoBadgeTag(
                            "今日待溫習 \(due.count) 題".localizedScript(mode),
                            color: DuoColor.featherGreenText,
                            backgroundColor: DuoColor.cardSurface,
                            systemImage: "clock.badge.exclamationmark"
                        )
                        DuoBadgeTag(
                            "+\(min(max(due.count * 4, 15), 40)) XP",
                            color: DuoColor.sunGoldText,
                            backgroundColor: DuoColor.sunGoldSoft,
                            systemImage: "bolt.fill"
                        )
                    }

                    DuoPrimaryButton(
                        "立即開始智能溫習".localizedScript(mode),
                        systemImage: "play.fill",
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip
                    ) {
                        let batch = Array(due.prefix(12))
                        activeQuiz = ReviewQuizPayload(
                            title: "智能間隔溫習".localizedScript(mode),
                            questions: batch,
                            xpReward: min(max(batch.count * 4, 15), 40),
                            unitColorHex: "58CC02"
                        )
                    }
                } else {
                    DuoPrimaryButton(
                        "隨機加練 5 題保持手感".localizedScript(mode),
                        systemImage: "sparkles",
                        color: DuoColor.skyBlue,
                        lipColor: DuoColor.skyBlueLip
                    ) {
                        let randomBatch = Array(content.allQuestionsById.values.shuffled().prefix(5))
                        guard !randomBatch.isEmpty else { return }
                        activeQuiz = ReviewQuizPayload(
                            title: "隨機熱身溫習".localizedScript(mode),
                            questions: randomBatch,
                            xpReward: 15,
                            unitColorHex: "1CB0F6"
                        )
                    }
                }
            }
        }
    }

    // MARK: - Quick Mini-Games Section

    private func quickGamesSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "快速小遊戲區".localizedScript(mode),
                subtitle: "每日 3 分鐘輕鬆記熟高頻字詞".localizedScript(mode)
            )

            HStack(spacing: 12) {
                NavigationLink {
                    MatchPairsGameView()
                } label: {
                    DuoCard(
                        backgroundColor: DuoColor.skyBlueSoft,
                        borderColor: DuoColor.skyBlue.opacity(0.65),
                        lipColor: DuoColor.skyBlueLip.opacity(0.7),
                        padding: 14
                    ) {
                        VStack(alignment: .leading, spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(DuoColor.skyBlue)
                                    .frame(width: 44, height: 44)
                                Image(systemName: "square.grid.2x2.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            Text("字義連連看".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .lineLimit(1)
                            Text("實詞虛詞配對\n+10 XP / 局".localizedScript(mode))
                                .font(DuoFont.caption)
                                .foregroundStyle(DuoColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            DuoBadgeTag(
                                "立即遊玩".localizedScript(mode),
                                color: DuoColor.skyBlueText,
                                backgroundColor: DuoColor.cardSurface,
                                systemImage: "play.fill"
                            )
                        }
                    }
                }
                .buttonStyle(.plain)

                Button {
                    FeedbackService.shared.playTap()
                    let blitz = functionWordBlitzQuestions
                    guard !blitz.isEmpty else { return }
                    activeQuiz = ReviewQuizPayload(
                        title: "虛詞閃電戰".localizedScript(mode),
                        questions: blitz,
                        xpReward: 25,
                        unitColorHex: "FF9600"
                    )
                } label: {
                    DuoCard(
                        backgroundColor: DuoColor.flameOrangeSoft,
                        borderColor: DuoColor.flameOrange.opacity(0.65),
                        lipColor: DuoColor.flameOrangeLip.opacity(0.7),
                        padding: 14
                    ) {
                        VStack(alignment: .leading, spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(DuoColor.flameOrange)
                                    .frame(width: 44, height: 44)
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            Text("虛詞閃電戰".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .lineLimit(1)
                            Text("隨機 8 題速答\n攻克之乎者也".localizedScript(mode))
                                .font(DuoFont.caption)
                                .foregroundStyle(DuoColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            DuoBadgeTag(
                                "8 題挑戰".localizedScript(mode),
                                color: DuoColor.flameOrangeText,
                                backgroundColor: DuoColor.cardSurface,
                                systemImage: "timer"
                            )
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Mistake Notebook Section

    private func mistakeNotebookSection(mode: ScriptMode) -> some View {
        let mistakes = mistakeQuestions

        return VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "錯題本".localizedScript(mode),
                subtitle: (mistakes.isEmpty
                           ? "暫無未解決錯題"
                           : "共有 \(mistakes.count) 題待攻克").localizedScript(mode)
            )

            if mistakes.isEmpty {
                DuoCard {
                    DuoEmptyState(
                        title: "錯題本乾乾淨淨！".localizedScript(mode),
                        message: "所有錯題都已清零，繼續去闖關累積更多 XP 啦！".localizedScript(mode),
                        mood: .celebrate
                    )
                }
            } else {
                DuoPrimaryButton(
                    "一鍵重練錯題（\(mistakes.count) 題）".localizedScript(mode),
                    systemImage: "arrow.triangle.2.circlepath",
                    color: DuoColor.coralRed,
                    lipColor: DuoColor.coralRedLip
                ) {
                    activeQuiz = ReviewQuizPayload(
                        title: "錯題重練專場".localizedScript(mode),
                        questions: mistakes,
                        xpReward: min(max(mistakes.count * 5, 15), 50),
                        unitColorHex: "FF4B4B"
                    )
                }

                VStack(spacing: 12) {
                    ForEach(mistakes) { question in
                        mistakeCard(question, mode: mode)
                    }
                }
            }
        }
    }

    private func mistakeCard(_ question: QuizQuestion, mode: ScriptMode) -> some View {
        let record = progress.mistakeRecords[question.id]
        let srs = progress.srsItems[question.id]
        let wrongCount = record?.wrongCount ?? 1
        let rightStreak = srs?.repetitions ?? 0
        let isExpanded = expandedMistakeIds.contains(question.id)

        return DuoCard(
            backgroundColor: DuoColor.cardSurface,
            borderColor: DuoColor.coralRed.opacity(0.45),
            lipColor: DuoColor.coralRedLip.opacity(0.35),
            padding: 14
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    DuoBadgeTag(
                        question.skillTag.localizedScript(mode),
                        color: DuoColor.skyBlueText,
                        backgroundColor: DuoColor.skyBlueSoft
                    )
                    DuoBadgeTag(
                        "錯 \(wrongCount) 次".localizedScript(mode),
                        color: DuoColor.coralRedText,
                        backgroundColor: DuoColor.coralRedSoft,
                        systemImage: "xmark.circle.fill"
                    )
                    DuoBadgeTag(
                        "連對 \(rightStreak)".localizedScript(mode),
                        color: DuoColor.featherGreenText,
                        backgroundColor: DuoColor.featherGreenSoft,
                        systemImage: "checkmark.circle.fill"
                    )
                    Spacer()
                }

                Text(question.prompt.localizedScript(mode))
                    .font(DuoFont.bodyBold)
                    .foregroundStyle(DuoColor.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let src = question.sourceText, !src.isEmpty {
                    Text(src.localizedScript(mode))
                        .font(DuoFont.classical(size: 16, weight: .medium))
                        .foregroundStyle(DuoColor.inkSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(DuoColor.subtleSurface)
                        )
                }

                if isExpanded {
                    VStack(alignment: .leading, spacing: 8) {
                        if let answerSummary = correctAnswerSummary(for: question, mode: mode) {
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(DuoColor.featherGreen)
                                    .padding(.top, 2)
                                Text(answerSummary)
                                    .font(DuoFont.callout)
                                    .foregroundStyle(DuoColor.featherGreenText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        Text(question.explanation.localizedScript(mode))
                            .font(DuoFont.callout)
                            .foregroundStyle(DuoColor.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.sunGoldSoft.opacity(0.75))
                    )
                }

                HStack(spacing: 10) {
                    Button {
                        FeedbackService.shared.playTap()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            if isExpanded {
                                expandedMistakeIds.remove(question.id)
                            } else {
                                expandedMistakeIds.insert(question.id)
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12, weight: .bold))
                            Text((isExpanded ? "收起解析" : "查看解析").localizedScript(mode))
                                .font(DuoFont.captionBold)
                        }
                        .foregroundStyle(DuoColor.inkSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(DuoColor.subtleSurface)
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        FeedbackService.shared.playTap()
                        let context = buildTutorContext(for: question, mode: mode)
                        let prompt = "我唔小心答錯咗呢題，可唔可以用最易明嘅方法講解重點同避開陷阱？".localizedScript(mode)
                        activeTutor = ReviewTutorPayload(context: context, prompt: prompt)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .bold))
                            Text("AI 解析".localizedScript(mode))
                                .font(DuoFont.captionBold)
                        }
                        .foregroundStyle(DuoColor.royalPurpleText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(DuoColor.royalPurpleSoft)
                        )
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        FeedbackService.shared.playTap()
                        activeQuiz = ReviewQuizPayload(
                            title: "單題重練".localizedScript(mode),
                            questions: [question],
                            xpReward: 10,
                            unitColorHex: "FF4B4B"
                        )
                    } label: {
                        Text("重練".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(DuoColor.coralRed)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func correctAnswerSummary(for q: QuizQuestion, mode: ScriptMode) -> String? {
        switch q.type {
        case .multipleChoice:
            if let options = q.options, let idx = q.correctIndex, options.indices.contains(idx) {
                return "正確答案：\(options[idx])".localizedScript(mode)
            }
        case .wordOrder:
            if let seq = q.correctSequence, !seq.isEmpty {
                return "正確語譯：\(seq.joined())".localizedScript(mode)
            }
        case .clozeFill:
            if let blanks = q.blanks, !blanks.isEmpty {
                return "正確填空：\(blanks.joined(separator: " / "))".localizedScript(mode)
            }
        case .matchPairs:
            if let pairs = q.pairs, !pairs.isEmpty {
                let summary = pairs.map { "\($0.left)＝\($0.right)" }.joined(separator: "；")
                return "正確配對：\(summary)".localizedScript(mode)
            }
        }
        return nil
    }

    private func buildTutorContext(for q: QuizQuestion, mode: ScriptMode) -> String {
        var lines: [String] = []
        lines.append("題目：\(q.prompt)")
        if let src = q.sourceText, !src.isEmpty {
            lines.append("原文：\(src)")
        }
        if let answer = correctAnswerSummary(for: q, mode: .traditional) {
            lines.append(answer)
        }
        lines.append("原有解析：\(q.explanation)")
        return lines.joined(separator: "\n").localizedScript(mode)
    }

    // MARK: - Bookmarks Section (我的收藏)

    private func bookmarksSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "我的收藏".localizedScript(mode),
                subtitle: "已收藏 \(totalBookmarks) 項重點資料".localizedScript(mode)
            )

            // Tab selector chips
            HStack(spacing: 8) {
                ForEach(BookmarkTab.allCases) { tab in
                    let isSelected = selectedBookmarkTab == tab
                    let count: Int = {
                        switch tab {
                        case .texts: return bookmarkedTexts.count
                        case .lexicon: return bookmarkedLexicon.count
                        case .quotes: return bookmarkedQuotes.count
                        }
                    }()

                    Button {
                        FeedbackService.shared.playTap()
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                            selectedBookmarkTab = tab
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 12, weight: .bold))
                            Text("\(tab.label.localizedScript(mode)) (\(count))")
                                .font(DuoFont.captionBold)
                        }
                        .foregroundStyle(isSelected ? .white : DuoColor.inkSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(
                            Capsule()
                                .fill(isSelected ? DuoColor.skyBlue : DuoColor.cardSurface)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? DuoColor.skyBlueLip : DuoColor.cardBorder, lineWidth: 1.5)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            switch selectedBookmarkTab {
            case .texts:
                bookmarkedTextsList(mode: mode)
            case .lexicon:
                bookmarkedLexiconList(mode: mode)
            case .quotes:
                bookmarkedQuotesList(mode: mode)
            }
        }
    }

    @ViewBuilder
    private func bookmarkedTextsList(mode: ScriptMode) -> some View {
        let items = bookmarkedTexts
        if items.isEmpty {
            bookmarkEmptyCard(
                message: "仲未收藏範文，去「範文閣」點右上角星號就可以快速溫習！".localizedScript(mode)
            )
        } else {
            VStack(spacing: 10) {
                ForEach(items) { text in
                    NavigationLink {
                        TextDetailView(text: text)
                    } label: {
                        DuoCard(padding: 14) {
                            HStack(spacing: 12) {
                                Text(String(format: "%02d", text.order))
                                    .font(DuoFont.headline)
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(DuoColor.skyBlue)
                                    )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(text.title.localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                    Text("\(text.dynasty) · \(text.author)".localizedScript(mode))
                                        .font(DuoFont.caption)
                                        .foregroundStyle(DuoColor.inkSecondary)
                                }

                                Spacer()

                                Button {
                                    FeedbackService.shared.playTap()
                                    progress.toggleBookmarkText(text.id)
                                } label: {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(DuoColor.sunGold)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(DuoColor.inkTertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func bookmarkedLexiconList(mode: ScriptMode) -> some View {
        let items = bookmarkedLexicon
        if items.isEmpty {
            DuoCard(padding: 16) {
                VStack(spacing: 12) {
                    Text("仲未收藏重點字詞，去「詞庫速查」將常錯實詞虛詞加入清單啦！".localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .multilineTextAlignment(.center)
                    NavigationLink {
                        LexiconView()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                            Text("前往文言詞庫速查".localizedScript(mode))
                        }
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.skyBlueText)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            VStack(spacing: 10) {
                ForEach(items) { entry in
                    DuoCard(padding: 14) {
                        HStack(alignment: .top, spacing: 12) {
                            Text(entry.word)
                                .font(DuoFont.classical(size: 28, weight: .bold))
                                .foregroundStyle(DuoColor.featherGreenText)
                                .frame(width: 48, height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(DuoColor.featherGreenSoft)
                                )

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    DuoBadgeTag(
                                        entry.category.localizedScript(mode),
                                        color: DuoColor.skyBlueText,
                                        backgroundColor: DuoColor.skyBlueSoft
                                    )
                                    Text("\(entry.jyutping) · \(entry.pinyin)")
                                        .font(DuoFont.caption)
                                        .foregroundStyle(DuoColor.inkSecondary)
                                }
                                if let firstSense = entry.senses.first {
                                    Text(firstSense.meaning.localizedScript(mode))
                                        .font(DuoFont.callout)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .lineLimit(2)
                                }
                            }

                            Spacer(minLength: 4)

                            HStack(spacing: 6) {
                                SpeechButton(text: entry.word, compact: true)
                                Button {
                                    FeedbackService.shared.playTap()
                                    progress.toggleBookmarkLexicon(entry.id)
                                } label: {
                                    Image(systemName: "bookmark.fill")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(DuoColor.sunGold)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                NavigationLink {
                    LexiconView()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "character.book.closed.fill")
                        Text("瀏覽完整文言詞庫".localizedScript(mode))
                    }
                    .font(DuoFont.callout)
                    .foregroundStyle(DuoColor.skyBlueText)
                    .padding(.vertical, 6)
                }
            }
        }
    }

    @ViewBuilder
    private func bookmarkedQuotesList(mode: ScriptMode) -> some View {
        let items = bookmarkedQuotes
        if items.isEmpty {
            bookmarkEmptyCard(
                message: "仲未收藏寫作金句，去「專項 → 卷二寫作素材」收藏萬用名句啦！".localizedScript(mode)
            )
        } else {
            VStack(spacing: 10) {
                ForEach(items) { quote in
                    DuoCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                DuoBadgeTag(
                                    quote.theme.localizedScript(mode),
                                    color: DuoColor.royalPurpleText,
                                    backgroundColor: DuoColor.royalPurpleSoft
                                )
                                Text(quote.author.localizedScript(mode))
                                    .font(DuoFont.captionBold)
                                    .foregroundStyle(DuoColor.inkSecondary)
                                Spacer()
                                Button {
                                    FeedbackService.shared.playTap()
                                    progress.toggleBookmarkQuote(quote.id)
                                } label: {
                                    Image(systemName: "bookmark.fill")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(DuoColor.sunGold)
                                }
                                .buttonStyle(.plain)
                            }

                            Text("「\(quote.quote.localizedScript(mode))」")
                                .font(DuoFont.classical(size: 18, weight: .semibold))
                                .foregroundStyle(DuoColor.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(quote.sampleSentence.localizedScript(mode))
                                .font(DuoFont.caption)
                                .foregroundStyle(DuoColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(spacing: 10) {
                                SpeechButton(text: quote.quote, label: "朗讀金句".localizedScript(mode))

                                Button {
                                    copyQuote(quote, mode: mode)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: copiedQuoteId == quote.id ? "checkmark" : "doc.on.doc")
                                            .font(.system(size: 12, weight: .bold))
                                        Text((copiedQuoteId == quote.id ? "已複製" : "複製金句").localizedScript(mode))
                                            .font(DuoFont.captionBold)
                                    }
                                    .foregroundStyle(copiedQuoteId == quote.id ? DuoColor.featherGreenText : DuoColor.inkSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(copiedQuoteId == quote.id ? DuoColor.featherGreenSoft : DuoColor.subtleSurface)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    private func bookmarkEmptyCard(message: String) -> some View {
        DuoCard(padding: 18) {
            Text(message)
                .font(DuoFont.callout)
                .foregroundStyle(DuoColor.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func copyQuote(_ quote: WritingQuote, mode: ScriptMode) {
        let formatted = "\(quote.quote)——\(quote.author)".localizedScript(mode)
        #if canImport(UIKit)
        UIPasteboard.general.string = formatted
        #endif
        FeedbackService.shared.playTap()
        withAnimation(.easeInOut(duration: 0.2)) {
            copiedQuoteId = quote.id
        }
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            await MainActor.run {
                if copiedQuoteId == quote.id {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        copiedQuoteId = nil
                    }
                }
            }
        }
    }
}
