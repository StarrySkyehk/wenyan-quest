import SwiftUI

private enum TextDetailTab: String, CaseIterable, Identifiable {
    case read = "原文精讀"
    case focus = "考點重點"
    case quiz = "練習測驗"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .read: return "book.fill"
        case .focus: return "lightbulb.fill"
        case .quiz: return "bolt.fill"
        }
    }
}

struct TextDetailView: View {
    let text: PrescribedText

    private let progress = ProgressStore.shared

    @State private var selectedTab: TextDetailTab = .read
    @State private var showAllTranslations: Bool = false
    @State private var expandedTranslationIds: Set<String> = []
    @State private var expandedGlossIds: Set<String> = []
    @State private var selectedGlossItem: TextDetailGlossSelection?
    @State private var showQuiz: Bool = false
    @State private var showAITutor: Bool = false

    private var accentHex: String {
        switch text.category {
        case "語錄與諸子": return "58CC02"
        case "史傳表議": return "1CB0F6"
        case "山水遊記": return "00C2A8"
        case "唐詩宋詞": return "CE82FF"
        default: return "FF9600"
        }
    }

    private var accentColor: Color { Color(hex: accentHex) }
    private var accentLip: Color { DuoColor.lipColor(forHex: accentHex) }
    private var accentSoft: Color { DuoColor.softColor(forHex: accentHex) }

