import SwiftUI

// MARK: - Interactive Classical Chinese Tappable Reader

struct TappableTextView: View {
    let text: String
    let glosses: [GlossEntry]
    var fontSize: CGFloat = 21
    var lineSpacing: CGFloat = 12
    var showHint: Bool = false
    var highlightColor: Color = DuoColor.featherGreen

    private let progress = ProgressStore.shared
    @State private var selectedGloss: GlossEntry?

    var body: some View {
        let mode = progress.scriptMode
        let tokens = ClassicalTokenizer.tokenize(text: text, glosses: glosses)

        VStack(alignment: .leading, spacing: 10) {
            if showHint && !glosses.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DuoColor.skyBlueText)
                    Text("點擊底線字詞查看釋義與發音".localizedScript(mode))
                        .font(DuoFont.captionBold)
                        .foregroundStyle(DuoColor.inkSecondary)
                }
            }

            ClassicalFlowLayout(lineSpacing: lineSpacing) {
                ForEach(tokens) { token in
                    if let gloss = token.gloss {
                        Button {
                            FeedbackService.shared.playTap()
                            selectedGloss = gloss
                        } label: {
                            TappableGlossWordView(
                                text: token.text.localizedScript(mode),
                                fontSize: fontSize,
                                accentColor: glossAccentColor(for: gloss),
                                isSelected: selectedGloss?.id == gloss.id
                            )
                        }
                        .buttonStyle(.plain)
                        .layoutValue(key: PunctuationRoleKey.self, value: .normal)
                        .accessibilityLabel("\(token.text.localizedScript(mode))，\("點擊查看釋義".localizedScript(mode))")
                        .accessibilityHint(gloss.meaning.localizedScript(mode))
                    } else {
                        Text(token.text.localizedScript(mode))
                            .font(DuoFont.classical(size: fontSize, weight: .medium))
                            .foregroundStyle(DuoColor.inkPrimary)
                            .padding(.vertical, 2)
                            .layoutValue(
                                key: PunctuationRoleKey.self,
                                value: token.isClosingPunctuation
                                    ? .closing
                                    : (token.isOpeningPunctuation ? .opening : .normal)
                            )
                            .accessibilityHidden(false)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheet(item: $selectedGloss) { gloss in
            GlossDetailSheet(gloss: gloss, contextSentence: text)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func glossAccentColor(for gloss: GlossEntry) -> Color {
        if let note = gloss.note, (note.contains("通假") || note.contains("古今")) {
            return DuoColor.skyBlue
        }
        return highlightColor
    }
}

// MARK: - Highlighted Tappable Word Cell

private struct TappableGlossWordView: View {
    let text: String
    let fontSize: CGFloat
    let accentColor: Color
    let isSelected: Bool

    var body: some View {
        Text(text)
            .font(DuoFont.classical(size: fontSize, weight: .semibold))
            .foregroundStyle(isSelected ? DuoColor.inkOnColor : DuoColor.inkPrimary)
            .padding(.horizontal, 1.5)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isSelected ? accentColor : accentColor.opacity(0.11))
            )
            .overlay(alignment: .bottom) {
                if !isSelected {
                    DottedUnderlineShape()
                        .stroke(
                            accentColor,
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2.5, 3])
                        )
                        .frame(height: 2)
                        .padding(.horizontal, 1)
                }
            }
            .contentShape(Rectangle().inset(by: -3))
    }
}

private struct DottedUnderlineShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

// MARK: - Gloss Detail Bottom Sheet

struct GlossDetailSheet: View {
    let gloss: GlossEntry
    var contextSentence: String?

    @Environment(\.dismiss) private var dismiss
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    private var matchedLexiconEntry: LexiconEntry? {
        content.lexicon.first { $0.word == gloss.word }
    }

