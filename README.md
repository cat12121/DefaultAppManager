# 默认应用管理器

一个现代化的macOS默认应用管理工具，使用SwiftUI构建，简洁高效。

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Platform](https://img.shields.io/badge/platform-macOS%2013.0%2B-lightgrey)
![Language](https://img.shields.io/badge/language-Sift-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## ✨ 功能特性

- 📋 **100+文件类型管理**：支持常见文件扩展名的默认应用管理
- 🔍 **实时搜索**：快速搜索文件类型
- 🏷️ **分类过滤**：按文档、图片、视频、音频、代码等分类浏览
- 🔤 **字母索引**：快速跳转到指定字母开头的文件类型
- ✅ **批量操作**：批量设置、还原、选择文件类型
- 📥 **配置导入**：支持JSON格式的配置文件导入
- ➕ **自定义类型**：添加自定义文件类型
- 🎨 **现代化UI**：SwiftUI构建，符合macOS设计规范

## 🚀 快速开始

### 环境要求

- macOS 13.0 或更高版本
- Xcode 14.0 或更高版本
- Swift 5.9 或更高版本

### 安装

#### 方法1：从DMG安装（推荐）

1. 下载最新的DMG文件
2. 双击打开DMG
3. 拖拽 `DefaultAppManager.app` 到应用程序文件夹
4. 完成！

#### 方法2：从源码构建

```bash
# 克隆仓库
git clone https://github.com/yourusername/DefaultAppManager.git
cd DefaultAppManager/DefaultAppManager

# 构建应用
./build.sh

# 运行应用
open build/DefaultAppManager.app
```

## 📖 使用说明

### 基本操作

1. **查看文件类型**：启动应用后，自动显示所有文件类型及其默认应用
2. **设置默认应用**：
   - 找到要修改的文件类型
   - 点击"选择"按钮
   - 选择目标应用程序
3. **批量操作**：
   - 勾选多个文件类型（使用复选框）
   - 使用底部工具栏的"批量设置"或"批量还原"按钮
   - 点击"全选"或"取消"快速选择

### 高级功能

#### 导入配置

```json
{
  "version": 2,
  "customFileTypes": [
    {
      "extensionName": "txt",
      "mimeType": "text/plain",
      "contentType": "public.plain-text",
      "description": "文本文档",
      "defaultApp": {
        "bundleIdentifier": "com.apple.TextEdit",
        "appName": "文本编辑",
        "appPath": "/System/Applications/TextEdit.app"
      }
    }
  ]
}
```

点击"导入"按钮，选择JSON配置文件即可批量导入。

#### 添加自定义文件类型

1. 点击顶部工具栏的"添加"按钮
2. 选择任意文件
3. 应用会自动提取文件扩展名并添加到列表中

## 🔧 开发

### 项目结构

```
DefaultAppManager/
├── Sources/
│   └── DefaultAppManager/
│       ├── DefaultAppManager.swift      # 主入口
│       ├── Views/                         # SwiftUI视图
│       │   └── ContentView.swift
│       ├── ViewModels/                    # 视图模型
│       │   └── FileTypesViewModel.swift
│       ├── Models/                        # 数据模型
│       │   ├── AppInfo.swift
│       │   ├── FileType.swift
│       │   └── HistoryItem.swift
│       └── Services/                      # 服务层
│           ├── LaunchServicesManager.swift
│           ├── ConfigManager.swift
│           └── HistoryManager.swift
├── Package.swift                          # Swift包配置
├── Info.plist                             # 应用配置
├── icon.png                               # 应用图标
├── build.sh                               # 构建脚本
└── run.sh                                 # 运行脚本
```

### 构建命令

```bash
# Debug版本（开发用）
swift build

# Release版本（发布用）
swift build -c release

# 完整打包（包含图标）
./build.sh

# 运行应用
swift run
```

## 📝 配置格式

### 导入/导出配置

```json
{
  "version": 2,
  "customFileTypes": [
    {
      "extensionName": "文件扩展名",
      "mimeType": "MIME类型",
      "contentType": "UTI类型",
      "description": "描述",
      "defaultApp": {
        "bundleIdentifier": "应用Bundle ID",
        "appName": "应用名称",
        "appPath": "/Applications/应用.app"
      }
    }
  ]
}
```

**字段说明：**
- `extensionName`：文件扩展名，如 "txt", "pdf"
- `mimeType`：MIME类型，如 "text/plain", "application/pdf"
- `contentType`：UTI类型，如 "public.plain-text", "com.adobe.pdf"
- `description`：文件类型描述
- `defaultApp`：默认应用（可选）

## 🤝 贡献

欢迎贡献代码！请遵循以下步骤：

1. Fork本仓库
2. 创建功能分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 详见 [LICENSE](LICENSE) 文件

## 🙏 致谢

- SwiftUI框架
- Swift Package Manager
- 所有贡献者

## 📮 联系方式

- 作者：cat12121
- 邮箱：mosscat@qq.com
- 项目主页：https://github.com/cat12121/DefaultAppManager

## 📢 更新日志

### v1.0.0 (2026-01-03)
- 🎉 首次发布
- ✨ 支持100+文件类型管理
- 🔍 实时搜索和分类过滤
- 📥 配置导入导出功能
- 🎨 现代化SwiftUI界面

---

⭐ 如果这个项目对你有帮助，请给个星标支持！