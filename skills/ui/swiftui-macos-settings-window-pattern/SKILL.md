---
name: swiftui-macos-settings-window-pattern
description: 为 SwiftUI + macOS 应用构建或重构贴近原生体验的「设置 / 偏好设置」窗口。适用于搭建独立 Settings Window scene、用 NavigationSplitView 实现侧边栏加详情页结构、稳定标题与工具栏几何位置、编写 Form/Section/LabeledContent/TextField 表单行、选择草稿/保存/即时生效的持久化模式，以及落地本地化、无障碍和并发安全规范。
---

# SwiftUI macOS 设置窗口规范

## 核心原则

1. 用独立的 `Window` scene 来做设置窗口，不要用默认的 `Settings {}` scene 脚手架。
2. 用 `CommandGroup(replacing: .appSettings)` 和 `openWindow(id:)` 把应用菜单里的「设置」和快捷键路由到这个独立窗口。
3. 根视图用 `NavigationSplitView`。
4. 侧边栏宽度加明确约束并保持稳定。
5. 所有详情页统一套用共享的容器/modifier 和布局 token。
6. 用统一的根标题策略，必要时在工具栏加 principal 占位项，防止切页时标题和工具栏乱跳。
7. 优先用原生 SwiftUI 控件（`Form`、`Section`、`List`、`Toolbar`、`sheet`、系统弹窗），少做自绘外壳。
8. 记住 `Form`、`Section`、`LabeledContent` 和表单控件都自带标签、内边距和固有尺寸，它们自己就是布局参与者。

## 推荐结构

- `SettingsWindow`：用 `NavigationSplitView` 做分栏根视图，持有当前选中的 tab 状态。
- `SettingsSidebarView`：由稳定枚举驱动的侧边栏 tab 列表。
- `SettingsContentView`：根据当前 tab 切换对应的详情页。
- `SettingsDetailContainer`：提供统一的背景、布局 modifier 和间距 token。
- 各业务设置页（如外观、集成、提示词、备份、关于，或项目对应的实际分组）。
- `AppSettingsCommands`：负责菜单项和快捷键路由。

## 表单字段写法

可编辑的设置行推荐这样写：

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

- 可见字段标签由 `LabeledContent`、`Text` 或外层 `Form` 行统一负责。
- 外层已经有可见标签时，`TextField` 的第一个标题参数传空字符串 `""`，提示文案写在 `prompt:` 里。
- 像 `https://host.example/v1` 这种示例值只放在 placeholder 或辅助说明文字里，不要塞进持久化状态。
- URL / Base URL / API endpoint 这类输入框，除非应用真的有一个安全可用的持久化默认值，否则默认留空。
- 同一个示例只展示一次，不要在默认值、placeholder 和说明文字里重复贴三遍。
- 标签、placeholder、说明文字和无障碍标签全部用带语义的 key 做本地化。

避免下面这两种写法：

```swift
TextField("https://host.example/v1", text: $baseURL)
```

```swift
LabeledContent("Base URL") {
    TextField("https://host.example/v1", text: $baseURL)
}
```

在 SwiftUI 的 `Form` 里，`TextField` 的第一个参数是参与布局的字段标题/标签，不是普通的 placeholder。如果在已经有标签的行里拿它放示例值，不仅会让输入框看起来像填好了，还会导致重复标签、挤压输入区域，或者对齐错乱。

## 持久化交互模式怎么选

每个设置流选定一种模式，别混着来：

1. **草稿态 + 显式提交（`Done`）**
   - 适合字段间有联动依赖、需要异步校验可用性，或者点取消时必须丢弃改动的复杂表单。
   - 维护本地草稿状态（`@State`），初始化时从持久化数据读一次。
   - 只有在用户明确确认时才落盘。

2. **本地编辑态 + 保存/取消（sheet 编辑器）**
   - 适合标准的弹窗编辑表单。
   - 编辑过程中只改本地或 view-model 状态。
   - 点保存时才持久化。

3. **即时生效**
   - 适合低风险、效果明确且随时可撤销的开关项。
   - 切换时直接持久化。

## 并发与布局稳定性

- 同步、合并、网络请求和磁盘读写这类重活不要放主线程。
- 回到主线程更新 UI 状态。
- 高频状态切换时，优先保持视图结构固定，用 `disabled` / `opacity` 控制，不要频繁插入和销毁控件。
- 如果敏感状态切换引发了布局抖动，关掉对应过渡的隐式动画。
- 绝不要在渲染或布局路径里做持久化写入。

## 本地化与无障碍要求

- 所有用户可见文案都放进 String Catalog。
- 本地化 key 要带清晰语义（例如 `settings.<module>.<element>.<purpose>`）。
- 无障碍标签（`accessibilityLabel`）同样要本地化。
- 用和展示文案解耦的 `accessibilityIdentifier` 保持 UI 测试选择器稳定。

## 实现步骤

1. 新建独立的设置 `Window` scene，接好菜单项和快捷键路由。
2. 用稳定 tab 枚举和侧边栏列表搭好分栏根视图。
3. 抽出共享的详情容器、modifier 和布局 token。
4. 用原生控件逐个实现业务设置页。
5. 按“每行只有一个可见标签 + `prompt:` / 辅助说明放示例”的规范写表单字段。
6. 为每个页面选定并落地对应的持久化模式。
7. 来回切换各个 tab，检查标题和工具栏位置是否稳定不跳动。
8. 对新增 UI 文案做一遍硬编码检查。

## 验收清单

- [ ] 使用独立 `Window` scene 作为设置窗口。
- [ ] 设置菜单和快捷键能正确打开自定义设置窗口。
- [ ] 根结构使用 `NavigationSplitView`。
- [ ] 侧边栏宽度有明确约束且稳定。
- [ ] 各详情页共享统一的容器和背景样式。
- [ ] 切换分组时标题和工具栏保持稳定。
- [ ] 每个可编辑表单行有且只有一个可见标签。
- [ ] 已有标签的行使用 `TextField("", text: ..., prompt: Text(...))`。
- [ ] 示例值没有被当成持久化默认值（除非确实是安全的真实默认值）。
- [ ] 每个页面都采用了合适的持久化模式（草稿 / 保存 / 即时生效）。
- [ ] 设置流程里的重活都没有堵在主线程。
- [ ] 没有新增硬编码的用户可见文案。

## 常见反模式

- 遇到并发隔离报错就一刀切到处贴 `@MainActor`。
- 在渲染或布局生命周期热点里写持久化数据。
- 状态一变化就频繁增删表单控件。
- 到处散落硬编码的界面文案。
- 在已有标签的表单行里用 `TextField("example value", text:)` 当 placeholder。
- 只为了展示格式，就把示例 URL / API 地址预填进输入框默认值。
- 没充分理由就抛弃原生控件，自己重画一整套复杂外壳。
