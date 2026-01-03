import SwiftUI
import Combine
import UniformTypeIdentifiers

@MainActor
class FileTypesViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var fileTypes: [FileType] = []
    @Published var searchText = ""
    @Published var selectedCategory = "全部"
    @Published var selectedItems: Set<UUID> = []
    @Published var isLoading = false
    @Published var scrollToIndex: Int? = nil
    @Published var letters: [String] = []
    
    // MARK: - Dependencies
    
    private let launchServicesManager = LaunchServicesManager.shared
    private let configManager = ConfigManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var filteredFileTypes: [FileType] {
        var result = fileTypes
        
        // 搜索过滤
        if !searchText.isEmpty {
            result = result.filter { fileType in
                fileType.extensionName.localizedCaseInsensitiveContains(searchText) ||
                fileType.description.localizedCaseInsensitiveContains(searchText) ||
                fileType.mimeType.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // 分类过滤
        if selectedCategory != "全部" {
            result = result.filter { fileType in
                getCategory(for: fileType) == selectedCategory
            }
        }
        
        return result
    }
    
    var categories: [String] {
        ["全部", "文档", "图片", "视频", "音频", "代码", "其他"]
    }
    
    // MARK: - Initialization
    
    init() {
        setupSearchDebounce()
        setupLettersUpdate()
    }
    
    // MARK: - Helper Methods
    
    private func setupLettersUpdate() {
        // 监听 searchText 和 selectedCategory 的变化，更新字母索引
        $searchText
            .combineLatest($selectedCategory, $fileTypes)
            .sink { [weak self] _, _, _ in
                self?.updateLetters()
            }
            .store(in: &cancellables)
    }
    
    private func updateLetters() {
        // 使用固定的 A-Z 字母列表
        let fixedLetters = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]
        letters = fixedLetters
    }
    
    // MARK: - Public Methods
    
    func loadData() {
        isLoading = true

        Task {
            await loadDataAsync()
        }
    }

    func loadDataAsync() async {
        isLoading = true

        do {
            async let apps = launchServicesManager.getAllApplications()
            async let types = loadFileTypes()

            let (applications, fileTypes) = try await (apps, types)

            self.fileTypes = enrichWithDefaultApps(fileTypes, applications: applications)

            // 异步加载所有文件类型的默认应用
            await loadDefaultAppsForFileTypes()

            // 更新字母索引（确保在所有数据加载完成后更新）
            await MainActor.run {
                self.updateLetters()
            }

            isLoading = false
        } catch {
            Logger.error(error, category: .general)
            isLoading = false
        }
    }

    /// 异步加载所有文件类型的默认应用（并行优化）
    private func loadDefaultAppsForFileTypes() async {
        var updatedFileTypes = fileTypes

        await withTaskGroup(of: (Int, AppInfo?).self) { group in
            // 为每个文件类型创建并行任务
            for index in fileTypes.indices {
                group.addTask {
                    let defaultApp = await self.launchServicesManager.getDefaultApp(
                        forContentType: self.fileTypes[index].contentType
                    )
                    return (index, defaultApp)
                }
            }

            // 收集结果
            for await (index, defaultApp) in group {
                if let app = defaultApp {
                    updatedFileTypes[index].defaultApp = app
                    // 同时保存到 originalDefaultApp，用于还原
                    updatedFileTypes[index].originalDefaultApp = app
                }
            }
        }

        // 一次性更新 fileTypes，避免多次触发
        self.fileTypes = updatedFileTypes
    }
    
    func addCustomFileType() {
        let panel = NSOpenPanel()
        panel.title = "选择一个文件来添加其文件类型"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        
        if panel.runModal() == .OK, let url = panel.url {
            let fileExtension = url.pathExtension.lowercased()
            guard !fileExtension.isEmpty else {
                showError("选择的文件没有扩展名")
                return
            }
            
            if fileTypes.contains(where: { $0.extensionName == fileExtension }) {
                showWarning("文件类型 '.\(fileExtension)' 已经存在了")
                return
            }
            
            let newFileType = FileTypeFactory.createFileType(fromExtension: fileExtension)
            fileTypes.append(newFileType)

            // 保存到配置
            let customType = ConfigManager.CustomFileType(
                extensionName: fileExtension,
                mimeType: newFileType.mimeType,
                contentType: newFileType.contentType,
                description: newFileType.description
            )
            configManager.addCustomFileType(customType)

            // 显示成功提示
            showSuccess("文件类型 '.\(fileExtension)' 添加成功！")
        }
    }
    
    func importConfig() {
        let panel = NSOpenPanel()
        panel.title = "选择配置文件"
        panel.allowedContentTypes = [.json]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            let result = configManager.importConfig(from: url)

            if result.success {
                // 等待 loadData 完成后再显示 Alert
                Task {
                    // 等待 loadData 的异步任务完成
                    await loadDataAsync()

                    // 在主线程上执行 UI 操作
                    await MainActor.run {
                        // 激活应用程序，确保 Alert 正确显示
                        NSApp.activate(ignoringOtherApps: true)

                        // 强制刷新 UI
                        NSApp.windows.first?.update()

                        // 直接显示 Alert，不使用延迟
                        if result.duplicateCount > 0 {
                            self.showWarning("成功导入 \(result.importedCount) 个文件类型，跳过 \(result.duplicateCount) 个重复类型")
                        } else {
                            self.showSuccess("配置导入成功！")
                        }
                    }
                }
            } else {
                showError("配置导入失败，请检查文件格式")
            }
        }
    }
    
    func setDefaultApp(for fileType: FileType, appURL: URL) {
        Task {
            // 从URL创建AppInfo
            guard let appInfo = AppInfo(fromAppURL: appURL) else {
                showError("无法获取应用信息")
                return
            }

            // 设置默认应用
            let success = await launchServicesManager.setDefaultApp(
                forContentType: fileType.contentType,
                toApp: appInfo
            )

            if success {
                if let index = fileTypes.firstIndex(where: { $0.id == fileType.id }) {
                    // 如果还没有保存原始默认应用，先保存
                    if fileTypes[index].originalDefaultApp == nil {
                        fileTypes[index].originalDefaultApp = fileTypes[index].defaultApp
                    }
                    // 设置新的默认应用
                    fileTypes[index].defaultApp = appInfo
                }
                showSuccess("已设置默认应用为 \(appInfo.appName)")
            } else {
                showError("设置默认应用失败")
            }
        }
    }
    
    func resetDefaultApp(for fileType: FileType) {
        Task {
            // 获取原始默认应用
            guard let originalApp = fileType.originalDefaultApp else {
                showError("没有可还原的默认应用")
                return
            }

            // 恢复为原始默认应用
            let success = await launchServicesManager.setDefaultApp(
                forContentType: fileType.contentType,
                toApp: originalApp
            )

            if success {
                if let index = fileTypes.firstIndex(where: { $0.id == fileType.id }) {
                    fileTypes[index].defaultApp = originalApp
                }
                showSuccess("已还原为 \(originalApp.appName)")
            } else {
                showError("还原失败")
            }
        }
    }
    
    func batchSetDefaultApp() {
        let panel = NSOpenPanel()
        panel.title = "选择默认应用"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            // 从URL创建AppInfo
            guard let appInfo = AppInfo(fromAppURL: url) else {
                showError("无法获取应用信息")
                return
            }

            Task {
                let selectedTypes = fileTypes.filter { selectedItems.contains($0.id) }
                var successCount = 0

                for fileType in selectedTypes {
                    let success = await launchServicesManager.setDefaultApp(
                        forContentType: fileType.contentType,
                        toApp: appInfo
                    )
                    if success {
                        if let index = fileTypes.firstIndex(where: { $0.id == fileType.id }) {
                            // 如果还没有保存原始默认应用，先保存
                            if fileTypes[index].originalDefaultApp == nil {
                                fileTypes[index].originalDefaultApp = fileTypes[index].defaultApp
                            }
                            // 设置新的默认应用
                            fileTypes[index].defaultApp = appInfo
                        }
                        successCount += 1
                    }
                }

                selectedItems.removeAll()

                if successCount == selectedTypes.count {
                    showSuccess("已成功将 \(selectedTypes.count) 个文件类型设置为 \(appInfo.appName)")
                } else {
                    showWarning("成功设置 \(successCount)/\(selectedTypes.count) 个文件类型为 \(appInfo.appName)")
                }
            }
        }
    }
    
    func batchResetDefaultApp() {
        Task {
            let selectedTypes = fileTypes.filter { selectedItems.contains($0.id) }
            var successCount = 0

            for fileType in selectedTypes {
                // 获取原始默认应用
                guard let originalApp = fileType.originalDefaultApp else {
                    continue
                }

                // 恢复为原始默认应用
                let success = await launchServicesManager.setDefaultApp(
                    forContentType: fileType.contentType,
                    toApp: originalApp
                )

                if success {
                    if let index = fileTypes.firstIndex(where: { $0.id == fileType.id }) {
                        fileTypes[index].defaultApp = originalApp
                    }
                    successCount += 1
                }
            }

            selectedItems.removeAll()

            if successCount > 0 {
                showSuccess("已批量还原 \(successCount) 个文件类型")
            } else {
                showWarning("没有可还原的文件类型")
            }
        }
    }
    
    func selectAll() {
        selectedItems = Set(filteredFileTypes.map { $0.id })
    }
    
    func deselectAll() {
        selectedItems.removeAll()
    }
    
    func scrollToLetter(_ letter: String) {
        if letter == "#" {
            // 滚动到非字母开头的文件类型
            if let index = filteredFileTypes.firstIndex(where: {
                guard let firstChar = $0.extensionName.first else { return true }
                return !firstChar.isLetter
            }) {
                scrollToIndex = index
            }
        } else {
            // 只匹配扩展名的首字母，找到第一个以该字母开头的文件类型
            if let index = filteredFileTypes.firstIndex(where: {
                guard let firstChar = $0.extensionName.first else { return false }
                return firstChar.uppercased() == letter
            }) {
                scrollToIndex = index
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func setupSearchDebounce() {
        $searchText
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { _ in
                // 搜索已通过computed property自动处理
            }
            .store(in: &cancellables)
    }
    
    private func loadFileTypes() async throws -> [FileType] {
        // 扫描系统文件类型
        let systemTypes = launchServicesManager.scanSystemFileTypes()

        // 加载自定义文件类型
        let customTypes = configManager.getCustomFileTypes()

        // 合并系统类型和自定义类型
        let allTypes = systemTypes + customTypes.map { custom in
            FileType(
                extensionName: custom.extensionName,
                mimeType: custom.mimeType,
                contentType: custom.contentType,
                description: custom.description,
                defaultApp: nil
            )
        }

        // 去重（自定义类型优先）
        let uniqueTypes = allTypes.reduce(into: [String: FileType]()) { result, type in
            // 如果已存在，保留当前的（自定义类型在后面，会覆盖系统类型）
            result[type.extensionName] = type
        }

        return Array(uniqueTypes.values).sorted { $0.extensionName < $1.extensionName }
    }
    
    private func getPresetFileTypes() -> [FileType] {
        let presets: [(String, String, String, String)] = [
            ("txt", "text/plain", "public.plain-text", "文本文档"),
            ("pdf", "application/pdf", "com.adobe.pdf", "PDF文档"),
            ("jpg", "image/jpeg", "public.jpeg", "JPEG图像"),
            ("png", "image/png", "public.png", "PNG图像"),
            ("docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document", "org.openxmlformats.wordprocessingml.document", "Word文档"),
            ("xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "org.openxmlformats.spreadsheetml.sheet", "Excel表格"),
            ("mp4", "video/mp4", "public.mpeg-4", "MP4视频"),
            ("mp3", "audio/mpeg", "public.mp3", "MP3音频"),
            ("zip", "application/zip", "public.zip-archive", "ZIP压缩包"),
            ("dmg", "application/x-apple-diskimage", "com.apple.disk-image", "磁盘映像")
        ]
        
        return presets.map { ext, mime, content, desc in
            FileType(
                extensionName: ext,
                mimeType: mime,
                contentType: content,
                description: desc,
                defaultApp: nil
            )
        }
    }
    
    private func enrichWithDefaultApps(_ fileTypes: [FileType], applications: [AppInfo]) -> [FileType] {
        return fileTypes.map { fileType in
            var enrichedType = fileType
            // 先检查缓存
            if let defaultApp = launchServicesManager.getCachedDefaultApp(forContentType: fileType.contentType) {
                enrichedType.defaultApp = defaultApp
            } else {
                // 缓存中没有，创建一个临时任务来获取默认应用
                // 注意：这里不能直接await，因为是在map闭包中
                // 我们将在loadData完成后异步加载
                enrichedType.defaultApp = nil
            }
            return enrichedType
        }
    }
    
    private func getCategory(for fileType: FileType) -> String {
        return FileExtensions.getCategory(
            forExtension: fileType.extensionName,
            mimeType: fileType.mimeType
        ).rawValue
    }
    
    // MARK: - Alert Helpers

    private func showError(_ message: String) {
        Logger.debug("显示错误提示: \(message)", category: .general)
        let alert = NSAlert()
        alert.messageText = "错误"
        alert.informativeText = message
        alert.alertStyle = .critical
        alert.addButton(withTitle: "确定")

        alert.runModal()
    }

    private func showSuccess(_ message: String) {
        Logger.debug("显示成功提示: \(message)", category: .general)
        let alert = NSAlert()
        alert.messageText = "成功"
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: "确定")

        alert.runModal()
    }

    private func showWarning(_ message: String) {
        Logger.debug("显示警告提示: \(message)", category: .general)
        let alert = NSAlert()
        alert.messageText = "提示"
        alert.informativeText = message
        alert.alertStyle = .informational // 改为 informational 样式
        alert.addButton(withTitle: "确定")

        alert.runModal()
    }
}