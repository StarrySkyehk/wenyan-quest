import Foundation

// MARK: - User Preferences & Settings Enums

enum ScriptMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case traditional
    case simplified

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .traditional: return "繁體中文"
        case .simplified: return "简体中文"
        }
    }

    var shortLabel: String {
        switch self {
        case .traditional: return "繁"
        case .simplified: return "简"
        }
    }
}

enum SpeechAccent: String, Codable, CaseIterable, Identifiable, Sendable {
    case cantonese
    case mandarin

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cantonese: return "粵語 (香港)"
        case .mandarin: return "普通話"
        }
    }

    var shortLabel: String {
        switch self {
        case .cantonese: return "粵"
        case .mandarin: return "普"
        }
    }

    var preferredVoiceCodes: [String] {
        switch self {
        case .cantonese: return ["zh-HK"]
        case .mandarin: return ["zh-TW", "zh-CN", "zh-SG"]
        }
    }
}

enum ThemeMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "跟隨系統"
        case .light: return "淺色模式"
        case .dark: return "深色模式"
        }
    }
}

enum AIProviderType: String, Codable, CaseIterable, Identifiable, Sendable {
    case openAICompatible
    case gemini

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .openAICompatible: return "OpenAI 相容 API"
        case .gemini: return "Google Gemini API"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .openAICompatible: return "https://api.openai.com/v1"
        case .gemini: return "https://generativelanguage.googleapis.com"
        }
    }

    var defaultModel: String {
        switch self {
        case .openAICompatible: return "gpt-4o-mini"
        case .gemini: return "gemini-2.0-flash"
        }
    }
}

// MARK: - Core Literary & Quiz Models

struct GlossEntry: Codable, Identifiable, Hashable, Sendable {
    let word: String
    let meaning: String
    let pos: String
    let note: String?

    var id: String { "\(word)|\(pos)|\(meaning)" }

    enum CodingKeys: String, CodingKey {
        case word, meaning, pos, note
    }
}

struct RhetoricPoint: Codable, Identifiable, Hashable, Sendable {
    let name: String
    let example: String
    let effect: String

    var id: String { "\(name)|\(example)" }

    enum CodingKeys: String, CodingKey {
        case name, example, effect
    }
}

struct ClozeQuote: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let sentence: String
    let blanks: [String]
    let distractors: [String]
    let hint: String?
}

struct MatchPair: Codable, Identifiable, Hashable, Sendable {
    let left: String
    let right: String

    var id: String { "\(left)|\(right)" }

    enum CodingKeys: String, CodingKey {
        case left, right
    }
}

enum QuestionType: String, Codable, CaseIterable, Sendable {
    case multipleChoice
    case wordOrder
    case matchPairs
    case clozeFill
}

struct QuizQuestion: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let type: QuestionType
    let skillTag: String
    let prompt: String
    let sourceText: String?
    let options: [String]?
    let correctIndex: Int?
    let wordBank: [String]?
    let correctSequence: [String]?
    let pairs: [MatchPair]?
    let sentence: String?
    let blanks: [String]?
    let explanation: String
    let relatedTextId: String?

    init(
        id: String,
        type: QuestionType,
        skillTag: String,
        prompt: String,
        sourceText: String? = nil,
        options: [String]? = nil,
        correctIndex: Int? = nil,
        wordBank: [String]? = nil,
        correctSequence: [String]? = nil,
        pairs: [MatchPair]? = nil,
        sentence: String? = nil,
        blanks: [String]? = nil,
        explanation: String,
        relatedTextId: String? = nil
    ) {
        self.id = id
        self.type = type
        self.skillTag = skillTag
        self.prompt = prompt
        self.sourceText = sourceText
        self.options = options
        self.correctIndex = correctIndex
        self.wordBank = wordBank
        self.correctSequence = correctSequence
        self.pairs = pairs
        self.sentence = sentence
        self.blanks = blanks
        self.explanation = explanation
        self.relatedTextId = relatedTextId
    }
}

struct TextParagraph: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let heading: String
    let original: String
    let translation: String
    let glosses: [GlossEntry]
}

struct PrescribedText: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let order: Int
    let title: String
    let author: String
    let dynasty: String
    let source: String
    let category: String
    let examFocusTag: String
    let themeSummary: String
    let background: String
    let rhetoricPoints: [RhetoricPoint]
    let examTraps: [String]
    let crossTextTips: String
    let paragraphs: [TextParagraph]
    let clozeQuotes: [ClozeQuote]
    let questions: [QuizQuestion]
}

