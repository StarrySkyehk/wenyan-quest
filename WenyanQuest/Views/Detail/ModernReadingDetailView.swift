import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct ModernReadingDetailView: View {
    let guide: ModernReadingGuide

    private let progress = ProgressStore.shared

    @State private var copiedFormula: Bool = false
    @State private var showQuiz: Bool = false
    @State private var showAITutor: Bool = false

    var body: some View {
        let mode = progress.scriptMode
        let doneCount = guide.questions.filter { (progress.srsItems[$0.id]?.repetitions ?? 0) >= 1 }.count
        let allDone = !guide.questions.isEmpty && doneCount == guide.questions.count

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Header Card
                DuoCard(
                    borderColor: DuoColor.royalPurple.opacity(0.6),
                    lipColor: DuoColor.royalPurpleLip.opacity(0.45)
                ) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            DuoBadgeTag(
                                guide.tag.localizedScript(mode),
                                color: DuoColor.royalPurpleText,
                                backgroundColor: DuoColor.royalPurpleSoft,
                                systemImage: "star.fill"
                            )
                            Spacer()
                            if allDone {
                                DuoBadgeTag(
                                    "已掌握".localizedScript(mode),
                                    color: DuoColor.featherGreenText,
                                    backgroundColor: DuoColor.featherGreenSoft,
                                    systemImage: "checkmark.seal.fill"
                                )
                            } else {
                                Text("\(doneCount)/\(guide.questions.count) \("題".localizedScript(mode))")
                                    .font(DuoFont.badge)
                                    .foregroundStyle(DuoColor.inkSecondary)
                            }
                        }

                        Text(guide.title.localizedScript(mode))
                            .font(DuoFont.title)
                            .foregroundStyle(DuoColor.inkPrimary)

                        Text(guide.summary.localizedScript(mode))
                            .font(DuoFont.body)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                // Highlighted 萬能答題公式 Card
                DuoCard(
                    backgroundColor: DuoColor.sunGoldSoft,
                    borderColor: DuoColor.sunGold,
                    lipColor: DuoColor.sunGoldLip,
                    padding: 18
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 18, weight: .heavy))
                                    .foregroundStyle(DuoColor.sunGoldText)
                                Text("萬能答題公式".localizedScript(mode))
                                    .font(DuoFont.headline)
                                    .foregroundStyle(DuoColor.sunGoldText)
                            }

                            Spacer()

                            Button {
                                copyFormula(guide.formula.localizedScript(mode))
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: copiedFormula ? "checkmark" : "doc.on.doc")
                                        .font(.system(size: 12, weight: .bold))
                                    Text((copiedFormula ? "已複製" : "複製公式").localizedScript(mode))
                                        .font(DuoFont.badge)
                                }
                                .foregroundStyle(copiedFormula ? DuoColor.featherGreenText : DuoColor.sunGoldText)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(DuoColor.cardSurface))
                            }
                            .buttonStyle(.plain)
                        }

                        Text(guide.formula.localizedScript(mode))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(DuoColor.inkPrimary)
                            .lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(DuoColor.cardSurface)
                            )
                    }
                }

                // Numbered Step-by-Step Guide
                if !guide.steps.isEmpty {
                    DuoSectionHeader("步驟拆解".localizedScript(mode))

                    DuoCard {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(Array(guide.steps.enumerated()), id: \.offset) { idx, step in
                                HStack(alignment: .top, spacing: 12) {
                                    Text("\(idx + 1)")
                                        .font(DuoFont.callout)
                                        .foregroundStyle(.white)
                                        .frame(width: 28, height: 28)
                                        .background(
                                            Circle()
                                                .fill(stepColor(for: idx))
                                        )
                                        .background(
                                            Circle()
                                                .fill(stepColor(for: idx).darker(by: 0.18))
                                                .offset(y: 2)
                                        )

                                    Text(step.localizedScript(mode))
                                        .font(DuoFont.body)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .lineSpacing(4)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                }

                // Example Excerpt + Analysis Cards
                if !guide.examples.isEmpty {
                    DuoSectionHeader("實戰例題示範".localizedScript(mode))

                    ForEach(Array(guide.examples.enumerated()), id: \.offset) { idx, example in
                        DuoCard(
                            borderColor: DuoColor.skyBlue.opacity(0.45),
                            lipColor: DuoColor.skyBlueLip.opacity(0.4)
                        ) {
                            VStack(alignment: .leading, spacing: 12) {
                                DuoBadgeTag(
                                    "\("例題".localizedScript(mode)) \(idx + 1)",
                                    color: DuoColor.skyBlueText,
                                    backgroundColor: DuoColor.skyBlueSoft,
                                    systemImage: "doc.text.fill"
                                )

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("文章摘錄".localizedScript(mode))
                                        .font(DuoFont.captionBold)
                                        .foregroundStyle(DuoColor.inkSecondary)

                                    Text(example.excerpt.localizedScript(mode))
                                        .font(DuoFont.body)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .lineSpacing(5)
                                        .padding(12)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(DuoColor.subtleSurface)
                                        )
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "lightbulb.fill")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(DuoColor.featherGreen)
                                        Text("公式套用分析".localizedScript(mode))
                                            .font(DuoFont.captionBold)
                                            .foregroundStyle(DuoColor.featherGreenText)
                                    }

                                    Text(example.analysis.localizedScript(mode))
                                        .font(DuoFont.callout)
                                        .foregroundStyle(DuoColor.inkPrimary)
                                        .lineSpacing(5)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .padding(12)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(DuoColor.featherGreenSoft)
                                        )
                                }
                            }
                        }
                    }
                }

                // Pitfall Warning Cards
                if !guide.pitfalls.isEmpty {
                    DuoSectionHeader("常見失分陷阱".localizedScript(mode))

                    ForEach(Array(guide.pitfalls.enumerated()), id: \.offset) { _, pitfall in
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

                                Text(pitfall.localizedScript(mode))
                                    .font(DuoFont.body)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                    .lineSpacing(4)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }

                // Action CTAs
                VStack(spacing: 10) {
                    DuoPrimaryButton(
                        "隨堂練習".localizedScript(mode),
                        systemImage: "play.fill",
                        color: DuoColor.royalPurple,
                        lipColor: DuoColor.royalPurpleLip,
                        isDisabled: guide.questions.isEmpty
                    ) {
                        showQuiz = true
                    }

                    DuoSecondaryButton(
                        "問 AI 助教更多例題".localizedScript(mode),
                        systemImage: "sparkles",
                        borderColor: DuoColor.skyBlue.opacity(0.55),
                        lipColor: DuoColor.skyBlueLip.opacity(0.45),
                        textColor: DuoColor.skyBlueText
                    ) {
                        showAITutor = true
                    }
                }
                .padding(.top, 4)
            }
            .padding(DuoLayout.screenPadding)
            .padding(.bottom, 28)
        }
        .background(DuoColor.canvasBackground)
        .navigationTitle(guide.title.localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showQuiz) {
            QuizSessionView(
                title: "\(guide.title.localizedScript(mode)) · \("隨堂練習".localizedScript(mode))",
                questions: guide.questions,
                xpReward: 20,
                unitColorHex: "CE82FF"
            )
        }
        .sheet(isPresented: $showAITutor) {
            AITutorSheet(
                initialContext: "白話文閱讀技巧：\(guide.title)\n萬能公式：\(guide.formula)",
                initialPrompt: nil
            )
        }
    }

    private func stepColor(for index: Int) -> Color {
        let colors = [DuoColor.featherGreen, DuoColor.skyBlue, DuoColor.royalPurple, DuoColor.flameOrange, DuoColor.jadeTeal]
        return colors[index % colors.count]
    }

    private func copyFormula(_ value: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = value
        #endif
        FeedbackService.shared.playMatch()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
            copiedFormula = true
        }
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    copiedFormula = false
                }
            }
        }
    }
}