    var body: some View {
        let mode = progress.scriptMode
        let posColors = DuoColor.color(forPOS: gloss.pos)
        let isBookmarked = matchedLexiconEntry.map { progress.bookmarkedLexiconIds.contains($0.id) } ?? false

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Header Card: Word + Pronunciation + POS
                    DuoCard(
                        borderColor: posColors.main.opacity(0.55),
                        lipColor: posColors.lip.opacity(0.45)
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .center, spacing: 12) {
                                Text(gloss.word.localizedScript(mode))
                                    .font(DuoFont.classical(size: 42, weight: .bold))
                                    .foregroundStyle(DuoColor.inkPrimary)

                                VStack(alignment: .leading, spacing: 6) {
                                    DuoBadgeTag(
                                        gloss.pos.localizedScript(mode),
                                        color: posColors.text,
                                        backgroundColor: posColors.soft
                                    )

                                    if let entry = matchedLexiconEntry {
                                        HStack(spacing: 10) {
                                            Text("粵 \(entry.jyutping)".localizedScript(mode))
                                                .font(DuoFont.captionBold)
                                                .foregroundStyle(DuoColor.inkSecondary)
                                            Text("普 \(entry.pinyin)".localizedScript(mode))
                                                .font(DuoFont.captionBold)
                                                .foregroundStyle(DuoColor.inkSecondary)
                                        }
                                    }
                                }

                                Spacer()
                            }

                            // Pronunciation buttons (Cantonese + Mandarin)
                            HStack(spacing: 10) {
                                SpeechButton(
                                    text: gloss.word,
                                    label: "粵語".localizedScript(mode),
                                    accent: .cantonese,
                                    tint: DuoColor.featherGreen
                                )
                                SpeechButton(
                                    text: gloss.word,
                                    label: "普通話".localizedScript(mode),
                                    accent: .mandarin,
                                    tint: DuoColor.skyBlue
                                )
                            }
                        }
                    }

                    // Meaning Section
                    DuoCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: "book.closed.fill")
                                    .foregroundStyle(DuoColor.featherGreen)
                                Text("字義解釋".localizedScript(mode))
                                    .font(DuoFont.headline)
                                    .foregroundStyle(DuoColor.inkPrimary)
                            }

                            Text(gloss.meaning.localizedScript(mode))
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundStyle(DuoColor.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // Special Note (古今異義 / 通假字 / 詞類活用)
                    if let note = gloss.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        let noteTheme = noteAccent(for: note)
                        DuoCard(
                            backgroundColor: noteTheme.soft,
                            borderColor: noteTheme.main.opacity(0.6),
                            lipColor: noteTheme.lip.opacity(0.45)
                        ) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    Image(systemName: noteTheme.icon)
                                        .font(.system(size: 15, weight: .heavy))
                                        .foregroundStyle(noteTheme.text)
                                    Text(noteTheme.title.localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(noteTheme.text)
                                }

                                Text(note.localizedScript(mode))
                                    .font(DuoFont.body)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    // Linked Dictionary Extra Tip
                    if let entry = matchedLexiconEntry, !entry.trapTip.isEmpty {
                        DuoCard(
                            backgroundColor: DuoColor.sunGoldSoft,
                            borderColor: DuoColor.sunGold.opacity(0.75),
                            lipColor: DuoColor.sunGoldLip.opacity(0.55)
                        ) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    Image(systemName: "lightbulb.fill")
                                        .foregroundStyle(DuoColor.sunGoldText)
                                    Text("DSE 避坑口訣".localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(DuoColor.sunGoldText)
                                }
                                Text(entry.trapTip.localizedScript(mode))
                                    .font(DuoFont.callout)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    // Context Sentence Read-Aloud
                    if let contextSentence, !contextSentence.isEmpty {
                        DuoCard(backgroundColor: DuoColor.subtleSurface) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("原句語境".localizedScript(mode))
                                        .font(DuoFont.captionBold)
                                        .foregroundStyle(DuoColor.inkSecondary)
                                    Spacer()
                                    SpeechButton(
                                        text: contextSentence,
                                        tint: DuoColor.skyBlue,
                                        compact: true
                                    )
                                }

                                Text(contextSentence.localizedScript(mode))
                                    .font(DuoFont.classical(size: 16, weight: .regular))
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .lineSpacing(5)
                            }
                        }
                    }

                    // Bookmark / Study Helper Action
                    if let entry = matchedLexiconEntry {
                        DuoPrimaryButton(
                            (isBookmarked ? "已加入字詞溫習本" : "加入字詞溫習本").localizedScript(mode),
                            systemImage: isBookmarked ? "bookmark.fill" : "bookmark",
                            color: isBookmarked ? DuoColor.sunGold : DuoColor.skyBlue,
                            lipColor: isBookmarked ? DuoColor.sunGoldLip : DuoColor.skyBlueLip,
                            textColor: isBookmarked ? DuoColor.inkOnGold : .white
                        ) {
                            FeedbackService.shared.playMatch()
                            progress.toggleBookmarkLexicon(entry.id)
                        }
                    } else {
                        DuoSecondaryButton(
                            "明白了，繼續閱讀".localizedScript(mode),
                            systemImage: "checkmark.circle.fill",
                            textColor: DuoColor.featherGreenText
                        ) {
                            dismiss()
                        }
                    }
                }
                .padding(DuoLayout.screenPadding)
            }
            .background(DuoColor.canvasBackground)
            .navigationTitle("字詞詳解".localizedScript(mode))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成".localizedScript(mode)) {
                        dismiss()
                    }
                    .font(DuoFont.callout)
                    .foregroundStyle(DuoColor.skyBlueText)
                }
            }
        }
    }

    private func noteAccent(for note: String) -> (title: String, icon: String, main: Color, lip: Color, soft: Color, text: Color) {
        if note.contains("通假") {
            return ("通假字提醒", "arrow.triangle.2.circlepath", DuoColor.royalPurple, DuoColor.royalPurpleLip, DuoColor.royalPurpleSoft, DuoColor.royalPurpleText)
        } else if note.contains("古今") {
            return ("古今異義（高危考點）", "exclamationmark.triangle.fill", DuoColor.coralRed, DuoColor.coralRedLip, DuoColor.coralRedSoft, DuoColor.coralRedText)
        } else if note.contains("活用") || note.contains("使動") || note.contains("意動") {
            return ("詞類活用", "wand.and.stars", DuoColor.flameOrange, DuoColor.flameOrangeLip, DuoColor.flameOrangeSoft, DuoColor.flameOrangeText)
        } else {
            return ("考點備註", "note.text", DuoColor.skyBlue, DuoColor.skyBlueLip, DuoColor.skyBlueSoft, DuoColor.skyBlueText)
        }
    }
}

