import Foundation
import Observation

@Observable
final class ProgressStore {
    static let shared = ProgressStore()

    static let defaultExamDate: Date = {
        var components = DateComponents()
        components.year = 2027
        components.month = 4
        components.day = 8
        components.hour = 8
        components.minute = 30
        components.timeZone = TimeZone(identifier: "Asia/Hong_Kong") ?? .current
        return Calendar.current.date(from: components) ?? Date().addingTimeInterval(86400 * 90)
    }()

    static let allBadges: [BadgeItem] = [
        BadgeItem(
            id: "first_lesson",
            title: "初試啼聲",
            subtitle: "完成第 1 個闖關課程",
            icon: "star.fill",
            colorHex: "58CC02",
            requirement: "完成 1 關"
        ),
        BadgeItem(
            id: "xp_100",
            title: "破冰百夫",
            subtitle: "累積獲得 100 XP",
            icon: "flame.fill",
            colorHex: "FF9600",
            requirement: "100 XP"
        ),
        BadgeItem(
            id: "xp_500",
            title: "文言新星",
            subtitle: "累積獲得 500 XP",
            icon: "sparkles",
            colorHex: "FFC800",
            requirement: "500 XP"
        ),
        BadgeItem(
            id: "streak_3",
            title: "三日連勝",
            subtitle: "連續溫習 3 天",
            icon: "bolt.fill",
            colorHex: "FF9600",
            requirement: "3 天連勝"
        ),
        BadgeItem(
            id: "streak_7",
            title: "七日堅持",
            subtitle: "連續溫習 7 天",
            icon: "crown.fill",
            colorHex: "FFC800",
            requirement: "7 天連勝"
        ),
        BadgeItem(
            id: "perfect_lesson",
            title: "全對達人",
            subtitle: "單關答對率達 100%",
            icon: "checkmark.seal.fill",
            colorHex: "1CB0F6",
            requirement: "100% 正確率"
        ),
        BadgeItem(
            id: "cloze_5",
            title: "默寫小能手",
            subtitle: "掌握 5 句範文名句填空",
            icon: "text.badge.checkmark",
            colorHex: "CE82FF",
            requirement: "掌握 5 句"
        ),
        BadgeItem(
            id: "lessons_10",
            title: "穩步衝3",
            subtitle: "完成 10 個闖關課程",
            icon: "trophy.fill",
            colorHex: "58CC02",
            requirement: "完成 10 關"
        ),
        BadgeItem(
            id: "bookmark_5",
            title: "勤學筆記",
            subtitle: "收藏 5 個範文／字詞／金句",
            icon: "bookmark.fill",
            colorHex: "1CB0F6",
            requirement: "收藏 5 項"
        ),
        BadgeItem(
            id: "srs_master",
            title: "記憶大師",
            subtitle: "建立 20 張間隔溫習卡",
            icon: "brain.head.profile",
            colorHex: "CE82FF",
            requirement: "20 張溫習卡"
        )
    ]

    private let fileURL: URL
    private var isBootstrapping = false

    // MARK: - Persistent Settings

    var scriptMode: ScriptMode = .traditional { didSet { scheduleSave() } }
    var speechAccent: SpeechAccent = .cantonese { didSet { scheduleSave() } }
    var speechRate: Float = 0.48 { didSet { scheduleSave() } }
    var soundEnabled: Bool = true { didSet { scheduleSave() } }
    var hapticsEnabled: Bool = true { didSet { scheduleSave() } }
    var challengeHeartsEnabled: Bool = false { didSet { scheduleSave() } }
    var dailyXPGoal: Int = 50 { didSet { scheduleSave() } }
    var examDate: Date = ProgressStore.defaultExamDate { didSet { scheduleSave() } }
    var themeMode: ThemeMode = .system { didSet { scheduleSave() } }
    var reminderEnabled: Bool = false { didSet { scheduleSave() } }
    var reminderHour: Int = 20 { didSet { scheduleSave() } }
    var reminderMinute: Int = 0 { didSet { scheduleSave() } }
    var aiProvider: AIProviderType = .openAICompatible { didSet { scheduleSave() } }
    var aiBaseURL: String = AIProviderType.openAICompatible.defaultBaseURL { didSet { scheduleSave() } }
    var aiModel: String = AIProviderType.openAICompatible.defaultModel { didSet { scheduleSave() } }

    // MARK: - Progress State

