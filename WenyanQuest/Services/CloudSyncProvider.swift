import Foundation

protocol CloudSyncProvider: Sendable {
    var providerName: String { get }
    var isAvailable: Bool { get }
    func uploadBackup(_ data: Data) async throws
    func downloadLatestBackup() async throws -> Data?
}

enum CloudSyncError: LocalizedError {
    case unavailable

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "目前為離線單機模式（未簽名 IPA 不支援 iCloud 同步），請使用匯出／匯入 JSON 備份。"
        }
    }
}

/// Default offline provider for unsigned IPA builds.
/// Ready to be swapped with a CloudKit implementation when signed with an Apple Developer account.
struct LocalOnlyCloudSyncProvider: CloudSyncProvider {
    let providerName: String = "本機離線儲存"
    let isAvailable: Bool = false

    func uploadBackup(_ data: Data) async throws {
        throw CloudSyncError.unavailable
    }

    func downloadLatestBackup() async throws -> Data? {
        throw CloudSyncError.unavailable
    }
}