// MARK: - Longest-Match Tokenizer

private struct ClassicalToken: Identifiable {
    let id: Int
    let text: String
    let gloss: GlossEntry?

    var isOpeningPunctuation: Bool {
        text.count == 1 && "「『（《【〈“‘(".contains(text)
    }

    var isClosingPunctuation: Bool {
        text.count == 1 && "。，、；：！？」』）》】〉”’),.;:!?".contains(text)
    }
}

private enum ClassicalTokenizer {
    static func tokenize(text: String, glosses: [GlossEntry]) -> [ClassicalToken] {
        let chars = Array(text)
        guard !chars.isEmpty else { return [] }

        // Sort glosses by word length descending so multi-character words match first
        let sortedGlosses = glosses
            .filter { !$0.word.isEmpty }
            .sorted { $0.word.count > $1.word.count }

        let glossCharsList = sortedGlosses.map { (gloss: $0, chars: Array($0.word)) }

        var tokens: [ClassicalToken] = []
        var index = 0
        var nextID = 0

        while index < chars.count {
            var matched: (gloss: GlossEntry, length: Int)?

            for candidate in glossCharsList {
                let len = candidate.chars.count
                if index + len <= chars.count {
                    var isMatch = true
                    for offset in 0..<len {
                        if chars[index + offset] != candidate.chars[offset] {
                            isMatch = false
                            break
                        }
                    }
                    if isMatch {
                        matched = (candidate.gloss, len)
                        break
                    }
                }
            }

            if let matched {
                let slice = String(chars[index..<(index + matched.length)])
                tokens.append(ClassicalToken(id: nextID, text: slice, gloss: matched.gloss))
                index += matched.length
                nextID += 1
            } else {
                let ch = chars[index]
                tokens.append(ClassicalToken(id: nextID, text: String(ch), gloss: nil))
                index += 1
                nextID += 1
            }
        }

        return tokens
    }
}

