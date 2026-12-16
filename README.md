# antarx-dev-skills

面向 **Antigravity（主力）**、**Cursor** 与 **Codex** 的个人工程 Harness 仓库。

从 `v2.0.0` 起，不再把所有指令一股脑塞进 `skills/`，而是按真实职责拆成 **Rules / Commands / Skills** 三层单一事实源，再通过 `scripts/build-adapters.sh` 自动适配三端。

## 架构总览

| 层级 | 目录 | 定位 | 包含内容 |
| --- | --- | --- | --- |
| **全局 Rules** | `rules/global/` | 常驻生效的底线纪律 | [docs-and-security.md](rules/global/docs-and-security.md)、[git-discipline.md](rules/global/git-discipline.md)、[interaction.md](rules/global/interaction.md) |
| **条件 Rules** | `rules/scoped/` | 按技术栈或场景按需生效 | [ui-layout.md](rules/scoped/ui-layout.md)、[shadcn-ui.md](rules/scoped/shadcn-ui.md)、[swiftui-settings.md](rules/scoped/swiftui-settings.md)、[debugging-basics.md](rules/scoped/debugging-basics.md) |
| **Commands** | `commands/` | 由人显式触发的标准化工作流 | [clarify.md](commands/clarify.md)、[design-plan.md](commands/design-plan.md)、[flavor-review.md](commands/flavor-review.md)、[worktree.md](commands/worktree.md)、[merge-worktree.md](commands/merge-worktree.md) |
| **Skills** | `skills/` | 带 CLI 协议、脚本或深度工具箱的能力包 | [dida-task-creator](skills/dida-task-creator/SKILL.md)、[local-llm-deployment-planning](skills/local-llm-deployment-planning/SKILL.md)、[systematic-debugging](skills/systematic-debugging/SKILL.md) |
| **Templates** | `templates/` | 供命令按需读取的参考模板 | [framework.md](templates/design-plan/framework.md)、[r001-inspector-panel.md](templates/design-plan/r001-inspector-panel.md) |

## 一键安装（`ax-harness`）

不需要手动 `git clone` 或手动软链，直接一行命令自动拉取仓库、安装 `~/.local/bin/ax-harness` 并完成配置（默认绝不覆盖本机已有的非本仓库文件）：

```bash
# 默认一键安装三端（Antigravity + Cursor + Codex）
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash

# 仅安装 Antigravity
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- agy

# 仅安装 ax-harness CLI 本身，暂不写任何配置
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- --cli-only
```

安装完成后即可在任意目录使用 `ax-harness`：

```bash
ax-harness install --dry-run                # 预览三端安装动作
ax-harness install                          # 默认安装三端（Antigravity + Cursor + Codex）
ax-harness agy                              # 只装 Antigravity（rules + commands + 3 个核心 skills）
ax-harness cursor                           # 只装 Cursor（~/.cursor/rules + ~/.cursor/commands）
ax-harness cursor --project ~/code/my-app   # 装到指定项目的 .cursor/
ax-harness codex                            # 只装 Codex（AGENTS.md + 全部兼容 skills）
ax-harness codex --no-agents                # 只装 Codex skills，不动已有 AGENTS.md
ax-harness update                           # 拉取最新更新并重建三端产物
ax-harness status                           # 检查三端安装状态
ax-harness uninstall agy                    # 安全卸载（仅移除指向本仓库的软链）
```

## 三端使用方式（手动明细）

先在仓库根目录生成三端适配产物（输出到被 `.gitignore` 忽略的 `dist/`）：

```bash
./scripts/build-adapters.sh
```

### 1. Antigravity（主力）

- **全局 Rules**：将 `rules/global/*.md` 软链到 `~/.gemini/config/rules/`（不挤占 skills/MCP 配额）：
  ```bash
  ./scripts/sync_to_local.sh --dry-run --sync-antigravity-rules
  ./scripts/sync_to_local.sh --sync-antigravity-rules
  ```
- **条件 Rules**：按项目技术栈把 `rules/scoped/` 下对应的 `.md` 放进目标仓库的 `.agents/rules/`。
- **Commands**：按需挂载 `commands/*.md` 作为自定义命令，显式触发、避免误触。
- **Skills / Plugin**：可直接安装 `skills/` 下的 3 个精简技能，或直接挂载 `dist/antigravity/plugin/`（内置 `plugin.json`、合并后的全局规则与 3 个技能）。

### 2. Cursor（按需使用）

- **Rules**：使用 `rulesx` 把生成的 `.mdc` 装进目标项目的 `.cursor/rules/`：
  ```bash
  npx rulesx add ./dist/cursor/rules --rule '*.mdc'
  ```
- **Commands**：将 `dist/cursor/commands/*.md` 复制到目标项目的 `.cursor/commands/` 即可作为斜杠命令使用。
- **Skills**：按需使用 `npx skills add gawainx/antarx-dev-skills` 安装。

### 3. Codex（特殊场合兜底）

Codex 没有原生 rules 机制，构建脚本会自动把三层内容“拍扁”成 Codex 原生支持的 `AGENTS.md` + `skills/` 兼容层：

- **全局 Rules → `~/.codex/AGENTS.md`**：
  ```bash
  ./scripts/sync_to_local.sh --sync-agents
  # 覆盖已有文件时加 --force-agents；Claude Code 用 --sync-claude
  ```
- **Commands + Scoped Rules + Skills → `dist/codex/skills/`**：所有命令（如 `$clarify`、`$design-plan`、`$merge-worktree`）和条件规则（如 `$rule-ui-layout`、`$rule-swiftui-settings`）都会自动包装成带 `agents/openai.yaml` 的 Codex 兼容技能。详见 [.codex/INSTALL.md](.codex/INSTALL.md)。

## 同步与自检

```bash
# 检查源码目录结构；按需附带 --check-antigravity-rules / --check-agents / --check-claude
./scripts/doctor.sh
```

目标路径默认规则与自定义覆盖方式见 [.env.example](.env.example)。

## 项目文档的保存位置

需求澄清、设计文档和开发计划默认合在同一份文档里按阶段补全。如果当前环境有 DEVONthink MCP，使用 [awesome-devonthink](https://github.com/gawainx/awesome-devonthink/tree/master/using-dt-skills) 提供的 `dt-writing-project-documents` 技能保存；否则存到项目根目录的 `docs/` 下。

## 变更记录与维护

- 版本变更见 [CHANGELOG.md](CHANGELOG.md)。
- 仓库开发与提交流程见 [AGENTS.md](AGENTS.md)。
