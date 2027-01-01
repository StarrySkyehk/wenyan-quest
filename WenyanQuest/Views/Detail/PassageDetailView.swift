import SwiftUI

struct PassageDetailView: View {
    let passage: ExtraPassage

    private let progress = ProgressStore.shared

    @State private var showTranslation: Bool = false
    @State private var showGlossList: Bool = false
    @State private var selectedGloss: GlossEntry?
    @State private var showQuiz: Bool = false
    @State private var showAITutor: Bool = false

    private var difficultyHex: String {
        if passage.difficulty.contains("入門") {
            return "58CC02"
        } else if passage.difficulty.contains("進階") {
            return "FF9600"
        } else {
            return "FF4B4B"
        }
    }

    private var difficultyColor: Color { Color(hex: difficultyHex) }
    private var difficultyLip: Color { DuoColor.lipColor(forHex: difficultyHex) }
    private var difficultySoft: Color { DuoColor.softColor(forHex: difficultyHex) }

    var body: some View {
        let mode = progress.scriptMode
        let doneCount = passage.questions.filter { (progress.srsItems[$0.id]?.repetitions ?? 0) >= 1 }.count
        let allDone = !passage.questions.isEmpty && doneCount == passage.questions.count

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Header Card
                DuoCard(
                    borderColor: difficultyColor.opacity(0.6),
                    lipColor: difficultyLip.opacity(0.5)
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            DuoBadgeTag(
                                passage.difficulty.localizedScript(mode),
                                color: difficultyColor,
                                backgroundColor: difficultySoft,
                                systemImage: "chart.bar.fill"
                            )

                            DuoBadgeTag(
                                passage.source.localizedScript(mode),
                                color: DuoColor.inkPrimary,
                                backgroundColor: DuoColor.subtleSurface
                            )

                            Spacer()

                            if allDone {
                                DuoBadgeTag(
                                    "已完成".localizedScript(mode),
                                    color: DuoColor.featherGreenText,
                                    backgroundColor: DuoColor.featherGreenSoft,
                                    systemImage: "checkmark.seal.fill"
                                )
                            } else {
                                Text("\(doneCount)/\(passage.questions.count) \("題".localizedScript(mode))")
                                    .font(DuoFont.badge)
                                    .foregroundStyle(DuoColor.inkSecondary)
                            }
                        }

                        Text(passage.title.localizedScript(mode))
                            .font(DuoFont.title)
                            .foregroundStyle(DuoColor.inkPrimary)

                        Text(passage.summary.localizedScript(mode))
                            .font(DuoFont.body)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 10) {
                            DuoPrimaryButton(
                                "做閱讀題".localizedScript(mode),
                                systemImage: "play.fill",
                                color: DuoColor.featherGreen,
                                lipColor: DuoColor.featherGreenLip,
                                isDisabled: passage.questions.isEmpty,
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

                // Interactive Classical Passage Card
                DuoCard(padding: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "scroll.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(difficultyColor)
                                Text("文言原文".localizedScript(mode))
                                    .font(DuoFont.headline)
                                    .foregroundStyle(DuoColor.inkPrimary)
                            }

                            Spacer()

                            SpeechButton(
                                text: passage.original,
                                label: progress.speechAccent.shortLabel.localizedScript(mode),
                                accent: progress.speechAccent,
                                tint: difficultyColor
                            )
                        }

                        TappableTextView(
                            text: passage.original,
                            glosses: passage.glosses,
                            fontSize: 21,
                            lineSpacing: 13,
                            showHint: true,
                            highlightColor: difficultyColor
                        )

                        // Toggle Controls
                        HStack(spacing: 10) {
                            Button {
                                FeedbackService.shared.playTap()
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    showTranslation.toggle()
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: showTranslation ? "eye.slash.fill" : "text.alignleft")
                                        .font(.system(size: 12, weight: .bold))
                                    Text((showTranslation ? "隱藏白話語譯" : "顯示白話語譯").localizedScript(mode))
                                        .font(DuoFont.captionBold)
                                }
                                .foregroundStyle(showTranslation ? DuoColor.skyBlueText : DuoColor.inkPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(showTranslation ? DuoColor.skyBlueSoft : DuoColor.subtleSurface)
                                )
                            }
                            .buttonStyle(.plain)

