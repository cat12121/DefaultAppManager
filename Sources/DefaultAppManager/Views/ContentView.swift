import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var viewModel = FileTypesViewModel()

    var body: some View {
        VStack(spacing: 16) {
            // 顶部工具栏
            TopBar(
                searchText: $viewModel.searchText,
                onAddFileType: viewModel.addCustomFileType,
                onImportConfig: viewModel.importConfig
            )
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color(NSColor.windowBackgroundColor))

            // 主内容区域
            VStack(spacing: 16) {
                // 分类过滤栏
                CategoryFilter(
                    selectedCategory: $viewModel.selectedCategory,
                    categories: viewModel.categories
                )

                // 文件类型表格
                FileTypesTable(
                    fileTypes: viewModel.filteredFileTypes,
                    selectedItems: $viewModel.selectedItems,
                    onSelectApp: viewModel.setDefaultApp,
                    onReset: viewModel.resetDefaultApp,
                    scrollToIndex: viewModel.scrollToIndex
                )

                // 字母索引栏
                LetterIndexBar(
                    letters: viewModel.letters,
                    onSelectLetter: viewModel.scrollToLetter
                )

                // 批量操作工具栏
                BatchToolbar(
                    selectedCount: viewModel.selectedItems.count,
                    onBatchSet: viewModel.batchSetDefaultApp,
                    onBatchReset: viewModel.batchResetDefaultApp,
                    onSelectAll: viewModel.selectAll,
                    onDeselectAll: viewModel.deselectAll
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            // 状态栏
            StatusBar(
                totalCount: viewModel.fileTypes.count,
                filteredCount: viewModel.filteredFileTypes.count,
                isLoading: viewModel.isLoading
            )
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(Color(NSColor.windowBackgroundColor))
        }
        .frame(minWidth: 900, minHeight: 700)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            viewModel.loadData()
        }
    }
}

// MARK: - 顶部工具栏

struct TopBar: View {
    @Binding var searchText: String
    let onAddFileType: () -> Void
    let onImportConfig: () -> Void
    
    var body: some View {
    
            HStack(spacing: 12) {
    
                Text("默认应用管理")
    
                    .font(.system(size: 18, weight: .semibold))
    
                    .frame(width: 140, alignment: .leading)
    
    
    
                Spacer()
    
    
    
                SearchBar(text: $searchText)
    
                    .frame(width: 280)
    
    
    
                Spacer()
    
    
    
                Button(action: onAddFileType) {
    
                    Label("添加", systemImage: "plus")
    
                }
    
                .buttonStyle(.borderedProminent)
    
                .controlSize(.regular)
    
    
    
                Button(action: onImportConfig) {
    
                    Label("导入", systemImage: "square.and.arrow.down")
    
                }
    
                .buttonStyle(.bordered)
    
                .controlSize(.regular)
    
            }
    
        }}

// MARK: - 搜索栏

struct SearchBar: View {
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundColor(isFocused ? .accentColor : .secondary)

            TextField("搜索扩展名...", text: $text)
                .focused($isFocused)
                .textFieldStyle(.plain)
                .font(.system(size: 13))

            if !text.isEmpty {
                Button(action: {
                    text = ""
                    isFocused = true
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.textBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    isFocused ? Color.accentColor : Color(NSColor.separatorColor),
                    lineWidth: isFocused ? 1.5 : 1
                )
        )
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }
}

// MARK: - 分类过滤

struct CategoryFilter: View {
    @Binding var selectedCategory: String
    let categories: [String]
    
