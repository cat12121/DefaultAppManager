import Foundation
import UniformTypeIdentifiers

/// 文件类型工厂 - 用于创建FileType对象
enum FileTypeFactory {
    
    /// 从扩展名创建FileType
    static func createFileType(fromExtension ext: String) -> FileType {
        var mimeType = "application/octet-stream"
        var contentType = "public.item"
        var description = "\(ext.uppercased()) 文件"
        
        if let utType = UTType(filenameExtension: ext) {
            mimeType = utType.preferredMIMEType ?? mimeType
            contentType = utType.identifier
            description = utType.localizedDescription ?? description
        }
        
        return FileType(
            extensionName: ext,
            mimeType: mimeType,
            contentType: contentType,
            description: description,
            defaultApp: nil
        )
    }
    
    /// 获取文件扩展名对应的内容类型
    static func getContentType(forFileExtension extensionName: String) -> String? {
        guard let utType = UTType(filenameExtension: extensionName) else {
            return nil
        }
        return utType.identifier
    }
    
    /// 获取内容类型对应的文件扩展名
    static func getFileExtension(forContentType contentType: String) -> String? {
        guard let utType = UTType(contentType) else {
            return nil
        }
        return utType.preferredFilenameExtension
    }
}