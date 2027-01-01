# 《文言衝3》 (WenyanQuest) — Technical & Content Contract

## Target
- App Name (Display): `文言衝3`
- Bundle ID: `com.starryskyehk.wenyanquest`
- Platform: iOS 17.0+, Swift 5.9+, SwiftUI (`@Observable`)
- Project tool: `XcodeGen` (`project.yml`)
- CI: GitHub Actions `.github/workflows/build-ipa.yml` (default `macos-15-intel`, selectable `macos-26`, `macos-15`, `macos-26-intel`), produces **unsigned** `WenyanQuest.ipa` (`Payload/WenyanQuest.app` zipped as `.ipa`).
- Language: Source content MUST be written in authentic **HKDSE Traditional Chinese (繁體中文)**. Simplified Chinese is converted dynamically via `ChineseConverter`.
- Audio: Offline `AVSpeechSynthesizer` switching between Cantonese (`zh-HK`) and Mandarin (`zh-TW` / `zh-CN`).
- Storage: Local JSON atomic file persistence (`ProgressStore`), JSON Export/Import backup, SM-2 spaced repetition, `CloudSyncProvider` protocol stub (for future signed CloudKit).
- Optional AI Tutor: BYOK (`OpenAI Compatible` + `Gemini Native`), API key stored in iOS Keychain.

## Directory & File Ownership
- `project.yml`, `.github/workflows/build-ipa.yml`, `scripts/validate_data.py`
- `WenyanQuest/App/WenyanQuestApp.swift`, `WenyanQuest/App/MainTabView.swift`
- `WenyanQuest/Models/Models.swift`
- `WenyanQuest/Services/ContentLoader.swift`
- `WenyanQuest/Services/ProgressStore.swift`
- `WenyanQuest/Services/ChineseConverter.swift`
- `WenyanQuest/Services/SpeechService.swift`
- `WenyanQuest/Services/FeedbackService.swift`
- `WenyanQuest/Services/KeychainService.swift`
- `WenyanQuest/Services/AITutorService.swift`
- `WenyanQuest/Services/NotificationService.swift`
- `WenyanQuest/Services/CloudSyncProvider.swift`
- `WenyanQuest/DesignSystem/Theme.swift`
- `WenyanQuest/DesignSystem/Components.swift`
- `WenyanQuest/Views/Components/MascotView.swift`
- `WenyanQuest/Views/Components/TappableTextView.swift`
- `WenyanQuest/Views/Components/ConfettiView.swift`
- `WenyanQuest/Views/Components/AITutorSheet.swift`
- `WenyanQuest/Views/Tabs/QuestPathView.swift`
- `WenyanQuest/Views/Tabs/TextsLibraryView.swift`
- `WenyanQuest/Views/Tabs/SpecialDrillsView.swift`
- `WenyanQuest/Views/Tabs/ReviewView.swift`
- `WenyanQuest/Views/Tabs/ProfileView.swift`
- `WenyanQuest/Views/Quiz/QuizSessionView.swift`
- `WenyanQuest/Views/Quiz/QuestionViews.swift`
- `WenyanQuest/Views/Detail/TextDetailView.swift`
- `WenyanQuest/Views/Detail/ClozePracticeView.swift`
- `WenyanQuest/Views/Detail/PassageDetailView.swift`
- `WenyanQuest/Views/Detail/WritingDetailView.swift`
- `WenyanQuest/Views/Detail/ModernReadingDetailView.swift`
- `WenyanQuest/Views/Detail/LexiconView.swift`
- `WenyanQuest/Views/Detail/MatchPairsGameView.swift`
- `WenyanQuest/Views/Settings/SettingsView.swift`
- `WenyanQuest/Resources/Data/prescribed_texts_part1.json` (Texts 1–6)
- `WenyanQuest/Resources/Data/prescribed_texts_part2.json` (Texts 7–12)
- `WenyanQuest/Resources/Data/lexicon.json`
- `WenyanQuest/Resources/Data/units.json`
- `WenyanQuest/Resources/Data/extra_passages.json`
- `WenyanQuest/Resources/Data/modern_reading.json`
- `WenyanQuest/Resources/Data/writing_materials.json`
- `WenyanQuest/Resources/Assets.xcassets/...`

## JSON Data Schemas (UTF-8, Traditional Chinese)