    var body: some View {
        HStack(spacing: 8) {
            Text("分类")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 40, alignment: .leading)

            ForEach(categories, id: \.self) { category in
                Button(category) {
                    selectedCategory = category
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .background(selectedCategory == category ? Color.accentColor.opacity(0.2) : Color.clear)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

// MARK: - 文件类型表格

struct FileTypesTable: View {
    let fileTypes: [FileType]
    @Binding var selectedItems: Set<UUID>
    let onSelectApp: (FileType, URL) -> Void
    let onReset: (FileType) -> Void
    let scrollToIndex: Int?

    var body: some View {
        ScrollViewReader { proxy in
            Table(fileTypes, selection: .constant(Set<UUID>())) {
                TableColumn("") { fileType in
                    Toggle("", isOn: Binding(
                        get: { selectedItems.contains(fileType.id) },
                        set: { _ in
                            if selectedItems.contains(fileType.id) {
                                selectedItems.remove(fileType.id)
                            } else {
                                selectedItems.insert(fileType.id)
                            }
                        }
                    ))
                    .toggleStyle(.checkbox)
                }
                .width(40)

                TableColumn("扩展名", value: \.extensionName)
                .width(100)

            TableColumn("描述", value: \.description)
                .width(200)

            TableColumn("MIME类型", value: \.mimeType)
                .width(200)

            TableColumn("当前关联应用") { fileType in
                AppSelector(
                    fileType: fileType,
                    onSelectApp: onSelectApp,
                    onReset: onReset
                )
            }
            .width(200)
        }
        
        .frame(height: 400)
        .onChange(of: scrollToIndex) { newIndex in
            if let index = newIndex, index < fileTypes.count {
                let id = fileTypes[index].id
                withAnimation {
                    proxy.scrollTo(id, anchor: .top)
                }
            }
        }
        }
    }
}

// MARK: - 应用选择器

struct AppSelector: View {
    let fileType: FileType
    let onSelectApp: (FileType, URL) -> Void
    let onReset: (FileType) -> Void

    @State private var showingAppPicker = false

    var body: some View {
        HStack {
            if let app = fileType.defaultApp {
                HStack(spacing: 6) {
                    if let icon = app.icon {
                        Image(nsImage: icon)
                            .resizable()
                            .frame(width: 16, height: 16)
                    }
                    Text(app.appName)
                        .font(.system(size: 12))
                }

                Menu {
                    Button("浏览应用...") {
                        showingAppPicker = true
                    }
                    Divider()
                    Button("重置为系统默认", role: .destructive) {
                        onReset(fileType)
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            } else {
                Text("未设置")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)

                Button("选择") {
                    showingAppPicker = true
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .font(.system(size: 12))
            }
        }
        .fileImporter(
            isPresented: $showingAppPicker,
            allowedContentTypes: [.application],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                // 传递选中的应用URL
                onSelectApp(fileType, url)
            }
        }
    }
}

// MARK: - 字母索引栏

struct LetterIndexBar: View {
    let letters: [String]
    let onSelectLetter: (String) -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            Text("索引")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 40, alignment: .leading)

            ForEach(letters, id: \.self) { letter in
                Button(letter) {
                    onSelectLetter(letter)
                }
                .buttonStyle(.borderless)
                .controlSize(.regular)
                .font(.system(size: 12))
                .frame(minWidth: 16)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

// MARK: - 批量操作工具栏

struct BatchToolbar: View {
    let selectedCount: Int
    let onBatchSet: () -> Void
    let onBatchReset: () -> Void
    let onSelectAll: () -> Void
    let onDeselectAll: () -> Void
    
    var body: some View {
            HStack(spacing: 12) {
                Text("已选中 \(selectedCount) 项")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(width: 100, alignment: .leading)
    
                Spacer()
    
                Button("批量设置") {
                    onBatchSet()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .disabled(selectedCount == 0)
    
                Button("批量还原") {
                    onBatchReset()
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .disabled(selectedCount == 0)
    
                Button(selectedCount > 0 ? "取消" : "全选") {
                    if selectedCount > 0 {
                        onDeselectAll()
                    } else {
                        onSelectAll()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }}

// MARK: - 状态栏

struct StatusBar: View {
    let totalCount: Int
    let filteredCount: Int
    let isLoading: Bool
    
    var body: some View {
        HStack {
            if isLoading {
                ProgressView()
                    .controlSize(.small)
                Text("正在加载...")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            } else if filteredCount != totalCount {
                Text("已过滤显示 \(filteredCount) 个文件类型（共 \(totalCount) 个）")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            } else {
                Text("共 \(totalCount) 个文件类型")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

// MARK: - 预览
// 注意: #Preview 需要额外的插件支持，已移除
// 可以通过运行应用来查看UI效果