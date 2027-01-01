import Foundation

enum ChineseConverter {
    private static let hantToHansTransform = StringTransform("Hant-Hans")

    private static let lock = NSLock()
    private static var cache: [String: String] = [:]
    private static let maxCacheEntries = 4096

    /// HK/DSE Traditional -> Simplified phrase overrides applied BEFORE transform
    /// to preserve accurate literary meaning where generic transforms stumble.
    private static let preHantToHansPhrases: [(String, String)] = [
        ("藉著", "借着"),
        ("藉口", "借口"),
        ("憑藉", "凭借"),
        ("藉助", "借助"),
        ("並", "并"),
        ("衝", "冲"),
        ("羣", "群"),
        ("峯", "峰"),
        ("恆", "恒"),
        ("強", "强"),
        ("啟", "启"),
        ("衛", "卫"),
        ("黃", "黄"),
        ("註", "注"),
        ("誌", "志"),
        ("佔", "占"),
        ("佈", "布"),
        ("箇", "个"),
        ("纔", "才"),
        ("臺", "台"),
        ("裡", "里"),
        ("裏", "里"),
        ("爲", "为"),
        ("於", "于"),
        ("溫習", "温习"),
        ("溫故", "温故"),
        ("範文", "范文"),
        ("闖關", "闯关"),
        ("專項", "专项"),
        ("語譯", "语译"),
        ("釋義", "释义"),
        ("虛詞", "虚词"),
        ("實詞", "实词"),
        ("詞類活用", "词类活用"),
        ("古今異義", "古今异义"),
        ("一詞多義", "一词多义"),
        ("粵語", "粤语"),
        ("繁體", "繁体"),
        ("簡體", "简体")
    ]

    /// Post-transform fixes for Simplified characters that CFStringTransform
    /// occasionally leaves in Traditional or converts awkwardly for DSE texts.
    private static let postHantToHansPhrases: [(String, String)] = [
        ("復習", "复习"),
        ("複習", "复习"),
        ("后漢", "后汉"),
        ("以後", "以后"),
        ("最後", "最后"),
        ("然後", "然后"),
        ("干涸", "干涸"),
        ("骨干", "骨干"),
        ("乾坤", "乾坤"),
        ("斗膽", "斗胆"),
        ("戰鬥", "战斗"),
        ("面目", "面目"),
        ("遊記", "游记"),
        ("宴遊", "宴游"),
        ("逍遙遊", "逍遥游"),
        ("師說", "师说"),
        ("勸學", "劝学"),
        ("出師表", "出师表"),
        ("岳陽樓記", "岳阳楼记"),
        ("六國論", "六国论"),
        ("魚我所欲也", "鱼我所欲也"),
        ("廉頗藺相如列傳", "廉颇蔺相如列传"),
        ("始得西山宴遊記", "始得西山宴游记"),
        ("聲聲慢", "声声慢"),
        ("念奴嬌", "念奴娇"),
        ("青玉案", "青玉案"),
        ("月下獨酌", "月下独酌"),
        ("登樓", "登楼")
    ]

    static func convert(_ text: String, to mode: ScriptMode) -> String {
        guard !text.isEmpty else { return text }
        // Source content in WenyanQuest is authored in authentic HKDSE Traditional Chinese.
        if mode == .traditional {
            return text
        }

        let cacheKey = "\(mode.rawValue)|\(text)"
        lock.lock()
        if let cached = cache[cacheKey] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        var working = text
        for (src, dst) in preHantToHansPhrases {
            if working.contains(src) {
                working = working.replacingOccurrences(of: src, with: dst)
            }
        }
        working = working.applyingTransform(hantToHansTransform, reverse: false) ?? working
        for (src, dst) in postHantToHansPhrases {
            if working.contains(src) {
                working = working.replacingOccurrences(of: src, with: dst)
            }
        }
        let result = working

        lock.lock()
        if cache.count >= maxCacheEntries {
            cache.removeAll(keepingCapacity: true)
        }
        cache[cacheKey] = result
        lock.unlock()

        return result
    }

    static func clearCache() {
        lock.lock()
        cache.removeAll()
        lock.unlock()
    }
}

extension String {
    func localizedScript(_ mode: ScriptMode) -> String {
        ChineseConverter.convert(self, to: mode)
    }
}
