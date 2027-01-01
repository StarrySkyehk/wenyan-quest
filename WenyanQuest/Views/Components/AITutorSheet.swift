import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - AI Tutor Chat Message

private struct TutorMessage: Identifiable, Equatable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let isError: Bool

    init(isUser: Bool, text: String, isError: Bool = false) {
        self.isUser = isUser
        self.text = text
        self.isError = isError
    }
}

// MARK: - BYOK AI Tutor Modal Sheet

struct AITutorSheet: View {
    let initialContext: String?
    let initialPrompt: String?
    let onOpenSettings: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    private let progress = ProgressStore.shared
    private let tutor = AITutorService.shared

    @State private var messages: [TutorMessage] = []
    @State private var inputText: String = ""
    @State private var isLoading: Bool = false
    @State private var copiedMessageID: UUID?
    @State private var lastFailedPrompt: String?
    @FocusState private var isInputFocused: Bool

    init(
        initialContext: String? = nil,
        initialPrompt: String? = nil,
        onOpenSettings: (() -> Void)? = nil
    ) {
        self.initialContext = initialContext
        self.initialPrompt = initialPrompt
        self.onOpenSettings = onOpenSettings
    }

    private var systemPrompt: String {
        let scriptNote = progress.scriptMode == .simplified
            ? "請使用簡體中文回答。"
            : "請使用香港繁體中文（書面語，適度親切）回答。"

        return """
        你是《文言衝3》App 的「墨羽小書生」AI 導師，專為基礎較弱、目標在 2027 HKDSE 中國語文科穩拿 Level 3 的學生設計。
        原則：
        1. 語氣鼓勵、清晰、不堆砌艱深術語。
        2. 解釋文言文時，先給白話語譯，再列出 2–4 個關鍵字詞解釋（特別標明古今異義、通假字、詞類活用）。
        3. 批改寫作段落時，重點針對「是否扣題、結構是否清晰、可替換的升級詞彙或範文名句」，給出 2–3 條可立即執行的改善建議。
        4. 回答保持精簡有條理（約 150–350 字），方便手機閱讀。
        5. \(scriptNote)
        """
    }

