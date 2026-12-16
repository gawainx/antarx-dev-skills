# r001-inspector-panel

这是一个将「需求澄清、设计文档、开发计划」合在同一份文档里的示例。这里的编号 `r001` 仅作演示，实际新需求请按项目已有最大编号顺延递增。

## 需求澄清

用户希望在 macOS 论文详情页右侧加一个可收起的辅助面板，通过工具栏按钮控制显示/隐藏，并在顶部提供 Notes 和 Chat 两个占位面板的切换。本轮只搭 UI 容器和状态骨架，真正的笔记读写、网络请求和模型调用留到后续需求。验收重点是面板显隐、面板切换、空状态展示，以及详情页底部标签栏的布局稳定性。

## 设计文档

### 核心功能（WHAT）

#### 背景（WHY）

当前 macOS 主界面是三栏 `NavigationSplitView`：

- 左栏：`MainSidebarView`
- 中栏：`PaperListView`
- 右栏：`PaperDetailView`

用户希望在主界面最右侧加一个可折叠的第四栏，用来承接和当前论文相关的辅助功能。目标交互看齐 Xcode / Apple 原生工作台风格：

1. 主工具栏右侧放一个按钮，控制第四栏的展开和收起。
2. 第四栏挂在详情栏右侧，不改变左侧三栏的导航语义。
3. 第四栏顶部用纯图标的分段控制器切换子面板。

结合现有代码结构和 SwiftUI 原生能力，本需求采用 `NavigationSplitView + inspector`，而不是把主窗口强行改成真正的四栏 split view。

#### 目标（GOAL）

本需求只搭建第四栏的 UI 基础骨架：

1. 给 macOS 主窗口加上可折叠的右侧 inspector。
2. 在详情页工具栏加入 inspector 显隐切换按钮。
3. 在 inspector 顶部用纯图标 `Picker + .segmented` 实现稳定的面板切换栏。
4. 搭好 inspector 容器、面板枚举以及空状态/选中态占位骨架，方便后续接入 `Notes` 和 `Chat`。
5. 保持 `PaperDetailView` 底部 `TagEditorBar` 原有的布局语义：它的宽度只跟随详情内容区，不把 inspector 宽度算进去。

#### 范围边界

##### 本次包含

- macOS 主窗口右侧的 inspector 容器及其显隐状态。
- inspector 顶部的面板切换 UI。
- inspector 的空状态/占位状态和列宽约束。
- 详情页工具栏上的 inspector 切换按钮。
- 视图层级和状态模型设计，为后续面板接入预留接口。

##### 本次不做

- `Notes` 的数据加载、列表展示、编辑和新建逻辑。
- 从 arXiv HTML 抓取、提取、缓存论文正文，以及 LLM 对话功能。
- inspector 内的任何业务网络请求、持久化写入或模型调用。
- iOS 端的对应交互适配。

### 实现方案（HOW）

#### 1. 现状调研

##### 1.1 主窗口结构

- `ArxivDailyReader/ContentView.swift`
  - `mainSplitView` 使用 `NavigationSplitView { sidebar } content: { list } detail: { detail }`。
  - 现有三栏都配了宽度约束，并使用了 `.navigationSplitViewStyle(.balanced)`。
- `ArxivDailyReader/Views/PaperDetailView.swift`
  - 详情栏已经自带工具栏。
  - `TagEditorBar` 通过 `safeAreaInset(edge: .bottom)` 挂在底部。

##### 1.2 Apple 平台能力

参考 Apple WWDC23 的 `Inspectors in SwiftUI`：

1. `inspector` 可以直接挂在 `NavigationSplitView` 的 detail 路径上。
2. 用一个布尔状态即可控制 inspector 显隐。
3. inspector 支持独立配置列宽。
4. inspector 内部可以直接使用系统控件做工具栏和分段切换。

因此第四栏最稳妥的结构是：

- 主结构保持三栏 `NavigationSplitView`。
- 第四栏使用原生 `inspector`。
- 面板切换放在 inspector 内容区顶部，用 `Picker + .segmented` 实现。

#### 2. 目标结构

##### 2.1 顶层容器：`ContentView`

在 `ContentView` 里新增两个基础状态：

- `isInspectorPresented: Bool`
- `selectedInspectorPanel: PaperInspectorPanel`

职责划分：

