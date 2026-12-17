# Codex 安装说明

从 `v2.0.0` 起，仓库采用「Rules / Commands / Skills」三层单一事实源。由于 Codex 没有原生 rules 机制，先运行适配构建脚本生成 Codex 专用产物：

```bash
./scripts/build-adapters.sh
```

构建完成后会在 `dist/codex/` 下生成两类内容：

1. **一键安装（推荐）**：直接通过 `ax-harness` 将 `dist/codex/AGENTS.md` 与 `dist/codex/skills/` 软链至 `~/.codex/`：
   ```bash
   ./bin/ax-harness codex --dry-run
   ./bin/ax-harness codex
   # 如需保留已有 AGENTS.md，仅安装 skills：
   ./bin/ax-harness codex --no-agents
   ```
2. **构建产物说明**：
   - `dist/codex/AGENTS.md`：由 `rules/global/*.md` 自动拼接而成。
   - `dist/codex/skills/`：包含原生 3 个技能、5 个显式命令（`$clarify`、`$design-plan`、`$flavor-review`、`$worktree`、`$merge-worktree`）以及 4 个按需条件规则（`$rule-ui-layout`、`$rule-shadcn-ui`、`$rule-swiftui-settings`、`$rule-debugging-basics`）。

如果只需要安装仓库的 3 个核心技能，也可以直接通过官方 CLI 安装：

```bash
npx skills add gawainx/antarx-dev-skills -g -a codex
npx skills list -g -a codex
```
