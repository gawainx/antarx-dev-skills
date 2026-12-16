# antarx-dev-skills

面向 **Antigravity（主力）**、**Cursor** 与 **Codex** 的个人工程 Harness 仓库。主说明见 [README.md](README.md)。

从 `v2.0.0` 起，不再把所有指令一股脑塞进 `skills/`，而是按真实职责拆成 **Rules / Commands / Skills** 三层单一事实源，再通过 `scripts/build-adapters.sh` 自动适配三端。

## 架构总览

| 层级 | 目录 | 定位 | 包含内容 |
| --- | --- | --- | --- |
| **全局 Rules** | `rules/global/` | 常驻生效的底线纪律 | [docs-and-security.md](rules/global/docs-and-security.md)、[git-discipline.md](rules/global/git-discipline.md)、[interaction.md](rules/global/interaction.md) |
| **条件 Rules** | `rules/scoped/` | 按技术栈或场景按需生效 | [ui-layout.md](rules/scoped/ui-layout.md)、[shadcn-ui.md](rules/scoped/shadcn-ui.md)、[swiftui-settings.md](rules/scoped/swiftui-settings.md)、[debugging-basics.md](rules/scoped/debugging-basics.md) |
| **Commands** | `commands/` | 由人显式触发的标准化工作流 | [clarify.md](commands/clarify.md)、[design-plan.md](commands/design-plan.md)、[flavor-review.md](commands/flavor-review.md)、[worktree.md](commands/worktree.md)、[merge-worktree.md](commands/merge-worktree.md) |
| **Skills** | `skills/` | 带 CLI 协议、脚本或深度工具箱的能力包 | [dida-task-creator](skills/dida-task-creator/SKILL.md)、[local-llm-deployment-planning](skills/local-llm-deployment-planning/SKILL.md)、[systematic-debugging](skills/systematic-debugging/SKILL.md) |
| **Templates** | `templates/` | 供命令按需读取的参考模板 | [framework.md](templates/design-plan/framework.md)、[r001-inspector-panel.md](templates/design-plan/r001-inspector-panel.md) |

## 快速开始

```bash
# 一键安装三端（自动 clone 到 ~/.local/share/antarx-dev-skills 并安装 ax-harness）
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash

# 或仅安装 Antigravity
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- agy

# 日常管理
ax-harness update
ax-harness status
ax-harness cursor --project ~/code/my-app
```

详细用法与变更说明请参考 [README.md](README.md) 与 [CHANGELOG.md](CHANGELOG.md)。
