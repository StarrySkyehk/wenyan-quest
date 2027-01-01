import SwiftUI

// MARK: - Lexicon Match Pairs Mini-Game

struct MatchPairsGameView: View {
    @Environment(\.dismiss) private var dismiss
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    private let categories = ["全部", "虛詞", "實詞", "古今異義", "通假字", "詞類活用"]
    private let pairsPerRound = 5
    private let xpPerRound = 10

    @State private var selectedCategory: String = "全部"
    @State private var roundEntries: [LexiconEntry] = []
    @State private var leftItems: [MatchTileItem] = []
    @State private var rightItems: [MatchTileItem] = []
    @State private var matchedPairIndices: Set<Int> = []
    @State private var selectedLeftId: String?
    @State private var selectedRightId: String?
    @State private var matchFlashIds: Set<String> = []
    @State private var errorFlashIds: Set<String> = []
    @State private var shakeTrigger: CGFloat = 0
    @State private var isProcessingPair: Bool = false

    // Stats & Timer
    @State private var combo: Int = 0
    @State private var maxCombo: Int = 0
    @State private var mistakesCount: Int = 0
    @State private var roundsCleared: Int = 0
    @State private var totalSessionXP: Int = 0
    @State private var elapsedSeconds: Int = 0
    @State private var isRoundComplete: Bool = false
    @State private var timerTask: Task<Void, Never>?

    init() {}

    private var filteredEntries: [LexiconEntry] {
        if selectedCategory == "全部" {
            return content.lexicon
        }
        return content.lexicon.filter { $0.category == selectedCategory }
    }

    private var formattedTime: String {
        let mins = elapsedSeconds / 60
        let secs = elapsedSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    private var roundAccuracyPercent: Int {
        let attempts = roundEntries.count + mistakesCount
        guard attempts > 0 else { return 100 }
        return Int((Double(roundEntries.count) / Double(attempts) * 100).rounded())
    }

    var body: some View {
        let mode = progress.scriptMode

        ZStack {
            DuoColor.canvasBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                statsStrip(mode: mode)
                categoryFilterBar(mode: mode)

                if roundEntries.isEmpty {
                    ScrollView {
                        DuoEmptyState(
                            title: "此分類暫無足夠詞條".localizedScript(mode),
                            message: "切換其他詞性分類，或返去「全部」繼續挑戰連連看！".localizedScript(mode),
                            mood: .thinking,
                            actionTitle: "玩全部分類".localizedScript(mode)
                        ) {
                            selectedCategory = "全部"
                            startNewRound()
                        }
                        .padding(.top, 36)
                    }
                } else if isRoundComplete {
                    roundCompleteView(mode: mode)
                } else {
                    gameBoardView(mode: mode)
                }
            }

            if isRoundComplete {
                ConfettiView(isActive: true, particleCount: 72, duration: 3.0)
            }
        }
        .navigationTitle("字義連連看".localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if roundEntries.isEmpty {
                startNewRound()
            } else if !isRoundComplete {
                startTimer()
            }
        }
        .onDisappear {
            stopTimer()
        }
        .onChange(of: selectedCategory) { _, _ in
            FeedbackService.shared.playTap()
            startNewRound()
        }
    }

    // MARK: - Top Stats Strip

