import SwiftUI

struct LexiconView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    @State private var searchText: String = ""
    @State private var selectedCategory: String

    private let categories: [String] = [
        "全部",
        "虛詞",
        "實詞",
        "一詞多義",
        "古今異義",
        "通假字",
        "詞類活用",
        "已收藏"
    ]

    init(initialCategory: String = "全部") {
        _selectedCategory = State(initialValue: initialCategory)
    }

    private var filteredEntries: [LexiconEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return content.lexicon.filter { entry in
            let matchesCategory: Bool
            if selectedCategory == "全部" {
                matchesCategory = true
            } else if selectedCategory == "已收藏" {
                matchesCategory = progress.bookmarkedLexiconIds.contains(entry.id)
            } else {
                matchesCategory = entry.category == selectedCategory
            }

            guard matchesCategory else { return false }
            guard !query.isEmpty else { return true }

            if entry.word.lowercased().contains(query)
                || entry.word.localizedScript(.simplified).lowercased().contains(query)
                || entry.jyutping.lowercased().contains(query)
                || entry.pinyin.lowercased().contains(query)
                || entry.category.lowercased().contains(query)
                || entry.trapTip.lowercased().contains(query)
                || entry.trapTip.localizedScript(.simplified).lowercased().contains(query) {
                return true
            }

            return entry.senses.contains { sense in
                sense.meaning.lowercased().contains(query)
                    || sense.meaning.localizedScript(.simplified).lowercased().contains(query)
                    || sense.example.lowercased().contains(query)
                    || sense.example.localizedScript(.simplified).lowercased().contains(query)
                    || sense.pos.lowercased().contains(query)
            }
        }
    }

    var body: some View {
        let mode = progress.scriptMode
        let entries = filteredEntries

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Search Bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(DuoColor.inkTertiary)

                    TextField(
                        "搜尋字詞、釋義、粵拼、拼音或避坑提示…".localizedScript(mode),
                        text: $searchText
                    )
                    .font(DuoFont.body)
                    .foregroundStyle(DuoColor.inkPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                    if !searchText.isEmpty {
                        Button {
                            FeedbackService.shared.playTap()
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(DuoColor.inkTertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("清除搜尋".localizedScript(mode))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: DuoLayout.buttonCornerRadius, style: .continuous)
                        .fill(DuoColor.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: DuoLayout.buttonCornerRadius, style: .continuous)
                                .strokeBorder(DuoColor.cardBorder, lineWidth: 2)
                        )
                )

                // Category Filter Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { category in
                            let isSelected = selectedCategory == category
                            let accent = categoryAccent(for: category)
                            let count = categoryCount(for: category)

                            Button {
                                FeedbackService.shared.playTap()
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    selectedCategory = category
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    if category == "已收藏" {
                                        Image(systemName: "bookmark.fill")
                                            .font(.system(size: 11, weight: .heavy))
                                    }
                                    Text(category.localizedScript(mode))
                                        .font(DuoFont.callout)
                                    Text("\(count)")
                                        .font(DuoFont.badge)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(
                                            Capsule()
                                                .fill(isSelected ? Color.white.opacity(0.26) : DuoColor.subtleSurface)
                                        )
                                }
                                .foregroundStyle(isSelected ? .white : DuoColor.inkPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? accent.main : DuoColor.cardSurface)
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(isSelected ? accent.lip : DuoColor.cardBorder, lineWidth: 1.8)
                                        )
                                )
                                .background(
                                    Capsule()
                                        .fill(isSelected ? accent.lip : DuoColor.cardLip)
                                        .offset(y: 2.5)
                                )
                                .padding(.bottom, 2.5)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                }

                // Result Count Header
                HStack {
                    Text(selectedCategory == "全部"
                         ? "全部高頻字詞".localizedScript(mode)
                         : selectedCategory.localizedScript(mode))
                        .font(DuoFont.headline)
                        .foregroundStyle(DuoColor.inkPrimary)

                    Spacer()

                    DuoBadgeTag(
                        "\(entries.count) \("條".localizedScript(mode))",
                        color: DuoColor.jadeTealText,
                        backgroundColor: DuoColor.jadeTealSoft
                    )
                }

                // Cards
                if entries.isEmpty {
                    DuoEmptyState(
                        title: (selectedCategory == "已收藏" ? "未有收藏字詞" : "搵唔到符合嘅字詞").localizedScript(mode),
                        message: (selectedCategory == "已收藏"
                                  ? "點擊字詞卡片右上角嘅書籤，即可加入溫習本！"
                                  : "試下用字詞本身、粵拼、拼音或釋義再搜尋。").localizedScript(mode),
                        mood: selectedCategory == "已收藏" ? .wave : .thinking,
                        actionTitle: "顯示全部字詞".localizedScript(mode)
                    ) {
                        searchText = ""
                        selectedCategory = "全部"
                    }
                    .padding(.top, 12)
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(entries) { entry in
                            lexiconCard(entry, mode: mode)
                        }
                    }
                }
            }
            .padding(DuoLayout.screenPadding)
            .padding(.bottom, 28)
        }
        .background(DuoColor.canvasBackground)
        .navigationTitle("文言詞庫速查".localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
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
            }
        }
    }

    // MARK: - Lexicon Entry Card

    private func lexiconCard(_ entry: LexiconEntry, mode: ScriptMode) -> some View {
        let accent = categoryAccent(for: entry.category)
        let isBookmarked = progress.bookmarkedLexiconIds.contains(entry.id)

        return DuoCard(
            borderColor: isBookmarked ? DuoColor.sunGold.opacity(0.8) : accent.main.opacity(0.45),
            lipColor: isBookmarked ? DuoColor.sunGoldLip.opacity(0.55) : accent.lip.opacity(0.4),
            padding: 15
        ) {
            VStack(alignment: .leading, spacing: 12) {
                // Header: Big Character + Phonetics + Speech + Bookmark
                HStack(alignment: .center, spacing: 12) {
                    Text(entry.word.localizedScript(mode))
                        .font(DuoFont.classical(size: 36, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(minWidth: 62, minHeight: 62)
                        .padding(.horizontal, entry.word.count > 1 ? 8 : 0)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(accent.main)
                        )
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(accent.lip)
                                .offset(y: 3)
                        )
                        .padding(.bottom, 3)

                    VStack(alignment: .leading, spacing: 6) {
                        DuoBadgeTag(
                            entry.category.localizedScript(mode),
                            color: accent.text,
                            backgroundColor: accent.soft
                        )

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text("粵".localizedScript(mode))
                                    .font(DuoFont.badge)
                                    .foregroundStyle(DuoColor.featherGreenText)
                                Text(entry.jyutping)
                                    .font(DuoFont.callout)
                                    .foregroundStyle(DuoColor.inkPrimary)
                            }
                            HStack(spacing: 4) {
                                Text("普".localizedScript(mode))
                                    .font(DuoFont.badge)
                                    .foregroundStyle(DuoColor.skyBlueText)
                                Text(entry.pinyin)
                                    .font(DuoFont.callout)
                                    .foregroundStyle(DuoColor.inkSecondary)
                            }
                        }
                    }

                    Spacer(minLength: 4)

                    VStack(spacing: 8) {
                        Button {
                            FeedbackService.shared.playMatch()
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                                progress.toggleBookmarkLexicon(entry.id)
                            }
                        } label: {
                            Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(isBookmarked ? DuoColor.sunGold : DuoColor.inkTertiary)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(isBookmarked ? DuoColor.sunGoldSoft : DuoColor.subtleSurface))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel((isBookmarked ? "取消收藏" : "收藏字詞").localizedScript(mode))

                        SpeechButton(
                            text: entry.word,
                            accent: progress.speechAccent,
                            tint: accent.main,
                            compact: true
                        )
                    }
                }

                // Numbered Senses
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(entry.senses.enumerated()), id: \.element.id) { idx, sense in
                        let posColors = DuoColor.color(forPOS: sense.pos)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .top, spacing: 8) {
                                Text("\(idx + 1)")
                                    .font(DuoFont.badge)
                                    .foregroundStyle(.white)
                                    .frame(width: 20, height: 20)
                                    .background(Circle().fill(accent.main))
                                    .padding(.top, 2)

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        DuoBadgeTag(
                                            sense.pos.localizedScript(mode),
                                            color: posColors.text,
                                            backgroundColor: posColors.soft
                                        )
                                        Text(sense.meaning.localizedScript(mode))
                                            .font(DuoFont.bodyBold)
                                            .foregroundStyle(DuoColor.inkPrimary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }

                                    // Classical Example + Translation
                                    HStack(alignment: .top, spacing: 6) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(sense.example.localizedScript(mode))
                                                .font(DuoFont.classical(size: 15, weight: .semibold))
                                                .foregroundStyle(DuoColor.inkPrimary)
                                                .fixedSize(horizontal: false, vertical: true)

                                            Text(sense.exampleTranslation.localizedScript(mode))
                                                .font(DuoFont.caption)
                                                .foregroundStyle(DuoColor.inkSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        Spacer(minLength: 4)
                                        SpeechButton(
                                            text: sense.example,
                                            accent: progress.speechAccent,
                                            tint: DuoColor.skyBlue,
                                            compact: true
                                        )
                                    }
                                    .padding(9)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(DuoColor.subtleSurface)
                                    )
                                }
                            }
                        }
                    }
                }

                // Golden trapTip Box
                if !entry.trapTip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(DuoColor.sunGoldText)
                            .padding(.top, 1)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("DSE 避坑提示".localizedScript(mode))
                                .font(DuoFont.badge)
                                .foregroundStyle(DuoColor.sunGoldText)
                            Text(entry.trapTip.localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.sunGoldSoft)
                    )
                }
            }
        }
    }

    // MARK: - Helpers

    private func categoryCount(for category: String) -> Int {
        if category == "全部" {
            return content.lexicon.count
        } else if category == "已收藏" {
            return content.lexicon.filter { progress.bookmarkedLexiconIds.contains($0.id) }.count
        }
        return content.lexicon.filter { $0.category == category }.count
    }

    private func categoryAccent(for category: String) -> (main: Color, lip: Color, soft: Color, text: Color) {
        switch category {
        case "虛詞":
            return (DuoColor.skyBlue, DuoColor.skyBlueLip, DuoColor.skyBlueSoft, DuoColor.skyBlueText)
        case "實詞":
            return (DuoColor.featherGreen, DuoColor.featherGreenLip, DuoColor.featherGreenSoft, DuoColor.featherGreenText)
        case "一詞多義":
            return (DuoColor.royalPurple, DuoColor.royalPurpleLip, DuoColor.royalPurpleSoft, DuoColor.royalPurpleText)
        case "古今異義":
            return (DuoColor.coralRed, DuoColor.coralRedLip, DuoColor.coralRedSoft, DuoColor.coralRedText)
        case "通假字":
            return (DuoColor.flameOrange, DuoColor.flameOrangeLip, DuoColor.flameOrangeSoft, DuoColor.flameOrangeText)
        case "詞類活用":
            return (DuoColor.jadeTeal, DuoColor.jadeTealLip, DuoColor.jadeTealSoft, DuoColor.jadeTealText)
        case "已收藏":
            return (DuoColor.sunGold, DuoColor.sunGoldLip, DuoColor.sunGoldSoft, DuoColor.sunGoldText)
        default:
            return (DuoColor.jadeTeal, DuoColor.jadeTealLip, DuoColor.jadeTealSoft, DuoColor.jadeTealText)
        }
    }
}
