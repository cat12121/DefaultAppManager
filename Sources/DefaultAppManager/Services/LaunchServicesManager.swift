import Foundation
import AppKit
import UniformTypeIdentifiers
import CoreServices

@MainActor
class LaunchServicesManager: Sendable {
    static let shared = LaunchServicesManager()

    // MARK: - Cache

    private var cachedApplications: [AppInfo]?
    private var defaultAppCache: [String: AppInfo?] = [:]
    private var cachedFileTypes: [FileType]?
    private var cacheTimestamp: Date?

    private init() {
        setupCacheInvalidation()
    }
    
    // MARK: - Cache Invalidation
    
    /// 设置缓存失效监听
    private func setupCacheInvalidation() {
        // 监听应用安装/卸载通知
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.LaunchServices.changed"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                Logger.info("检测到系统应用变化，清除缓存", category: .general)
                self?.clearCache()
            }
        }
    }
    
    /// 检查缓存是否过期（5分钟）
    private func isCacheExpired() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        let elapsed = Date().timeIntervalSince(timestamp)
        return elapsed > 300 // 5分钟
    }
    
    /// 更新缓存时间戳
    private func updateCacheTimestamp() {
        cacheTimestamp = Date()
    }
    
    // MARK: - Application Management
    
    /// 获取系统中所有可用的应用程序
    func getAllApplications() async throws -> [AppInfo] {
        // 检查缓存
        if let cached = cachedApplications, !isCacheExpired() {
            return cached
        }
        
        var allApps: [AppInfo] = []
        var processedBundleIDs: Set<String> = []

        // 定义要搜索的应用目录
        let appDirectories: [URL] = [
            URL(fileURLWithPath: "~/Applications").standardized,
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/System/Applications")
        ]
        
        // 使用Task并行扫描各个目录
        await withTaskGroup(of: [AppInfo].self) { group in
            for directory in appDirectories {
                group.addTask {
                    await self.scanApplicationsInDirectory(directory)
                }
            }
            
            for await apps in group {
                for app in apps {
                    if !processedBundleIDs.contains(app.bundleIdentifier) {
                        allApps.append(app)
                        processedBundleIDs.insert(app.bundleIdentifier)
                    }
                }
            }
        }
        
        // 按应用名称排序
        let sortedApps = allApps.sorted { $0.appName < $1.appName }
        cachedApplications = sortedApps
        updateCacheTimestamp()
        
        return sortedApps
    }
    
    /// 扫描指定目录中的应用程序
    private func scanApplicationsInDirectory(_ directory: URL) async -> [AppInfo] {
        var apps: [AppInfo] = []
        
        guard FileManager.default.fileExists(atPath: directory.path) else {
            return apps
        }
        
        do {
            let appURLs = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil
            )
            
            for url in appURLs {
                if url.pathExtension == "app" {
                    if let appInfo = AppInfo(fromAppURL: url) {
                        apps.append(appInfo)
                    }
                }
            }
        } catch {
            Logger.error("扫描目录失败 \(directory.path): \(error)", category: .general)
        }
        
        return apps
    }
    
    /// 根据bundle identifier获取应用信息
    func getAppInfo(forBundleIdentifier bundleIdentifier: String) -> AppInfo? {
        return cachedApplications?.first { $0.bundleIdentifier == bundleIdentifier }
    }
    
    // MARK: - Default App Management
    
    /// 获取特定文件类型的默认应用
    func getDefaultApp(forContentType contentType: String) async -> AppInfo? {
        // 检查缓存
        if let cached = defaultAppCache[contentType] {
            return cached
        }
        
        // 使用系统API获取默认应用
        guard let utType = UTType(contentType) else {
            defaultAppCache[contentType] = nil
            return nil
        }
        
        let appURL = NSWorkspace.shared.urlForApplication(toOpen: utType)
        
        if let appURL = appURL, let appInfo = AppInfo(fromAppURL: appURL) {
            defaultAppCache[contentType] = appInfo
            return appInfo
        }
        
        defaultAppCache[contentType] = nil
        return nil
    }
    
    /// 获取缓存的默认应用
    func getCachedDefaultApp(forContentType contentType: String) -> AppInfo? {
        return defaultAppCache[contentType] ?? nil
    }
    
    /// 设置文件类型的默认应用
    func setDefaultApp(forContentType contentType: String, toApp appInfo: AppInfo) async -> Bool {
        guard let utType = UTType(contentType) else {
            Logger.warning("无效的内容类型: \(contentType)", category: .general)
            return false
        }
        
        // 使用系统API设置默认应用
        let status = LSSetDefaultRoleHandlerForContentType(
            utType.identifier as CFString,
            LSRolesMask.all,
            appInfo.bundleIdentifier as CFString
        )
        
        if status == noErr {
            Logger.info("成功设置默认应用: \(appInfo.appName) for \(contentType)", category: .general)
            
            // 更新缓存
            defaultAppCache[contentType] = appInfo
            
            // 发送系统通知
            notifyLaunchServicesChanged()
            
            return true
        } else {
            Logger.error("设置默认应用失败: \(status)", category: .general)
            return false
        }
    }
    
    /// 重置文件类型的默认应用
    func resetDefaultApp(forContentType contentType: String) async -> Bool {
        // 验证内容类型是否有效
        guard let utType = UTType(contentType) else {
            Logger.warning("无效的内容类型: \(contentType)", category: .general)
            return false
        }

        // macOS 没有直接的"重置为系统默认"API
        // 我们通过清除缓存并刷新 LaunchServices 来实现
        // 注意：这不会真正改变系统的默认应用设置
        // 只是重新获取当前的默认应用

        // 清除缓存
        defaultAppCache[contentType] = nil

        // 发送系统通知，触发 LaunchServices 刷新
        notifyLaunchServicesChanged()

        // 使用 NSWorkspace 触发刷新
        let workspace = NSWorkspace.shared
        if let url = workspace.urlForApplication(toOpen: utType) {
            // 获取当前默认应用，触发系统刷新
            Logger.info("已刷新默认应用 for \(contentType) (当前: \(url.lastPathComponent))", category: .general)
        } else {
            Logger.info("已刷新默认应用 for \(contentType) (当前未设置)", category: .general)
        }

        return true
    }
    
    /// 验证默认应用设置
    func verifyDefaultApp(forContentType contentType: String, expectedAppBundleID: String) async -> Bool {
        guard let currentApp = await getDefaultApp(forContentType: contentType) else {
            return false
        }
        
        return currentApp.bundleIdentifier == expectedAppBundleID
    }
    
    // MARK: - Helper Methods
    
    /// 通知LaunchServices已更改
    private func notifyLaunchServicesChanged() {
        DistributedNotificationCenter.default().post(
            name: NSNotification.Name("com.apple.LaunchServices.changed"),
            object: nil
        )
    }
    
    /// 清除缓存
    func clearCache() {
        cachedApplications = nil
        defaultAppCache.removeAll()
        cacheTimestamp = nil
    }
    
    // MARK: - File Type Scanning

    /// 扫描系统中所有已注册的文件类型
    func scanSystemFileTypes() -> [FileType] {
        // 检查缓存
        if let cached = cachedFileTypes {
            return cached
        }

        var scannedTypes: [FileType] = []

        // 扫描每个扩展名
        for ext in FileExtensions.commonExtensions {
            let fileType = FileTypeFactory.createFileType(fromExtension: ext)
            scannedTypes.append(fileType)
        }

        // 按扩展名排序
        scannedTypes.sort { $0.extensionName < $1.extensionName }

        // 缓存结果
        cachedFileTypes = scannedTypes

        Logger.info("扫描到 \(scannedTypes.count) 个系统文件类型", category: .general)
        return scannedTypes
    }

    /// 清除文件类型缓存
    func clearFileTypeCache() {
        cachedFileTypes = nil
    }
}