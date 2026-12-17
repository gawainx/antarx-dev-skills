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
ax-harness install --dry-run                             # 预览三端安装动作
ax-harness install                                       # 默认安装三端（Antigravity + Cursor + Codex）
ax-harness agy                                           # 只装 Antigravity（原生 trigger 规则 + 统一 skills）
ax-harness agy --project ~/code/my-app --with-scoped-rules # 安装项目级 AGY 规则到 .agents/rules/
ax-harness cursor                                        # 只装 Cursor（~/.cursor/rules + commands + 原生 skills）
ax-harness cursor --project ~/code/my-app                # 装到指定项目的 .cursor/
ax-harness codex                                         # 只装 Codex（AGENTS.md + 全部兼容 skills）
ax-harness codex --no-agents                             # 只装 Codex skills，不动已有 AGENTS.md
ax-harness update                                        # 拉取最新更新并重建三端产物
ax-harness status                                        # 检查源码结构、三端安装状态与 AGY 强制扫描目录告警
ax-harness uninstall agy                                 # 安全卸载（仅移除指向本仓库的软链）
```

## 三端目录隔离与产物说明

先在仓库根目录生成三端适配产物（输出到被 `.gitignore` 忽略的 `dist/`）：

```bash
./scripts/build-adapters.sh
```

三端严格写入各自私有目录（`~/.gemini/config/`、`~/.cursor/`、`~/.codex/`），绝不写入跨工具公共目录 `~/.agents/skills/`：

### 1. Antigravity（主力）

- **全局 Rules**：`dist/antigravity/rules/*.md`（已转换为原生 `trigger: always_on`）软链至 `~/.gemini/config/rules/`；附带 `--with-scoped-rules` 时同步软链 `dist/antigravity/scoped-rules/*.md`（已转换为 `trigger: glob` / `model_decision`）。
- **统一 Skills（含斜杠命令）**：Antigravity 不扫描 `commands/` 目录，构建脚本会将 `commands/*.md` 统一封装为标准 `SKILL.md`，连同 3 个原生核心技能一并输出至 `dist/antigravity/skills/`，安装至 `~/.gemini/config/skills/`（同时支持 `/clarify`、`/design-plan` 等原生斜杠命令）。
- **Plugin 包**：`dist/antigravity/plugin/` 内置 `plugin.json`、合并后的 `rules/AGENTS.md` 与全部 `dist/antigravity/skills/`，可直接挂载。
- **项目级与 `.agent/` 强制扫描提示**：传入 `--project <目录>` 时仅将规则写入 `<目录>/.agents/rules/`，不写入 `.agents/skills/`（避免与 Cursor 共享 `.agents/skills/` 产生斜杠命令冲突）。由于 Antigravity 写死强制扫描 `~/.agents/skills/` 及工作区祖先目录下的 `.agent/`、`.agents/`、`_agent/`、`_agents/`（且工作区优先级高于全局），`ax-harness status` 会自动做只读扫描并给出覆盖/叠加告警。

### 2. Cursor（按需使用）

- **私有目录隔离**：`ax-harness cursor` 将 `dist/cursor/rules/*.mdc`、`dist/cursor/commands/*.md` 以及 3 个原生核心技能 `dist/cursor/skills/` 写入 `~/.cursor/`（传 `--project <目录>` 时写入 `<目录>/.cursor/`）。
- **Rules（手动方式）**：也可用 `rulesx` 将生成的 `.mdc` 装进目标项目的 `.cursor/rules/`：
  ```bash
  npx rulesx add ./dist/cursor/rules --rule '*.mdc'
  ```
- **与 Codex 同机共用提示**：若同机安装了 `codex`（写入 `~/.codex/skills/`），在 Cursor IDE 中关闭 `Settings > Rules, Skills, Subagents > Include Third-Party Plugins, Skills, and Other Configs` 即可阻断 Cursor 兼容扫描 `~/.codex/skills/`。

### 3. Codex（特殊场合兜底）

Codex 没有原生 rules 机制，构建脚本会自动将三层内容拍扁为 Codex 原生支持的 `AGENTS.md` + `skills/` 兼容层，并通过 `ax-harness codex` 写入 `~/.codex/`：

- **全局 Rules**：`dist/codex/AGENTS.md` → `~/.codex/AGENTS.md`。
- **完整兼容技能包**：`dist/codex/skills/` 包含原生 3 个技能、5 个显式命令封装（`$clarify`、`$design-plan`、`$merge-worktree` 等）与 4 个条件规则封装（`$rule-ui-layout`、`$rule-swiftui-settings` 等）。详见 [.codex/INSTALL.md](.codex/INSTALL.md)。

## 自检与自定义路径

```bash
ax-harness status
```

目标路径默认规则与自定义覆盖方式见 [.env.example](.env.example)。

## 项目文档的保存位置

需求澄清、设计文档和开发计划默认合在同一份文档里按阶段补全。如果当前环境有 DEVONthink MCP，使用 [awesome-devonthink](https://github.com/gawainx/awesome-devonthink/tree/master/using-dt-skills) 提供的 `dt-writing-project-documents` 技能保存；否则存到项目根目录的 `docs/` 下。

## 变更记录与维护

- 版本变更见 [CHANGELOG.md](CHANGELOG.md)。
- 仓库开发与提交流程见 [AGENTS.md](AGENTS.md)。