    private func statsStrip(mode: ScriptMode) -> some View {
        HStack(spacing: 8) {
            miniStatPill(
                icon: "timer",
                value: formattedTime,
                color: DuoColor.skyBlue,
                soft: DuoColor.skyBlueSoft
            )

            miniStatPill(
                icon: "flame.fill",
                value: combo > 0 ? "x\(combo)" : "0",
                color: combo >= 2 ? DuoColor.flameOrange : DuoColor.inkSecondary,
                soft: combo >= 2 ? DuoColor.flameOrangeSoft : DuoColor.subtleSurface
            )

            miniStatPill(
                icon: "trophy.fill",
                value: "\(roundsCleared)",
                color: DuoColor.sunGoldText,
                soft: DuoColor.sunGoldSoft
            )

            Spacer(minLength: 4)

            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .heavy))
                Text("+\(totalSessionXP) XP")
                    .font(DuoFont.badge)
                    .contentTransition(.numericText())
            }
            .foregroundStyle(DuoColor.featherGreenText)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(DuoColor.featherGreenSoft))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(DuoColor.cardSurface)
        .overlay(alignment: .bottom) { Divider() }
    }

    private func miniStatPill(icon: String, value: String, color: Color, soft: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(color)
            Text(value)
                .font(DuoFont.badge)
                .foregroundStyle(color)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(soft))
    }

    // MARK: - Category Filter Chips

    private func categoryFilterBar(mode: ScriptMode) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories, id: \.self) { category in
                    let isSelected = selectedCategory == category
                    Button {
                        if selectedCategory != category {
                            selectedCategory = category
                        }
                    } label: {
                        Text(category.localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(isSelected ? .white : DuoColor.inkSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(isSelected ? DuoColor.featherGreen : DuoColor.cardSurface)
                                    .overlay(
                                        Capsule()
                                            .strokeBorder(
                                                isSelected ? DuoColor.featherGreenLip : DuoColor.cardBorder,
                                                lineWidth: 1.5
                                            )
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(DuoColor.canvasBackground)
    }

    // MARK: - Game Board

    private func gameBoardView(mode: ScriptMode) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                // Progress row
                VStack(spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            MascotView(mood: combo >= 2 ? .celebrate : .happy, size: 38, animated: true)
                            Text(boardHintMessage(mode: mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 6)
                        Text("\(matchedPairIndices.count)/\(roundEntries.count)")
                            .font(DuoFont.stat)
                            .foregroundStyle(DuoColor.featherGreenText)
                            .contentTransition(.numericText())
                    }

                    DuoProgressBar(
                        progress: roundEntries.isEmpty ? 0 : Double(matchedPairIndices.count) / Double(roundEntries.count),
                        color: DuoColor.featherGreen,
                        height: 12
                    )
                }
                .padding(.horizontal, DuoLayout.screenPadding)
                .padding(.top, 4)

                // 2-column matching tiles
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 11) {
                        Text("高頻文言詞".localizedScript(mode))
                            .font(DuoFont.badge)
                            .foregroundStyle(DuoColor.inkTertiary)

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
                                handleTapLeft(item)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 11) {
                        Text("核心釋義".localizedScript(mode))
                            .font(DuoFont.badge)
                            .foregroundStyle(DuoColor.inkTertiary)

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
                                handleTapRight(item)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, DuoLayout.screenPadding)

                // Shuffle / new round button
                DuoSecondaryButton(
                    "換一組詞語".localizedScript(mode),
                    systemImage: "arrow.triangle.2.circlepath",
                    textColor: DuoColor.skyBlueText,
                    isFullWidth: false,
                    verticalPadding: 10
                ) {
                    startNewRound()
                }
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
        }
    }

    private func boardHintMessage(mode: ScriptMode) -> String {
        if combo >= 4 {
            return "連擊 x\(combo)！文言高手勢不可擋！".localizedScript(mode)
        } else if combo >= 2 {
            return "連擊 x\(combo)！保持手風！".localizedScript(mode)
        } else {
            return "配齊 \(roundEntries.count) 組即賺 +\(xpPerRound) XP！".localizedScript(mode)
        }
    }

    // MARK: - Round Complete Celebration View

    private func roundCompleteView(mode: ScriptMode) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                MascotView(mood: .celebrate, size: 120)
                    .padding(.top, 10)

                VStack(spacing: 4) {
                    Text("連連看通關！".localizedScript(mode))
                        .font(DuoFont.hero)
                        .foregroundStyle(DuoColor.sunGoldText)
                    Text("成功配對 \(roundEntries.count) 組高頻詞 · 獲得 +\(xpPerRound) XP".localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkSecondary)
                }

                // Round summary pills
                HStack(spacing: 10) {
                    summaryCard(title: "用時".localizedScript(mode), value: formattedTime, color: DuoColor.skyBlue, soft: DuoColor.skyBlueSoft)
                    summaryCard(title: "最高連擊".localizedScript(mode), value: "x\(maxCombo)", color: DuoColor.flameOrange, soft: DuoColor.flameOrangeSoft)
                    summaryCard(title: "準確率".localizedScript(mode), value: "\(roundAccuracyPercent)%", color: DuoColor.featherGreen, soft: DuoColor.featherGreenSoft)
                }

                // Quick review of the 5 words just matched
                DuoCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "book.closed.fill")
                                .foregroundStyle(DuoColor.featherGreen)
                            Text("本局詞語速記".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                        }

                        ForEach(roundEntries) { entry in
                            HStack(spacing: 10) {
                                Text(entry.word.localizedScript(mode))
                                    .font(DuoFont.classical(size: 20, weight: .bold))
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .frame(width: 44, alignment: .leading)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(shortMeaning(for: entry).localizedScript(mode))
                                        .font(DuoFont.callout)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .lineLimit(2)
                                    Text(
                                        (progress.speechAccent == .cantonese ? entry.jyutping : entry.pinyin)
                                        + " · "
                                        + entry.category.localizedScript(mode)
                                    )
                                    .font(DuoFont.badge)
                                    .foregroundStyle(DuoColor.inkSecondary)
                                }

                                Spacer(minLength: 4)

                                SpeechButton(
                                    text: entry.word,
                                    tint: DuoColor.skyBlue,
                                    compact: true
                                )
                            }
                            .padding(.vertical, 6)
                            .overlay(alignment: .bottom) {
                                if entry.id != roundEntries.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    DuoPrimaryButton(
                        "再來一局 (+\(xpPerRound) XP)".localizedScript(mode),
                        systemImage: "play.fill",
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip
                    ) {
                        startNewRound()
                    }

                    DuoSecondaryButton(
                        "返回溫習".localizedScript(mode),
                        textColor: DuoColor.inkSecondary
                    ) {
                        dismiss()
                    }
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, DuoLayout.screenPadding)
        }
    }

    private func summaryCard(title: String, value: String, color: Color, soft: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(DuoFont.badge)
                .foregroundStyle(DuoColor.inkSecondary)
            Text(value)
                .font(DuoFont.sectionTitle)
                .foregroundStyle(color)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(soft)
        )
    }

    // MARK: - Game Mechanics

    private func startNewRound() {
        stopTimer()
        let pool = filteredEntries.shuffled()
        let picked = Array(pool.prefix(pairsPerRound))

        roundEntries = picked
        leftItems = picked.enumerated().map { idx, entry in
            MatchTileItem(
                id: "ML_\(idx)_\(entry.id)",
                pairIndex: idx,
                text: entry.word,
                subtitle: entry.category
            )
        }.shuffled()

        rightItems = picked.enumerated().map { idx, entry in
            MatchTileItem(
                id: "MR_\(idx)_\(entry.id)",
                pairIndex: idx,
                text: shortMeaning(for: entry)
            )
        }.shuffled()

        matchedPairIndices = []
        selectedLeftId = nil
        selectedRightId = nil
        matchFlashIds = []
        errorFlashIds = []
        shakeTrigger = 0
        isProcessingPair = false
        combo = 0
        maxCombo = 0
        mistakesCount = 0
        elapsedSeconds = 0
        isRoundComplete = false

        if !picked.isEmpty {
            startTimer()
        }
    }

    private func shortMeaning(for entry: LexiconEntry) -> String {
        guard let first = entry.senses.first?.meaning, !first.isEmpty else {
            return entry.trapTip
        }
        // Keep tile labels crisp & scannable on narrow iPhones.
        if first.count <= 18 {
            return first
        }
        let separators: Set<Character> = ["；", "。", "，"]
        if let cutIdx = first.firstIndex(where: { separators.contains($0) }) {
            let prefix = String(first[..<cutIdx])
            if prefix.count >= 2 && prefix.count <= 20 {
                return prefix
            }
        }
        return String(first.prefix(18)) + "…"
    }

    private func handleTapLeft(_ item: MatchTileItem) {
        guard !isProcessingPair, !matchedPairIndices.contains(item.pairIndex) else { return }
        FeedbackService.shared.playTap()
        selectedLeftId = (selectedLeftId == item.id) ? nil : item.id
        evaluateSelectionIfReady()
    }

    private func handleTapRight(_ item: MatchTileItem) {
        guard !isProcessingPair, !matchedPairIndices.contains(item.pairIndex) else { return }
        FeedbackService.shared.playTap()
        selectedRightId = (selectedRightId == item.id) ? nil : item.id
        evaluateSelectionIfReady()
    }

    private func evaluateSelectionIfReady() {
        guard let leftId = selectedLeftId,
              let rightId = selectedRightId,
              let leftItem = leftItems.first(where: { $0.id == leftId }),
              let rightItem = rightItems.first(where: { $0.id == rightId }) else {
            return
        }

        isProcessingPair = true

        if leftItem.pairIndex == rightItem.pairIndex {
            FeedbackService.shared.playMatch()
            combo += 1
            maxCombo = max(maxCombo, combo)

            withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                matchFlashIds = [leftItem.id, rightItem.id]
            }

            Task {
                try? await Task.sleep(for: .milliseconds(280))
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        matchedPairIndices.insert(leftItem.pairIndex)
                        matchFlashIds.removeAll()
                        selectedLeftId = nil
                        selectedRightId = nil
                        isProcessingPair = false
                    }

                    if matchedPairIndices.count == roundEntries.count && !roundEntries.isEmpty {
                        finishRound()
                    }
                }
            }
        } else {
            FeedbackService.shared.playWrong()
            combo = 0
            mistakesCount += 1
            errorFlashIds = [leftItem.id, rightItem.id]
            withAnimation(.easeInOut(duration: 0.34)) {
                shakeTrigger += 1
            }

            Task {
                try? await Task.sleep(for: .milliseconds(420))
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        errorFlashIds.removeAll()
                        selectedLeftId = nil
                        selectedRightId = nil
                        isProcessingPair = false
                    }
                }
            }
        }
    }

    private func finishRound() {
        stopTimer()
        roundsCleared += 1
        totalSessionXP += xpPerRound
        awardMatchXP(xpPerRound)
        FeedbackService.shared.playLessonComplete()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            isRoundComplete = true
        }
    }

    /// Awards mini-game XP & updates daily streak safely without polluting `completedLessonIds`.
    private func awardMatchXP(_ amount: Int) {
        let now = Date()
        let todayKey = ProgressStore.dayKey(for: now)
        let yesterdayKey = ProgressStore.dayKey(
            for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now
        )

        if progress.lastActiveDayKey != todayKey {
            if progress.lastActiveDayKey == yesterdayKey {
                progress.streakDays += 1
            } else {
                progress.streakDays = 1
            }
            progress.lastActiveDayKey = todayKey
            progress.todayXP = 0
        } else if progress.streakDays == 0 {
            progress.streakDays = 1
        }

        if progress.streakDays > progress.longestStreak {
            progress.longestStreak = progress.streakDays
        }

        progress.activeDayKeys.insert(todayKey)
        progress.xp += amount
        progress.todayXP += amount
        progress.weeklyXP[todayKey] = (progress.weeklyXP[todayKey] ?? 0) + amount
    }

    private func startTimer() {
        stopTimer()
        timerTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { break }
                await MainActor.run {
                    elapsedSeconds += 1
                }
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }
}
