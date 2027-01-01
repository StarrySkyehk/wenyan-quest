import SwiftUI

struct TextsLibraryView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    @State private var searchText: String = ""
    @State private var selectedCategory: String = "全部"

    private let categories: [String] = [
        "全部",
        "語錄與諸子",
        "史傳表議",
        "山水遊記",
        "唐詩宋詞",
        "已收藏"
    ]

    private var filteredTexts: [PrescribedText] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return content.prescribedTexts.filter { text in
            // Category filter
            let matchesCategory: Bool
            if selectedCategory == "全部" {
                matchesCategory = true
            } else if selectedCategory == "已收藏" {
                matchesCategory = progress.bookmarkedTextIds.contains(text.id)
            } else {
                matchesCategory = text.category == selectedCategory
            }

            guard matchesCategory else { return false }

            // Search filter (matches both Traditional source and Simplified view)
            guard !query.isEmpty else { return true }
            let searchableFields = [
                text.title,
                text.author,
                text.dynasty,
                text.source,
                text.category,
                text.examFocusTag,
                text.themeSummary,
                String(format: "%02d", text.order)
            ]
            return searchableFields.contains { field in
                field.lowercased().contains(query)
                    || field.localizedScript(.simplified).lowercased().contains(query)
            }
        }
    }

    private var totalClozeCount: Int {
        content.prescribedTexts.reduce(0) { $0 + $1.clozeQuotes.count }
    }

    private var masteredClozeCount: Int {
        let allClozeIds = Set(content.prescribedTexts.flatMap { $0.clozeQuotes.map(\.id) })
        return progress.masteredClozeIds.intersection(allClozeIds).count
    }

    var body: some View {
        let mode = progress.scriptMode
        let texts = filteredTexts

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Header Hero Summary
                    libraryHeader(mode: mode)

                    // Search Bar
                    searchBar(mode: mode)

                    // Category Filter Chips
                    categoryChips(mode: mode)

                    // Section Count Bar
                    HStack {
                        Text(selectedCategory == "全部"
                             ? "十二篇指定範文".localizedScript(mode)
                             : selectedCategory.localizedScript(mode))
                            .font(DuoFont.sectionTitle)
                            .foregroundStyle(DuoColor.inkPrimary)

                        Spacer()

                        DuoBadgeTag(
                            "\(texts.count) \("篇".localizedScript(mode))",
                            color: DuoColor.featherGreenText,
                            backgroundColor: DuoColor.featherGreenSoft
                        )
                    }

                    // Cards List
                    if texts.isEmpty {
                        DuoEmptyState(
                            title: (selectedCategory == "已收藏" ? "未有收藏範文" : "搵唔到相關範文").localizedScript(mode),
                            message: (selectedCategory == "已收藏"
                                      ? "點擊範文卡片右上角嘅星星，即可加入收藏溫習清單！"
                                      : "試下清除搜尋關鍵字或切換其他分類再搵啦。").localizedScript(mode),
                            mood: selectedCategory == "已收藏" ? .wave : .thinking,
                            actionTitle: "顯示全部範文".localizedScript(mode)
                        ) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                searchText = ""
                                selectedCategory = "全部"
                            }
                        }
                        .padding(.top, 12)
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(texts) { text in
                                NavigationLink(value: text) {
                                    prescribedTextCard(text, mode: mode)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(DuoLayout.screenPadding)
                .padding(.bottom, 24)
            }
            .background(DuoColor.canvasBackground)
            .navigationTitle("範文閣".localizedScript(mode))
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: PrescribedText.self) { text in
                TextDetailView(text: text)
            }
        }
    }

    // MARK: - Subviews

    private func libraryHeader(mode: ScriptMode) -> some View {
        let total = max(totalClozeCount, 1)
        let mastered = masteredClozeCount
        let ratio = Double(mastered) / Double(total)

        return DuoCard(
            backgroundColor: DuoColor.skyBlueSoft,
            borderColor: DuoColor.skyBlue.opacity(0.55),
            lipColor: DuoColor.skyBlueLip.opacity(0.45),
            padding: 14
        ) {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    MascotView(mood: mastered > 0 ? .study : .happy, size: 62)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("HKDSE 十二篇必讀範文".localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(DuoColor.inkPrimary)

                        Text("點字查釋義・粵普朗讀・名句三階默背".localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                VStack(spacing: 6) {
                    HStack {
                        HStack(spacing: 5) {
                            Image(systemName: "text.badge.checkmark")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundStyle(DuoColor.skyBlueText)
                            Text("名句背誦進度".localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkPrimary)
                        }

                        Spacer()

                        Text("\(mastered) / \(totalClozeCount)")
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.skyBlueText)
                            .contentTransition(.numericText())
                    }

                    DuoProgressBar(
                        progress: ratio,
                        color: DuoColor.skyBlue,
                        trackColor: DuoColor.cardSurface.opacity(0.85),
                        height: 12
                    )
                }

                HStack(spacing: 8) {
                    DuoBadgeTag(
                        "\("已收藏".localizedScript(mode)) \(progress.bookmarkedTextIds.count)",
                        color: DuoColor.sunGoldText,
                        backgroundColor: DuoColor.sunGoldSoft,
                        systemImage: "star.fill"
                    )
                    DuoBadgeTag(
                        "\("全部篇目".localizedScript(mode)) \(content.prescribedTexts.count)",
                        color: DuoColor.featherGreenText,
                        backgroundColor: DuoColor.featherGreenSoft,
                        systemImage: "books.vertical.fill"
                    )
                    Spacer()
                }
            }
        }
    }

    private func searchBar(mode: ScriptMode) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(DuoColor.inkTertiary)

            TextField(
                "搜尋篇名、作者、朝代或考點…".localizedScript(mode),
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
    }

    private func categoryChips(mode: ScriptMode) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories, id: \.self) { category in
                    let isSelected = selectedCategory == category
                    let accent = chipColors(for: category)
                    let count = categoryCount(for: category)

                    Button {
                        FeedbackService.shared.playTap()
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                            selectedCategory = category
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if category == "已收藏" {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 12, weight: .heavy))
                            }
                            Text(category.localizedScript(mode))
                                .font(DuoFont.callout)
                            Text("\(count)")
                                .font(DuoFont.badge)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? Color.white.opacity(0.28) : DuoColor.subtleSurface)
                                )
                        }
                        .foregroundStyle(isSelected ? .white : DuoColor.inkPrimary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(isSelected ? accent.main : DuoColor.cardSurface)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            isSelected ? accent.lip : DuoColor.cardBorder,
                                            lineWidth: 1.8
                                        )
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
    }

    private func prescribedTextCard(_ text: PrescribedText, mode: ScriptMode) -> some View {
        let accent = categoryAccent(for: text.category)
        let isBookmarked = progress.bookmarkedTextIds.contains(text.id)
        let clozeTotal = text.clozeQuotes.count
        let clozeDone = text.clozeQuotes.filter { progress.masteredClozeIds.contains($0.id) }.count
        let allClozeMastered = clozeTotal > 0 && clozeDone == clozeTotal
        let orderString = String(format: "%02d", text.order)

        return DuoCard(
            borderColor: isBookmarked ? DuoColor.sunGold.opacity(0.8) : DuoColor.cardBorder,
            lipColor: isBookmarked ? DuoColor.sunGoldLip.opacity(0.6) : DuoColor.cardLip,
            padding: 14
        ) {
            HStack(alignment: .top, spacing: 13) {
                // Order Badge Tile
                VStack(spacing: 2) {
                    Text(orderString)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(shortCategoryGlyph(for: text.category).localizedScript(mode))
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                }
                .frame(width: 54, height: 58)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(accent.main)
                )
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(accent.lip)
                        .offset(y: 3)
                )
                .padding(.bottom, 3)

                // Content Column
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(text.title.localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)

                            Text("\(text.dynasty) · \(text.author)".localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)
                        }

                        Spacer(minLength: 4)

                        // Bookmark Star Toggle
                        Button {
                            FeedbackService.shared.playMatch()
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.65)) {
                                progress.toggleBookmarkText(text.id)
                            }
                        } label: {
                            Image(systemName: isBookmarked ? "star.fill" : "star")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(isBookmarked ? DuoColor.sunGold : DuoColor.inkTertiary)
                                .frame(width: 34, height: 34)
                                .background(
                                    Circle()
                                        .fill(isBookmarked ? DuoColor.sunGoldSoft : DuoColor.subtleSurface)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel((isBookmarked ? "取消收藏" : "收藏範文").localizedScript(mode))
                    }

                    Text(text.themeSummary.localizedScript(mode))
                        .font(DuoFont.caption)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    // Badges Row
                    HStack(spacing: 6) {
                        // Exam Focus Tag
                        let focusColors = focusTagColors(for: text.examFocusTag)
                        DuoBadgeTag(
                            text.examFocusTag.localizedScript(mode),
                            color: focusColors.text,
                            backgroundColor: focusColors.soft,
                            systemImage: "flame.fill"
                        )

                        // Cloze Mastery Badge
                        if clozeTotal > 0 {
                            DuoBadgeTag(
                                "\(clozeDone)/\(clozeTotal) \("名句".localizedScript(mode))",
                                color: allClozeMastered ? DuoColor.featherGreenText : DuoColor.inkSecondary,
                                backgroundColor: allClozeMastered ? DuoColor.featherGreenSoft : DuoColor.subtleSurface,
                                systemImage: allClozeMastered ? "checkmark.seal.fill" : "text.quote"
                            )
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(DuoColor.inkTertiary)
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    // MARK: - Helpers

    private func categoryCount(for category: String) -> Int {
        if category == "全部" {
            return content.prescribedTexts.count
        } else if category == "已收藏" {
            return content.prescribedTexts.filter { progress.bookmarkedTextIds.contains($0.id) }.count
        }
        return content.prescribedTexts.filter { $0.category == category }.count
    }

    private func categoryAccent(for category: String) -> (main: Color, lip: Color, soft: Color, text: Color) {
        switch category {
        case "語錄與諸子":
            return (DuoColor.featherGreen, DuoColor.featherGreenLip, DuoColor.featherGreenSoft, DuoColor.featherGreenText)
        case "史傳表議":
            return (DuoColor.skyBlue, DuoColor.skyBlueLip, DuoColor.skyBlueSoft, DuoColor.skyBlueText)
        case "山水遊記":
            return (DuoColor.jadeTeal, DuoColor.jadeTealLip, DuoColor.jadeTealSoft, DuoColor.jadeTealText)
        case "唐詩宋詞":
            return (DuoColor.royalPurple, DuoColor.royalPurpleLip, DuoColor.royalPurpleSoft, DuoColor.royalPurpleText)
        default:
            return (DuoColor.flameOrange, DuoColor.flameOrangeLip, DuoColor.flameOrangeSoft, DuoColor.flameOrangeText)
        }
    }

    private func chipColors(for category: String) -> (main: Color, lip: Color) {
        switch category {
        case "全部": return (DuoColor.featherGreen, DuoColor.featherGreenLip)
        case "已收藏": return (DuoColor.sunGold, DuoColor.sunGoldLip)
        default:
            let accent = categoryAccent(for: category)
            return (accent.main, accent.lip)
        }
    }

    private func focusTagColors(for tag: String) -> (text: Color, soft: Color) {
        if tag.contains("熱門") || tag.contains("焦點") {
            return (DuoColor.coralRedText, DuoColor.coralRedSoft)
        } else if tag.contains("核心") {
            return (DuoColor.flameOrangeText, DuoColor.flameOrangeSoft)
        } else if tag.contains("留意") {
            return (DuoColor.royalPurpleText, DuoColor.royalPurpleSoft)
        } else {
            return (DuoColor.skyBlueText, DuoColor.skyBlueSoft)
        }
    }

    private func shortCategoryGlyph(for category: String) -> String {
        switch category {
        case "語錄與諸子": return "諸子"
        case "史傳表議": return "史論"
        case "山水遊記": return "遊記"
        case "唐詩宋詞": return "詩詞"
        default: return "範文"
        }
    }
}