### 1. `prescribed_texts_part1.json` & `prescribed_texts_part2.json`
Each file is a JSON **array** of `PrescribedText` objects:
```json
[
  {
    "id": "text_01",
    "order": 1,
    "title": "論仁、論孝、論君子",
    "author": "孔子及其弟子",
    "dynasty": "先秦",
    "source": "《論語》",
    "category": "語錄與諸子",
    "examFocusTag": "常青核心",
    "themeSummary": "儒家修身處世的三大核心：仁、孝、君子之德。",
    "background": "……",
    "rhetoricPoints": [
      { "name": "對比", "example": "君子喻於義，小人喻於利。", "effect": "鮮明對照君子與小人的價值取向。" }
    ],
    "examTraps": [
      "「去仁」解作「捨棄仁德」，切勿譯為「離開仁德」。"
    ],
    "crossTextTips": "可與《魚我所欲也》比較儒家「義」的觀念。",
    "paragraphs": [
      {
        "id": "t01_p01",
        "heading": "論仁（一）",
        "original": "子曰：「不仁者不可以久處約，不可以長處樂。仁者安仁，知者利仁。」",
        "translation": "孔子說：「沒有仁德的人不能長久處於窮困，也不能長久處於安樂……",
        "glosses": [
          { "word": "約", "meaning": "窮困、困厄", "pos": "名詞", "note": "古今異義，非現代「約定」" },
          { "word": "知", "meaning": "通「智」，聰明有智慧的人", "pos": "名詞", "note": "通假字" }
        ]
      }
    ],
    "clozeQuotes": [
      {
        "id": "t01_c01",
        "sentence": "君子喻於義，小人喻於利。",
        "blanks": ["義", "利"],
        "distractors": ["仁", "信", "財", "名"],
        "hint": "君子與小人各自明白的事物"
      }
    ],
    "questions": [
      {
        "id": "t01_q01",
        "type": "multipleChoice",
        "skillTag": "字詞解釋",
        "prompt": "「仁者安仁，知者利仁」中「知」字解作：",
        "options": ["知道", "通「智」，明智的人", "了解", "告知"],
        "correctIndex": 1,
        "explanation": "「知」是通假字，通「智」，指有智慧的人。",
        "relatedTextId": "text_01"
      }
    ]
  }
]
```
Note: `category` must be one of: `"語錄與諸子"`, `"史傳表議"`, `"山水遊記"`, `"唐詩宋詞"`.
Note: In `clozeQuotes`, every string in `blanks` MUST appear verbatim as a substring in `sentence`.

### 2. `units.json`
JSON array of `QuestUnit` objects (8 units covering beginner zero-to-Level-3 path):
```json
[
  {
    "id": "unit_01",
    "order": 1,
    "title": "文言破冰入門",
    "subtitle": "六大救命虛詞：之乎者也其以",
    "colorHex": "58CC02",
    "icon": "sparkles",
    "lessons": [
      {
        "id": "u01_l01",
        "title": "「之」的三個身份",
        "xpReward": 20,
        "icon": "star.fill",
        "questions": [
          {
            "id": "q_u01_01",
            "type": "multipleChoice",
            "skillTag": "虛詞",
            "prompt": "「學而時習之」的「之」是甚麼意思？",
            "options": ["的", "代詞（指學過的知識）", "去、往", "語氣詞"],
            "correctIndex": 1,
            "explanation": "動詞「習」後面的「之」通常作代詞，指代前面提到的事物。",
            "relatedTextId": null
          },
          {
            "id": "q_u01_02",
            "type": "wordOrder",
            "skillTag": "語譯",
            "prompt": "拼出正確白話語譯：「學而時習之」",
            "sourceText": "學而時習之",
            "wordBank": ["學習", "並", "時常", "溫習", "它", "立刻", "忘記"],
            "correctSequence": ["學習", "並", "時常", "溫習", "它"],
            "explanation": "「而」表順承（並），「時」解作時常，「之」代指所學知識。"
          },
          {
            "id": "q_u01_03",
            "type": "matchPairs",
            "skillTag": "字詞配對",
            "prompt": "把文言虛詞和最常見意思配對",
            "pairs": [
              { "left": "之（結構助詞）", "right": "的" },
              { "left": "乎（句尾）", "right": "嗎／呢" },
              { "left": "也（句尾）", "right": "啊（判斷/陳述）" },
              { "left": "者", "right": "……的人／事物" }
            ],
            "explanation": "掌握基本虛詞就能看懂一半文言長句的骨架！"
          },
          {
            "id": "q_u01_04",
            "type": "clozeFill",
            "skillTag": "背誦默寫",
            "prompt": "補全名句：魚，我所欲也；熊掌，亦我所欲也。",
            "sentence": "魚，我所欲也；熊掌，亦我所欲也。",
            "blanks": ["欲", "熊掌"],
            "options": ["欲", "熊掌", "惡", "生"],
            "explanation": "「欲」指喜愛、想要。"
          }
        ]
      }
    ]
  }
]
```
Supported `Question.type` values:
- `"multipleChoice"` (uses `prompt`, `options`, `correctIndex`, optional `sourceText`, `explanation`, `skillTag`, `relatedTextId`)
- `"wordOrder"` (uses `prompt`, `sourceText`, `wordBank`, `correctSequence`, `explanation`, `skillTag`, `relatedTextId`)
- `"matchPairs"` (uses `prompt`, `pairs` [{`left`, `right`}], `explanation`, `skillTag`, `relatedTextId`)
- `"clozeFill"` (uses `prompt`, `sentence`, `blanks`, `options`, `explanation`, `skillTag`, `relatedTextId`)