1. `ContentView` 作为主窗口容器，持有 inspector 的显隐状态。
2. `ContentView` 把当前选中的 `PaperSummary?` 传给 inspector 容器。
3. 把 inspector 挂在 `detail` 路径上，让它在语义上归属于当前论文详情，而不是侧边栏或列表。

目标层级：

- 保留三栏 `NavigationSplitView`。
- `PaperDetailView(...)`
  - 包含详情正文和底部 `TagEditorBar`。
  - 对外暴露 inspector 切换回调。
  - 由外层或 detail 层挂载 `.inspector(isPresented:)`。

##### 2.2 Inspector 容器：`PaperInspectorView`

新增专门的 inspector 容器视图，负责：

1. 提供固定的顶部面板切换区。
2. 根据 `selectedInspectorPanel` 切换内容区。
3. 当 `paper == nil` 时提供统一的空状态，不用每个业务面板各自写一套。
4. 为后续 `Notes` 和 `Chat` 提供稳定的挂载点。

建议结构：

- 顶部：`Picker(selection:)`
  - `.pickerStyle(.segmented)`
  - 只显示图标，不显示文字。
- 下方：`Group` / `switch selectedInspectorPanel`
  - `paper == nil` 时显示统一空状态。
  - `paper != nil` 时显示对应面板的占位容器。

##### 2.3 面板枚举：`PaperInspectorPanel`

新增一个稳定的枚举，表示当前选中的第四栏面板。

初始枚举项：

- `.notes`
- `.chat`

枚举职责：

1. 作为 `Picker` 的选中值。
2. 集中管理图标、`accessibilityIdentifier` 和后续本地化文案的映射。
3. 提供受控的扩展点，避免视图里到处散落硬编码分支。

##### 2.4 详情工具栏集成

在 `PaperDetailView` 的 macOS 工具栏里增加一个 inspector 开关按钮：

1. 位置：放在现有的右侧操作组里，不主动重排已有业务按钮。
2. 作用：控制第四栏显隐。
3. 交互：
   - inspector 展开时，点击收起。
   - inspector 收起时，点击展开，并记住上次选中的面板。

用户已确认当前详情工具栏并不拥挤，所以这次不用为了腾空间去重排旧图标。

##### 2.5 `TagEditorBar` 布局约束

当前 `TagEditorBar` 在 `PaperDetailView` 底部，属于详情内容的一部分，必须守住以下约束：

1. `TagEditorBar` 继续挂在详情栏底部。
2. inspector 展开时，`TagEditorBar` 的宽度依然只跟着详情区走。
3. inspector 里不放标签编辑 UI，也不改变 `TagEditorBar` 的 `safeAreaInset` 挂载点。

因此 inspector 必须作为详情栏右侧的独立附加列存在，绝不能把 `PaperDetailView` 本身包进 inspector 里。

#### 3. 视图拆分建议

##### 3.1 建议新增的视图文件

- `ArxivDailyReader/Views/PaperInspectorView.swift`：inspector 容器与顶部 segmented picker。
- `ArxivDailyReader/Views/PaperInspectorNotesPanel.swift`：Notes 面板占位壳。
- `ArxivDailyReader/Views/PaperInspectorChatPanel.swift`：Chat 面板占位壳。

现阶段 `Notes` 和 `Chat` 面板先留占位骨架，以后加业务时直接扩对应文件，不把 `ContentView` 和 `PaperDetailView` 撑胖。

##### 3.2 状态与依赖边界

UI 骨架阶段只传最小上下文：

- 当前 `paper: PaperSummary?`
- `selectedPanel`
- inspector 显隐状态

本阶段不要引入：

- 笔记仓库的读写逻辑。
- arXiv HTML 抓取。
- LLM 流式输出状态。
- 新的异步任务编排。

#### 4. 列宽与布局策略

##### 4.1 Inspector 列宽

给 inspector 设独立的宽度约束，建议值：

- `min`：约 280
- `ideal`：320–360
- `max`：约 420

设计考量：

1. `Notes` 面板需要放得下清晰的列表和输入区。
2. 后续 `Chat` 面板需要放消息流和输入框，不能太窄。
3. 不能把详情阅读区挤得没法看。

具体数值可以在实现时微调，但必须显式设置列宽，不要依赖系统默认值。

##### 4.2 结构稳定性

遵循仓库现有的 macOS 布局稳定性约束：

