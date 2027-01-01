import Charts
import SwiftUI

// MARK: - Profile View (Tab 5: 我的進度)

private struct DailyXPPoint: Identifiable {
    let id: String
    let label: String
    let xp: Int
    let isToday: Bool
}

struct ProfileView: View {
    private let progress = ProgressStore.shared
    private let content = ContentLoader.shared

    @State private var selectedBadge: BadgeItem?

    private var scholarLevel: Int {
        max(1, (progress.xp / 150) + 1)
    }

    private var xpIntoLevel: Int {
        progress.xp % 150
    }

    private var levelProgress: Double {
        Double(xpIntoLevel) / 150.0
    }

    private var scholarTitle: String {
        switch progress.xp {
        case 0..<150: return "初學童生"
        case 150..<450: return "書院學子"
        case 450..<900: return "秀才新星"
        case 900..<1500: return "舉人先鋒"
        case 1500..<2400: return "進士達人"
        default: return "文言宗師"
        }
    }

    private var weeklyData: [DailyXPPoint] {
        let cal = Calendar.current
        let today = Date()
        let weekdaySymbols = ["日", "一", "二", "三", "四", "五", "六"]

        return (0..<7).reversed().compactMap { offset in
            guard let date = cal.date(byAdding: .day, value: -offset, to: today) else {
                return nil
            }
            let key = ProgressStore.dayKey(for: date)
            let weekdayIndex = cal.component(.weekday, from: date) - 1
            let label = offset == 0 ? "今日" : weekdaySymbols[max(0, min(weekdayIndex, 6))]
            return DailyXPPoint(
                id: key,
                label: label,
                xp: progress.weeklyXP[key] ?? 0,
                isToday: offset == 0
            )
        }
    }

    private var weeklyTotalXP: Int {
        weeklyData.reduce(0) { $0 + $1.xp }
    }

    private var overallReadinessPercent: Int {
        let modules = progress.moduleReadiness
        guard !modules.isEmpty else { return 0 }
        let avg = modules.reduce(0.0) { $0 + $1.progress } / Double(modules.count)
        return Int((avg * 100).rounded())
    }

