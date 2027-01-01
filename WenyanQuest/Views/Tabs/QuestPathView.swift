import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Helper Wrapper for FullScreenCover Launch

private struct ActiveLessonLaunch: Identifiable {
    let id: String
    let lesson: QuestLesson
    let unitColorHex: String
}

private struct LessonPreviewItem: Identifiable {
    let id: String
    let lesson: QuestLesson
    let unit: QuestUnit
    let isCompleted: Bool
    let bestAccuracy: Double?
}

// MARK: - Duolingo-Style Winding Skill Tree Path

struct QuestPathView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var freePracticeEnabled: Bool = false
    @State private var previewItem: LessonPreviewItem?
    @State private var activeLaunch: ActiveLessonLaunch?
    @State private var lockedTipMessage: String?
    @State private var lockedTipTask: Task<Void, Never>?
    @State private var pulseActive: Bool = false
    @State private var showHeartsInfo: Bool = false

    private var firstRecommendedLessonId: String? {
        for unit in content.units {
            for (index, lesson) in unit.lessons.enumerated() {
                let unlocked = progress.isLessonUnlocked(
                    unitOrder: unit.order,
                    lessonIndex: index,
                    units: content.units
                )
                let completed = progress.completedLessonIds.contains(lesson.id)
                if unlocked && !completed {
                    return lesson.id
                }
            }
        }
        return nil
    }

    var body: some View {
        let mode = progress.scriptMode

        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                stickyStatBar(mode: mode)

                if content.units.isEmpty {
                    ScrollView {
                        DuoEmptyState(
                            title: "暫時未載入闖關路線".localizedScript(mode),
                            message: (content.loadError ?? "請檢查資料檔案是否完整，或重新啟動應用程式。").localizedScript(mode),
                            mood: .thinking,
                            actionTitle: "重新載入".localizedScript(mode)
                        ) {
                            content.reload()
                        }
                        .padding(.top, 40)
                    }
                    .background(DuoColor.canvasBackground)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 24) {
                                dailyGoalCard(mode: mode, proxy: proxy)
                                    .padding(.horizontal, DuoLayout.screenPadding)
                                    .padding(.top, 12)

                                ForEach(content.units) { unit in
                                    unitSection(unit, mode: mode)
                                }

                                finishBanner(mode: mode)
                                    .padding(.horizontal, DuoLayout.screenPadding)
                                    .padding(.bottom, 32)
                            }
                        }
                        .background(DuoColor.canvasBackground)
                    }
                }
            }

            // Friendly floating tip when tapping a locked lesson
            if let tip = lockedTipMessage {
                HStack(spacing: 10) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(DuoColor.sunGold)
                    Text(tip.localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    Capsule()
                        .fill(Color(hex: "#2C3539"))
                        .shadow(color: Color.black.opacity(0.22), radius: 10, y: 4)
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(DuoColor.canvasBackground)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                pulseActive = true
            }
        }
        .sheet(item: $previewItem) { item in
            lessonPreviewSheet(item, mode: mode)
        }
        .fullScreenCover(item: $activeLaunch) { launch in
            QuizSessionView(lesson: launch.lesson, unitColorHex: launch.unitColorHex)
        }
        .alert("體力模式".localizedScript(mode), isPresented: $showHeartsInfo) {
            if progress.challengeHeartsEnabled {
                Button("立即補滿紅心".localizedScript(mode)) {
                    progress.refillHearts()
                }
                Button("切回無限體力".localizedScript(mode)) {
                    progress.challengeHeartsEnabled = false
                    progress.refillHearts()
                }
            } else {
                Button("開啟 5 顆心挑戰模式".localizedScript(mode)) {
                    progress.challengeHeartsEnabled = true
                    progress.refillHearts()
                }
            }
            Button("取消".localizedScript(mode), role: .cancel) {}
        } message: {
            Text(
                (progress.challengeHeartsEnabled
                 ? "目前為 5 顆心挑戰模式（剩餘 \(progress.hearts)/\(progress.maxHearts) 心），每答錯一題扣 1 心。"
                 : "目前為無限體力友善模式，零壓力慢慢衝 3！你亦可隨時切換至 5 顆心挑戰模式。")
                .localizedScript(mode)
            )
        }
    }

    // MARK: - Sticky Top Stat Bar

    private func stickyStatBar(mode: ScriptMode) -> some View {
        HStack(spacing: 6) {
            // 2027 DSE Countdown pill
            HStack(spacing: 4) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 12, weight: .heavy))
                Text("距 DSE \(progress.daysUntilExam)日".localizedScript(mode))
                    .font(DuoFont.badge)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(DuoColor.royalPurpleText)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(DuoColor.royalPurpleSoft))

            Spacer(minLength: 2)

            // Streak flame pill
            statChip(
                icon: "flame.fill",
                text: "\(progress.streakDays)",
                color: progress.streakDays > 0 ? DuoColor.flameOrange : DuoColor.inkTertiary
            )

            // XP gem pill
            statChip(
                icon: "diamond.fill",
                text: "\(progress.xp)",
                color: DuoColor.skyBlue
            )

            // Hearts pill
            Button {
                FeedbackService.shared.playTap()
                showHeartsInfo = true
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(DuoColor.coralRed)
                    Text(progress.challengeHeartsEnabled ? "\(progress.hearts)/\(progress.maxHearts)" : "∞")
                        .font(progress.challengeHeartsEnabled ? DuoFont.badge : DuoFont.rounded(size: 15, weight: .heavy))
                        .foregroundStyle(DuoColor.coralRed)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .contentTransition(.numericText())
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .background(Capsule().fill(DuoColor.coralRedSoft))
            }
            .buttonStyle(.plain)

            // Quick Cantonese / Mandarin toggle pill
            Button {
                FeedbackService.shared.playTap()
                withAnimation(.spring(response: 0.2, dampingFraction: 0.72)) {
                    progress.speechAccent = progress.speechAccent == .cantonese ? .mandarin : .cantonese
                }
            } label: {
                Text(progress.speechAccent.shortLabel)
                    .font(DuoFont.badge)
                    .foregroundStyle(DuoColor.featherGreenText)
                    .frame(width: 28, height: 28)
                    .background(
                        Circle()
                            .fill(DuoColor.featherGreenSoft)
                            .overlay(
                                Circle()
                                    .strokeBorder(DuoColor.featherGreen.opacity(0.45), lineWidth: 1.5)
                            )
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progress.speechAccent.displayName.localizedScript(mode))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(DuoColor.cardSurface)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    private func statChip(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(color)
            Text(text)
                .font(DuoFont.badge)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.12)))
    }

    // MARK: - Daily XP Goal Strip & Mascot Greeting

    private func dailyGoalCard(mode: ScriptMode, proxy: ScrollViewProxy) -> some View {
        let goal = max(progress.dailyXPGoal, 10)
        let ratio = min(Double(progress.todayXP) / Double(goal), 1.0)
        let mood: MascotMood = ratio >= 1.0 ? .celebrate : (progress.todayXP > 0 ? .happy : .wave)
        let greeting: String = {
            if ratio >= 1.0 {
                return "今日目標達成！狀態大勇，繼續衝 3！"
            } else if progress.todayXP > 0 {
                return "好開始！仲差 \(max(0, goal - progress.todayXP)) XP 就完成今日目標！"
            } else {
                return "今日學 5 分鐘，文言文其實冇想像中咁難！"
            }
        }()

        return DuoCard(
            backgroundColor: DuoColor.cardSurface,
            borderColor: ratio >= 1.0 ? DuoColor.featherGreen.opacity(0.6) : DuoColor.cardBorder,
            lipColor: DuoColor.cardLip,
            padding: 14
        ) {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    MascotView(mood: mood, size: 62)

                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("今日經驗目標".localizedScript(mode))
                                .font(DuoFont.headline)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Spacer()
                            Text("\(progress.todayXP) / \(goal) XP")
                                .font(DuoFont.captionBold)
                                .foregroundStyle(ratio >= 1.0 ? DuoColor.featherGreenText : DuoColor.sunGoldText)
                                .contentTransition(.numericText())
                        }

                        DuoProgressBar(
                            progress: ratio,
                            color: ratio >= 1.0 ? DuoColor.featherGreen : DuoColor.sunGold,
                            height: 14
                        )

                        Text(greeting.localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(spacing: 8) {
                    // Optional Free Practice Toggle
                    Button {
                        FeedbackService.shared.playTap()
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                            freePracticeEnabled.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: freePracticeEnabled ? "lock.open.fill" : "lock.fill")
                                .font(.system(size: 11, weight: .heavy))
                            Text((freePracticeEnabled ? "自由練習：已開" : "自由練習：已關").localizedScript(mode))
                                .font(DuoFont.badge)
                        }
                        .foregroundStyle(freePracticeEnabled ? DuoColor.skyBlueText : DuoColor.inkSecondary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(freePracticeEnabled ? DuoColor.skyBlueSoft : DuoColor.subtleSurface)
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(freePracticeEnabled ? DuoColor.skyBlue.opacity(0.55) : DuoColor.cardBorder, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    if let targetId = firstRecommendedLessonId {
                        Button {
                            FeedbackService.shared.playTap()
                            withAnimation(.easeInOut(duration: 0.45)) {
                                proxy.scrollTo(targetId, anchor: .center)
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 11, weight: .heavy))
                                Text("跳去下一關".localizedScript(mode))
                                    .font(DuoFont.badge)
                            }
                            .foregroundStyle(DuoColor.featherGreenText)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(DuoColor.featherGreenSoft))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Unit Banner & Sinusoidal Skill Path

    private func unitSection(_ unit: QuestUnit, mode: ScriptMode) -> some View {
        let unitColor = Color(hex: unit.colorHex)
        let unitLip = DuoColor.lipColor(forHex: unit.colorHex)
        let completedCount = unit.lessons.filter { progress.completedLessonIds.contains($0.id) }.count
        let totalCount = max(unit.lessons.count, 1)
        let unitProgress = Double(completedCount) / Double(totalCount)
        let recommendedId = firstRecommendedLessonId

        return VStack(spacing: 16) {
            // Vibrant colored Unit Banner Header
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("第 \(unit.order) 單元".localizedScript(mode))
                            .font(DuoFont.badge)
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.white.opacity(0.22)))

                        Text(unit.title.localizedScript(mode))
                            .font(DuoFont.sectionTitle)
                            .foregroundStyle(.white)

                        Text(unit.subtitle.localizedScript(mode))
                            .font(DuoFont.callout)
                            .foregroundStyle(.white.opacity(0.92))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 48, height: 48)
                        Image(systemName: safeSFSymbol(unit.icon, fallback: "sparkles"))
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }

                HStack(spacing: 10) {
                    DuoProgressBar(
                        progress: unitProgress,
                        color: .white,
                        trackColor: Color.black.opacity(0.18),
                        height: 10
                    )
                    Text("\(completedCount)/\(unit.lessons.count)")
                        .font(DuoFont.captionBold)
                        .foregroundStyle(.white)
                        .fixedSize()
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DuoLayout.cardCornerRadius, style: .continuous)
                    .fill(unitColor)
            )
            .background(
                RoundedRectangle(cornerRadius: DuoLayout.cardCornerRadius, style: .continuous)
                    .fill(unitLip)
                    .offset(y: 5)
            )
            .padding(.bottom, 5)
            .padding(.horizontal, DuoLayout.screenPadding)

            // Winding lesson node path
            ZStack(alignment: .top) {
                // Curved dashed connectors between nodes
                if unit.lessons.count > 1 {
                    UnitPathConnector(count: unit.lessons.count, rowHeight: 118, amplitude: 66)
                        .stroke(
                            DuoColor.cardBorder,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [8, 10])
                        )
                        .frame(height: CGFloat(unit.lessons.count) * 118)
                }

                VStack(spacing: 0) {
                    ForEach(Array(unit.lessons.enumerated()), id: \.element.id) { index, lesson in
                        let isUnlocked = freePracticeEnabled || progress.isLessonUnlocked(
                            unitOrder: unit.order,
                            lessonIndex: index,
                            units: content.units
                        )
                        let isCompleted = progress.completedLessonIds.contains(lesson.id)
                        let isRecommended = (lesson.id == recommendedId) && !isCompleted
                        let bestAcc = progress.lessonBestAccuracy[lesson.id]
                        let xOffset = nodeXOffset(for: index, amplitude: 66)

                        lessonNodeRow(
                            lesson: lesson,
                            unit: unit,
                            isUnlocked: isUnlocked,
                            isCompleted: isCompleted,
                            isRecommended: isRecommended,
                            bestAccuracy: bestAcc,
                            xOffset: xOffset,
                            mode: mode
                        )
                        .frame(height: 118)
                        .id(lesson.id)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .padding(.bottom, 6)
        }
    }

    private func nodeXOffset(for index: Int, amplitude: CGFloat) -> CGFloat {
        // Classic smooth Duolingo sinusoidal zigzag: 0 -> right -> right/mid -> left -> ...
        CGFloat(sin(Double(index) * 1.25)) * amplitude
    }

    private func lessonNodeRow(
        lesson: QuestLesson,
        unit: QuestUnit,
        isUnlocked: Bool,
        isCompleted: Bool,
        isRecommended: Bool,
        bestAccuracy: Double?,
        xOffset: CGFloat,
        mode: ScriptMode
    ) -> some View {
        let unitColor = Color(hex: unit.colorHex)
        let unitLip = DuoColor.lipColor(forHex: unit.colorHex)

        let nodeFill: Color = {
            if isCompleted { return DuoColor.sunGold }
            if isUnlocked { return unitColor }
            return DuoColor.disabledBackground
        }()

        let nodeLip: Color = {
            if isCompleted { return DuoColor.sunGoldLip }
            if isUnlocked { return unitLip }
            return DuoColor.disabledLip
        }()

        let iconName: String = {
            if isCompleted { return "crown.fill" }
            if isUnlocked { return safeSFSymbol(lesson.icon, fallback: "star.fill") }
            return "lock.fill"
        }()

        return VStack(spacing: 5) {
            ZStack {
                // Pulsing ring on the current active lesson
                if isRecommended {
                    Circle()
                        .stroke(unitColor.opacity(0.45), lineWidth: 5)
                        .frame(width: 88, height: 88)
                        .scaleEffect(pulseActive ? 1.12 : 0.96)
                        .opacity(pulseActive ? 0.35 : 0.95)
                }

                // 3D Raised Circular Node Button
                Button {
                    if isUnlocked {
                        FeedbackService.shared.playTap()
                        previewItem = LessonPreviewItem(
                            id: lesson.id,
                            lesson: lesson,
                            unit: unit,
                            isCompleted: isCompleted,
                            bestAccuracy: bestAccuracy
                        )
                    } else {
                        FeedbackService.shared.playWrong()
                        showLockedTip()
                    }
                } label: {
                    ZStack {
                        // Bottom 3D lip
                        Circle()
                            .fill(nodeLip)
                            .frame(width: 72, height: 72)
                            .offset(y: 6)

                        // Top face
                        Circle()
                            .fill(nodeFill)
                            .frame(width: 72, height: 72)
                            .overlay(
                                // Glossy top highlight arc
                                Ellipse()
                                    .fill(Color.white.opacity(isUnlocked ? 0.25 : 0.1))
                                    .frame(width: 42, height: 14)
                                    .offset(y: -18)
                            )
                            .overlay {
                                if isCompleted {
                                    Circle()
                                        .strokeBorder(Color.white.opacity(0.55), lineWidth: 3)
                                } else if isRecommended {
                                    Circle()
                                        .strokeBorder(Color.white.opacity(0.65), lineWidth: 3)
                                }
                            }

                        Image(systemName: iconName)
                            .font(.system(size: isCompleted ? 27 : 26, weight: .heavy))
                            .foregroundStyle(isUnlocked ? .white : DuoColor.disabledText)

                        // Small checkmark badge on completed node
                        if isCompleted {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundStyle(DuoColor.featherGreen)
                                .background(Circle().fill(DuoColor.cardSurface).padding(2))
                                .offset(x: 25, y: -23)
                        }
                    }
                    .frame(width: 76, height: 78)
                }
                .buttonStyle(.plain)
                .overlay(alignment: .top) {
                    if isRecommended {
                        Text("開始".localizedScript(mode))
                            .font(DuoFont.badge)
                            .foregroundStyle(unitColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(DuoColor.cardSurface)
                                    .overlay(
                                        Capsule().strokeBorder(unitColor.opacity(0.65), lineWidth: 2)
                                    )
                            )
                            .shadow(color: Color.black.opacity(0.08), radius: 3, y: 2)
                            .offset(y: pulseActive ? -28 : -22)
                    }
                }
            }

            // Compact lesson label & accuracy badge
            HStack(spacing: 4) {
                Text(lesson.title.localizedScript(mode))
                    .font(DuoFont.captionBold)
                    .foregroundStyle(isUnlocked ? DuoColor.inkPrimary : DuoColor.inkTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if let acc = bestAccuracy, isCompleted {
                    Text("\(Int((acc * 100).rounded()))%")
                        .font(DuoFont.badge)
                        .foregroundStyle(DuoColor.sunGoldText)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(DuoColor.sunGoldSoft))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(DuoColor.cardSurface.opacity(0.92))
                    .overlay(
                        Capsule()
                            .strokeBorder(isCompleted ? DuoColor.sunGold.opacity(0.5) : DuoColor.cardBorder.opacity(0.8), lineWidth: 1)
                    )
            )
            .frame(maxWidth: 185)
        }
        .offset(x: xOffset)
    }

    // MARK: - Lesson Popover Sheet

    private func lessonPreviewSheet(_ item: LessonPreviewItem, mode: ScriptMode) -> some View {
        let unitColor = Color(hex: item.unit.colorHex)
        let unitLip = DuoColor.lipColor(forHex: item.unit.colorHex)

        return VStack(spacing: 16) {
            // Top colored header pill
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(item.isCompleted ? DuoColor.sunGold : unitColor)
                        .frame(width: 54, height: 54)
                    Image(systemName: item.isCompleted ? "crown.fill" : safeSFSymbol(item.lesson.icon, fallback: "star.fill"))
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("第 \(item.unit.order) 單元 · \(item.unit.title)".localizedScript(mode))
                        .font(DuoFont.captionBold)
                        .foregroundStyle(unitColor)
                    Text(item.lesson.title.localizedScript(mode))
                        .font(DuoFont.sectionTitle)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .lineLimit(2)
                }

                Spacer()
            }

            HStack(spacing: 10) {
                DuoBadgeTag(
                    "+\(item.lesson.xpReward) XP",
                    color: DuoColor.sunGoldText,
                    backgroundColor: DuoColor.sunGoldSoft,
                    systemImage: "sparkles"
                )
                DuoBadgeTag(
                    "\(item.lesson.questions.count) 題".localizedScript(mode),
                    color: DuoColor.skyBlueText,
                    backgroundColor: DuoColor.skyBlueSoft,
                    systemImage: "list.bullet.clipboard.fill"
                )
                if let bestAcc = item.bestAccuracy {
                    DuoBadgeTag(
                        "最佳 \(Int((bestAcc * 100).rounded()))%".localizedScript(mode),
                        color: DuoColor.featherGreenText,
                        backgroundColor: DuoColor.featherGreenSoft,
                        systemImage: "checkmark.seal.fill"
                    )
                }
                Spacer()
            }

            Text(
                (item.isCompleted
                 ? "已經通關啦！再挑戰一次可以刷高正確率兼賺額外 XP。"
                 : "預計只需 2–3 分鐘，答錯即時講解兼幫你記低陷阱！").localizedScript(mode)
            )
            .font(DuoFont.callout)
            .foregroundStyle(DuoColor.inkSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)

            DuoPrimaryButton(
                (item.isCompleted ? "再練一次" : "開始闖關").localizedScript(mode),
                systemImage: "play.fill",
                color: item.isCompleted ? DuoColor.featherGreen : unitColor,
                lipColor: item.isCompleted ? DuoColor.featherGreenLip : unitLip
            ) {
                let launch = ActiveLessonLaunch(
                    id: item.lesson.id,
                    lesson: item.lesson,
                    unitColorHex: item.unit.colorHex
                )
                previewItem = nil
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(120))
                    activeLaunch = launch
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(DuoColor.canvasBackground)
        .presentationDetents([.height(295)])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Bottom Celebration Banner

    private func finishBanner(mode: ScriptMode) -> some View {
        DuoCard(
            backgroundColor: DuoColor.sunGoldSoft,
            borderColor: DuoColor.sunGold.opacity(0.65),
            lipColor: DuoColor.sunGoldLip.opacity(0.6),
            padding: 16
        ) {
            HStack(spacing: 12) {
                MascotView(mood: .celebrate, size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text("通關全部 8 大單元".localizedScript(mode))
                        .font(DuoFont.headline)
                        .foregroundStyle(DuoColor.sunGoldText)
                    Text("你就能建立穩紮嘅文言＋閱讀＋寫作底子，2027 DSE 中文穩拿 Level 3！".localizedScript(mode))
                        .font(DuoFont.caption)
                        .foregroundStyle(DuoColor.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Helpers

    private func showLockedTip() {
        lockedTipTask?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            lockedTipMessage = "先完成上一關，一步步拿穩 3！"
        }
        lockedTipTask = Task {
            try? await Task.sleep(for: .seconds(2.3))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.25)) {
                    lockedTipMessage = nil
                }
            }
        }
    }

    private func safeSFSymbol(_ name: String, fallback: String) -> String {
        #if canImport(UIKit)
        if UIImage(systemName: name) != nil {
            return name
        }
        return fallback
        #else
        return name
        #endif
    }
}

// MARK: - Curved Sinusoidal Path Connector Shape

private struct UnitPathConnector: Shape {
    let count: Int
    let rowHeight: CGFloat
    let amplitude: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard count > 1 else { return path }

        let centerX = rect.midX
        let points: [CGPoint] = (0..<count).map { idx in
            let x = centerX + CGFloat(sin(Double(idx) * 1.25)) * amplitude
            let y = CGFloat(idx) * rowHeight + 40
            return CGPoint(x: x, y: y)
        }

        path.move(to: points[0])
        for i in 1..<points.count {
            let prev = points[i - 1]
            let curr = points[i]
            let midY = (prev.y + curr.y) / 2
            path.addCurve(
                to: curr,
                control1: CGPoint(x: prev.x, y: midY),
                control2: CGPoint(x: curr.x, y: midY)
            )
        }
        return path
    }
}
