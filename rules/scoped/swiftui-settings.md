---
description: 构建或重构 SwiftUI macOS 设置/偏好设置窗口时的架构、表单字段、持久化与布局稳定性规范。
alwaysApply: false
globs:
  - "**/*Settings*.swift"
  - "**/*Preferences*.swift"
---

# SwiftUI macOS 设置窗口规范

## 核心原则

1. 用独立的 `Window` scene 来做设置窗口，不要用默认的 `Settings {}` scene 脚手架。
2. 用 `CommandGroup(replacing: .appSettings)` 和 `openWindow(id:)` 把应用菜单里的「设置」和快捷键路由到这个独立窗口。
3. 根视图用 `NavigationSplitView`，侧边栏宽度加明确约束并保持稳定。
4. 所有详情页统一套用共享的容器/modifier 和布局 token；用统一的根标题策略，必要时在工具栏加 principal 占位项，防止切页时标题和工具栏乱跳。
5. 优先用原生 SwiftUI 控件（`Form`、`Section`、`List`、`Toolbar`、`sheet`、系统弹窗），少做自绘外壳。

## 推荐结构

- `SettingsWindow`（`NavigationSplitView` 根视图 + tab 状态）
- `SettingsSidebarView`（稳定枚举驱动的侧边栏）
- `SettingsContentView`（按 tab 切换详情页）
- `SettingsDetailContainer`（统一背景、布局 modifier 和间距 token）
- 各业务设置页 + `AppSettingsCommands`（菜单与快捷键路由）

## 表单字段写法

```swift
LabeledContent("settings.retrieval.baseURL.label") {
    TextField(
        "",
        text: $baseURL,
        prompt: Text("settings.retrieval.baseURL.placeholder")
    )
    .textFieldStyle(.roundedBorder)
}
```

- 可见字段标签由 `LabeledContent`、`Text` 或外层 `Form` 行统一负责；外层已有标签时，`TextField` 第一个参数传 `""`，提示文案放 `prompt:`。
- 示例值（如 `https://host.example/v1`）只放 placeholder 或辅助说明文字，绝不写进持久化默认值，也不重复展示多遍。
- 避免 `TextField("https://host.example/v1", text: $baseURL)`：在 SwiftUI `Form` 里第一个参数是参与布局的字段标题，不是普通 placeholder。

## 持久化交互模式

每个设置流选定一种模式：

1. **草稿态 + 显式提交（`Done`）**：适合字段间有联动、需异步校验或取消须丢弃改动的复杂表单。
2. **本地编辑态 + 保存/取消（sheet 编辑器）**：适合标准弹窗表单，点保存才落盘。
3. **即时生效**：适合低风险、效果明确且随时可撤销的开关项。

## 并发、稳定与本地化

- 同步、网络、磁盘读写等重活放后台线程，回到主线程更新 UI；不要一刀切到处贴 `@MainActor`。
- 高频状态切换时保持视图结构固定，用 `disabled` / `opacity` 控制；布局抖动时关闭对应过渡动画；绝不在渲染/布局路径里做持久化写入。
- 所有用户可见文案和 `accessibilityLabel` 全部走 String Catalog（语义 key 如 `settings.<module>.<element>.<purpose>`），UI 测试选择器用独立的 `accessibilityIdentifier`。
