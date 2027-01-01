import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

private enum WritingTab: String, CaseIterable, Identifiable {
    case frameworks = "高分框架"
    case quotes = "名言金句"
    case drills = "審題立意"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .frameworks: return "list.number"
        case .quotes: return "quote.bubble.fill"
        case .drills: return "target"
        }
    }
}

private struct WritingQuizLaunch: Identifiable {
    let id = UUID()
    let title: String
    let questions: [QuizQuestion]
}

private struct WritingAITutorLaunch: Identifiable {
    let id = UUID()
    let context: String
    let prompt: String
}

struct WritingDetailView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    @State private var selectedTab: WritingTab = .frameworks
    @State private var selectedQuoteTheme: String = "全部"
    @State private var copiedQuoteId: String? = nil
    @State private var revealedDrillIds: Set<String> = []
    @State private var quizLaunch: WritingQuizLaunch? = nil
    @State private var aiTutorLaunch: WritingAITutorLaunch? = nil

    private var library: WritingLibrary { content.writingLibrary }

    private var availableThemes: [String] {
        var seen: Set<String> = []
        var list: [String] = ["全部"]
        for q in library.quotes {
            if !seen.contains(q.theme) {
                seen.insert(q.theme)
                list.append(q.theme)
            }
        }
        list.append("已收藏")
        return list
    }

    private var filteredQuotes: [WritingQuote] {
        if selectedQuoteTheme == "全部" {
            return library.quotes
        } else if selectedQuoteTheme == "已收藏" {
            return library.quotes.filter { progress.bookmarkedQuoteIds.contains($0.id) }
        } else {
            return library.quotes.filter { $0.theme == selectedQuoteTheme }
        }
    }

    var body: some View {
        let mode = progress.scriptMode

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Header Summary Card
                DuoCard(
                    backgroundColor: DuoColor.coralRedSoft,
                    borderColor: DuoColor.coralRed.opacity(0.55),
                    lipColor: DuoColor.coralRedLip.opacity(0.45),
                    padding: 14
                ) {
                    HStack(spacing: 12) {
                        MascotView(mood: .study, size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("卷二寫作穩 3 兵器庫".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Text("背熟萬用框架、即抄名言例句、練精審題立意，下筆更有自信！".localizedScript(mode))
                                .font(DuoFont.caption)
                                .foregroundStyle(DuoColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                // 3-Tab Switcher
                tabSwitcher(mode: mode)

                switch selectedTab {
                case .frameworks:
                    frameworksSection(mode: mode)
                case .quotes:
                    quotesSection(mode: mode)
                case .drills:
                    drillsSection(mode: mode)
                }
            }
            .padding(DuoLayout.screenPadding)
            .padding(.bottom, 28)
        }
        .background(DuoColor.canvasBackground)
        .navigationTitle("寫作素材與審題".localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $quizLaunch) { launch in
            QuizSessionView(
                title: launch.title,
                questions: launch.questions,
                xpReward: 20,
                unitColorHex: "FF4B4B"
            )
        }
        .sheet(item: $aiTutorLaunch) { launch in
            AITutorSheet(
                initialContext: launch.context,
                initialPrompt: launch.prompt
            )
        }
    }

    // MARK: - Tab Switcher

    private func tabSwitcher(mode: ScriptMode) -> some View {
        HStack(spacing: 6) {
            ForEach(WritingTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    FeedbackService.shared.playTap()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 13, weight: .heavy))
                        Text(tab.rawValue.localizedScript(mode))
                            .font(DuoFont.callout)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(isSelected ? .white : DuoColor.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? DuoColor.coralRed : .clear)
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? DuoColor.coralRedLip : .clear)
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

    // MARK: - Tab 1: 高分框架

    private func frameworksSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(library.frameworks) { fw in
                DuoCard(
                    borderColor: DuoColor.skyBlue.opacity(0.45),
                    lipColor: DuoColor.skyBlueLip.opacity(0.4)
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            DuoBadgeTag(
                                fw.genre.localizedScript(mode),
                                color: DuoColor.skyBlueText,
                                backgroundColor: DuoColor.skyBlueSoft,
                                systemImage: "doc.richtext.fill"
                            )
                            Spacer()
                            Text("\(fw.structure.count) \("段結構".localizedScript(mode))")
                                .font(DuoFont.badge)
                                .foregroundStyle(DuoColor.inkTertiary)
                        }

                        Text(fw.title.localizedScript(mode))
                            .font(DuoFont.sectionTitle)
                            .foregroundStyle(DuoColor.inkPrimary)

                        Text(fw.summary.localizedScript(mode))
                            .font(DuoFont.callout)
                            .foregroundStyle(DuoColor.inkSecondary)

                        // Numbered Structure List
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(fw.structure.enumerated()), id: \.offset) { idx, part in
                                HStack(alignment: .top, spacing: 10) {
                                    Text("\(idx + 1)")
                                        .font(DuoFont.badge)
                                        .foregroundStyle(.white)
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(DuoColor.skyBlue))
                                        .padding(.top, 1)

                                    Text(part.localizedScript(mode))
                                        .font(DuoFont.body)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .lineSpacing(3)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(DuoColor.subtleSurface)
                        )

                        // Golden Tip Box
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "lightbulb.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(DuoColor.sunGoldText)
                                .padding(.top, 1)

                            Text(fw.tip.localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(DuoColor.sunGoldSoft)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: 名言金句

    private func quotesSection(mode: ScriptMode) -> some View {
        let quotes = filteredQuotes

        return VStack(alignment: .leading, spacing: 14) {
            // Theme Filter Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(availableThemes, id: \.self) { theme in
                        let isSelected = selectedQuoteTheme == theme
                        let isSavedChip = theme == "已收藏"
                        let mainColor = isSavedChip ? DuoColor.sunGold : DuoColor.coralRed
                        let lipColor = isSavedChip ? DuoColor.sunGoldLip : DuoColor.coralRedLip

                        Button {
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                selectedQuoteTheme = theme
                            }
                        } label: {
                            HStack(spacing: 4) {
                                if isSavedChip {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 11, weight: .heavy))
                                }
                                Text(theme.localizedScript(mode))
                                    .font(DuoFont.callout)
                            }
                            .foregroundStyle(isSelected ? .white : DuoColor.inkPrimary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(isSelected ? mainColor : DuoColor.cardSurface)
                                    .overlay(
                                        Capsule()
                                            .strokeBorder(isSelected ? lipColor : DuoColor.cardBorder, lineWidth: 1.8)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
            }

            if quotes.isEmpty {
                DuoEmptyState(
                    title: "未有收藏金句".localizedScript(mode),
                    message: "點擊金句右上角嘅星星，建立你嘅專屬考場金句袋！".localizedScript(mode),
                    mood: .wave,
                    actionTitle: "顯示全部金句".localizedScript(mode)
                ) {
                    selectedQuoteTheme = "全部"
                }
            } else {
                LazyVStack(spacing: 14) {
                    ForEach(quotes) { item in
                        quoteCard(item, mode: mode)
                    }
                }
            }
        }
    }

    private func quoteCard(_ item: WritingQuote, mode: ScriptMode) -> some View {
        let isBookmarked = progress.bookmarkedQuoteIds.contains(item.id)
        let isCopied = copiedQuoteId == item.id

        return DuoCard(
            borderColor: isBookmarked ? DuoColor.sunGold.opacity(0.8) : DuoColor.cardBorder,
            lipColor: isBookmarked ? DuoColor.sunGoldLip.opacity(0.55) : DuoColor.cardLip
        ) {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 8) {
                    DuoBadgeTag(
                        item.theme.localizedScript(mode),
                        color: DuoColor.flameOrangeText,
                        backgroundColor: DuoColor.flameOrangeSoft
                    )
                    Text(item.author.localizedScript(mode))
                        .font(DuoFont.captionBold)
                        .foregroundStyle(DuoColor.inkSecondary)

                    Spacer()

                    SpeechButton(text: item.quote, tint: DuoColor.skyBlue, compact: true)

                    Button {
                        FeedbackService.shared.playMatch()
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                            progress.toggleBookmarkQuote(item.id)
                        }
                    } label: {
                        Image(systemName: isBookmarked ? "star.fill" : "star")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(isBookmarked ? DuoColor.sunGold : DuoColor.inkTertiary)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(isBookmarked ? DuoColor.sunGoldSoft : DuoColor.subtleSurface))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("收藏金句".localizedScript(mode))
                }

                Text("「\(item.quote.localizedScript(mode))」")
                    .font(DuoFont.classical(size: 20, weight: .bold))
                    .foregroundStyle(DuoColor.inkPrimary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)

                Text(item.usage.localizedScript(mode))
                    .font(DuoFont.callout)
                    .foregroundStyle(DuoColor.inkSecondary)

                // Ready-to-use Sample Sentence
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("即用例句示範".localizedScript(mode))
                            .font(DuoFont.badge)
                            .foregroundStyle(DuoColor.featherGreenText)
                        Spacer()
                        Button {
                            copyText(item.sampleSentence.localizedScript(mode), id: item.id)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 11, weight: .bold))
                                Text((isCopied ? "已複製！" : "複製例句").localizedScript(mode))
                                    .font(DuoFont.badge)
                            }
                            .foregroundStyle(isCopied ? DuoColor.featherGreenText : DuoColor.skyBlueText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(DuoColor.cardSurface))
                        }
                        .buttonStyle(.plain)
                    }

                    Text(item.sampleSentence.localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DuoColor.featherGreenSoft)
                )
            }
        }
    }

    // MARK: - Tab 3: 審題立意

    private func drillsSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(library.topicDrills) { drill in
                let isRevealed = revealedDrillIds.contains(drill.id)
                let doneCount = drill.questions.filter { (progress.srsItems[$0.id]?.repetitions ?? 0) >= 1 }.count

                DuoCard(
                    borderColor: DuoColor.royalPurple.opacity(0.45),
                    lipColor: DuoColor.royalPurpleLip.opacity(0.4)
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            DuoBadgeTag(
                                drill.genre.localizedScript(mode),
                                color: DuoColor.royalPurpleText,
                                backgroundColor: DuoColor.royalPurpleSoft
                            )
                            Spacer()
                            Text("\(doneCount)/\(drill.questions.count) \("題".localizedScript(mode))")
                                .font(DuoFont.badge)
                                .foregroundStyle(DuoColor.inkTertiary)
                        }

                        Text(drill.topic.localizedScript(mode))
                            .font(DuoFont.title)
                            .foregroundStyle(DuoColor.inkPrimary)

                        // Spoiler Reveal for Good Angle
                        if isRevealed {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    HStack(spacing: 5) {
                                        Image(systemName: "lightbulb.fill")
                                            .foregroundStyle(DuoColor.sunGoldText)
                                        Text("穩 3 高分立意角度".localizedScript(mode))
                                            .font(DuoFont.captionBold)
                                            .foregroundStyle(DuoColor.sunGoldText)
                                    }
                                    Spacer()
                                    Button {
                                        FeedbackService.shared.playTap()
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                            _ = revealedDrillIds.remove(drill.id)
                                        }
                                    } label: {
                                        Text("收起".localizedScript(mode))
                                            .font(DuoFont.badge)
                                            .foregroundStyle(DuoColor.inkSecondary)
                                    }
                                    .buttonStyle(.plain)
                                }

                                Text(drill.goodAngle.localizedScript(mode))
                                    .font(DuoFont.body)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .lineSpacing(5)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(DuoColor.sunGoldSoft)
                            )
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        } else {
                            Button {
                                FeedbackService.shared.playTap()
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                    _ = revealedDrillIds.insert(drill.id)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "eye.fill")
                                        .font(.system(size: 14, weight: .bold))
                                    Text("先自己諗下，再點擊揭曉立意角度".localizedScript(mode))
                                        .font(DuoFont.callout)
                                    Spacer()
                                }
                                .foregroundStyle(DuoColor.sunGoldText)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(DuoColor.sunGoldSoft)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(DuoColor.sunGold.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        // Action Buttons
                        HStack(spacing: 10) {
                            DuoPrimaryButton(
                                "練習審題".localizedScript(mode),
                                systemImage: "play.fill",
                                color: DuoColor.featherGreen,
                                lipColor: DuoColor.featherGreenLip,
                                isDisabled: drill.questions.isEmpty,
                                verticalPadding: 11
                            ) {
                                quizLaunch = WritingQuizLaunch(
                                    title: "\(drill.topic.localizedScript(mode)) · \("審題訓練".localizedScript(mode))",
                                    questions: drill.questions
                                )
                            }

                            DuoSecondaryButton(
                                "AI 點評段落".localizedScript(mode),
                                systemImage: "sparkles",
                                borderColor: DuoColor.royalPurple.opacity(0.6),
                                lipColor: DuoColor.royalPurpleLip.opacity(0.5),
                                textColor: DuoColor.royalPurpleText,
                                isFullWidth: false,
                                verticalPadding: 10
                            ) {
                                aiTutorLaunch = WritingAITutorLaunch(
                                    context: "HKDSE 卷二題目：\(drill.topic)（\(drill.genre)）",
                                    prompt: "我寫咗一段關於「\(drill.topic)」嘅段落，請用穩拿 Level 3 嘅標準幫我點評（扣題、結構、詞彙升級）：\n".localizedScript(mode)
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private func copyText(_ text: String, id: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #endif
        FeedbackService.shared.playMatch()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
            copiedQuoteId = id
        }
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            await MainActor.run {
                if copiedQuoteId == id {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        copiedQuoteId = nil
                    }
                }
            }
        }
    }
}
