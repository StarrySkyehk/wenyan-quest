import Foundation
import Observation

@Observable
final class ContentLoader {
    static let shared = ContentLoader()

    private(set) var prescribedTexts: [PrescribedText] = []
    private(set) var units: [QuestUnit] = []
    private(set) var lexicon: [LexiconEntry] = []
    private(set) var extraPassages: [ExtraPassage] = []
    private(set) var modernReadingGuides: [ModernReadingGuide] = []
    private(set) var writingLibrary: WritingLibrary = .empty
    private(set) var allQuestionsById: [String: QuizQuestion] = [:]
    private(set) var loadError: String?

    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
        loadAll()
    }

    func reload() {
        loadError = nil
        loadAll()
    }

    private func loadAll() {
        var errors: [String] = []

        let part1: [PrescribedText] = decodeJSON(named: "prescribed_texts_part1", errors: &errors) ?? []
        let part2: [PrescribedText] = decodeJSON(named: "prescribed_texts_part2", errors: &errors) ?? []
        prescribedTexts = (part1 + part2).sorted { $0.order < $1.order }

        let loadedUnits: [QuestUnit] = decodeJSON(named: "units", errors: &errors) ?? []
        units = loadedUnits.sorted { $0.order < $1.order }

        lexicon = decodeJSON(named: "lexicon", errors: &errors) ?? []
        extraPassages = decodeJSON(named: "extra_passages", errors: &errors) ?? []
        modernReadingGuides = decodeJSON(named: "modern_reading", errors: &errors) ?? []
        writingLibrary = decodeJSON(named: "writing_materials", errors: &errors) ?? .empty

        var questionIndex: [String: QuizQuestion] = [:]
        for text in prescribedTexts {
            for q in text.questions { questionIndex[q.id] = q }
        }
        for unit in units {
            for lesson in unit.lessons {
                for q in lesson.questions { questionIndex[q.id] = q }
            }
        }
        for passage in extraPassages {
            for q in passage.questions { questionIndex[q.id] = q }
        }
        for guide in modernReadingGuides {
            for q in guide.questions { questionIndex[q.id] = q }
        }
        for drill in writingLibrary.topicDrills {
            for q in drill.questions { questionIndex[q.id] = q }
        }
        allQuestionsById = questionIndex

        if !errors.isEmpty {
            loadError = errors.joined(separator: "\n")
        }
    }

    private func resourceURL(named name: String, ext: String = "json") -> URL? {
        if let url = bundle.url(forResource: name, withExtension: ext) {
            return url
        }
        if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: "Data") {
            return url
        }
        if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: "Resources/Data") {
            return url
        }
        return nil
    }

    private func decodeJSON<T: Decodable>(named name: String, errors: inout [String]) -> T? {
        guard let url = resourceURL(named: name) else {
            errors.append("找不到資料檔案：\(name).json")
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            errors.append("解析 \(name).json 失敗：\(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - Convenience Lookups

    func text(withId id: String) -> PrescribedText? {
        prescribedTexts.first { $0.id == id }
    }

    func lesson(withId id: String) -> QuestLesson? {
        for unit in units {
            if let match = unit.lessons.first(where: { $0.id == id }) {
                return match
            }
        }
        return nil
    }

    var totalLessonsCount: Int {
        units.reduce(0) { $0 + $1.lessons.count }
    }

    var totalClozeCount: Int {
        prescribedTexts.reduce(0) { $0 + $1.clozeQuotes.count }
    }
}
