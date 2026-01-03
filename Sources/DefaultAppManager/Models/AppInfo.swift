import Foundation
import AppKit

struct AppInfo: Identifiable, Hashable, Codable {
    let id = UUID()
    let bundleIdentifier: String
    let appName: String
    let appPath: URL
    let icon: NSImage?
    
    init(bundleIdentifier: String, appName: String, appPath: URL, icon: NSImage? = nil) {
        self.bundleIdentifier = bundleIdentifier
        self.appName = appName
        self.appPath = appPath
        self.icon = icon
    }
    
    // 从URL创建AppInfo实例
    init?(fromAppURL url: URL) {
        guard url.isFileURL else { return nil }
        
        let bundle = Bundle(url: url)
        guard let bundleIdentifier = bundle?.bundleIdentifier else { return nil }
        
        let appName = url.deletingPathExtension().lastPathComponent
        let icon = bundle?.icon
        
        self.init(bundleIdentifier: bundleIdentifier, appName: appName, appPath: url, icon: icon)
    }
    
    // Codable支持
    enum CodingKeys: String, CodingKey {
        case bundleIdentifier
        case appName
        case appPath
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        bundleIdentifier = try container.decode(String.self, forKey: .bundleIdentifier)
        appName = try container.decode(String.self, forKey: .appName)
        appPath = try container.decode(URL.self, forKey: .appPath)
        icon = nil // 不序列化图标
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bundleIdentifier, forKey: .bundleIdentifier)
        try container.encode(appName, forKey: .appName)
        try container.encode(appPath, forKey: .appPath)
    }
}

// 扩展Bundle以获取应用图标
private extension Bundle {
    var icon: NSImage? {
        if let iconFileName = infoDictionary?["CFBundleIconFile"] as? String {
            let iconFilePath = path(forResource: iconFileName, ofType: nil)
            if let iconFilePath = iconFilePath {
                return NSImage(contentsOfFile: iconFilePath)
            }
        } else if let iconFiles = infoDictionary?["CFBundleIconFiles"] as? [String], let iconFileName = iconFiles.last {
            let iconFilePath = path(forResource: iconFileName, ofType: nil)
            if let iconFilePath = iconFilePath {
                return NSImage(contentsOfFile: iconFilePath)
            }
        }
        return nil
    }
}