                            if !passage.glosses.isEmpty {
                                Button {
                                    FeedbackService.shared.playTap()
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                        showGlossList.toggle()
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "list.bullet.rectangle.fill")
                                            .font(.system(size: 12, weight: .bold))
                                        Text("\("字詞表".localizedScript(mode)) (\(passage.glosses.count))")
                                            .font(DuoFont.captionBold)
                                        Image(systemName: showGlossList ? "chevron.up" : "chevron.down")
                                            .font(.system(size: 10, weight: .heavy))
                                    }
                                    .foregroundStyle(showGlossList ? DuoColor.featherGreenText : DuoColor.inkSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule()
                                            .fill(showGlossList ? DuoColor.featherGreenSoft : DuoColor.subtleSurface)
                                    )
                                }
                                .buttonStyle(.plain)
                            }

                            Spacer()
                        }

                        if showTranslation {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    Image(systemName: "quote.bubble.fill")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(DuoColor.skyBlueText)
                                    Text("白話語譯".localizedScript(mode))
                                        .font(DuoFont.captionBold)
                                        .foregroundStyle(DuoColor.skyBlueText)
                                }

                                Text(passage.translation.localizedScript(mode))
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
                    }
                }

                // Expandable Gloss List Card
                if showGlossList && !passage.glosses.isEmpty {
                    DuoCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("重點字詞注釋".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)

                            ForEach(passage.glosses) { gloss in
                                let posColors = DuoColor.color(forPOS: gloss.pos)
                                Button {
                                    FeedbackService.shared.playTap()
                                    selectedGloss = gloss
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
                                            }
                                            if let note = gloss.note, !note.isEmpty {
                                                Text(note.localizedScript(mode))
                                                    .font(DuoFont.caption)
                                                    .foregroundStyle(DuoColor.flameOrangeText)
                                            }
                                        }

                                        Spacer(minLength: 4)

                                        Image(systemName: "chevron.right")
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
                    }
                }

                // Bottom Quiz CTA Banner
                if !passage.questions.isEmpty {
                    DuoCard(
                        backgroundColor: DuoColor.featherGreenSoft,
                        borderColor: DuoColor.featherGreen.opacity(0.6),
                        lipColor: DuoColor.featherGreenLip.opacity(0.45)
                    ) {
                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                MascotView(mood: allDone ? .celebrate : .study, size: 64)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("實戰閱讀理解題".localizedScript(mode))
                                        .font(DuoFont.headline)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                    Text("\("共".localizedScript(mode)) \(passage.questions.count) \("題，完成即賺 +25 XP！".localizedScript(mode))")
                                        .font(DuoFont.callout)
                                        .foregroundStyle(DuoColor.inkSecondary)
                                }
                                Spacer()
                            }

                            DuoPrimaryButton(
                                "開始做閱讀題".localizedScript(mode),
                                systemImage: "play.fill",
                                color: DuoColor.featherGreen,
                                lipColor: DuoColor.featherGreenLip
                            ) {
                                showQuiz = true
                            }
                        }
                    }
                }
            }
            .padding(DuoLayout.screenPadding)
            .padding(.bottom, 28)
        }
        .background(DuoColor.canvasBackground)
        .navigationTitle(passage.title.localizedScript(mode))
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
        .fullScreenCover(isPresented: $showQuiz) {
            QuizSessionView(
                title: "\(passage.title.localizedScript(mode)) · \("閱讀理解".localizedScript(mode))",
                questions: passage.questions,
                xpReward: 25,
                unitColorHex: difficultyHex
            )
        }
        .sheet(isPresented: $showAITutor) {
            AITutorSheet(
                initialContext: "課外文言《\(passage.title)》（\(passage.source)）\n\(passage.original)",
                initialPrompt: nil
            )
        }
        .sheet(item: $selectedGloss) { gloss in
            GlossDetailSheet(gloss: gloss, contextSentence: passage.original)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}
