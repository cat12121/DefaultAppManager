import Foundation

/// 统一日志系统
enum Logger {
    
    /// 日志级别
    enum Level: Int, Comparable {
        case debug = 0
        case info = 1
        case warning = 2
        case error = 3
        
        static func < (lhs: Level, rhs: Level) -> Bool {
            return lhs.rawValue < rhs.rawValue
        }
    }
    
    /// 当前日志级别（可以根据构建配置调整）
    #if DEBUG
    nonisolated(unsafe) static var currentLevel: Level = .debug
    #else
    nonisolated(unsafe) static var currentLevel: Level = .info
    #endif
    
    // MARK: - Public Methods
    
    /// 调试日志
    static func debug(_ message: String, category: Category = .general) {
        log(message, level: .debug, category: category)
    }
    
    /// 信息日志
    static func info(_ message: String, category: Category = .general) {
        log(message, level: .info, category: category)
    }
    
    /// 警告日志
    static func warning(_ message: String, category: Category = .general) {
        log(message, level: .warning, category: category)
    }
    
    /// 错误日志
    static func error(_ message: String, category: Category = .general) {
        log(message, level: .error, category: category)
    }
    
    /// 记录错误
    static func error(_ error: Error, category: Category = .general) {
        self.error("错误: \(error.localizedDescription)", category: category)
    }
    
    // MARK: - Private Methods
    
    private static func log(_ message: String, level: Level, category: Category) {
        guard level >= currentLevel else { return }
        
        let prefix: String
        switch level {
        case .debug:
            prefix = "🔍 [DEBUG]"
        case .info:
            prefix = "ℹ️ [INFO]"
        case .warning:
            prefix = "⚠️ [WARN]"
        case .error:
            prefix = "❌ [ERROR]"
        }
        
        let categoryStr: String
        switch category {
        case .general:
            categoryStr = "General"
        case .network:
            categoryStr = "Network"
        case .storage:
            categoryStr = "Storage"
        case .ui:
            categoryStr = "UI"
        }
        
        print("\(prefix) [\(categoryStr)] \(message)")
    }
    
    // MARK: - Category
    
    enum Category {
        case general
        case network
        case storage
        case ui
    }
}