    var body: some View {
        let mode = progress.scriptMode

        NavigationStack {
            Group {
                if tutor.isConfigured {
                    chatView(mode: mode)
                } else {
                    notConfiguredView(mode: mode)
                }
            }
            .background(DuoColor.canvasBackground)
            .navigationTitle("墨羽 AI 導師".localizedScript(mode))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if tutor.isConfigured && !messages.isEmpty {
                        Button("清空".localizedScript(mode)) {
                            messages.removeAll()
                            lastFailedPrompt = nil
                        }
                        .font(DuoFont.callout)
                        .foregroundStyle(DuoColor.inkSecondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成".localizedScript(mode)) {
                        dismiss()
                    }
                    .font(DuoFont.callout)
                    .foregroundStyle(DuoColor.skyBlueText)
                }
            }
        }
        .onAppear {
            if inputText.isEmpty, let initialPrompt, !initialPrompt.isEmpty {
                inputText = initialPrompt
            }
        }
    }

    // MARK: - Friendly Setup Prompt When Not Configured

    private func notConfiguredView(mode: ScriptMode) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                MascotView(mood: .study, size: 124)
                    .padding(.top, 16)

                Text("開啟你的私人 AI 小書生".localizedScript(mode))
                    .font(DuoFont.title)
                    .foregroundStyle(DuoColor.inkPrimary)
                    .multilineTextAlignment(.center)

                Text("核心闖關、十二篇範文、字詞庫同離線發音完全免費而且無需聯網！如想解鎖 AI 逐句語譯、錯題講解同寫作穩 3 點評，只需填入你自己的 API Key。".localizedScript(mode))
                    .font(DuoFont.body)
                    .foregroundStyle(DuoColor.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                DuoCard(
                    backgroundColor: DuoColor.skyBlueSoft,
                    borderColor: DuoColor.skyBlue.opacity(0.6),
                    lipColor: DuoColor.skyBlueLip.opacity(0.45)
                ) {
                    VStack(alignment: .leading, spacing: 10) {
                        featureRow(icon: "text.bubble.fill", text: "一鍵逐句白話語譯與拆解字詞".localizedScript(mode))
                        featureRow(icon: "questionmark.circle.fill", text: "問清錯題點解揀錯，唔再重複失分".localizedScript(mode))
                        featureRow(icon: "pencil.and.outline", text: "短段寫作即時批改，瞄準 DSE Level 3".localizedScript(mode))
                        featureRow(icon: "lock.shield.fill", text: "API Key 只儲存在你部機嘅 Keychain，安全私密".localizedScript(mode))
                    }
                }

                if let onOpenSettings {
                    DuoPrimaryButton(
                        "前往設定填入 API Key".localizedScript(mode),
                        systemImage: "gearshape.fill",
                        color: DuoColor.skyBlue,
                        lipColor: DuoColor.skyBlueLip
                    ) {
                        dismiss()
                        onOpenSettings()
                    }
                } else {
                    DuoCard {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(DuoColor.featherGreen)
                            Text("請前往底欄「我的」→「設定」→「AI 導師設定」填入 OpenAI 相容或 Google Gemini API Key。".localizedScript(mode))
                                .font(DuoFont.callout)
                                .foregroundStyle(DuoColor.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                DuoSecondaryButton(
                    "暫時唔用，返回溫習".localizedScript(mode),
                    textColor: DuoColor.inkSecondary
                ) {
                    dismiss()
                }
            }
            .padding(DuoLayout.screenPadding)
        }
    }

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(DuoColor.skyBlueText)
                .frame(width: 24)
            Text(text)
                .font(DuoFont.callout)
                .foregroundStyle(DuoColor.inkPrimary)
        }
    }

    // MARK: - Active Chat View

    private func chatView(mode: ScriptMode) -> some View {
        VStack(spacing: 0) {
            // Optional context preview bar
            if let initialContext, !initialContext.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(DuoColor.featherGreen)
                        .padding(.top, 2)
                    Text(initialContext.localizedScript(mode))
                        .font(DuoFont.caption)
                        .foregroundStyle(DuoColor.inkSecondary)
                        .lineLimit(2)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(DuoColor.cardSurface)
                .overlay(alignment: .bottom) {
                    Divider()
                }
            }

            // Messages Stream
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 14) {
                        if messages.isEmpty {
                            welcomeHeader(mode: mode)
                        }

                        ForEach(messages) { message in
                            messageBubble(message, mode: mode)
                                .id(message.id)
                        }

                        if isLoading {
                            loadingBubble(mode: mode)
                                .id("loading-indicator")
                        }
                    }
                    .padding(DuoLayout.screenPadding)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: isLoading) { _, loading in
                    if loading {
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo("loading-indicator", anchor: .bottom)
                        }
                    }
                }
            }

            // Quick Action Chips
            quickPromptBar(mode: mode)

            // Bottom Input Bar
            inputComposer(mode: mode)
        }
    }

    private func welcomeHeader(mode: ScriptMode) -> some View {
        VStack(spacing: 12) {
            MascotSpeechBubble(
                "有唔明嘅文言句子、選擇題，或者想我幫你睇睇寫作段落？揀下面嘅捷徑或者直接問我啦！".localizedScript(mode),
                mood: .wave,
                mascotSize: 72,
                accentColor: DuoColor.featherGreen.opacity(0.6)
            )
            .padding(.top, 8)
        }
    }

    private func messageBubble(_ message: TutorMessage, mode: ScriptMode) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if message.isUser {
                Spacer(minLength: 44)
                Text(message.text)
                    .font(DuoFont.body)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(DuoColor.skyBlue)
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(DuoColor.skyBlueLip)
                            .offset(y: 3)
                    )
                    .padding(.bottom, 3)
            } else {
                MascotView(
                    mood: message.isError ? .sad : .happy,
                    size: 38,
                    animated: false
                )
                .padding(.top, 2)

                VStack(alignment: .leading, spacing: 8) {
                    Text(message.text)
                        .font(DuoFont.body)
                        .foregroundStyle(message.isError ? DuoColor.coralRedText : DuoColor.inkPrimary)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)

                    if message.isError, let retryPrompt = lastFailedPrompt {
                        Button {
                            sendMessage(retryPrompt)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.clockwise")
                                Text("重試".localizedScript(mode))
                            }
                            .font(DuoFont.captionBold)
                            .foregroundStyle(DuoColor.coralRedText)
                        }
                    } else if !message.isError {
                        HStack(spacing: 12) {
                            Button {
                                copyToPasteboard(message.text, id: message.id)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: copiedMessageID == message.id ? "checkmark" : "doc.on.doc")
                                    Text((copiedMessageID == message.id ? "已複製" : "複製").localizedScript(mode))
                                }
                                .font(DuoFont.captionBold)
                                .foregroundStyle(copiedMessageID == message.id ? DuoColor.featherGreenText : DuoColor.inkSecondary)
                            }
                            .buttonStyle(.plain)

                            SpeechButton(
                                text: message.text,
                                tint: DuoColor.skyBlue,
                                compact: true
                            )
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(message.isError ? DuoColor.coralRedSoft : DuoColor.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(
                                    message.isError ? DuoColor.coralRed.opacity(0.6) : DuoColor.cardBorder,
                                    lineWidth: 1.5
                                )
                        )
                )
                Spacer(minLength: 20)
            }
        }
    }

    private func loadingBubble(mode: ScriptMode) -> some View {
        HStack(alignment: .center, spacing: 8) {
            MascotView(mood: .thinking, size: 38, animated: true)

            HStack(spacing: 8) {
                ProgressView()
                    .tint(DuoColor.featherGreen)
                Text("墨羽小書生諗緊點樣解釋最易明…".localizedScript(mode))
                    .font(DuoFont.callout)
                    .foregroundStyle(DuoColor.inkSecondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(DuoColor.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(DuoColor.cardBorder, lineWidth: 1.5)
                    )
            )
            Spacer()
        }
    }

    private func quickPromptBar(mode: ScriptMode) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                quickChip(
                    title: "解釋呢題".localizedScript(mode),
                    icon: "lightbulb.fill",
                    color: DuoColor.sunGoldText,
                    bg: DuoColor.sunGoldSoft
                ) {
                    let context = initialContext ?? ""
                    let text = context.isEmpty
                        ? "請用簡單易明的方法教我怎樣答 HKDSE 文言文選擇題。"
                        : "請用簡單易明的方式解釋以下題目或內容：\n\(context)"
                    sendMessage(text.localizedScript(mode))
                }

                quickChip(
                    title: "翻譯文言句".localizedScript(mode),
                    icon: "character.book.closed.fill",
                    color: DuoColor.featherGreenText,
                    bg: DuoColor.featherGreenSoft
                ) {
                    let context = initialContext ?? ""
                    if context.isEmpty {
                        inputText = "請幫我逐字翻譯呢句文言文：".localizedScript(mode)
                        isInputFocused = true
                    } else {
                        sendMessage("請逐字拆解並白話翻譯呢句文言文，順便指出重點虛詞/實詞：\n\(context)".localizedScript(mode))
                    }
                }

                quickChip(
                    title: "寫作穩3點評".localizedScript(mode),
                    icon: "pencil.line",
                    color: DuoColor.royalPurpleText,
                    bg: DuoColor.royalPurpleSoft
                ) {
                    inputText = "請用 HKDSE 穩拿 Level 3 的標準幫我點評以下段落：\n".localizedScript(mode)
                    isInputFocused = true
                }

                quickChip(
                    title: "有咩考試陷阱？".localizedScript(mode),
                    icon: "exclamationmark.triangle.fill",
                    color: DuoColor.coralRedText,
                    bg: DuoColor.coralRedSoft
                ) {
                    let context = initialContext ?? ""
                    let text = context.isEmpty
                        ? "請列出 HKDSE 考生最容易失分的 3 個文言文陷阱。"
                        : "關於以下內容，考生最容易犯咩錯誤或中咩考試陷阱？\n\(context)"
                    sendMessage(text.localizedScript(mode))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(DuoColor.canvasBackground)
    }

    private func quickChip(
        title: String,
        icon: String,
        color: Color,
        bg: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            FeedbackService.shared.playTap()
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(DuoFont.captionBold)
            }
            .foregroundStyle(color)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(Capsule().fill(bg))
            .overlay(Capsule().strokeBorder(color.opacity(0.28), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }

    private func inputComposer(mode: ScriptMode) -> some View {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        let canSend = !trimmed.isEmpty && !isLoading

        return HStack(alignment: .bottom, spacing: 10) {
            TextField(
                "輸入問題、文言句子或段落…".localizedScript(mode),
                text: $inputText,
                axis: .vertical
            )
            .lineLimit(1...4)
            .font(DuoFont.body)
            .foregroundStyle(DuoColor.inkPrimary)
            .focused($isInputFocused)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(DuoColor.subtleSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(DuoColor.cardBorder, lineWidth: 1.5)
                    )
            )

            Button {
                sendMessage(trimmed)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(canSend ? .white : DuoColor.disabledText)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(canSend ? DuoColor.featherGreenLip : DuoColor.disabledLip)
                            .offset(y: 3)
                    )
                    .background(
                        Circle()
                            .fill(canSend ? DuoColor.featherGreen : DuoColor.disabledBackground)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .padding(.bottom, 3)
            .accessibilityLabel("發送".localizedScript(mode))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(DuoColor.cardSurface)
        .overlay(alignment: .top) {
            Divider()
        }
    }

    // MARK: - Actions

    private func sendMessage(_ prompt: String) {
        let cleanPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanPrompt.isEmpty, !isLoading else { return }

        FeedbackService.shared.playTap()
        isInputFocused = false
        inputText = ""
        lastFailedPrompt = nil
        messages.append(TutorMessage(isUser: true, text: cleanPrompt))
        isLoading = true

        Task {
            do {
                let response = try await tutor.ask(prompt: cleanPrompt, systemPrompt: systemPrompt)
                await MainActor.run {
                    messages.append(TutorMessage(isUser: false, text: response.trimmingCharacters(in: .whitespacesAndNewlines)))
                    isLoading = false
                    FeedbackService.shared.playCorrect()
                }
            } catch {
                await MainActor.run {
                    lastFailedPrompt = cleanPrompt
                    let prefix = "未能取得回覆：".localizedScript(progress.scriptMode)
                    messages.append(TutorMessage(isUser: false, text: "\(prefix)\(error.localizedDescription)", isError: true))
                    isLoading = false
                }
            }
        }
    }

    private func copyToPasteboard(_ text: String, id: UUID) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #endif
        FeedbackService.shared.playTap()
        withAnimation(.easeInOut(duration: 0.2)) {
            copiedMessageID = id
        }
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            await MainActor.run {
                if copiedMessageID == id {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        copiedMessageID = nil
                    }
                }
            }
        }
    }
}