    var xp: Int = 0 { didSet { scheduleSave() } }
    var todayXP: Int = 0 { didSet { scheduleSave() } }
    var streakDays: Int = 0 { didSet { scheduleSave() } }
    var longestStreak: Int = 0 { didSet { scheduleSave() } }
    var lastActiveDayKey: String? { didSet { scheduleSave() } }
    var hearts: Int = 5 { didSet { scheduleSave() } }
    var maxHearts: Int = 5 { didSet { scheduleSave() } }
    var completedLessonIds: Set<String> = [] { didSet { scheduleSave() } }
    var lessonBestAccuracy: [String: Double] = [:] { didSet { scheduleSave() } }
    var masteredClozeIds: Set<String> = [] { didSet { scheduleSave() } }
    var bookmarkedQuoteIds: Set<String> = [] { didSet { scheduleSave() } }
    var bookmarkedLexiconIds: Set<String> = [] { didSet { scheduleSave() } }
    var bookmarkedTextIds: Set<String> = [] { didSet { scheduleSave() } }
    var mistakeRecords: [String: MistakeRecord] = [:] { didSet { scheduleSave() } }
    var srsItems: [String: SRSItem] = [:] { didSet { scheduleSave() } }
    var weeklyXP: [String: Int] = [:] { didSet { scheduleSave() } }
    var unlockedBadges: Set<String> = [] { didSet { scheduleSave() } }
    var activeDayKeys: Set<String> = [] { didSet { scheduleSave() } }

    // MARK: - Date Formatter Helper

    private static let dayKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func dayKey(for date: Date = Date()) -> String {
        dayKeyFormatter.string(from: date)
    }

    // MARK: - Init & Persistence

    init(fileURL: URL? = nil) {
        if let customURL = fileURL {
            self.fileURL = customURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.fileURL = docs.appendingPathComponent("wenyanquest_progress.json")
        }
        loadFromDisk()
        refreshDailyState()
    }

    private func scheduleSave() {
        guard !isBootstrapping else { return }
        saveToDisk()
    }

    private func buildPayload() -> BackupPayload {
        BackupPayload(
            version: 1,
            exportedAt: Date(),
            scriptMode: scriptMode,
            speechAccent: speechAccent,
            speechRate: speechRate,
            soundEnabled: soundEnabled,
            hapticsEnabled: hapticsEnabled,
            challengeHeartsEnabled: challengeHeartsEnabled,
            dailyXPGoal: dailyXPGoal,
            examDate: examDate,
            themeMode: themeMode,
            reminderEnabled: reminderEnabled,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            aiProvider: aiProvider,
            aiBaseURL: aiBaseURL,
            aiModel: aiModel,
            xp: xp,
            todayXP: todayXP,
            streakDays: streakDays,
            longestStreak: longestStreak,
            lastActiveDayKey: lastActiveDayKey,
            hearts: hearts,
            maxHearts: maxHearts,
            completedLessonIds: completedLessonIds,
            lessonBestAccuracy: lessonBestAccuracy,
            masteredClozeIds: masteredClozeIds,
            bookmarkedQuoteIds: bookmarkedQuoteIds,
            bookmarkedLexiconIds: bookmarkedLexiconIds,
            bookmarkedTextIds: bookmarkedTextIds,
            mistakeRecords: mistakeRecords,
            srsItems: srsItems,
            weeklyXP: weeklyXP,
            unlockedBadges: unlockedBadges,
            activeDayKeys: activeDayKeys
        )
    }

    private func applyPayload(_ payload: BackupPayload) {
        isBootstrapping = true
        defer { isBootstrapping = false }

        scriptMode = payload.scriptMode
        speechAccent = payload.speechAccent
        speechRate = min(max(payload.speechRate, 0.25), 0.75)
        soundEnabled = payload.soundEnabled
        hapticsEnabled = payload.hapticsEnabled
        challengeHeartsEnabled = payload.challengeHeartsEnabled
        dailyXPGoal = max(payload.dailyXPGoal, 10)
        examDate = payload.examDate
        themeMode = payload.themeMode
        reminderEnabled = payload.reminderEnabled
        reminderHour = min(max(payload.reminderHour, 0), 23)
        reminderMinute = min(max(payload.reminderMinute, 0), 59)
        aiProvider = payload.aiProvider
        aiBaseURL = payload.aiBaseURL
        aiModel = payload.aiModel

        xp = max(payload.xp, 0)
        todayXP = max(payload.todayXP, 0)
        streakDays = max(payload.streakDays, 0)
        longestStreak = max(payload.longestStreak, 0)
        lastActiveDayKey = payload.lastActiveDayKey
        maxHearts = max(payload.maxHearts, 1)
        hearts = min(max(payload.hearts, 0), maxHearts)
        completedLessonIds = payload.completedLessonIds
        lessonBestAccuracy = payload.lessonBestAccuracy
        masteredClozeIds = payload.masteredClozeIds
        bookmarkedQuoteIds = payload.bookmarkedQuoteIds
        bookmarkedLexiconIds = payload.bookmarkedLexiconIds
        bookmarkedTextIds = payload.bookmarkedTextIds
        mistakeRecords = payload.mistakeRecords
        srsItems = payload.srsItems
        weeklyXP = payload.weeklyXP
        unlockedBadges = payload.unlockedBadges
        activeDayKeys = payload.activeDayKeys
    }

