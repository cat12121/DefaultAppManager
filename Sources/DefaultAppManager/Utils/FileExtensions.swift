import Foundation

/// 文件扩展名配置
enum FileExtensions {
    
    /// 常见文件扩展名列表
    static let commonExtensions: [String] = [
        // 文档
        "txt", "rtf", "doc", "docx", "pages", "pdf", "odt", "tex", "md",
        // 表格
        "xls", "xlsx", "numbers", "csv", "ods",
        // 演示
        "ppt", "pptx", "keynote", "odp",
        // 图片
        "jpg", "jpeg", "png", "gif", "bmp", "tiff", "tif", "webp", "svg", "ico", "heic", "heif",
        // 视频
        "mp4", "mov", "avi", "mkv", "webm", "flv", "wmv", "m4v", "3gp",
        // 音频
        "mp3", "wav", "aac", "flac", "m4a", "ogg", "wma", "aiff",
        // 压缩
        "zip", "rar", "7z", "tar", "gz", "bz2", "xz",
        // 代码
        "c", "cpp", "h", "hpp", "m", "mm", "swift", "java", "py", "js", "ts", "jsx", "tsx", "html", "css", "scss", "json", "xml", "yaml", "yml", "sql", "php", "rb", "go", "rs", "kt", "dart",
        // 其他
        "dmg", "pkg", "app", "exe", "iso", "img"
    ]
    
    /// 文件类型分类
    enum Category: String {
        case document = "文档"
        case image = "图片"
        case video = "视频"
        case audio = "音频"
        case code = "代码"
        case other = "其他"
    }
    
    /// 获取文件类型的分类
    static func getCategory(forExtension ext: String, mimeType: String) -> Category {
        let lowerExt = ext.lowercased()
        let lowerMime = mimeType.lowercased()
        
        if lowerMime.hasPrefix("text/") || ["txt", "md", "rtf", "doc", "docx", "pdf", "pages"].contains(lowerExt) {
            return .document
        } else if lowerMime.hasPrefix("image/") || ["jpg", "jpeg", "png", "gif", "bmp", "svg", "heic"].contains(lowerExt) {
            return .image
        } else if lowerMime.hasPrefix("video/") || ["mp4", "mov", "avi", "mkv", "webm"].contains(lowerExt) {
            return .video
        } else if lowerMime.hasPrefix("audio/") || ["mp3", "wav", "aac", "flac", "m4a"].contains(lowerExt) {
            return .audio
        } else if ["c", "cpp", "h", "hpp", "java", "swift", "py", "js", "ts", "html", "css", "json", "xml"].contains(lowerExt) {
            return .code
        } else {
            return .other
        }
    }
}