// MARK: - Book-Quality Wrapping Flow Layout for CJK Characters & Glosses

private enum PunctuationRole {
    case normal
    case opening
    case closing
}

private struct PunctuationRoleKey: LayoutValueKey {
    static let defaultValue: PunctuationRole = .normal
}

private struct ClassicalFlowLayout: Layout {
    var lineSpacing: CGFloat = 10
    var itemSpacing: CGFloat = 0.5

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = computeRows(maxWidth: maxWidth, subviews: subviews)

        var totalHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for (idx, row) in rows.enumerated() {
            totalHeight += row.height
            if idx < rows.count - 1 {
                totalHeight += lineSpacing
            }
            maxRowWidth = max(maxRowWidth, row.width)
        }

        return CGSize(
            width: proposal.width ?? maxRowWidth,
            height: totalHeight
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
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

    private struct LayoutItem {
        let index: Int
        let size: CGSize
        let role: PunctuationRole
    }

    private struct LayoutRow {
        var items: [LayoutItem] = []
        var width: CGFloat = 0
        var height: CGFloat = 0

        mutating func append(_ item: LayoutItem, itemSpacing: CGFloat) {
            let added = items.isEmpty ? 0 : itemSpacing
            items.append(item)
            width += added + item.size.width
            height = max(height, item.size.height)
        }

        mutating func popLast(itemSpacing: CGFloat) -> LayoutItem? {
            guard let last = items.popLast() else { return nil }
            if items.isEmpty {
                width = 0
                height = 0
            } else {
                width = max(0, width - last.size.width - itemSpacing)
                height = items.map(\.size.height).max() ?? 0
            }
            return last
        }
    }

    private func computeRows(maxWidth: CGFloat, subviews: Subviews) -> [LayoutRow] {
        guard !subviews.isEmpty else { return [] }

        var rows: [LayoutRow] = []
        var currentRow = LayoutRow()

        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let role = subviews[index][PunctuationRoleKey.self]
            let item = LayoutItem(index: index, size: size, role: role)
            let neededWidth = currentRow.items.isEmpty ? size.width : currentRow.width + itemSpacing + size.width

            if !currentRow.items.isEmpty && neededWidth > maxWidth {
                // Keep closing punctuation attached to the preceding token if possible
                if role == .closing && currentRow.items.count > 1 && currentRow.items.last?.role != .opening {
                    var nextRow = LayoutRow()
                    if let carry = currentRow.popLast(itemSpacing: itemSpacing) {
                        nextRow.append(carry, itemSpacing: itemSpacing)
                    }
                    rows.append(currentRow)
                    nextRow.append(item, itemSpacing: itemSpacing)
                    currentRow = nextRow
                    continue
                }

                // Move trailing opening punctuation onto the next line with the word it opens
                if currentRow.items.last?.role == .opening && currentRow.items.count > 1 {
                    var nextRow = LayoutRow()
                    if let carry = currentRow.popLast(itemSpacing: itemSpacing) {
                        nextRow.append(carry, itemSpacing: itemSpacing)
                    }
                    rows.append(currentRow)
                    nextRow.append(item, itemSpacing: itemSpacing)
                    currentRow = nextRow
                    continue
                }

                rows.append(currentRow)
                currentRow = LayoutRow()
            }

            currentRow.append(item, itemSpacing: itemSpacing)
        }

        if !currentRow.items.isEmpty {
            rows.append(currentRow)
        }

        return rows
    }
}
