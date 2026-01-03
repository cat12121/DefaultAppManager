import Foundation

/// 配置管理器 - 使用文件存储替代UserDefaults
@MainActor
class ConfigManager: Sendable {
    static let shared = ConfigManager()
    
    // MARK: - Configuration Structure
    
    struct AppConfiguration: Codable {
        var version: Int
        var customFileTypes: [CustomFileType]
        var userPreferences: UserPreferences?
        
        static var currentVersion: Int { 1 }
        
        static var defaultConfig: AppConfiguration {
            AppConfiguration(
                version: currentVersion,
                customFileTypes: [],
                userPreferences: UserPreferences()
            )
        }
    }
    
    struct UserPreferences: Codable {
        var lastUsedCategory: String
        var autoRefreshEnabled: Bool
        
        init() {
            self.lastUsedCategory = "全部"
            self.autoRefreshEnabled = true
        }
    }
    
    struct CustomFileType: Codable {
        let extensionName: String
        let mimeType: String
        let contentType: String
        let description: String
        let defaultApp: AppInfo?
        
        init(extensionName: String, mimeType: String, contentType: String, description: String, defaultApp: AppInfo? = nil) {
            self.extensionName = extensionName
            self.mimeType = mimeType
            self.contentType = contentType
            self.description = description
            self.defaultApp = defaultApp
        }
        
        init(from fileType: FileType) {
            self.extensionName = fileType.extensionName
            self.mimeType = fileType.mimeType
            self.contentType = fileType.contentType
            self.description = fileType.description
            self.defaultApp = fileType.defaultApp
        }
    }
    
    // MARK: - Properties
    
    private let fileManager = FileManager.default
    private var config: AppConfiguration
    
    // MARK: - Computed Properties
    
    private var configDirectory: URL {
        guard let appSupportURL = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            // 如果无法获取 ApplicationSupport 目录，使用备用目录
            let homeDir = fileManager.homeDirectoryForCurrentUser
            return homeDir.appendingPathComponent(".DefaultAppManager")
        }
        