1. 让 inspector 容器结构常驻，靠显隐状态控制，避免状态快速切换时频繁创建和销毁嵌套子树。
2. 顶部面板切换栏结构保持固定，只切换下方内容区。
3. 不要在布局路径里触发持久化写入。
4. 如果面板切换时出现隐式动画抖动，先在 inspector 层关掉相关动画事务，而不是改交互语义。

#### 5. 与后续功能的衔接

##### 5.1 后续 Notes 面板接入

后续 `Notes` 会补齐：

1. 加载当前论文的笔记列表。
2. 新增笔记入口。
3. 笔记的编辑和删除。

本次设计要求：

- 先把 `PaperInspectorNotesPanel` 的入参形态、滚动容器和工具区骨架立好。
- 本次不做真实数据绑定。

##### 5.2 后续 Chat 面板接入

后续 `Chat` 面板的技术方向：

1. 不直接嵌网页 HTML UI。
2. 从 arXiv HTML 版本提取论文正文作为 LLM 上下文。
3. 面板本身是对话 UI，不是网页浏览器。

本次设计要求：

- 在 `PaperInspectorChatPanel` 里预留消息区、输入区和上下文状态提示的布局骨架。
- 本次不接网络和 LLM。

### 国际化（i18n）

#### 新增 key

预计新增带命名空间的 key：

- `content.inspector.toggle`
- `content.inspector.panel.notes`
- `content.inspector.panel.chat`
- `content.inspector.empty.title`
- `content.inspector.empty.description`
- `content.inspector.notes.placeholder`
- `content.inspector.chat.placeholder`

即便顶部 segmented picker 只展示图标，也要保留对应的本地化 key，给 `help`、`accessibilityLabel` 和空状态文案用。

#### 占位符

- 本需求没有动态占位符。

#### zh-Hans / en 映射

- `content.inspector.toggle`
  - zh-Hans：打开或关闭检查器
  - en：Toggle Inspector
- `content.inspector.panel.notes`
  - zh-Hans：笔记
  - en：Notes
- `content.inspector.panel.chat`
  - zh-Hans：对话
  - en：Chat
- `content.inspector.empty.title`
  - zh-Hans：未选择论文
  - en：No Paper Selected
- `content.inspector.empty.description`
  - zh-Hans：选择一篇论文以查看右侧面板内容。
  - en：Select a paper to view inspector content.
- `content.inspector.notes.placeholder`
  - zh-Hans：笔记面板将在后续任务中接入。
  - en：Notes panel will be connected in a follow-up task.
- `content.inspector.chat.placeholder`
  - zh-Hans：对话面板将在后续任务中接入。
  - en：Chat panel will be connected in a follow-up task.

#### 回退策略与影响范围

1. 所有用户可见文案统一放进 `ArxivDailyReader/Resources/Localizable.xcstrings`。
2. 某语言缺词条时，对应控件回退到 String Catalog 的默认语言。
3. 改动只影响 macOS 主窗口的第四栏 UI，不影响现有 iOS 页面。

### 测试用例

#### 构建验证

1. macOS Debug 构建通过：
   - `xcodebuild -scheme ArxivDailyReader -destination "platform=macOS,arch=arm64" -configuration Debug build`

#### 功能验证（手工）

1. 详情工具栏新增按钮可以正常打开和关闭 inspector。
2. inspector 展开在详情栏右侧，主窗口左侧三栏的语义不变。
3. inspector 顶部显示纯图标 segmented picker。
4. 在 `Notes` 和 `Chat` 之间切换时，顶部切换栏稳定不抖动，内容区正确切换。
5. 未选中论文时，inspector 显示统一空状态。
6. inspector 展开后，底部 `TagEditorBar` 依然只覆盖详情区宽度。

#### 回归验证

1. `PaperDetailView` 原有的收藏、翻译、摘要、分享等按钮行为不变。
2. `NavigationSplitView` 的三栏宽度约束依然生效。
3. 渲染路径中没有新增持久化写入。
4. 没有新增硬编码的用户可见文案。

## 开发计划