    private func loadFromDisk() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let payload = try decoder.decode(BackupPayload.self, from: data)
            applyPayload(payload)
        } catch {
            // Keep clean defaults if stored file is unreadable.
        }
    }

    private func saveToDisk() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(buildPayload())
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Avoid crashing UI on transient disk write errors.
        }
    }

    private func refreshDailyState(now: Date = Date()) {
        let todayKey = Self.dayKey(for: now)
        let yesterdayKey = Self.dayKey(for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)

        if lastActiveDayKey != todayKey {
            todayXP = weeklyXP[todayKey] ?? 0
            if let last = lastActiveDayKey, last != yesterdayKey {
                streakDays = 0
            }
        }
    }

    private func recordActivity(earnedXP: Int, now: Date = Date()) {
        let todayKey = Self.dayKey(for: now)
        let yesterdayKey = Self.dayKey(for: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)

        if lastActiveDayKey != todayKey {
            if lastActiveDayKey == yesterdayKey {
                streakDays += 1
            } else {
                streakDays = 1
            }
            lastActiveDayKey = todayKey
            todayXP = 0
        } else if streakDays == 0 {
            streakDays = 1
        }

        if streakDays > longestStreak {
            longestStreak = streakDays
        }
        activeDayKeys.insert(todayKey)

        if earnedXP > 0 {
            xp += earnedXP
            todayXP += earnedXP
            weeklyXP[todayKey] = (weeklyXP[todayKey] ?? 0) + earnedXP
        }
    }

    // MARK: - Core Actions

    func recordQuestionAttempt(question: QuizQuestion, correct: Bool) {
        let now = Date()
        let qid = question.id

        // Update mistake records
        if correct {
            if var existing = mistakeRecords[qid] {
                existing.resolved = true
                mistakeRecords[qid] = existing
            }
        } else {
            if var existing = mistakeRecords[qid] {
                existing.wrongCount += 1
                existing.lastWrongAt = now
                existing.resolved = false
                mistakeRecords[qid] = existing
            } else {
                mistakeRecords[qid] = MistakeRecord(
                    questionId: qid,
                    wrongCount: 1,
                    lastWrongAt: now,
                    resolved: false
                )
            }
        }

        // SM-2 Spaced Repetition Update
        let quality: Double = correct ? 4.0 : 1.0
        var item = srsItems[qid] ?? SRSItem(
            questionId: qid,
            intervalDays: 0,
            easeFactor: 2.5,
            repetitions: 0,
            dueDate: now,
            lastReviewedAt: nil
        )

        if correct {
            switch item.repetitions {
            case 0:
                item.intervalDays = 1
            case 1:
                item.intervalDays = 6
            default:
                item.intervalDays = max(1, Int((Double(item.intervalDays) * item.easeFactor).rounded()))
            }
            item.repetitions += 1
        } else {
            item.repetitions = 0
            item.intervalDays = 1
        }

        let delta = 0.1 - (5.0 - quality) * (0.08 + (5.0 - quality) * 0.02)
        item.easeFactor = max(1.3, item.easeFactor + delta)
        item.lastReviewedAt = now
        item.dueDate = Calendar.current.date(byAdding: .day, value: item.intervalDays, to: now) ?? now.addingTimeInterval(86400)
        srsItems[qid] = item

        recordActivity(earnedXP: correct ? 2 : 0, now: now)
        evaluateBadges()
    }

    func completeLesson(lessonId: String, xpEarned: Int, accuracy: Double) {
        let clampedAccuracy = min(max(accuracy, 0), 1)
        completedLessonIds.insert(lessonId)

        let previousBest = lessonBestAccuracy[lessonId] ?? 0
        if clampedAccuracy > previousBest {
            lessonBestAccuracy[lessonId] = clampedAccuracy
        }

        recordActivity(earnedXP: max(xpEarned, 0))
        if clampedAccuracy >= 1.0 {
            unlockedBadges.insert("perfect_lesson")
        }
        evaluateBadges()
    }

    func toggleBookmarkText(_ id: String) {
        if bookmarkedTextIds.contains(id) {
            bookmarkedTextIds.remove(id)
        } else {
            bookmarkedTextIds.insert(id)
        }
        evaluateBadges()
    }

    func toggleBookmarkLexicon(_ id: String) {
        if bookmarkedLexiconIds.contains(id) {
            bookmarkedLexiconIds.remove(id)
        } else {
            bookmarkedLexiconIds.insert(id)
        }
        evaluateBadges()
    }

    func toggleBookmarkQuote(_ id: String) {
        if bookmarkedQuoteIds.contains(id) {
            bookmarkedQuoteIds.remove(id)
        } else {
            bookmarkedQuoteIds.insert(id)
        }
        evaluateBadges()
    }

    func markClozeMastered(_ id: String) {
        masteredClozeIds.insert(id)
        recordActivity(earnedXP: 5)
        evaluateBadges()
    }

    @discardableResult
    func consumeHeartIfNeeded() -> Bool {
        guard challengeHeartsEnabled else { return true }
        if hearts > 0 {
            hearts -= 1
            return hearts > 0
        }
        return false
    }

    func refillHearts() {
        hearts = maxHearts
    }

    func isLessonUnlocked(unitOrder: Int, lessonIndex: Int, units: [QuestUnit]) -> Bool {
        // First lesson of first unit is always unlocked.
        let sortedUnits = units.sorted { $0.order < $1.order }
        guard let unitPos = sortedUnits.firstIndex(where: { $0.order == unitOrder }) else {
            return true
        }
        if unitPos == 0 && lessonIndex == 0 {
            return true
        }

        let currentUnit = sortedUnits[unitPos]
        if lessonIndex > 0 {
            let prevLesson = currentUnit.lessons[lessonIndex - 1]
            return completedLessonIds.contains(prevLesson.id)
        }

        // First lesson of subsequent unit unlocks when previous unit's last lesson is done
        // OR at least 50% of previous unit is completed (friendly pacing for beginners!).
        let prevUnit = sortedUnits[unitPos - 1]
        guard !prevUnit.lessons.isEmpty else { return true }
        let completedInPrev = prevUnit.lessons.filter { completedLessonIds.contains($0.id) }.count
        if let lastPrev = prevUnit.lessons.last, completedLessonIds.contains(lastPrev.id) {
            return true
        }
        return completedInPrev * 2 >= prevUnit.lessons.count
    }

    func dueSRSQuestions(allQuestions: [String: QuizQuestion]) -> [QuizQuestion] {
        let now = Date()
        return srsItems.values
            .filter { $0.dueDate <= now }
            .sorted { $0.dueDate < $1.dueDate }
            .compactMap { allQuestions[$0.questionId] }
    }

    func mistakeQuestions(allQuestions: [String: QuizQuestion]) -> [QuizQuestion] {
        return mistakeRecords.values
            .filter { !$0.resolved }
            .sorted { $0.lastWrongAt > $1.lastWrongAt }
            .compactMap { allQuestions[$0.questionId] }
    }

    // MARK: - Backup & Reset

    func exportBackupData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(buildPayload())
    }

    func importBackupData(_ data: Data) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(BackupPayload.self, from: data)
        applyPayload(payload)
        saveToDisk()
    }

    func resetAllProgress() {
        isBootstrapping = true
        xp = 0
        todayXP = 0
        streakDays = 0
        longestStreak = 0
        lastActiveDayKey = nil
        hearts = maxHearts
        completedLessonIds = []
        lessonBestAccuracy = [:]
        masteredClozeIds = []
        bookmarkedQuoteIds = []
        bookmarkedLexiconIds = []
        bookmarkedTextIds = []
        mistakeRecords = [:]
        srsItems = [:]
        weeklyXP = [:]
        unlockedBadges = []
        activeDayKeys = []
        isBootstrapping = false
        saveToDisk()
    }

    // MARK: - Computed Metrics

    var daysUntilExam: Int {
        let cal = Calendar.current
        let startToday = cal.startOfDay(for: Date())
        let startExam = cal.startOfDay(for: examDate)
        let diff = cal.dateComponents([.day], from: startToday, to: startExam).day ?? 0
        return max(diff, 0)
    }

    var moduleReadiness: [ModuleReadiness] {
        let content = ContentLoader.shared

        // 1. 十二篇範文 (prescribed text questions + cloze quotes)
        let textQuestionIds = Set(content.prescribedTexts.flatMap { $0.questions.map(\.id) })
        let totalTextCloze = max(content.totalClozeCount, 1)
        let masteredTextQuestions = textQuestionIds.filter { srsItems[$0]?.repetitions ?? 0 >= 1 }.count
        let textQProgress = textQuestionIds.isEmpty ? 0 : Double(masteredTextQuestions) / Double(textQuestionIds.count)
        let clozeProgress = Double(masteredClozeIds.count) / Double(totalTextCloze)
        let prescribedProgress = min(1.0, (textQProgress * 0.5) + (clozeProgress * 0.5))

        // 2. 文言基礎 (units 1-3)
        let foundationLessons = content.units
            .filter { $0.order <= 3 }
            .flatMap(\.lessons)
        let foundationDone = foundationLessons.filter { completedLessonIds.contains($0.id) }.count
        let foundationProgress = foundationLessons.isEmpty ? 0 : Double(foundationDone) / Double(foundationLessons.count)

        // 3. 課外文言 (extra passages)
        let epQuestionIds = Set(content.extraPassages.flatMap { $0.questions.map(\.id) })
        let epDone = epQuestionIds.filter { srsItems[$0]?.repetitions ?? 0 >= 1 }.count
        let epProgress = epQuestionIds.isEmpty ? 0 : Double(epDone) / Double(epQuestionIds.count)

        // 4. 白話閱讀 (modern reading guides)
        let mrQuestionIds = Set(content.modernReadingGuides.flatMap { $0.questions.map(\.id) })
        let mrDone = mrQuestionIds.filter { srsItems[$0]?.repetitions ?? 0 >= 1 }.count
        let mrProgress = mrQuestionIds.isEmpty ? 0 : Double(mrDone) / Double(mrQuestionIds.count)

        // 5. 寫作卷二 (writing topic drills + bookmarked quotes)
        let wqQuestionIds = Set(content.writingLibrary.topicDrills.flatMap { $0.questions.map(\.id) })
        let wqDone = wqQuestionIds.filter { srsItems[$0]?.repetitions ?? 0 >= 1 }.count
        let wqQProgress = wqQuestionIds.isEmpty ? 0 : Double(wqDone) / Double(wqQuestionIds.count)
        let quoteGoal = Double(min(bookmarkedQuoteIds.count, 8)) / 8.0
        let writingProgress = min(1.0, wqQProgress * 0.7 + quoteGoal * 0.3)

        return [
            ModuleReadiness(
                id: "foundation",
                title: "文言基礎",
                subtitle: "虛詞・實詞・句式",
                progress: foundationProgress,
                colorHex: "58CC02",
                icon: "sparkles"
            ),
            ModuleReadiness(
                id: "prescribed",
                title: "十二篇範文",
                subtitle: "釋義・名句・題庫",
                progress: prescribedProgress,
                colorHex: "1CB0F6",
                icon: "books.vertical.fill"
            ),
            ModuleReadiness(
                id: "extra",
                title: "課外文言",
                subtitle: "卷一乙部古文實戰",
                progress: epProgress,
                colorHex: "FF9600",
                icon: "scroll.fill"
            ),
            ModuleReadiness(
                id: "modern",
                title: "白話閱讀",
                subtitle: "答題公式與技巧",
                progress: mrProgress,
                colorHex: "CE82FF",
                icon: "doc.text.magnifyingglass"
            ),
            ModuleReadiness(
                id: "writing",
                title: "寫作卷二",
                subtitle: "框架・金句・審題",
                progress: writingProgress,
                colorHex: "FF4B4B",
                icon: "pencil.and.outline"
            )
        ]
    }

    // MARK: - Badge Evaluation

    private func evaluateBadges() {
        if !completedLessonIds.isEmpty {
            unlockedBadges.insert("first_lesson")
        }
        if xp >= 100 {
            unlockedBadges.insert("xp_100")
        }
        if xp >= 500 {
            unlockedBadges.insert("xp_500")
        }
        if streakDays >= 3 || longestStreak >= 3 {
            unlockedBadges.insert("streak_3")
        }
        if streakDays >= 7 || longestStreak >= 7 {
            unlockedBadges.insert("streak_7")
        }
        if masteredClozeIds.count >= 5 {
            unlockedBadges.insert("cloze_5")
        }
        if completedLessonIds.count >= 10 {
            unlockedBadges.insert("lessons_10")
        }
        let totalBookmarks = bookmarkedTextIds.count + bookmarkedLexiconIds.count + bookmarkedQuoteIds.count
        if totalBookmarks >= 5 {
            unlockedBadges.insert("bookmark_5")
        }
        if srsItems.count >= 20 {
            unlockedBadges.insert("srs_master")
        }
    }
}