    var body: some View {
        let mode = progress.scriptMode

        NavigationStack {
            ScrollView {
                VStack(spacing: DuoLayout.sectionSpacing) {
                    heroCard(mode: mode)
                    statsGrid(mode: mode)
                    moduleReadinessCard(mode: mode)
                    weeklyXPChartCard(mode: mode)
                    badgesSection(mode: mode)
                    settingsShortcutCard(mode: mode)
                }
                .padding(.horizontal, DuoLayout.screenPadding)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(DuoColor.canvasBackground)
            .navigationTitle("我的進度".localizedScript(mode))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    .accessibilityLabel("設定".localizedScript(mode))
                }
            }
            .alert(
                selectedBadge?.title.localizedScript(mode) ?? "",
                isPresented: Binding(
                    get: { selectedBadge != nil },
                    set: { if !$0 { selectedBadge = nil } }
                ),
                presenting: selectedBadge
            ) { _ in
                Button("知道了".localizedScript(mode), role: .cancel) {}
            } message: { badge in
                let unlocked = progress.unlockedBadges.contains(badge.id)
                let status = unlocked ? "已解鎖" : "尚未解鎖（目標：\(badge.requirement)）"
                Text("\(badge.subtitle)\n\(status)".localizedScript(mode))
            }
        }
    }

    // MARK: - Scholar Profile Hero Card

    private func heroCard(mode: ScriptMode) -> some View {
        DuoCard(
            backgroundColor: DuoColor.featherGreenSoft,
            borderColor: DuoColor.featherGreen,
            lipColor: DuoColor.featherGreenLip,
            lipHeight: 5,
            padding: 18
        ) {
            VStack(spacing: 14) {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(DuoColor.cardSurface)
                            .frame(width: 96, height: 96)
                            .overlay(
                                Circle()
                                    .strokeBorder(DuoColor.featherGreen.opacity(0.45), lineWidth: 2)
                            )
                        MascotView(mood: .wave, size: 84)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(scholarTitle.localizedScript(mode))
                                .font(DuoFont.title)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Spacer()
                            NavigationLink {
                                SettingsView()
                            } label: {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(DuoColor.featherGreenText)
                                    .frame(width: 34, height: 34)
                                    .background(Circle().fill(DuoColor.cardSurface))
                                    .overlay(
                                        Circle()
                                            .strokeBorder(DuoColor.featherGreen.opacity(0.35), lineWidth: 1.5)
                                    )
                            }
                            .accessibilityLabel("開啟設定".localizedScript(mode))
                        }

                        HStack(spacing: 6) {
                            DuoBadgeTag(
                                "Lv. \(scholarLevel)",
                                color: .white,
                                backgroundColor: DuoColor.featherGreen,
                                systemImage: "crown.fill"
                            )
                            DuoBadgeTag(
                                "2027 DSE 中文穩 3".localizedScript(mode),
                                color: DuoColor.sapphireBlueText,
                                backgroundColor: DuoColor.cardSurface
                            )
                        }

                        HStack(spacing: 6) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(DuoColor.flameOrange)
                            Text("距 DSE \(progress.daysUntilExam) 日".localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.flameOrangeText)
                        }
                    }
                }

                VStack(spacing: 6) {
                    HStack {
                        Text("距離下一級 Lv. \(scholarLevel + 1)".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)
                        Spacer()
                        Text("\(xpIntoLevel) / 150 XP")
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.featherGreenText)
                    }
                    DuoProgressBar(
                        progress: levelProgress,
                        color: DuoColor.featherGreen,
                        trackColor: DuoColor.cardSurface,
                        height: 14
                    )
                }
            }
        }
    }

    // MARK: - 4 Core Stat Cards

    private func statsGrid(mode: ScriptMode) -> some View {
        let columns = [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12)
        ]

        return LazyVGrid(columns: columns, spacing: 12) {
            statCard(
                title: "連勝火焰".localizedScript(mode),
                value: "\(progress.streakDays)",
                unit: "日".localizedScript(mode),
                icon: "flame.fill",
                color: DuoColor.flameOrange,
                softColor: DuoColor.flameOrangeSoft
            )
            statCard(
                title: "最長連勝".localizedScript(mode),
                value: "\(progress.longestStreak)",
                unit: "日".localizedScript(mode),
                icon: "trophy.fill",
                color: DuoColor.sunGoldLip,
                softColor: DuoColor.sunGoldSoft
            )
            statCard(
                title: "總經驗 XP".localizedScript(mode),
                value: "\(progress.xp)",
                unit: "XP",
                icon: "bolt.fill",
                color: DuoColor.skyBlue,
                softColor: DuoColor.skyBlueSoft
            )
            statCard(
                title: "已通關數".localizedScript(mode),
                value: "\(progress.completedLessonIds.count)",
                unit: "/ \(max(content.totalLessonsCount, 1))",
                icon: "checkmark.seal.fill",
                color: DuoColor.featherGreen,
                softColor: DuoColor.featherGreenSoft
            )
        }
    }

    private func statCard(
        title: String,
        value: String,
        unit: String,
        icon: String,
        color: Color,
        softColor: Color
    ) -> some View {
        DuoCard(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(softColor)
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(color)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(value)
                            .font(DuoFont.rounded(size: 22, weight: .heavy))
                            .foregroundStyle(DuoColor.inkPrimary)
                            .contentTransition(.numericText())
                        Text(unit)
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    Text(title)
                        .font(DuoFont.caption)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - 5-Module Level 3 Readiness

    private func moduleReadinessCard(mode: ScriptMode) -> some View {
        let modules = progress.moduleReadiness

        return DuoCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("衝 3 五大模組準備度".localizedScript(mode))
                            .font(DuoFont.sectionTitle)
                            .foregroundStyle(DuoColor.inkPrimary)
                        Text("穩步推進每一科，2027 穩拿 Level 3".localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    Spacer()
                    DuoBadgeTag(
                        "\(overallReadinessPercent)%",
                        color: DuoColor.featherGreenText,
                        backgroundColor: DuoColor.featherGreenSoft,
                        systemImage: "chart.bar.fill"
                    )
                }

                VStack(spacing: 14) {
                    ForEach(modules) { module in
                        let color = Color(hex: module.colorHex)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: module.icon)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(color)
                                    .frame(width: 22)
                                Text(module.title.localizedScript(mode))
                                    .font(DuoFont.bodyBold)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                Text(module.subtitle.localizedScript(mode))
                                    .font(DuoFont.caption)
                                    .foregroundStyle(DuoColor.inkTertiary)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(module.percentage)%")
                                    .font(DuoFont.stat)
                                    .foregroundStyle(color)
                            }
                            DuoProgressBar(progress: module.progress, color: color, height: 12)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Weekly XP Curve (Swift Charts)

    private func weeklyXPChartCard(mode: ScriptMode) -> some View {
        let data = weeklyData
        let maxPoint = max(data.map(\.xp).max() ?? 0, progress.dailyXPGoal, 30)

        return DuoCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("本週 XP 曲線".localizedScript(mode))
                            .font(DuoFont.sectionTitle)
                            .foregroundStyle(DuoColor.inkPrimary)
                        Text("最近 7 日合共 \(weeklyTotalXP) XP · 目標每日 \(progress.dailyXPGoal) XP".localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                    Spacer()
                    DuoBadgeTag(
                        "今日 \(progress.todayXP)".localizedScript(mode),
                        color: DuoColor.featherGreenText,
                        backgroundColor: DuoColor.featherGreenSoft,
                        systemImage: "flame.fill"
                    )
                }

                Chart(data) { point in
                    BarMark(
                        x: .value("日期".localizedScript(mode), point.label.localizedScript(mode)),
                        y: .value("XP", point.xp)
                    )
                    .foregroundStyle(
                        point.isToday
                            ? DuoColor.featherGreen
                            : (point.xp >= progress.dailyXPGoal ? DuoColor.jadeTeal : DuoColor.featherGreen.opacity(0.65))
                    )
                    .cornerRadius(8)
                    .annotation(position: .top, spacing: 4) {
                        if point.xp > 0 {
                            Text("\(point.xp)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(point.isToday ? DuoColor.featherGreenText : DuoColor.inkSecondary)
                        }
                    }

                    RuleMark(y: .value("目標".localizedScript(mode), progress.dailyXPGoal))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        .foregroundStyle(DuoColor.sunGoldLip.opacity(0.75))
                }
                .chartYScale(domain: 0...(maxPoint + max(15, maxPoint / 5)))
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                            .foregroundStyle(DuoColor.cardBorder.opacity(0.6))
                        AxisValueLabel()
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(DuoColor.inkTertiary)
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(DuoColor.inkSecondary)
                    }
                }
                .frame(height: 190)
            }
        }
    }

    // MARK: - Badges Wall

    private func badgesSection(mode: ScriptMode) -> some View {
        let badges = ProgressStore.allBadges
        let unlockedCount = badges.filter { progress.unlockedBadges.contains($0.id) }.count
        let columns = [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ]

        return VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "成就徽章牆".localizedScript(mode),
                subtitle: "已解鎖 \(unlockedCount) / \(badges.count) 枚徽章".localizedScript(mode)
            )

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(badges) { badge in
                    let isUnlocked = progress.unlockedBadges.contains(badge.id)
                    let accent = Color(hex: badge.colorHex)
                    let lip = DuoColor.lipColor(forHex: badge.colorHex)

                    Button {
                        FeedbackService.shared.playTap()
                        selectedBadge = badge
                    } label: {
                        DuoCard(
                            backgroundColor: isUnlocked ? DuoColor.softColor(forHex: badge.colorHex) : DuoColor.cardSurface,
                            borderColor: isUnlocked ? accent : DuoColor.cardBorder,
                            lipColor: isUnlocked ? lip.opacity(0.75) : DuoColor.cardLip,
                            padding: 12
                        ) {
                            VStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(isUnlocked ? accent : DuoColor.disabledBackground)
                                        .frame(width: 50, height: 50)
                                    Image(systemName: isUnlocked ? badge.icon : "lock.fill")
                                        .font(.system(size: 22, weight: .heavy))
                                        .foregroundStyle(isUnlocked ? .white : DuoColor.disabledText)
                                }

                                Text(badge.title.localizedScript(mode))
                                    .font(DuoFont.callout)
                                    .foregroundStyle(isUnlocked ? DuoColor.inkPrimary : DuoColor.inkTertiary)
                                    .lineLimit(1)

                                Text((isUnlocked ? "已達成" : badge.requirement).localizedScript(mode))
                                    .font(DuoFont.badge)
                                    .foregroundStyle(isUnlocked ? accent : DuoColor.inkTertiary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(
                                        Capsule()
                                            .fill(isUnlocked ? DuoColor.cardSurface : DuoColor.subtleSurface)
                                    )
                            }
                            .frame(maxWidth: .infinity)
                            .opacity(isUnlocked ? 1.0 : 0.72)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Settings Quick Link Card

    private func settingsShortcutCard(mode: ScriptMode) -> some View {
        NavigationLink {
            SettingsView()
        } label: {
            DuoCard(
                backgroundColor: DuoColor.cardSurface,
                borderColor: DuoColor.skyBlue.opacity(0.55),
                lipColor: DuoColor.skyBlueLip.opacity(0.45),
                padding: 16
            ) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.skyBlueSoft)
                            .frame(width: 46, height: 46)
                        Image(systemName: "gearshape.2.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(DuoColor.skyBlue)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("學習設定、AI 助教與備份".localizedScript(mode))
                            .font(DuoFont.headline)
                            .foregroundStyle(DuoColor.inkPrimary)
                        Text("繁簡體・粵普發音・提醒・BYOK・JSON 備份".localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(DuoColor.inkTertiary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
