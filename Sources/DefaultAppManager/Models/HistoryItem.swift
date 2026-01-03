import Foundation

// 操作类型枚举
enum HistoryActionType: String, Codable {
    case setDefaultApp  // 设置默认应用
    case removeAssociation  // 移除关联
    case batchSetDefaultApp  // 批量设置默认应用
}

struct HistoryItem: Identifiable, Codable {
    let id = UUID()
    let timestamp: Date
    let actionType: HistoryActionType
    let fileTypes: [String]  // 文件类型标识符列表
    let oldApp: String?  // 旧应用的bundle identifier
    let newApp: String?  // 新应用的bundle identifier
    
    init(actionType: HistoryActionType, fileTypes: [String], oldApp: String? = nil, newApp: String? = nil) {
        self.timestamp = Date()
        self.actionType = actionType
        self.fileTypes = fileTypes
        self.oldApp = oldApp
        self.newApp = newApp
    }
    
    // 用于Codable的CodingKeys枚举
    enum CodingKeys: String, CodingKey {
        case timestamp
        case actionType
        case fileTypes
        case oldApp
        case newApp
        // 不包含id，因为它是自动生成的
    }
    
    // 格式化的时间字符串
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter.string(from: timestamp)
    }
    
    // 操作描述
    var actionDescription: String {
        switch actionType {
        case .setDefaultApp:
            return "设置文件类型默认应用"
        case .removeAssociation:
            return "移除文件类型关联"
        case .batchSetDefaultApp:
            return "批量设置默认应用"
        }
    }
}