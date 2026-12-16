# antarx-dev-skills

面向需求澄清、设计规划、日常开发和问题排查的 Agent Skills 集合，适用于 Codex、Claude Code、Grok Build 等工具。使用 [skills CLI](https://github.com/vercel-labs/skills) 安装和管理。主说明见 [README.md](README.md)。

## 安装

```bash
npx skills add gawainx/antarx-dev-skills
```

按提示选择要装的技能和目标 Agent。默认装在当前项目里，加上 `-g` 可以装到全局。比如给 Codex 全局安装：

```bash
npx skills add gawainx/antarx-dev-skills -g -a codex
```

## 技能列表

| 技能 | 用途 |
| --- | --- |
| [requirement-clarification](skills/planning/requirement-clarification/SKILL.md) | 澄清目标、范围和验收标准 |
| [design-plan-doc-writer](skills/planning/design-plan-doc-writer/SKILL.md) | 基于已确认的需求编写设计文档和开发计划 |
| [using-git-worktrees](skills/git/using-git-worktrees/SKILL.md) | 创建并准备好隔离的 Git worktree |
| [merge-worktree-to-source-branch](skills/git/merge-worktree-to-source-branch/SKILL.md) | 将 worktree 的改动通过 fast-forward 合并回源分支 |
| [dispatching-parallel-agents](skills/collaboration/dispatching-parallel-agents/SKILL.md) | 把彼此独立的任务分派给多个并行 Agent |
| [systematic-debugging](skills/quality/systematic-debugging/SKILL.md) | 基于证据定位根因并验证修复 |
| [local-llm-deployment-planning](skills/inference/local-llm-deployment-planning/SKILL.md) | 对比本地 LLM 部署方案、模型质量、性能以及内存/SSD 卸载策略 |
| [ui-layout-discipline](skills/ui/ui-layout-discipline/SKILL.md) | 检查并修复 UI 布局问题 |
| [swiftui-macos-settings-window-pattern](skills/ui/swiftui-macos-settings-window-pattern/SKILL.md) | 用 SwiftUI 构建 macOS 应用的设置窗口 |
| [dida-task-creator](skills/integration/dida-task-creator/SKILL.md) | 通过本地 `dida` CLI 创建滴答清单任务 |
| [writing-flavor-review](skills/writing/writing-flavor-review/SKILL.md) | 审查文章里生硬、像 AI 写的表达，并给出精准修改建议 |

## 更新与卸载技能

```bash
# 查看本仓库提供的技能列表
npx skills add gawainx/antarx-dev-skills --list

# 查看全局已安装的技能
npx skills list -g

# 更新或卸载指定的全局技能
npx skills update requirement-clarification -g
npx skills remove requirement-clarification -g
```

安装路径和记录都由 CLI 统一管理。修改本仓库里的技能源码后，用 CLI 更新已安装的技能即可。

## 项目文档的保存位置

需求澄清、设计文档和开发计划通常放在同一份文档里，按阶段逐步补全。如果当前环境有 DEVONthink MCP，使用 [awesome-devonthink](https://github.com/gawainx/awesome-devonthink/tree/master/using-dt-skills) 提供的 `dt-writing-project-documents` 技能保存（该技能需单独安装）；如果没装或没启用 DEVONthink MCP，就直接存到项目根目录的 `docs/` 下。

## 全局 Codex 与 Claude 文件

本仓库还提供了 [DESIGN.md](DESIGN.md) 和 [AGENTS.root.md](AGENTS.root.md)，可以按需单独安装。其中 `AGENTS.root.md` 同时作为 Codex 的 `AGENTS.md` 和 Claude Code 的 `CLAUDE.md` 的源文件。在仓库根目录执行以下命令：

```bash
# 预览或仅为 Codex 安装 DESIGN.md
./scripts/sync_to_local.sh --dry-run
./scripts/sync_to_local.sh

# 安装 DESIGN.md 和 Codex 的 AGENTS.md
./scripts/sync_to_local.sh --sync-agents

# 安装 DESIGN.md 和 Claude 的 CLAUDE.md
./scripts/sync_to_local.sh --sync-claude

# 检查 DESIGN.md；加上 --check-agents 或 --check-claude 可一并检查对应链接
./scripts/doctor.sh
```

这两个脚本只管理全局文件，目标路径配置见 [.env.example](.env.example)。如果现有的 `DESIGN.md` 不是来自本项目，脚本会直接停下来。要覆盖已有的 `AGENTS.md` 需要加 `--sync-agents --force-agents`；要覆盖已有的 `CLAUDE.md` 需要加 `--sync-claude --force-claude`。

## 维护说明

技能源码位于 `skills/<category>/<skill-name>/`，开发规范见 [AGENTS.md](AGENTS.md)。直接在本仓库修改、提交并推送源码即可，用户侧通过 CLI 安装和更新。