### 3. `lexicon.json`
JSON array of `LexiconEntry` objects:
```json
[
  {
    "id": "lex_01",
    "word": "之",
    "category": "虛詞",
    "jyutping": "zi1",
    "pinyin": "zhī",
    "senses": [
      { "meaning": "代詞：他、她、它、這", "pos": "代詞", "example": "學而時習之（《論語》）", "exampleTranslation": "學習並時常溫習它。" },
      { "meaning": "結構助詞：的", "pos": "助詞", "example": "先帝之殊遇（《出師表》）", "exampleTranslation": "先帝特別的待遇。" },
      { "meaning": "動詞：往、去", "pos": "動詞", "example": "均之二策（《廉頗藺相如列傳》）", "exampleTranslation": "比較這兩條策略（此處作代詞「這」）。" }
    ],
    "trapTip": "動詞後多數是代詞；名詞之間多數是「的」；地點前多數解作「往、去」。"
  }
]
```
`category` must be one of: `"實詞"`, `"虛詞"`, `"通假字"`, `"古今異義"`, `"一詞多義"`, `"詞類活用"`.

### 4. `extra_passages.json`
JSON array of `ExtraPassage` objects (Paper 1 Part B extracurricular classical texts):
```json
[
  {
    "id": "ep_01",
    "title": "自相矛盾",
    "source": "《韓非子》",
    "difficulty": "入門",
    "summary": "揭露說話前後矛盾、難以自圓其說的邏輯漏洞。",
    "original": "楚人有鬻盾與矛者，譽之曰：……",
    "translation": "有個賣盾和矛的楚國人……",
    "glosses": [
      { "word": "鬻", "meaning": "賣", "pos": "動詞", "note": "音「育」" }
    ],
    "questions": [ /* same QuizQuestion schema */ ]
  }
]
```
`difficulty`: `"入門"`, `"進階"`, `"DSE實戰"`.

### 5. `modern_reading.json`
JSON array of `ModernReadingGuide` objects (Paper 1 Part B modern Chinese reading strategies):
```json
[
  {
    "id": "mr_01",
    "title": "主旨歸納三步法",
    "tag": "必拿基礎分",
    "summary": "看標題、抓首尾段、找反覆關鍵詞，穩拿 Level 3。",
    "formula": "本文透過記敘/論述【內容】，抒發/揭示了【感情/道理】。",
    "steps": ["第一步：圈出文章標題與開頭結尾的點題句", "第二步：標出重複出現的情緒詞或論點詞"],
    "examples": [
      { "excerpt": "……", "analysis": "……" }
    ],
    "pitfalls": ["只抄寫情節而不寫作者情感或中心思想"],
    "questions": [ /* same QuizQuestion schema */ ]
  }
]
```

### 6. `writing_materials.json`
JSON object (`WritingLibrary`):
```json
{
  "frameworks": [
    {
      "id": "wf_01",
      "title": "穩 3 議論文五段萬用框架",
      "genre": "議論文",
      "summary": "結構清晰、扣題緊密，最容易穩過 Level 3。",
      "structure": ["第一段：開門見山，明確表態立場", "第二段：正面論據一（古今例子＋扣題）"],
      "tip": "每段第一句寫「主題句」，閱卷員一眼看清結構。"
    }
  ],
  "quotes": [
    {
      "id": "wq_01",
      "quote": "君子求諸己，小人求諸人。",
      "author": "《論語》",
      "theme": "修身",
      "usage": "適合寫自我反省、責任感、成長等題目。",
      "sampleSentence": "正如《論語》所言：「君子求諸己，小人求諸人。」面對挫折時，我們更應先反思自身不足。"
    }
  ],
  "topicDrills": [
    {
      "id": "wt_01",
      "topic": "「遲到」",
      "genre": "記敘抒情",
      "goodAngle": "不只寫上學遲到，而是透過一次遲到反思自己忽略身邊人或錯失珍惜的時光。",
      "questions": [ /* same QuizQuestion schema */ ]
    }
  ]
}
```
Note: `quote.theme` examples: `"修身"`, `"家國"`, `"成長"`, `"逆境"`, `"科技與傳統"`, `"人情與珍惜"`.