关联设计：[设计文档](#设计文档)。

### Stage 1: 基础 Inspector 容器

#### Task #1: 建立顶层 inspector 状态并挂载

**Status:** Designed

**Files:** Modify `ArxivDailyReader/ContentView.swift`

- 功能说明：在 `ContentView` 引入第四栏状态，并将 inspector 挂载到 detail 路径。
- 实现要点：
  - 新增 `isInspectorPresented` 和 `selectedInspectorPanel`。
  - 保留原有三栏 `NavigationSplitView` 结构。
  - 显式配置 inspector 列宽。
- 预期验证结果：构建通过，控制状态可以正常展开和收起右侧第四栏。

#### Task #2: 新增 inspector 容器和面板切换栏

**Status:** Designed

**Files:** Create `ArxivDailyReader/Views/PaperInspectorView.swift`

- 功能说明：实现 `PaperInspectorView` 及其顶部的纯图标 segmented picker。
- 实现要点：
  - 定义 `PaperInspectorPanel` 枚举。
  - 用 `Picker + .segmented` 在 `notes` 和 `chat` 之间切换。
  - 保持外层骨架固定，只切换下方内容区。
- 预期验证结果：切换面板时结构稳定、选中状态正确。

#### Task #3: 在详情工具栏接入 inspector 切换按钮

**Status:** Designed

**Files:** Modify `ArxivDailyReader/Views/PaperDetailView.swift`

- 功能说明：在 `PaperDetailView` 的 macOS 工具栏中加入第四栏显隐按钮。
- 实现要点：
  - 保持现有工具栏分组和视觉布局，不额外挤压按钮。
  - 给新按钮加上本地化的 `help`、`accessibilityLabel` 和 `accessibilityIdentifier`。
  - 通过回调或绑定连接到 `ContentView` 的状态。
- 预期验证结果：原有详情工具栏无回归，新按钮可稳定切换第四栏。

#### Task #4: 验证底部 TagEditorBar 的布局边界

**Status:** Designed

**Files:** Verify `ArxivDailyReader/Views/PaperDetailView.swift`

- 功能说明：确认接入 inspector 后，底部 `TagEditorBar` 依然只跟随详情栏宽度。
- 实现要点：
  - 不要把 inspector 放进 `PaperDetailView.safeAreaInset(edge: .bottom)` 里。
  - 检查展开和收起 inspector 时，详情区和标签栏宽度同步变化。
- 预期验证结果：`TagEditorBar` 不会延伸到 inspector 下方，空状态和有内容时都稳定。

#### Task #5: 补齐最小本地化资源并做构建验证

**Status:** Designed

**Files:** Modify `ArxivDailyReader/Resources/Localizable.xcstrings`

- 功能说明：补齐 UI 骨架所需的最小 i18n 文案，跑通 macOS 构建。
- 实现要点：
  - 在 String Catalog 中添加 inspector 相关 key。
  - 执行 macOS arm64 Debug 构建。
- 预期验证结果：构建通过，没有新增硬编码的用户可见文案。

### Stage 2: 面板骨架与后续扩展点

#### Task #6: 搭建 Notes 面板占位骨架

**Status:** Designed

**Files:** Create `ArxivDailyReader/Views/PaperInspectorNotesPanel.swift`

- 功能说明：为后续论文笔记功能搭好稳定的子视图外壳。
- 实现要点：
  - 新增 `PaperInspectorNotesPanel`。
  - 提供基础列表、输入区或占位布局，不接真实数据。
  - 预留当前论文上下文的入参。
- 预期验证结果：切换到 Notes 显示稳定的占位 UI，不依赖数据管线。

#### Task #7: 搭建 Chat 面板占位骨架

**Status:** Designed

**Files:** Create `ArxivDailyReader/Views/PaperInspectorChatPanel.swift`

- 功能说明：为后续基于 arXiv HTML 正文的 LLM 对话搭好稳定外壳。
- 实现要点：
  - 新增 `PaperInspectorChatPanel`。
  - 预留消息区、输入区和上下文状态提示区。
  - 本阶段不引入内嵌网页 UI、网络请求或 LLM 调用。
- 预期验证结果：切换到 Chat 显示稳定的占位 UI，结构便于后续扩展。

#### Task #8: 回归验证与更新计划状态

**Status:** Designed

**Files:** Verify `ArxivDailyReader/ContentView.swift`; Modify 当前需求文档的开发计划章节。

- 功能说明：完成第四栏 UI 骨架的整体验收，并更新计划状态。
- 实现要点：
  - 对 macOS 主窗口做一遍手工回归检查。
  - 按 `Designed -> Coding -> Testing -> Finished` 更新各任务状态。
  - 过程中发现的超范围需求记到后续计划里，不在本轮顺手扩写。
- 预期验证结果：第四栏 UI 基础骨架交付完成，具体的 Notes / Chat 业务留在后续任务推进。
