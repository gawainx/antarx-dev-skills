# antarx-dev-skills

面向 **Antigravity（主力）**、**Cursor** 与 **Codex** 的个人工程 Harness 仓库（Antigravity 插件名：`antarx-dev-harness`）。

本仓库**不维护任何中间构建目录 `dist/`**：仓库源码本身即原生 Antigravity Plugin 与三端共享的 `skills/` 单一事实源，修改仓库文件即刻生效。

## 目录结构

| 层级 | 目录 | 定位 | 包含内容 |
| --- | --- | --- | --- |
| **Plugin 清单** | `plugin.json` | Antigravity 原生插件声明 | 插件名 `antarx-dev-harness` |
| **Rules** | `rules/*.md` | 原生 `trigger: always_on / glob / model_decision` 工程约束 | [docs-and-security.md](rules/docs-and-security.md)、[git-discipline.md](rules/git-discipline.md)、[interaction.md](rules/interaction.md)、[debugging-basics.md](rules/debugging-basics.md)、[ui-layout.md](rules/ui-layout.md)、[shadcn-ui.md](rules/shadcn-ui.md)、[swiftui-settings.md](rules/swiftui-settings.md) |
| **Skills** | `skills/<name>/` | 统一承载核心技能与显式斜杠工作流（附 `references/` 与 `agents/openai.yaml`） | [clarify](skills/clarify/SKILL.md)、[design-plan](skills/design-plan/SKILL.md)、[flavor-review](skills/flavor-review/SKILL.md)、[worktree](skills/worktree/SKILL.md)、[merge-worktree](skills/merge-worktree/SKILL.md)、[dida-task-creator](skills/dida-task-creator/SKILL.md)、[local-llm-deployment-planning](skills/local-llm-deployment-planning/SKILL.md)、[systematic-debugging](skills/systematic-debugging/SKILL.md) |

## 快速安装（`ax-harness`）

如果你自己在本地开发演进本仓库，直接从仓库目录运行 `./bin/ax-harness install` 即可让三端直连当前代码仓；如果是外部机器一键部署，使用：

```bash
# 默认一键安装三端（Antigravity + Cursor + Codex）
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash

# 仅安装 Antigravity
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- agy

# 仅安装 ax-harness CLI 本身，暂不写任何配置
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- --cli-only
```

常用命令：

```bash
ax-harness install --dry-run                 # 预览三端安装/同步动作
ax-harness install                           # 默认安装/同步三端（别名: sync）
ax-harness agy                               # 仅挂接 Antigravity 单入口 Plugin 软链
ax-harness agy --project ~/code/my-app       # 仅安装项目级 AGY 规则到 .agents/rules/
ax-harness cursor                            # 仅同步 Cursor（skills 直连 + rules 渲染为 .mdc）
ax-harness cursor --project ~/code/my-app    # 同步到指定项目的 .cursor/
ax-harness codex                             # 仅同步 Codex（skills 直连 + always_on 规则写入 AGENTS.md）
ax-harness codex --no-agents                 # 只直连 Codex skills，不动已有 AGENTS.md
ax-harness update                            # 拉取仓库最新更新
ax-harness status                            # 检查仓库结构、三端状态与 AGY 强制扫描目录告警
ax-harness uninstall agy                     # 安全卸载（仅移除本仓库管理的软链与托管文件）
```

## 三端直连与目录隔离

三端严格写入各自私有目录（`~/.gemini/config/`、`~/.cursor/`、`~/.codex/`），绝不写入跨工具公共目录 `~/.agents/skills/`：

### 1. Antigravity（主力）

- **唯一一条 Plugin 软链**：`~/.gemini/config/plugins/antarx-dev-harness` 直接指向本仓库根目录。仓库内任意增、删、改、重命名 `rules/*.md` 与 `skills/` 均零构建、零死链、实时生效，且不触碰 `~/.gemini/config/rules/` 与 `~/.gemini/config/skills/` 中的其他私有配置。
- **项目级与 `.agent/` 强制扫描告警**：传入 `--project <目录>` 时仅将 `rules/*.md` 软链至 `<目录>/.agents/rules/`，不写入 `.agents/skills/`（避免与 Cursor 共享 `.agents/skills/` 产生冲突）。由于 Antigravity 写死强制扫描 `~/.agents/skills/` 及工作区祖先目录下的 `.agent/`、`.agents/`、`_agent/`、`_agents/`（且工作区优先级高于全局），`ax-harness status` 会自动做只读扫描并给出告警。

### 2. Cursor（按需使用）

- **Skills 直连**：`<repo>/skills/<name>` 直接软链至 `~/.cursor/skills/<name>`（或 `<项目>/.cursor/skills/<name>`）；仅需手动 `/` 触发的工作流技能带有 `disable-model-invocation: true`，防止模型自动误触。
- **Rules 按需渲染**：由于 Cursor 要求 `.mdc` 后缀与 `alwaysApply` frontmatter，`ax-harness cursor` 直接从 `<repo>/rules/*.md` 渲染写入 `~/.cursor/rules/*.mdc`（带托管标记，自动同步更新并清理过时规则，无中间 `dist/` 目录）。
- **与 Codex 同机共用提示**：若同机安装了 `codex`，在 Cursor IDE 中关闭 `Settings > Rules, Skills, Subagents > Include Third-Party Plugins, Skills, and Other Configs` 即可阻断 Cursor 兼容扫描 `~/.codex/skills/`。

### 3. Codex（特殊场合兜底）

- **Skills 直连**：`<repo>/skills/<name>` 直接软链至 `~/.codex/skills/<name>`（各技能目录内置 `agents/openai.yaml`）。
- **AGENTS.md**：`ax-harness codex` 直接将 `<repo>/rules/*.md` 中 `trigger: always_on` 的规则拼接写入 `~/.codex/AGENTS.md`（带托管标记保护已有非托管文件）。详见 [.codex/INSTALL.md](.codex/INSTALL.md)。

## 自检与自定义路径

```bash
ax-harness status
```

目标路径默认规则与自定义覆盖方式见 [.env.example](.env.example)。

## 项目文档的保存位置

需求澄清、设计文档和开发计划默认合在同一份文档里按阶段补全。如果当前环境有 DEVONthink MCP，使用 [awesome-devonthink](https://github.com/gawainx/awesome-devonthink) 提供的 `dt-writing-project-documents` 技能保存；否则存到项目根目录的 `docs/` 下。

## 变更记录与维护

- 版本变更见 [CHANGELOG.md](CHANGELOG.md)。
- 仓库开发与提交流程见 [AGENTS.md](AGENTS.md)。