    var body: some View {
        let mode = progress.scriptMode

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerCard(mode: mode)

                segmentedSwitcher(mode: mode)

                switch selectedTab {
                case .read:
                    readingSection(mode: mode)
                case .focus:
                    examFocusSection(mode: mode)
                case .quiz:
                    quizOverviewSection(mode: mode)
                }
            }
            .padding(DuoLayout.screenPadding)
            .padding(.bottom, 32)
        }
        .background(DuoColor.canvasBackground)
        .navigationTitle(text.title.localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 10) {
                    accentQuickToggle(mode: mode)

                    Button {
                        FeedbackService.shared.playMatch()
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                            progress.toggleBookmarkText(text.id)
                        }
                    } label: {
                        let bookmarked = progress.bookmarkedTextIds.contains(text.id)
                        Image(systemName: bookmarked ? "star.fill" : "star")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(bookmarked ? DuoColor.sunGold : DuoColor.inkSecondary)
                    }
                    .accessibilityLabel("收藏範文".localizedScript(mode))
                }
            }
        }
        .fullScreenCover(isPresented: $showQuiz) {
            QuizSessionView(
                title: "\(text.title.localizedScript(mode)) · \("闖關".localizedScript(mode))",
                questions: text.questions,
                xpReward: 30,
                unitColorHex: accentHex
            )
        }
        .sheet(isPresented: $showAITutor) {
            AITutorSheet(
                initialContext: "《\(text.title)》（\(text.dynasty) · \(text.author)）\n主旨：\(text.themeSummary)",
                initialPrompt: nil
            )
        }
        .sheet(item: $selectedGlossItem) { item in
            GlossDetailSheet(gloss: item.gloss, contextSentence: item.contextSentence)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Header Card

    private func headerCard(mode: ScriptMode) -> some View {
        let isBookmarked = progress.bookmarkedTextIds.contains(text.id)
        let clozeTotal = text.clozeQuotes.count
        let clozeDone = text.clozeQuotes.filter { progress.masteredClozeIds.contains($0.id) }.count

        return DuoCard(
            borderColor: accentColor.opacity(0.65),
            lipColor: accentLip.opacity(0.55)
        ) {
            VStack(alignment: .leading, spacing: 14) {
                // Top Meta Row
                HStack(spacing: 8) {
                    Text(String(format: "%02d", text.order))
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(accentColor))

                    DuoBadgeTag(
                        text.category.localizedScript(mode),
                        color: DuoColor.inkPrimary,
                        backgroundColor: DuoColor.subtleSurface
                    )

                    DuoBadgeTag(
                        text.examFocusTag.localizedScript(mode),
                        color: DuoColor.coralRedText,
                        backgroundColor: DuoColor.coralRedSoft,
                        systemImage: "flame.fill"
                    )

                    Spacer()

                    if isBookmarked {
                        Image(systemName: "star.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(DuoColor.sunGold)
                    }
                }

                // Title & Author
                VStack(alignment: .leading, spacing: 4) {
                    Text(text.title.localizedScript(mode))
                        .font(DuoFont.title)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("\(text.dynasty) · \(text.author) · \(text.source)".localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkSecondary)
                }

                // Theme Summary Box
                Text(text.themeSummary.localizedScript(mode))
                    .font(DuoFont.body)
                    .foregroundStyle(DuoColor.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(accentSoft)
                    )

                // Quick CTAs
                VStack(spacing: 10) {
                    if !text.clozeQuotes.isEmpty {
                        NavigationLink {
                            ClozePracticeView(text: text)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "text.badge.checkmark")
                                    .font(.system(size: 16, weight: .heavy))
                                Text("名句挖空背誦".localizedScript(mode))
                                    .font(DuoFont.headline)
                                Spacer()
                                Text("\(clozeDone)/\(clozeTotal)")
                                    .font(DuoFont.captionBold)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color.white.opacity(0.26)))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .heavy))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(
                                RoundedRectangle(cornerRadius: DuoLayout.buttonCornerRadius, style: .continuous)
                                    .fill(DuoColor.featherGreen)
                            )
                            .background(
                                RoundedRectangle(cornerRadius: DuoLayout.buttonCornerRadius, style: .continuous)
                                    .fill(DuoColor.featherGreenLip)
                                    .offset(y: 4)
                            )
                            .padding(.bottom, 4)
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 10) {
                        DuoPrimaryButton(
                            "本篇闖關測驗".localizedScript(mode),
                            systemImage: "play.fill",
                            color: DuoColor.skyBlue,
                            lipColor: DuoColor.skyBlueLip,
                            isDisabled: text.questions.isEmpty,
                            verticalPadding: 12
                        ) {
                            showQuiz = true
                        }

                        DuoSecondaryButton(
                            "問 AI 助教".localizedScript(mode),
                            systemImage: "sparkles",
                            borderColor: DuoColor.royalPurple.opacity(0.65),
                            lipColor: DuoColor.royalPurpleLip.opacity(0.55),
                            textColor: DuoColor.royalPurpleText,
                            isFullWidth: false,
                            verticalPadding: 11
                        ) {
                            showAITutor = true
                        }
                    }
                }
            }
        }
    }

    // MARK: - Segmented Switcher

    private func segmentedSwitcher(mode: ScriptMode) -> some View {
        HStack(spacing: 6) {
            ForEach(TextDetailTab.allCases) { tab in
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
                            .fill(isSelected ? accentColor : .clear)
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? accentLip : .clear)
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

    // MARK: - Tab 1: 原文精讀

    private func readingSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Master Translation Toggle Card
            DuoCard(padding: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "character.book.closed.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(DuoColor.skyBlue)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(DuoColor.skyBlueSoft))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("顯示白話語譯".localizedScript(mode))
                            .font(DuoFont.bodyBold)
                            .foregroundStyle(DuoColor.inkPrimary)
                        Text("點擊底線字詞可即時查釋義及發音".localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { showAllTranslations },
                        set: { newValue in
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                showAllTranslations = newValue
                                if !newValue {
                                    expandedTranslationIds.removeAll()
                                }
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(DuoColor.featherGreen)
                }
            }

            // Paragraph Cards
            ForEach(Array(text.paragraphs.enumerated()), id: \.element.id) { index, paragraph in
                paragraphCard(paragraph, index: index, mode: mode)
            }
        }
    }

    private func paragraphCard(_ paragraph: TextParagraph, index: Int, mode: ScriptMode) -> some View {
        let isTranslationOpen = showAllTranslations || expandedTranslationIds.contains(paragraph.id)
        let isGlossOpen = expandedGlossIds.contains(paragraph.id)

        return DuoCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                // Heading & Speech Button
                HStack(alignment: .center, spacing: 8) {
                    Text("\(index + 1)")
                        .font(DuoFont.badge)
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(accentColor))

                    Text(paragraph.heading.localizedScript(mode))
                        .font(DuoFont.headline)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 4)

                    SpeechButton(
                        text: paragraph.original,
                        label: progress.speechAccent.shortLabel.localizedScript(mode),
                        accent: progress.speechAccent,
                        tint: accentColor
                    )
                }

                // Interactive Classical Text
                TappableTextView(
                    text: paragraph.original,
                    glosses: paragraph.glosses,
                    fontSize: 21,
                    lineSpacing: 13,
                    showHint: index == 0,
                    highlightColor: accentColor
                )

                // Action Row for Individual Translation + Gloss List
                HStack(spacing: 10) {
                    Button {
                        FeedbackService.shared.playTap()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            if showAllTranslations {
                                showAllTranslations = false
                                expandedTranslationIds = Set(text.paragraphs.map(\.id)).subtracting([paragraph.id])
                            } else if expandedTranslationIds.contains(paragraph.id) {
                                expandedTranslationIds.remove(paragraph.id)
                            } else {
                                expandedTranslationIds.insert(paragraph.id)
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: isTranslationOpen ? "eye.slash.fill" : "text.alignleft")
                                .font(.system(size: 12, weight: .bold))
                            Text((isTranslationOpen ? "隱藏語譯" : "白話語譯").localizedScript(mode))
                                .font(DuoFont.captionBold)
                        }
                        .foregroundStyle(isTranslationOpen ? DuoColor.skyBlueText : DuoColor.inkSecondary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(
                            Capsule()
                                .fill(isTranslationOpen ? DuoColor.skyBlueSoft : DuoColor.subtleSurface)
                        )
                    }
                    .buttonStyle(.plain)

                    if !paragraph.glosses.isEmpty {
                        Button {
                            FeedbackService.shared.playTap()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                if isGlossOpen {
                                    expandedGlossIds.remove(paragraph.id)
                                } else {
                                    expandedGlossIds.insert(paragraph.id)
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "list.bullet.rectangle.fill")
                                    .font(.system(size: 12, weight: .bold))
                                Text("\("重點字詞".localizedScript(mode)) (\(paragraph.glosses.count))")
                                    .font(DuoFont.captionBold)
                                Image(systemName: isGlossOpen ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .heavy))
                            }
                            .foregroundStyle(isGlossOpen ? DuoColor.featherGreenText : DuoColor.inkSecondary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(isGlossOpen ? DuoColor.featherGreenSoft : DuoColor.subtleSurface)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }

                // Collapsible Vernacular Translation
                if isTranslationOpen {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "quote.bubble.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(DuoColor.skyBlueText)
                            Text("白話語譯".localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.skyBlueText)
                        }
                        Text(paragraph.translation.localizedScript(mode))
                            .font(DuoFont.body)
                            .foregroundStyle(DuoColor.inkPrimary)
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.skyBlueSoft)
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // Expandable Gloss Word List
                if isGlossOpen && !paragraph.glosses.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(paragraph.glosses) { gloss in
                            let posColors = DuoColor.color(forPOS: gloss.pos)
                            Button {
                                FeedbackService.shared.playTap()
                                selectedGlossItem = TextDetailGlossSelection(
                                    gloss: gloss,
                                    contextSentence: paragraph.original
                                )
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Text(gloss.word.localizedScript(mode))
                                        .font(DuoFont.classical(size: 19, weight: .bold))
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .frame(minWidth: 42, alignment: .leading)

                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            DuoBadgeTag(
                                                gloss.pos.localizedScript(mode),
                                                color: posColors.text,
                                                backgroundColor: posColors.soft
                                            )
                                            Text(gloss.meaning.localizedScript(mode))
                                                .font(DuoFont.callout)
                                                .foregroundStyle(DuoColor.inkPrimary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        if let note = gloss.note, !note.isEmpty {
                                            Text(note.localizedScript(mode))
                                                .font(DuoFont.caption)
                                                .foregroundStyle(DuoColor.flameOrangeText)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }

                                    Spacer(minLength: 4)

                                    Image(systemName: "speaker.wave.2")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(DuoColor.inkTertiary)
                                        .padding(.top, 4)
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(DuoColor.subtleSurface)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    // MARK: - Tab 2: 考點重點

    private func examFocusSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Background Card
            DuoCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "scroll.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(DuoColor.skyBlue)
                        Text("寫作背景".localizedScript(mode))
                            .font(DuoFont.sectionTitle)
                            .foregroundStyle(DuoColor.inkPrimary)
                    }

                    Text(text.background.localizedScript(mode))
                        .font(DuoFont.body)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            // Rhetoric Points
            if !text.rhetoricPoints.isEmpty {
                DuoSectionHeader("修辭與寫作手法".localizedScript(mode))

                ForEach(text.rhetoricPoints) { point in
                    DuoCard(
                        borderColor: DuoColor.royalPurple.opacity(0.45),
                        lipColor: DuoColor.royalPurpleLip.opacity(0.4)
                    ) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                DuoBadgeTag(
                                    point.name.localizedScript(mode),
                                    color: DuoColor.royalPurpleText,
                                    backgroundColor: DuoColor.royalPurpleSoft,
                                    systemImage: "sparkles"
                                )
                                Spacer()
                                SpeechButton(text: point.example, tint: DuoColor.royalPurple, compact: true)
                            }

                            Text("「\(point.example.localizedScript(mode))」")
                                .font(DuoFont.classical(size: 18, weight: .semibold))
                                .foregroundStyle(DuoColor.inkPrimary)
                                .lineSpacing(5)
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(DuoColor.subtleSurface)
                                )

                            Text(point.effect.localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkSecondary)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            // Exam Traps (考評局失分陷阱)
            if !text.examTraps.isEmpty {
                DuoSectionHeader("考評局失分陷阱".localizedScript(mode))

                ForEach(Array(text.examTraps.enumerated()), id: \.offset) { idx, trap in
                    DuoCard(
                        backgroundColor: DuoColor.coralRedSoft,
                        borderColor: DuoColor.coralRed.opacity(0.55),
                        lipColor: DuoColor.coralRedLip.opacity(0.45),
                        padding: 14
                    ) {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundStyle(DuoColor.coralRed)
                                .padding(.top, 1)

                            VStack(alignment: .leading, spacing: 3) {
                                Text("\("陷阱".localizedScript(mode)) #\(idx + 1)")
                                    .font(DuoFont.badge)
                                    .foregroundStyle(DuoColor.coralRedText)

                                Text(trap.localizedScript(mode))
                                    .font(DuoFont.body)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .lineSpacing(4)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }

            // Cross-Text Comparison Tips
            DuoCard(
                backgroundColor: DuoColor.sunGoldSoft,
                borderColor: DuoColor.sunGold.opacity(0.75),
                lipColor: DuoColor.sunGoldLip.opacity(0.55)
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.left.arrow.right.circle.fill")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(DuoColor.sunGoldText)
                        Text("跨篇比較攻略".localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(DuoColor.sunGoldText)
                    }

                    Text(text.crossTextTips.localizedScript(mode))
                        .font(DuoFont.body)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Tab 3: 練習測驗

    private func quizOverviewSection(mode: ScriptMode) -> some View {
        let totalQ = text.questions.count
        let attemptedQ = text.questions.filter { progress.srsItems[$0.id] != nil }.count
        let masteredQ = text.questions.filter { (progress.srsItems[$0.id]?.repetitions ?? 0) >= 1 }.count
        let unresolvedMistakes = text.questions.filter {
            if let rec = progress.mistakeRecords[$0.id] { return !rec.resolved }
            return false
        }.count
        let clozeTotal = text.clozeQuotes.count
        let clozeDone = text.clozeQuotes.filter { progress.masteredClozeIds.contains($0.id) }.count

        return VStack(alignment: .leading, spacing: 16) {
            // Mascot Hero Card
            DuoCard(
                backgroundColor: DuoColor.featherGreenSoft,
                borderColor: DuoColor.featherGreen.opacity(0.6),
                lipColor: DuoColor.featherGreenLip.opacity(0.45)
            ) {
                VStack(spacing: 14) {
                    HStack(spacing: 12) {
                        MascotView(mood: masteredQ == totalQ && totalQ > 0 ? .celebrate : .wave, size: 76)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("準備好挑戰本篇？".localizedScript(mode))
                                .font(DuoFont.sectionTitle)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Text("完成測驗可賺取 +30 XP，並自動更新間隔溫習排程！".localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // Stats Row
                    HStack(spacing: 10) {
                        quizStatTile(title: "題目數".localizedScript(mode), value: "\(totalQ)", color: DuoColor.skyBlueText)
                        quizStatTile(title: "已掌握".localizedScript(mode), value: "\(masteredQ)", color: DuoColor.featherGreenText)
                        quizStatTile(title: "待重溫".localizedScript(mode), value: "\(unresolvedMistakes)", color: DuoColor.coralRedText)
                    }

                    DuoProgressBar(
                        progress: totalQ > 0 ? Double(masteredQ) / Double(totalQ) : 0,
                        color: DuoColor.featherGreen,
                        trackColor: DuoColor.cardSurface
                    )

                    DuoPrimaryButton(
                        (attemptedQ > 0 ? "再戰本篇測驗" : "立即開始測驗").localizedScript(mode),
                        systemImage: "play.fill",
                        color: DuoColor.featherGreen,
                        lipColor: DuoColor.featherGreenLip,
                        isDisabled: totalQ == 0
                    ) {
                        showQuiz = true
                    }
                }
            }

            // Cloze Quote Drill Card
            if clozeTotal > 0 {
                DuoCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "text.badge.checkmark")
                                .foregroundStyle(DuoColor.skyBlue)
                            Text("名句挖空背誦".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Spacer()
                            Text("\(clozeDone)/\(clozeTotal)")
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.skyBlueText)
                        }

                        Text("三階漸進練習：選詞填空 → 首字提示 → 無提示默背。".localizedScript(mode))
                            .font(DuoFont.callout)
                            .foregroundStyle(DuoColor.inkSecondary)

                        DuoProgressBar(
                            progress: Double(clozeDone) / Double(clozeTotal),
                            color: DuoColor.skyBlue,
                            height: 12
                        )

                        NavigationLink {
                            ClozePracticeView(text: text)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                Text("進入名句背誦".localizedScript(mode))
                                    .font(DuoFont.headline)
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: DuoLayout.buttonCornerRadius, style: .continuous)
                                    .fill(DuoColor.skyBlue)
                            )
                            .background(
                                RoundedRectangle(cornerRadius: DuoLayout.buttonCornerRadius, style: .continuous)
                                    .fill(DuoColor.skyBlueLip)
                                    .offset(y: 4)
                            )
                            .padding(.bottom, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Question List Preview
            if !text.questions.isEmpty {
                DuoSectionHeader("題庫預覽".localizedScript(mode))

                ForEach(Array(text.questions.enumerated()), id: \.element.id) { idx, q in
                    let mastered = (progress.srsItems[q.id]?.repetitions ?? 0) >= 1
                    let isMistake = progress.mistakeRecords[q.id].map { !$0.resolved } ?? false

                    DuoCard(padding: 13) {
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(idx + 1)")
                                .font(DuoFont.captionBold)
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(
                                    Circle().fill(
                                        mastered ? DuoColor.featherGreen : (isMistake ? DuoColor.coralRed : DuoColor.skyBlue)
                                    )
                                )

                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 6) {
                                    DuoBadgeTag(
                                        q.skillTag.localizedScript(mode),
                                        color: DuoColor.skyBlueText,
                                        backgroundColor: DuoColor.skyBlueSoft
                                    )
                                    DuoBadgeTag(
                                        questionTypeLabel(q.type).localizedScript(mode),
                                        color: DuoColor.inkSecondary,
                                        backgroundColor: DuoColor.subtleSurface
                                    )
                                }

                                Text(q.prompt.localizedScript(mode))
                                    .font(DuoFont.callout)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .lineLimit(2)
                            }

                            Spacer(minLength: 0)

                            if mastered {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(DuoColor.featherGreen)
                            } else if isMistake {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(DuoColor.coralRed)
                            }
                        }
                    }
                }
            }
        }
    }

    private func quizStatTile(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(DuoFont.sectionTitle)
                .foregroundStyle(color)
            Text(title)
                .font(DuoFont.captionBold)
                .foregroundStyle(DuoColor.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(DuoColor.cardSurface)
        )
    }

    private func accentQuickToggle(mode: ScriptMode) -> some View {
        Button {
            FeedbackService.shared.playTap()
            progress.speechAccent = progress.speechAccent == .cantonese ? .mandarin : .cantonese
        } label: {
            Text(progress.speechAccent.shortLabel.localizedScript(mode))
                .font(DuoFont.badge)
                .foregroundStyle(DuoColor.skyBlueText)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(DuoColor.skyBlueSoft))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切換朗讀口音".localizedScript(mode))
    }

    private func questionTypeLabel(_ type: QuestionType) -> String {
        switch type {
        case .multipleChoice: return "選擇題"
        case .wordOrder: return "語譯拼句"
        case .matchPairs: return "字詞配對"
        case .clozeFill: return "名句填空"
        }
    }
}

private struct TextDetailGlossSelection: Identifiable {
    let gloss: GlossEntry
    let contextSentence: String
    var id: String { "\(gloss.id)|\(contextSentence.prefix(12))" }
}
