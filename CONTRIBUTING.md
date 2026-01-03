# 贡献指南

感谢你对默认应用管理器项目的关注！我们欢迎任何形式的贡献。

## 🤝 如何贡献

### 报告Bug

如果你发现了bug，请在Issue中包含：
- 清晰的标题和描述
- 复现步骤
- 预期行为 vs 实际行为
- 环境信息（macOS版本、应用版本）
- 截图或日志（如果适用）

### 提出新功能

在提交新功能建议前，请先：
1. 检查是否已有类似的Issue
2. 描述功能的用途和价值
3. 考虑实现复杂度

### 提交代码

#### 开发流程

1. **Fork仓库**
   ```bash
   git clone https://github.com/yourusername/DefaultAppManager.git
   cd DefaultAppManager
   ```

2. **创建分支**
   ```bash
   git checkout -b feature/your-feature-name
   ```

3. **进行开发**
   - 遵循现有代码风格
   - 添加必要的注释
   - 确保代码通过编译

4. **测试**
   ```bash
   # 构建
   swift build -c release
   
   # 运行
   ./build.sh
   ```

5. **提交更改**
   ```bash
   git add .
   git commit -m "feat: add your feature"
   ```

6. **推送分支**
   ```bash
   git push origin feature/your-feature-name
   ```

7. **创建Pull Request**
   - 在GitHub上创建PR
   - 填写PR模板
   - 等待代码审查

### 代码规范

#### Swift代码风格

- 使用4空格缩进
- 遵循Swift API设计指南
- 使用有意义的变量和函数名
- 添加必要的注释

#### SwiftUI规范

- 使用声明式语法
- 避免强制解包
- 使用`@Published`和`ObservableObject`管理状态

## 📋 Pull Request模板

### PR标题

格式：`<type>: <short description>`

类型前缀：
- `feat`: 新功能
- `fix`: 修复bug
- `docs`: 文档更新
- `style`: 代码格式调整
- `refactor`: 重构
- `test`: 测试相关
- `chore`: 构建/工具链相关

### PR描述

```markdown
## 变更说明
简要描述这个PR做了什么

## 变更类型
- [ ] Bug修复
- [ ] 新功能
- [ ] 代码重构
- [ ] 文档更新
- [ ] 性能优化

## 测试
- [ ] 已在macOS 13+上测试
- [ ] 已测试新功能
- [ ] 已测试现有功能

## 截图
如有UI变更，请提供截图

## 检查清单
- [ ] 代码遵循项目风格
- [ ] 已添加必要的注释
- [ ] 已更新相关文档
- [ ] 已通过编译
```

## 🐛 Bug报告模板

```markdown
## Bug描述
简要描述bug是什么

## 复现步骤
1. 步骤1
2. 步骤2
3. ...

## 预期行为
描述应该发生什么

## 实际行为
描述实际发生了什么

## 环境信息
- macOS版本：
- 应用版本：
- 重现频率：

## 截图/日志
如有，请提供
```

## 💡 功能请求模板

```markdown
## 功能描述
简要描述你希望添加的功能

## 使用场景
描述这个功能的使用场景

## 预期效果
描述这个功能应该达到的效果

## 实现建议
如果你有实现思路，请分享
```

## 📧 联系方式

如有问题，请通过以下方式联系：
- 提交Issue
- 发送邮件：your.email@example.com

感谢你的贡献！