        return appSupportURL.appendingPathComponent("DefaultAppManager")
    }
    
    private var configFile: URL {
        configDirectory.appendingPathComponent("config.json")
    }
    
    // MARK: - Initialization
    
    private init() {
        // 先创建默认配置
        self.config = AppConfiguration.defaultConfig
        
        // 尝试加载配置
        if let loadedConfig = self.loadConfiguration() {
            self.config = loadedConfig
        } else {
            self.saveConfiguration()
        }
    }
    
    // MARK: - Configuration Management
    
    /// 加载配置文件
    private func loadConfiguration() -> AppConfiguration? {
        guard fileManager.fileExists(atPath: configFile.path) else {
            return nil
        }
        
        do {
            let data = try Data(contentsOf: configFile)
            let decoder = JSONDecoder()
            let loadedConfig = try decoder.decode(AppConfiguration.self, from: data)
            
            // 检查版本并执行迁移
            if loadedConfig.version < AppConfiguration.currentVersion {
                return migrateConfiguration(loadedConfig)
            }
            
            Logger.info("配置加载成功 (版本 \(loadedConfig.version))", category: .storage)
            return loadedConfig
        } catch {
            Logger.error(error, category: .storage)
            return nil
        }
    }
    
    /// 保存配置文件
    private func saveConfiguration() {
        do {
            // 确保目录存在
            try fileManager.createDirectory(
                at: configDirectory,
                withIntermediateDirectories: true
            )
            
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(config)
            try data.write(to: configFile)
            
            Logger.info("配置保存成功", category: .storage)
        } catch {
            Logger.error(error, category: .storage)
        }
    }
    
    /// 配置迁移
    private func migrateConfiguration(_ oldConfig: AppConfiguration) -> AppConfiguration {
        Logger.info("执行配置迁移: \(oldConfig.version) -> \(AppConfiguration.currentVersion)", category: .storage)
        
        var migratedConfig = oldConfig
        
        // 执行迁移逻辑
        switch oldConfig.version {
        case 0:
            // 从版本0迁移到版本1
            migratedConfig.userPreferences = UserPreferences()
            fallthrough
        default:
            break
        }
        
        migratedConfig.version = AppConfiguration.currentVersion
        return migratedConfig
    }
    
    // MARK: - Custom File Types Management
    
    /// 获取所有自定义文件类型
    func getCustomFileTypes() -> [CustomFileType] {
        return config.customFileTypes
    }
    
    /// 添加自定义文件类型
    func addCustomFileType(_ fileType: CustomFileType) {
        // 检查是否已存在
        if config.customFileTypes.contains(where: { $0.extensionName == fileType.extensionName }) {
            Logger.warning("文件类型 .\(fileType.extensionName) 已存在", category: .general)
            return
        }
        
        config.customFileTypes.append(fileType)
        saveConfiguration()
        Logger.info("已添加自定义文件类型: .\(fileType.extensionName)", category: .general)
    }
    
    /// 批量添加自定义文件类型
    func addCustomFileTypes(_ fileTypes: [CustomFileType]) {
        for fileType in fileTypes {
            if !config.customFileTypes.contains(where: { $0.extensionName == fileType.extensionName }) {
                config.customFileTypes.append(fileType)
            }
        }
        saveConfiguration()
        Logger.info("已批量添加 \(fileTypes.count) 个文件类型", category: .general)
    }
    
    /// 移除自定义文件类型
    func removeCustomFileType(forExtension extensionName: String) {
        config.customFileTypes.removeAll { $0.extensionName == extensionName }
        saveConfiguration()
        Logger.info("已移除文件类型: .\(extensionName)", category: .general)
    }
    
    /// 清除所有自定义文件类型
    func clearAllCustomFileTypes() {
        config.customFileTypes.removeAll()
        saveConfiguration()
        Logger.info("已清除所有自定义文件类型", category: .general)
    }
    
    // MARK: - Import/Export
    
    /// 导出配置到文件
    func exportConfig(to url: URL) -> Bool {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(config)
            try data.write(to: url)
            
            Logger.info("配置已导出到: \(url.path)", category: .storage)
            return true
        } catch {
            Logger.error(error, category: .storage)
            return false
        }
    }
    
    /// 导入结果
    struct ImportResult {
        let success: Bool
        let importedCount: Int
        let duplicateCount: Int
    }

    /// 从文件导入配置
    func importConfig(from url: URL) -> ImportResult {
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            var importedConfig = try decoder.decode(AppConfiguration.self, from: data)
            
            // 如果没有userPreferences，使用默认值
            if importedConfig.userPreferences == nil {
                importedConfig.userPreferences = UserPreferences()
            }
            
            // 验证应用是否存在
            let validatedTypes = importedConfig.customFileTypes.map { customType -> CustomFileType in
                var validatedType = customType
                if let defaultApp = customType.defaultApp {
                    // 检查应用是否存在
                    if !FileManager.default.fileExists(atPath: defaultApp.appPath.path) {
                        Logger.warning("应用不存在: \(defaultApp.appName) at \(defaultApp.appPath.path)", category: .general)
                        validatedType = CustomFileType(
                            extensionName: customType.extensionName,
                            mimeType: customType.mimeType,
                            contentType: customType.contentType,
                            description: customType.description,
                            defaultApp: nil
                        )
                    }
                }
                return validatedType
            }
            
            // 合并配置，统计重复的类型
            let existingExtensions = Set(config.customFileTypes.map { $0.extensionName })
            let newTypes = validatedTypes.filter { !existingExtensions.contains($0.extensionName) }
            let duplicateCount = validatedTypes.count - newTypes.count

            // 添加新类型
            config.customFileTypes += newTypes

            // 更新用户偏好设置
            if let importedPrefs = importedConfig.userPreferences {
                config.userPreferences = importedPrefs
            }

            saveConfiguration()

            if duplicateCount > 0 {
                Logger.warning("成功导入 \(newTypes.count) 个文件类型，跳过 \(duplicateCount) 个重复类型", category: .general)
            } else {
                Logger.info("成功导入 \(newTypes.count) 个文件类型", category: .general)
            }

            return ImportResult(success: true, importedCount: newTypes.count, duplicateCount: duplicateCount)
        } catch {
            Logger.error(error, category: .storage)
            return ImportResult(success: false, importedCount: 0, duplicateCount: 0)
        }
    }
    
    // MARK: - User Preferences
    
    /// 获取用户偏好设置
    func getUserPreferences() -> UserPreferences {
        return config.userPreferences ?? UserPreferences()
    }
    
    /// 更新用户偏好设置
    func updateUserPreferences(_ preferences: UserPreferences) {
        config.userPreferences = preferences
        saveConfiguration()
    }
    
    // MARK: - Backup/Restore
    
    /// 创建配置备份
    func createBackup() -> URL? {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let backupURL = configDirectory.appendingPathComponent("config_backup_\(timestamp).json")
        
        if exportConfig(to: backupURL) {
            Logger.info("配置备份已创建: \(backupURL.path)", category: .storage)
            return backupURL
        }
        
        return nil
    }
    
    /// 从备份恢复配置
    func restoreFromBackup(_ backupURL: URL) -> Bool {
        let tempBackupURL = configDirectory.appendingPathComponent("config_temp.json")
        
        // 先备份当前配置
        if createBackup() != nil {
            do {
                // 复制备份文件
                let data = try Data(contentsOf: backupURL)
                try data.write(to: tempBackupURL)
                
                // 尝试加载备份
                if let restoredConfig = loadConfigurationFromFile(tempBackupURL) {
                    config = restoredConfig
                    saveConfiguration()
                    
                    // 清理临时文件
                    do {
                        try fileManager.removeItem(at: tempBackupURL)
                    } catch {
                        Logger.error("清理临时文件失败: \(error)", category: .storage)
                    }
                    
                    Logger.info("配置已从备份恢复", category: .storage)
                    return true
                }
            } catch {
                                Logger.error(error, category: .storage)
                                do {
                                    try fileManager.removeItem(at: tempBackupURL)
                                } catch {
                                    Logger.error("清理临时文件失败: \(error)", category: .storage)
                                }
                            }        }
        
        return false
    }
    
    /// 从指定文件加载配置
    private func loadConfigurationFromFile(_ url: URL) -> AppConfiguration? {
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode(AppConfiguration.self, from: data)
        } catch {
            Logger.error(error, category: .storage)
            return nil
        }
    }
    
    /// 获取所有备份文件
    func getBackupFiles() -> [URL] {
        do {
            let files = try fileManager.contentsOfDirectory(
                at: configDirectory,
                includingPropertiesForKeys: nil
            )
            return files.filter { $0.lastPathComponent.hasPrefix("config_backup_") }
                .sorted { $0.lastPathComponent > $1.lastPathComponent }
        } catch {
            Logger.error(error, category: .storage)
            return []
        }
    }
    
    /// 删除指定备份
    func deleteBackup(_ backupURL: URL) {
        do {
            try fileManager.removeItem(at: backupURL)
            Logger.info("已删除备份: \(backupURL.lastPathComponent)", category: .storage)
        } catch {
            Logger.error(error, category: .storage)
        }
    }
    
    /// 清除所有旧备份（保留最近5个）
    func cleanupOldBackups() {
        let backups = getBackupFiles()
        let backupsToDelete = Array(backups.dropFirst(5))
        
        for backup in backupsToDelete {
            deleteBackup(backup)
        }
        
        if !backupsToDelete.isEmpty {
            Logger.info("已清理 \(backupsToDelete.count) 个旧备份", category: .storage)
        }
    }
    
    // MARK: - Reset
    
    /// 重置为默认配置
    func resetToDefault() {
        // 创建当前配置的备份
        _ = createBackup()
        
        // 重置为默认配置
        config = AppConfiguration.defaultConfig
        saveConfiguration()
        
        Logger.info("配置已重置为默认值", category: .general)
    }
}