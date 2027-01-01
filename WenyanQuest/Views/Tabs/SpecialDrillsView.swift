import SwiftUI

struct SpecialDrillsView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    private let lexiconQuickCategories = ["虛詞", "實詞", "一詞多義", "古今異義", "通假字", "詞類活用"]

    var body: some View {
        let mode = progress.scriptMode

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Friendly Mascot Header
                    MascotSpeechBubble(
                        "穩 3 秘笈：課外短篇練語感、白話公式抓重點、寫作金句隨時用，加油！".localizedScript(mode),
                        mood: .happy,
                        mascotSize: 74,
                        accentColor: DuoColor.flameOrange.opacity(0.6)
                    )

                    // 1. Paper 2 Writing Quick Entry Card
                    writingHubCard(mode: mode)

                    // 2. Lexicon Quick Lookup Card
                    lexiconHubCard(mode: mode)

                    // 3. Paper 1 Part B: Extracurricular Classical Passages
                    extraPassagesSection(mode: mode)

                    // 4. Paper 1 Part B: Modern Reading Strategies
                    modernReadingSection(mode: mode)
                }
                .padding(DuoLayout.screenPadding)
                .padding(.bottom, 28)
            }
            .background(DuoColor.canvasBackground)
            .navigationTitle("專項訓練".localizedScript(mode))
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: ExtraPassage.self) { passage in
                PassageDetailView(passage: passage)
            }
            .navigationDestination(for: ModernReadingGuide.self) { guide in
                ModernReadingDetailView(guide: guide)
            }
        }
    }

    // MARK: - 1. Writing Hub Card

    private func writingHubCard(mode: ScriptMode) -> some View {
        let lib = content.writingLibrary
        let bookmarked = progress.bookmarkedQuoteIds.count

        return NavigationLink {
            WritingDetailView()
        } label: {
            DuoCard(
                backgroundColor: DuoColor.coralRedSoft,
                borderColor: DuoColor.coralRed.opacity(0.6),
                lipColor: DuoColor.coralRedLip.opacity(0.5),
                padding: 16
            ) {
                HStack(spacing: 14) {
                    Image(systemName: "pencil.and.outline")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(DuoColor.coralRed)
                        )
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(DuoColor.coralRedLip)
                                .offset(y: 3)
                        )
                        .padding(.bottom, 3)

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            DuoBadgeTag(
                                "卷二寫作".localizedScript(mode),
                                color: DuoColor.coralRedText,
                                backgroundColor: DuoColor.cardSurface
                            )
                            if bookmarked > 0 {
                                DuoBadgeTag(
                                    "\("已藏".localizedScript(mode)) \(bookmarked)",
                                    color: DuoColor.sunGoldText,
                                    backgroundColor: DuoColor.sunGoldSoft,
                                    systemImage: "star.fill"
                                )
                            }
                        }

                        Text("卷二寫作素材與審題".localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(DuoColor.inkPrimary)

                        Text("\(lib.frameworks.count) \("框架".localizedScript(mode)) · \(lib.quotes.count) \("名言金句".localizedScript(mode)) · \(lib.topicDrills.count) \("審題實戰".localizedScript(mode))")
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(DuoColor.coralRedText)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 2. Lexicon Hub Card

    private func lexiconHubCard(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink {
                LexiconView()
            } label: {
                DuoCard(
                    backgroundColor: DuoColor.jadeTealSoft,
                    borderColor: DuoColor.jadeTeal.opacity(0.6),
                    lipColor: DuoColor.jadeTealLip.opacity(0.5),
                    padding: 16
                ) {
                    HStack(spacing: 14) {
                        Image(systemName: "character.book.closed.fill")
                            .font(.system(size: 26, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(DuoColor.jadeTeal)
                            )
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(DuoColor.jadeTealLip)
                                    .offset(y: 3)
                            )
                            .padding(.bottom, 3)

                        VStack(alignment: .leading, spacing: 5) {
                            DuoBadgeTag(
                                "六大分類速查".localizedScript(mode),
                                color: DuoColor.jadeTealText,
                                backgroundColor: DuoColor.cardSurface
                            )

                            Text("文言詞庫速查".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)

                            Text("\(content.lexicon.count) \("高頻字詞・粵普發音・避坑口訣".localizedScript(mode))")
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)
                        }

                        Spacer(minLength: 4)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(DuoColor.jadeTealText)
                    }
                }
            }
            .buttonStyle(.plain)

            // Quick jump chips into specific Lexicon categories
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(lexiconQuickCategories, id: \.self) { category in
                        NavigationLink {
                            LexiconView(initialCategory: category)
                        } label: {
                            Text(category.localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.jadeTealText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(DuoColor.cardSurface)
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(DuoColor.jadeTeal.opacity(0.45), lineWidth: 1.5)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    // MARK: - 3. Extracurricular Classical Passages

    private func extraPassagesSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "課外文言短篇".localizedScript(mode),
                subtitle: "卷一乙部古文實戰・由入門到 DSE 程度".localizedScript(mode)
            )

            LazyVStack(spacing: 12) {
                ForEach(content.extraPassages) { passage in
                    let diffColors = difficultyAccent(for: passage.difficulty)
                    let doneCount = passage.questions.filter { (progress.srsItems[$0.id]?.repetitions ?? 0) >= 1 }.count
                    let allDone = !passage.questions.isEmpty && doneCount == passage.questions.count

                    NavigationLink(value: passage) {
                        DuoCard(
                            borderColor: allDone ? DuoColor.featherGreen.opacity(0.6) : DuoColor.cardBorder,
                            lipColor: allDone ? DuoColor.featherGreenLip.opacity(0.45) : DuoColor.cardLip,
                            padding: 14
                        ) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: allDone ? "checkmark.seal.fill" : "scroll.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(allDone ? DuoColor.featherGreen : diffColors.main)
                                    )
                                    .background(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(allDone ? DuoColor.featherGreenLip : diffColors.lip)
                                            .offset(y: 2.5)
                                    )
                                    .padding(.bottom, 2.5)

                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 6) {
                                        DuoBadgeTag(
                                            passage.difficulty.localizedScript(mode),
                                            color: diffColors.text,
                                            backgroundColor: diffColors.soft
                                        )
                                        Text(passage.source.localizedScript(mode))
                                            .font(DuoFont.captionBold)
                                            .foregroundStyle(DuoColor.inkSecondary)
                                        Spacer()
                                        Text("\(doneCount)/\(passage.questions.count) \("題".localizedScript(mode))")
                                            .font(DuoFont.badge)
                                            .foregroundStyle(allDone ? DuoColor.featherGreenText : DuoColor.inkTertiary)
                                    }

                                    Text(passage.title.localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(DuoColor.inkPrimary)

                                    Text(passage.summary.localizedScript(mode))
                                        .font(DuoFont.caption)
                                        .foregroundStyle(DuoColor.inkSecondary)
                                        .lineLimit(2)
                                }

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(DuoColor.inkTertiary)
                                    .padding(.top, 14)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 4. Modern Chinese Reading Strategies

    private func modernReadingSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "白話文閱讀技巧".localizedScript(mode),
                subtitle: "卷一乙部萬能答題公式・穩拿基本分".localizedScript(mode)
            )

            LazyVStack(spacing: 12) {
                ForEach(content.modernReadingGuides) { guide in
                    let doneCount = guide.questions.filter { (progress.srsItems[$0.id]?.repetitions ?? 0) >= 1 }.count
                    let allDone = !guide.questions.isEmpty && doneCount == guide.questions.count

                    NavigationLink(value: guide) {
                        DuoCard(
                            borderColor: allDone ? DuoColor.featherGreen.opacity(0.6) : DuoColor.royalPurple.opacity(0.45),
                            lipColor: allDone ? DuoColor.featherGreenLip.opacity(0.45) : DuoColor.royalPurpleLip.opacity(0.4),
                            padding: 14
                        ) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: allDone ? "checkmark.seal.fill" : "doc.text.magnifyingglass")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(allDone ? DuoColor.featherGreen : DuoColor.royalPurple)
                                    )
                                    .background(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(allDone ? DuoColor.featherGreenLip : DuoColor.royalPurpleLip)
                                            .offset(y: 2.5)
                                    )
                                    .padding(.bottom, 2.5)

                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 6) {
                                        DuoBadgeTag(
                                            guide.tag.localizedScript(mode),
                                            color: DuoColor.royalPurpleText,
                                            backgroundColor: DuoColor.royalPurpleSoft
                                        )
                                        Spacer()
                                        Text("\(doneCount)/\(guide.questions.count) \("題".localizedScript(mode))")
                                            .font(DuoFont.badge)
                                            .foregroundStyle(allDone ? DuoColor.featherGreenText : DuoColor.inkTertiary)
                                    }

                                    Text(guide.title.localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(DuoColor.inkPrimary)

                                    Text(guide.formula.localizedScript(mode))
                                        .font(DuoFont.caption)
                                        .foregroundStyle(DuoColor.inkSecondary)
                                        .lineLimit(2)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(DuoColor.subtleSurface)
                                        )
                                }

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(DuoColor.inkTertiary)
                                    .padding(.top, 14)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Helpers

    private func difficultyAccent(for difficulty: String) -> (main: Color, lip: Color, soft: Color, text: Color) {
        if difficulty.contains("入門") {
            return (DuoColor.featherGreen, DuoColor.featherGreenLip, DuoColor.featherGreenSoft, DuoColor.featherGreenText)
        } else if difficulty.contains("進階") {
            return (DuoColor.flameOrange, DuoColor.flameOrangeLip, DuoColor.flameOrangeSoft, DuoColor.flameOrangeText)
        } else {
            return (DuoColor.coralRed, DuoColor.coralRedLip, DuoColor.coralRedSoft, DuoColor.coralRedText)
        }
    }
}
