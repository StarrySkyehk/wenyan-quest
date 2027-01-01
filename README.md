# 《文言衝3》 (WenyanQuest)

專為 **2027 HKDSE 中國語文考生（目標穩奪 Level 3）** 打造的原生 iOS SwiftUI 多鄰國風格文言文與中文闖關學習 App。

## 核心特色

- **純血多鄰國高飽和扁平 3D 介面**：彈跳觸感按鈕、進度條、連勝火焰 🔥、紙屑慶祝與原創動態吉祥物 **「墨羽小書生」貓頭鷹**，支援淺色 / 深色模式。
- **零基礎直通 Level 3 五大標籤**：
  1. **闖關**：8 大單元 / 32 個微型關卡（之乎者也其以 → 高頻實詞 → 句式與活用 → 十二篇範文 → 課外文言與白話技巧 → 卷二寫作審題立意），預設**無限體力**（可選開 5 顆心挑戰模式）。
  2. **範文**：完整收錄教育局指定 **HKDSE 十二篇範文**（含《唐詩三首》《宋詞三首》），內建**逐詞點擊點讀器**、白話語譯開關、主旨、修辭、考評局失分陷阱、跨篇比較與三級漸進挖空背誦。
  3. **專項**：8 篇課外文言短篇、6 套白話文閱讀答題公式、卷二寫作框架 / 24 條分類金句 / 審題立意特訓，以及 72 條可檢索文言詞庫。
  4. **溫習**：SM-2 智能間隔重複溫習、錯題本、字義連連看小遊戲、虛詞閃電戰、收藏夾。
  5. **我的**：2027 DSE 倒數計時（預設 2027-04-08，可自訂）、五大模組衝 3 準備度、Swift Charts 7 日 XP 曲線、10 枚成就徽章牆、通知提醒、JSON 備份與匯入。
- **繁簡自由切換 + 粵語 / 普通話離線朗讀**：預設貼合香港考卷的繁體中文，一鍵切換簡體；內建 `AVSpeechSynthesizer` 離線粵語（`zh-HK`）與普通話朗讀及語速調節。
- **選填 BYOK AI 助教**：可於設定頁填入自己的 **OpenAI 兼容接口**（OpenAI / DeepSeek / OpenRouter 等）或 **Gemini 原生接口**，API Key 安全儲存於 iOS Keychain。
- **純本地離線優先 + 預留 iCloud 同步接口**：所有數據原子性儲存於本機，支援一鍵匯出 / 匯入 JSON 備份，並透過 `CloudSyncProvider` 預留日後升級正式簽名 CloudKit 同步架構。

## 數據統計

- 12 篇指定範文（53 段精讀、501 個可點擊註釋詞、51 條名句挖空）
- 8 大闖關單元 / 32 個關卡
- 72 條高頻文言詞庫（實詞、虛詞、一詞多義、古今異義、通假字、詞類活用）
- 8 篇課外文言短篇 + 6 套白話文閱讀技巧 + 5 大寫作框架 / 24 條金句 / 6 組審題訓練
- 275 條不重複互動題目（選擇題、積木拼句語譯、字義配對消除、挖空默寫）

## 下載與安裝無簽名 IPA

1. 前往本倉庫的 **Actions** 頁面 → 選擇最新的 `Build Unsigned iOS IPA` 工作流。
2. 下載 Artifact **`WenyanQuest-unsigned-ipa`** 並解壓獲得 `WenyanQuest.ipa`（或於打上 `v*` tag 時直接從 **Releases** 下載）。
3. 使用 **AltStore / SideStore / Sideloadly / TrollStore** 自簽安裝到你的 iPhone（最低需求：**iOS 17.0+**）。

### 切換 GitHub Actions macOS 資源池

工作流預設使用 **`macos-15-intel`**。若需切換資源池，前往 **Actions → Build Unsigned iOS IPA → Run workflow**，即可手動選擇：
- `macos-15-intel`（預設）
- `macos-26`
- `macos-15`
- `macos-26-intel`

## 本地驗證數據

```bash
python3 scripts/validate_data.py
```

## 技術架構

- **SwiftUI** (`@Observable`, Swift Charts, iOS 17.0+)
- **XcodeGen** (`project.yml`)
- **AVFoundation** (`AVSpeechSynthesizer` 離線朗讀 + 記憶體合成叮咚音效)
- **Security** (iOS Keychain 儲存 BYOK AI Key)
- **UserNotifications** (每日連勝提醒)
- **GitHub Actions** (Ubuntu 數據與語法校驗 + macOS 無簽名 IPA 打包)