## Swift Model & Service Signatures (Strict Contract)
All views consume these exact names:
- `ContentLoader.shared`: `prescribedTexts: [PrescribedText]`, `units: [QuestUnit]`, `lexicon: [LexiconEntry]`, `extraPassages: [ExtraPassage]`, `modernReadingGuides: [ModernReadingGuide]`, `writingLibrary: WritingLibrary`, `allQuestionsById: [String: QuizQuestion]`, `loadError: String?`.
- `ProgressStore.shared` (`@Observable`):
  - Persistent settings: `scriptMode: ScriptMode` (`.traditional` / `.simplified`), `speechAccent: SpeechAccent` (`.cantonese` / `.mandarin`), `speechRate: Float`, `soundEnabled: Bool`, `hapticsEnabled: Bool`, `challengeHeartsEnabled: Bool`, `dailyXPGoal: Int`, `examDate: Date` (default `2027-04-08`), `themeMode: ThemeMode` (`.system` / `.light` / `.dark`), `reminderEnabled: Bool`, `reminderHour: Int`, `reminderMinute: Int`, `aiProvider: AIProviderType` (`.openAICompatible` / `.gemini`), `aiBaseURL: String`, `aiModel: String`.
  - Progress state: `xp: Int`, `todayXP: Int`, `streakDays: Int`, `longestStreak: Int`, `lastActiveDayKey: String?`, `hearts: Int`, `maxHearts: Int` (5), `completedLessonIds: Set<String>`, `lessonBestAccuracy: [String: Double]`, `masteredClozeIds: Set<String>`, `bookmarkedQuoteIds: Set<String>`, `bookmarkedLexiconIds: Set<String>`, `bookmarkedTextIds: Set<String>`, `mistakeRecords: [String: MistakeRecord]`, `srsItems: [String: SRSItem]`, `weeklyXP: [String: Int]`, `unlockedBadges: Set<String>`, `activeDayKeys: Set<String>`.
  - Methods:
    - `recordQuestionAttempt(question: QuizQuestion, correct: Bool)`
    - `completeLesson(lessonId: String, xpEarned: Int, accuracy: Double)`
    - `toggleBookmarkText(_ id: String)`, `toggleBookmarkLexicon(_ id: String)`, `toggleBookmarkQuote(_ id: String)`
    - `markClozeMastered(_ id: String)`
    - `consumeHeartIfNeeded() -> Bool`, `refillHearts()`
    - `isLessonUnlocked(unitOrder: Int, lessonIndex: Int, units: [QuestUnit]) -> Bool`
    - `dueSRSQuestions(allQuestions: [String: QuizQuestion]) -> [QuizQuestion]`
    - `mistakeQuestions(allQuestions: [String: QuizQuestion]) -> [QuizQuestion]`
    - `exportBackupData() throws -> Data`
    - `importBackupData(_ data: Data) throws`
    - `resetAllProgress()`
    - `daysUntilExam: Int`
    - `moduleReadiness: [ModuleReadiness]`
- `ChineseConverter.convert(_ text: String, to mode: ScriptMode) -> String`
  - Plus `String.localizedScript(_ mode: ScriptMode) -> String` helper!
- `SpeechService.shared`:
  - `speak(_ text: String, accent: SpeechAccent? = nil, rate: Float? = nil)`
  - `stop()`
  - `isSpeaking: Bool`
- `FeedbackService.shared`:
  - `playCorrect()`, `playWrong()`, `playLessonComplete()`, `playTap()`, `playMatch()`
- `KeychainService`: `save(key: String, value: String) -> Bool`, `read(key: String) -> String?`, `delete(key: String)`
- `AITutorService.shared`:
  - `ask(prompt: String, systemPrompt: String) async throws -> String`
  - `testConnection() async throws -> String`
  - `isConfigured: Bool`
- `NotificationService.shared`:
  - `requestAndSchedule(hour: Int, minute: Int, enabled: Bool) async -> Bool`
- `CloudSyncProvider` protocol + `LocalOnlyCloudSyncProvider` stub.
