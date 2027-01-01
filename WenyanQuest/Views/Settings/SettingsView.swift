import SwiftUI
import UniformTypeIdentifiers

// MARK: - Settings View

struct SettingsView: View {
    @Bindable private var progress = ProgressStore.shared
    private let cloudSync: CloudSyncProvider = LocalOnlyCloudSyncProvider()

    @State private var apiKeyInput: String = ""
    @State private var hasStoredAPIKey: Bool = false
    @State private var keyStatusMessage: String?
    @State private var isTestingAI: Bool = false
    @State private var aiTestResult: String?
    @State private var aiTestSucceeded: Bool?

    @State private var reminderStatusMessage: String?
    @State private var isSchedulingReminder: Bool = false

    @State private var exportFileURL: URL?
    @State private var showImporter: Bool = false
    @State private var alertTitle: String = ""
    @State private var alertMessage: String = ""
    @State private var showAlert: Bool = false
    @State private var showResetConfirmation: Bool = false

    private let xpGoals = [30, 50, 80, 120]

    // Map speechRate (0.30...0.65) to friendly 0.6x...1.3x multiplier
    private var speechMultiplierBinding: Binding<Double> {
        Binding(
            get: {
                let raw = Double(progress.speechRate) / 0.50
                return min(max(raw, 0.6), 1.3)
            },
            set: { newValue in
                let clamped = min(max(newValue, 0.6), 1.3)
                progress.speechRate = Float(clamped * 0.50)
            }
        )
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                components.hour = progress.reminderHour
                components.minute = progress.reminderMinute
                return Calendar.current.date(from: components) ?? Date()
            },
            set: { newDate in
                let cal = Calendar.current
                progress.reminderHour = cal.component(.hour, from: newDate)
                progress.reminderMinute = cal.component(.minute, from: newDate)
                if progress.reminderEnabled {
                    Task {
                        await applyReminderSchedule(enabled: true)
                    }
                }
            }
        )
    }

    var body: some View {
        let mode = progress.scriptMode

        ScrollView {
            VStack(spacing: DuoLayout.sectionSpacing) {
                learningPreferencesSection(mode: mode)
                reminderSection(mode: mode)
                aiTutorSection(mode: mode)
                backupAndCloudSection(mode: mode)
                aboutSection(mode: mode)
            }
            .padding(.horizontal, DuoLayout.screenPadding)
            .padding(.top, 12)
            .padding(.bottom, 36)
        }
        .background(DuoColor.canvasBackground)
        .navigationTitle("學習設定".localizedScript(mode))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            hasStoredAPIKey = AITutorService.shared.isConfigured
            prepareExportFile()
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleImportResult(result, mode: mode)
        }
        .confirmationDialog(
            "確定重置所有學習進度？".localizedScript(mode),
            isPresented: $showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("確定重置".localizedScript(mode), role: .destructive) {
                progress.resetAllProgress()
                prepareExportFile()
                presentAlert(
                    title: "已重置進度".localizedScript(mode),
                    message: "所有 XP、連勝、錯題及溫習紀錄已清空，隨時可以重新出發！".localizedScript(mode)
                )
            }
            Button("取消".localizedScript(mode), role: .cancel) {}
        } message: {
            Text("此操作會清除所有 XP、連勝、收藏、錯題與闖關紀錄，但會保留你的偏好與 AI 金鑰。建議先匯出 JSON 備份。".localizedScript(mode))
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("知道了".localizedScript(mode), role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    // MARK: - 1. 學習偏好

    private func learningPreferencesSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader("學習偏好".localizedScript(mode))

            DuoCard(padding: 16) {
                VStack(alignment: .leading, spacing: 18) {
                    // Script toggle
                    VStack(alignment: .leading, spacing: 8) {
                        settingLabel(icon: "textformat", title: "介面與內容文字".localizedScript(mode), color: DuoColor.featherGreen)
                        Picker("介面文字".localizedScript(mode), selection: $progress.scriptMode) {
                            Text("繁體中文（貼合 DSE）".localizedScript(mode)).tag(ScriptMode.traditional)
                            Text("简体中文").tag(ScriptMode.simplified)
                        }
                        .pickerStyle(.segmented)
                    }

                    Divider()

                    // Speech Accent + Speed Slider + Test Button
                    VStack(alignment: .leading, spacing: 10) {
                        settingLabel(icon: "speaker.wave.2.fill", title: "離線朗讀口音與語速".localizedScript(mode), color: DuoColor.skyBlue)

                        Picker("口音".localizedScript(mode), selection: $progress.speechAccent) {
                            Text("粵語 zh-HK".localizedScript(mode)).tag(SpeechAccent.cantonese)
                            Text("普通話".localizedScript(mode)).tag(SpeechAccent.mandarin)
                        }
                        .pickerStyle(.segmented)

                        VStack(spacing: 4) {
                            HStack {
                                Text("語速".localizedScript(mode))
                                    .font(DuoFont.captionBold)
                                    .foregroundStyle(DuoColor.inkSecondary)
                                Spacer()
                                Text(String(format: "%.2fx", speechMultiplierBinding.wrappedValue))
                                    .font(DuoFont.stat)
                                    .foregroundStyle(DuoColor.skyBlueText)
                            }
                            Slider(value: speechMultiplierBinding, in: 0.6...1.3, step: 0.05)
                                .tint(DuoColor.skyBlue)
                        }

                        DuoSecondaryButton(
                            "試聽發音".localizedScript(mode),
                            systemImage: "play.circle.fill",
                            borderColor: DuoColor.skyBlue.opacity(0.6),
                            lipColor: DuoColor.skyBlueLip.opacity(0.45),
                            textColor: DuoColor.skyBlueText,
                            verticalPadding: 10
                        ) {
                            let sample = progress.speechAccent == .cantonese
                                ? "學而時習之，不亦說乎？今日一齊溫習文言衝3！"
                                : "學而時習之，不亦說乎？今天一起複習文言衝3！"
                            SpeechService.shared.speak(
                                sample.localizedScript(mode),
                                accent: progress.speechAccent,
                                rate: progress.speechRate
                            )
                        }
                    }

                    Divider()

                    // Daily XP Goal Picker
                    VStack(alignment: .leading, spacing: 8) {
                        settingLabel(icon: "target", title: "每日 XP 目標".localizedScript(mode), color: DuoColor.sunGoldLip)
                        HStack(spacing: 8) {
                            ForEach(xpGoals, id: \.self) { goal in
                                let selected = progress.dailyXPGoal == goal
                                Button {
                                    FeedbackService.shared.playTap()
                                    progress.dailyXPGoal = goal
                                } label: {
                                    Text("\(goal)")
                                        .font(DuoFont.stat)
                                        .foregroundStyle(selected ? .white : DuoColor.inkPrimary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(selected ? DuoColor.featherGreen : DuoColor.subtleSurface)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .strokeBorder(selected ? DuoColor.featherGreenLip : DuoColor.cardBorder, lineWidth: 1.5)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider()

                    // Challenge Hearts Mode
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(isOn: $progress.challengeHeartsEnabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("5 顆心挑戰模式".localizedScript(mode))
                                    .font(DuoFont.bodyBold)
                                    .foregroundStyle(DuoColor.inkPrimary)
                                Text("開啟後答錯會扣心；關閉則享無限體力輕鬆學".localizedScript(mode))
                                    .font(DuoFont.caption)
                                    .foregroundStyle(DuoColor.inkSecondary)
                            }
                        }
                        .tint(DuoColor.coralRed)

                        if progress.challengeHeartsEnabled {
                            HStack {
                                HStack(spacing: 4) {
                                    ForEach(0..<progress.maxHearts, id: \.self) { idx in
                                        Image(systemName: idx < progress.hearts ? "heart.fill" : "heart")
                                            .foregroundStyle(idx < progress.hearts ? DuoColor.coralRed : DuoColor.inkTertiary)
                                    }
                                }
                                Spacer()
                                Button {
                                    FeedbackService.shared.playCorrect()
                                    progress.refillHearts()
                                } label: {
                                    Text("立即補滿紅心".localizedScript(mode))
                                        .font(DuoFont.captionBold)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Capsule().fill(DuoColor.coralRed))
                                }
                                .buttonStyle(.plain)
                                .disabled(progress.hearts >= progress.maxHearts)
                                .opacity(progress.hearts >= progress.maxHearts ? 0.5 : 1)
                            }
                        }
                    }

                    Divider()

                    // Sound & Haptics
                    Toggle(isOn: $progress.soundEnabled) {
                        settingLabel(icon: "music.note", title: "答題音效".localizedScript(mode), color: DuoColor.royalPurple)
                    }
                    .tint(DuoColor.featherGreen)

                    Toggle(isOn: $progress.hapticsEnabled) {
                        settingLabel(icon: "iphone.radiowaves.left.and.right", title: "觸感震動回饋".localizedScript(mode), color: DuoColor.jadeTeal)
                    }
                    .tint(DuoColor.featherGreen)

                    Divider()

                    // 2027 DSE Exam Date
                    DatePicker(
                        selection: $progress.examDate,
                        displayedComponents: .date
                    ) {
                        settingLabel(icon: "calendar", title: "2027 DSE 考試日期".localizedScript(mode), color: DuoColor.flameOrange)
                    }
                    .tint(DuoColor.featherGreen)

                    Divider()

                    // Theme Mode
                    VStack(alignment: .leading, spacing: 8) {
                        settingLabel(icon: "paintbrush.fill", title: "外觀主題".localizedScript(mode), color: DuoColor.sapphireBlue)
                        Picker("外觀主題".localizedScript(mode), selection: $progress.themeMode) {
                            Text("跟隨系統".localizedScript(mode)).tag(ThemeMode.system)
                            Text("淺色".localizedScript(mode)).tag(ThemeMode.light)
                            Text("深色".localizedScript(mode)).tag(ThemeMode.dark)
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }
        }
    }

    // MARK: - 2. 每日學習提醒

    private func reminderSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader("每日學習提醒".localizedScript(mode))

            DuoCard(padding: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(
                        isOn: Binding(
                            get: { progress.reminderEnabled },
                            set: { newValue in
                                progress.reminderEnabled = newValue
                                Task {
                                    await applyReminderSchedule(enabled: newValue)
                                }
                            }
                        )
                    ) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("開啟每日連勝提醒".localizedScript(mode))
                                .font(DuoFont.bodyBold)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Text("每日只需 5 分鐘，溫柔提醒唔斷連勝".localizedScript(mode))
                                .font(DuoFont.caption)
                                .foregroundStyle(DuoColor.inkSecondary)
                        }
                    }
                    .tint(DuoColor.featherGreen)
                    .disabled(isSchedulingReminder)

                    if progress.reminderEnabled {
                        Divider()
                        DatePicker(
                            "提醒時間".localizedScript(mode),
                            selection: reminderTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                        .font(DuoFont.bodyBold)
                        .tint(DuoColor.featherGreen)
                    }

                    if let reminderStatusMessage {
                        HStack(spacing: 6) {
                            Image(systemName: progress.reminderEnabled ? "bell.badge.fill" : "bell.slash")
                                .foregroundStyle(progress.reminderEnabled ? DuoColor.featherGreen : DuoColor.inkSecondary)
                            Text(reminderStatusMessage)
                                .font(DuoFont.caption)
                                .foregroundStyle(DuoColor.inkSecondary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(DuoColor.subtleSurface)
                        )
                    }
                }
            }
        }
    }

    // MARK: - 3. AI 助教設定 (BYOK)

    private func aiTutorSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader(
                "AI 助教設定（選填 BYOK）".localizedScript(mode),
                subtitle: "核心學習完全離線免費，填入自有金鑰可解鎖 AI 詳解".localizedScript(mode)
            )

            DuoCard(padding: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    // Key status badge
                    HStack {
                        DuoBadgeTag(
                            (hasStoredAPIKey ? "已儲存金鑰（Keychain）" : "尚未設定金鑰").localizedScript(mode),
                            color: hasStoredAPIKey ? DuoColor.featherGreenText : DuoColor.inkSecondary,
                            backgroundColor: hasStoredAPIKey ? DuoColor.featherGreenSoft : DuoColor.subtleSurface,
                            systemImage: hasStoredAPIKey ? "checkmark.shield.fill" : "key.fill"
                        )
                        Spacer()
                    }

                    // Provider Picker
                    Picker("服務提供者".localizedScript(mode), selection: $progress.aiProvider) {
                        Text("OpenAI 兼容接口".localizedScript(mode)).tag(AIProviderType.openAICompatible)
                        Text("Gemini 原生接口".localizedScript(mode)).tag(AIProviderType.gemini)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: progress.aiProvider) { _, newProvider in
                        progress.aiBaseURL = newProvider.defaultBaseURL
                        progress.aiModel = newProvider.defaultModel
                        aiTestResult = nil
                    }

                    // Presets
                    if progress.aiProvider == .openAICompatible {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("一鍵套用常用預設：".localizedScript(mode))
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)

                            HStack(spacing: 8) {
                                presetChip("OpenAI", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini")
                                presetChip("DeepSeek", baseURL: "https://api.deepseek.com/v1", model: "deepseek-chat")
                                presetChip("OpenRouter", baseURL: "https://openrouter.ai/api/v1", model: "openai/gpt-4o-mini")
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Base URL")
                                .font(DuoFont.captionBold)
                                .foregroundStyle(DuoColor.inkSecondary)
                            TextField("https://api.openai.com/v1", text: $progress.aiBaseURL)
                                .font(DuoFont.callout)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(DuoColor.subtleSurface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .strokeBorder(DuoColor.cardBorder, lineWidth: 1)
                                        )
                                )
                        }
                    }

                    // Model Field
                    VStack(alignment: .leading, spacing: 6) {
                        Text("模型名稱 (Model)".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)
                        TextField(progress.aiProvider.defaultModel, text: $progress.aiModel)
                            .font(DuoFont.callout)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(DuoColor.subtleSurface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(DuoColor.cardBorder, lineWidth: 1)
                                    )
                            )
                    }

                    // API Key SecureField (Keychain only!)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("API Key（僅加密儲存於本機 Keychain）".localizedScript(mode))
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.inkSecondary)

                        SecureField(
                            (hasStoredAPIKey ? "已儲存金鑰，輸入新值可覆蓋…" : "貼上你的 API Key…").localizedScript(mode),
                            text: $apiKeyInput
                        )
                        .font(DuoFont.callout)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(DuoColor.subtleSurface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(DuoColor.cardBorder, lineWidth: 1)
                                )
                        )
                    }

                    HStack(spacing: 10) {
                        DuoPrimaryButton(
                            "儲存金鑰".localizedScript(mode),
                            systemImage: "lock.fill",
                            color: DuoColor.featherGreen,
                            lipColor: DuoColor.featherGreenLip,
                            isDisabled: apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                            verticalPadding: 11
                        ) {
                            saveAPIKey(mode: mode)
                        }

                        DuoSecondaryButton(
                            "清除".localizedScript(mode),
                            systemImage: "trash",
                            borderColor: DuoColor.coralRed.opacity(0.55),
                            lipColor: DuoColor.coralRedLip.opacity(0.35),
                            textColor: DuoColor.coralRedText,
                            isFullWidth: false,
                            verticalPadding: 11
                        ) {
                            clearAPIKey(mode: mode)
                        }
                    }

                    if let keyStatusMessage {
                        Text(keyStatusMessage)
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.featherGreenText)
                    }

                    // Connection test
                    DuoSecondaryButton(
                        (isTestingAI ? "連線測試中…" : "測試連線").localizedScript(mode),
                        systemImage: isTestingAI ? "hourglass" : "antenna.radiowaves.left.and.right",
                        borderColor: DuoColor.skyBlue.opacity(0.6),
                        lipColor: DuoColor.skyBlueLip.opacity(0.45),
                        textColor: DuoColor.skyBlueText,
                        verticalPadding: 11
                    ) {
                        testAIConnection(mode: mode)
                    }
                    .disabled(isTestingAI)

                    if let aiTestResult {
                        let ok = aiTestSucceeded == true
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(ok ? DuoColor.featherGreen : DuoColor.coralRed)
                                .padding(.top, 2)
                            Text(aiTestResult)
                                .font(DuoFont.caption)
                                .foregroundStyle(ok ? DuoColor.inkPrimary : DuoColor.coralRedText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(ok ? DuoColor.featherGreenSoft : DuoColor.coralRedSoft)
                        )
                    }
                }
            }
        }
    }

    private func presetChip(_ title: String, baseURL: String, model: String) -> some View {
        let isActive = progress.aiBaseURL == baseURL && progress.aiModel == model
        return Button {
            FeedbackService.shared.playTap()
            progress.aiProvider = .openAICompatible
            progress.aiBaseURL = baseURL
            progress.aiModel = model
            aiTestResult = nil
        } label: {
            Text(title)
                .font(DuoFont.captionBold)
                .foregroundStyle(isActive ? .white : DuoColor.royalPurpleText)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isActive ? DuoColor.royalPurple : DuoColor.royalPurpleSoft)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 4. 數據備份與雲同步

    private func backupAndCloudSection(mode: ScriptMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DuoSectionHeader("數據備份與雲同步".localizedScript(mode))

            DuoCard(padding: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    if let url = exportFileURL {
                        ShareLink(item: url) {
                            HStack(spacing: 8) {
                                Image(systemName: "square.and.arrow.up.fill")
                                    .font(.system(size: 15, weight: .bold))
                                Text("匯出進度備份 (JSON)".localizedScript(mode))
                                    .font(DuoFont.headline)
                            }
                        }
                        .buttonStyle(
                            DuoTactileButtonStyle(
                                fillColor: DuoColor.skyBlue,
                                lipColor: DuoColor.skyBlueLip,
                                textColor: .white,
                                verticalPadding: 13
                            )
                        )
                        .simultaneousGesture(TapGesture().onEnded {
                            prepareExportFile()
                        })
                    } else {
                        DuoPrimaryButton(
                            "匯出進度備份 (JSON)".localizedScript(mode),
                            systemImage: "square.and.arrow.up.fill",
                            color: DuoColor.skyBlue,
                            lipColor: DuoColor.skyBlueLip
                        ) {
                            prepareExportFile()
                        }
                    }

                    DuoSecondaryButton(
                        "匯入進度備份 (JSON)".localizedScript(mode),
                        systemImage: "square.and.arrow.down.fill",
                        borderColor: DuoColor.cardBorder,
                        lipColor: DuoColor.cardLip,
                        textColor: DuoColor.inkPrimary
                    ) {
                        showImporter = true
                    }

                    // Cloud sync informational card
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "icloud.slash.fill")
                                .foregroundStyle(DuoColor.sapphireBlue)
                            Text("iCloud 雲同步架構已預留".localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkPrimary)
                            Spacer()
                            DuoBadgeTag(
                                cloudSync.providerName.localizedScript(mode),
                                color: DuoColor.sapphireBlueText,
                                backgroundColor: DuoColor.cardSurface
                            )
                        }
                        Text("由於未簽名的側載 IPA 無法啟用 CloudKit 權限，目前使用本機離線儲存與 JSON 手動備份。日後如改用付費 Apple Developer 簽名，只需替換 CloudSyncProvider 即可無縫升級 iCloud 同步。".localizedScript(mode))
                            .font(DuoFont.caption)
                            .foregroundStyle(DuoColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(DuoColor.sapphireBlueSoft)
                    )

                    Divider()

                    Button(role: .destructive) {
                        FeedbackService.shared.playTap()
                        showResetConfirmation = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("重置所有學習進度".localizedScript(mode))
                                .font(DuoFont.headline)
                        }
                        .foregroundStyle(DuoColor.coralRedText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(DuoColor.coralRedSoft)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 5. About Section

    private func aboutSection(mode: ScriptMode) -> some View {
        DuoCard(padding: 16) {
            HStack(spacing: 14) {
                MascotView(mood: .happy, size: 58, animated: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text("文言衝3 v1.0 · 專為 2027 DSE 中文設計".localizedScript(mode))
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkPrimary)
                    Text("零基礎友善闖關・離線粵普發音・十二篇範文精讀・SM-2 智能溫習".localizedScript(mode))
                        .font(DuoFont.caption)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - Helpers & Actions

    private func settingLabel(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 22)
            Text(title)
                .font(DuoFont.bodyBold)
                .foregroundStyle(DuoColor.inkPrimary)
        }
    }

    private func applyReminderSchedule(enabled: Bool) async {
        let mode = progress.scriptMode
        await MainActor.run {
            isSchedulingReminder = true
        }
        let ok = await NotificationService.shared.requestAndSchedule(
            hour: progress.reminderHour,
            minute: progress.reminderMinute,
            enabled: enabled
        )
        await MainActor.run {
            isSchedulingReminder = false
            if !enabled {
                reminderStatusMessage = "已關閉每日提醒。".localizedScript(mode)
            } else if ok {
                let timeString = String(format: "%02d:%02d", progress.reminderHour, progress.reminderMinute)
                reminderStatusMessage = "已成功設定每日 \(timeString) 溫習提醒！".localizedScript(mode)
            } else {
                progress.reminderEnabled = false
                reminderStatusMessage = "未獲通知權限，請前往 iPhone「設定 → 通知 → 文言衝3」開啟權限。".localizedScript(mode)
            }
        }
    }

    private func saveAPIKey(mode: ScriptMode) {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let ok = KeychainService.save(key: KeychainService.aiAPIKeyName, value: trimmed)
        if ok {
            hasStoredAPIKey = true
            apiKeyInput = ""
            keyStatusMessage = "API 金鑰已安全儲存至本機 Keychain。".localizedScript(mode)
            FeedbackService.shared.playCorrect()
        } else {
            keyStatusMessage = "儲存失敗，請再試一次。".localizedScript(mode)
            FeedbackService.shared.playWrong()
        }
    }

    private func clearAPIKey(mode: ScriptMode) {
        KeychainService.delete(key: KeychainService.aiAPIKeyName)
        apiKeyInput = ""
        hasStoredAPIKey = false
        aiTestResult = nil
        keyStatusMessage = "已清除儲存的 API 金鑰。".localizedScript(mode)
        FeedbackService.shared.playTap()
    }

    private func testAIConnection(mode: ScriptMode) {
        guard hasStoredAPIKey else {
            aiTestSucceeded = false
            aiTestResult = "請先輸入並儲存 API Key 再測試連線。".localizedScript(mode)
            return
        }
        isTestingAI = true
        aiTestResult = nil
        Task {
            do {
                let reply = try await AITutorService.shared.testConnection()
                await MainActor.run {
                    isTestingAI = false
                    aiTestSucceeded = true
                    aiTestResult = "連線成功！AI 回覆：\(reply)".localizedScript(mode)
                    FeedbackService.shared.playCorrect()
                }
            } catch {
                await MainActor.run {
                    isTestingAI = false
                    aiTestSucceeded = false
                    aiTestResult = error.localizedDescription
                    FeedbackService.shared.playWrong()
                }
            }
        }
    }

    private func prepareExportFile() {
        do {
            let data = try progress.exportBackupData()
            let fileName = "WenyanQuest_Backup_\(ProgressStore.dayKey()).json"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            try data.write(to: url, options: [.atomic])
            exportFileURL = url
        } catch {
            exportFileURL = nil
        }
    }

    private func handleImportResult(_ result: Result<[URL], Error>, mode: ScriptMode) {
        switch result {
        case let .success(urls):
            guard let url = urls.first else { return }
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                try progress.importBackupData(data)
                prepareExportFile()
                FeedbackService.shared.playCorrect()
                presentAlert(
                    title: "匯入成功".localizedScript(mode),
                    message: "學習進度與設定已順利還原！（目前總 XP：\(progress.xp)）".localizedScript(mode)
                )
            } catch {
                FeedbackService.shared.playWrong()
                presentAlert(
                    title: "匯入失敗".localizedScript(mode),
                    message: "檔案格式不正確或已損毀：\(error.localizedDescription)".localizedScript(mode)
                )
            }
        case let .failure(error):
            FeedbackService.shared.playWrong()
            presentAlert(
                title: "無法讀取檔案".localizedScript(mode),
                message: error.localizedDescription
            )
        }
    }

    private func presentAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}