// MARK: - Quest Path Models

struct QuestLesson: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let xpReward: Int
    let icon: String
    let questions: [QuizQuestion]
}

struct QuestUnit: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let order: Int
    let title: String
    let subtitle: String
    let colorHex: String
    let icon: String
    let lessons: [QuestLesson]
}

// MARK: - Lexicon Models

struct LexiconSense: Codable, Identifiable, Hashable, Sendable {
    let meaning: String
    let pos: String
    let example: String
    let exampleTranslation: String

    var id: String { "\(pos)|\(meaning)|\(example)" }

    enum CodingKeys: String, CodingKey {
        case meaning, pos, example, exampleTranslation
    }
}

struct LexiconEntry: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let word: String
    let category: String
    let jyutping: String
    let pinyin: String
    let senses: [LexiconSense]
    let trapTip: String
}

// MARK: - Paper 1 Part B Models

struct ExtraPassage: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let source: String
    let difficulty: String
    let summary: String
    let original: String
    let translation: String
    let glosses: [GlossEntry]
    let questions: [QuizQuestion]
}

struct ReadingExample: Codable, Identifiable, Hashable, Sendable {
    let excerpt: String
    let analysis: String

    var id: String { excerpt }

    enum CodingKeys: String, CodingKey {
        case excerpt, analysis
    }
}

struct ModernReadingGuide: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let tag: String
    let summary: String
    let formula: String
    let steps: [String]
    let examples: [ReadingExample]
    let pitfalls: [String]
    let questions: [QuizQuestion]
}

// MARK: - Paper 2 Writing Models

struct WritingFramework: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let genre: String
    let summary: String
    let structure: [String]
    let tip: String
}

struct WritingQuote: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let quote: String
    let author: String
    let theme: String
    let usage: String
    let sampleSentence: String
}

struct WritingTopicDrill: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let topic: String
    let genre: String
    let goodAngle: String
    let questions: [QuizQuestion]
}

struct WritingLibrary: Codable, Hashable, Sendable {
    let frameworks: [WritingFramework]
    let quotes: [WritingQuote]
    let topicDrills: [WritingTopicDrill]

    static let empty = WritingLibrary(frameworks: [], quotes: [], topicDrills: [])
}

// MARK: - Progress, SRS, Readiness & Backup Models

struct MistakeRecord: Codable, Identifiable, Hashable, Sendable {
    let questionId: String
    var wrongCount: Int
    var lastWrongAt: Date
    var resolved: Bool

    var id: String { questionId }
}

struct SRSItem: Codable, Identifiable, Hashable, Sendable {
    let questionId: String
    var intervalDays: Int
    var easeFactor: Double
    var repetitions: Int
    var dueDate: Date
    var lastReviewedAt: Date?

    var id: String { questionId }
}

struct ModuleReadiness: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let progress: Double
    let colorHex: String
    let icon: String

    var percentage: Int {
        Int((min(max(progress, 0), 1) * 100).rounded())
    }
}

struct BadgeItem: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let colorHex: String
    let requirement: String
}

struct BackupPayload: Codable, Sendable {
    var version: Int = 1
    var exportedAt: Date = Date()

    // Settings
    var scriptMode: ScriptMode
    var speechAccent: SpeechAccent
    var speechRate: Float
    var soundEnabled: Bool
    var hapticsEnabled: Bool
    var challengeHeartsEnabled: Bool
    var dailyXPGoal: Int
    var examDate: Date
    var themeMode: ThemeMode
    var reminderEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var aiProvider: AIProviderType
    var aiBaseURL: String
    var aiModel: String

    // Progress
    var xp: Int
    var todayXP: Int
    var streakDays: Int
    var longestStreak: Int
    var lastActiveDayKey: String?
    var hearts: Int
    var maxHearts: Int
    var completedLessonIds: Set<String>
    var lessonBestAccuracy: [String: Double]
    var masteredClozeIds: Set<String>
    var bookmarkedQuoteIds: Set<String>
    var bookmarkedLexiconIds: Set<String>
    var bookmarkedTextIds: Set<String>
    var mistakeRecords: [String: MistakeRecord]
    var srsItems: [String: SRSItem]
    var weeklyXP: [String: Int]
    var unlockedBadges: Set<String>
    var activeDayKeys: Set<String>
}
