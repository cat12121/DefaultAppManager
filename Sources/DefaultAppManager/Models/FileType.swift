import Foundation
import AppKit

struct FileType: Identifiable, Hashable, Codable {
    let id = UUID()
    let extensionName: String
    let mimeType: String
    let contentType: String
    let description: String
    var defaultApp: AppInfo?
    var originalDefaultApp: AppInfo? // 保存原始的默认应用，用于还原

    init(extensionName: String, mimeType: String, contentType: String, description: String, defaultApp: AppInfo? = nil, originalDefaultApp: AppInfo? = nil) {
        self.extensionName = extensionName
        self.mimeType = mimeType
        self.contentType = contentType
        self.description = description
        self.defaultApp = defaultApp
        self.originalDefaultApp = originalDefaultApp
    }

    // Codable支持
    enum CodingKeys: String, CodingKey {
        case extensionName
        case mimeType
        case contentType
        case description
        case defaultApp
        case originalDefaultApp
    }
}