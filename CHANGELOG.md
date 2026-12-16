# Changelog

## v2.0.0

### 重大架构变更（Breaking Changes）

- **重构为 Rules / Commands / Skills 三层单一事实源**：告别把所有约束、工作流和能力包混塞在 `skills/` 的平铺结构。
  - **Rules（`rules/global/` + `rules/scoped/`）**：将原 `AGENTS.root.md` 拆分为 `docs-and-security.md`、`git-discipline.md`、`interaction.md` 三个原子全局规则；将原 `DESIGN.md`、`ui-layout-discipline`、`swiftui-macos-settings-window-pattern` 与排障核心铁律降级为按文件/场景触发的条件规则。
  - **Commands（`commands/`）**：将 `requirement-clarification`、`design-plan-doc-writer`、`writing-flavor-review`、`using-git-worktrees`、`merge-worktree-to-source-branch` 转为由人显式触发的斜杠命令（`clarify`、`design-plan`、`flavor-review`、`worktree`、`merge-worktree`）；将设计文档模板抽离到 `templates/design-plan/`。
  - **Skills（`skills/`）**：精简保留 3 个真正具备外部 CLI 协议、脚本或重型领域参考的能力包（`dida-task-creator`、`local-llm-deployment-planning`、`systematic-debugging`），扁平化至 `skills/<name>/`。
- **清理冗余与历史残留**：移除与现代 Agent 内置能力重复的 `dispatching-parallel-agents`，清理 `systematic-debugging` 下遗留的 `CREATION-LOG.md` 与 `test-*.md`。

### 新增功能

- **自包含一键安装（`install.sh` + `bin/ax-harness`）**：支持 `curl -fsSL .../install.sh | bash` 自动克隆仓库到 `~/.local/share/antarx-dev-skills`、安装 `~/.local/bin/ax-harness` 并完成三端配置；提供 `ax-harness install`、`ax-harness agy` / `cursor` / `codex` / `claude`、`ax-harness update`、`ax-harness status`、`ax-harness uninstall`（支持 `--dry-run`、`--force`、`--project`、`--no-agents`、`--with-scoped-rules`）。
- **多端自动适配构建（`scripts/build-adapters.sh`）**：从单一事实源一键生成：
  - `dist/antigravity/`：Antigravity 规则、命令、技能及开箱即用的 Plugin 包（`dist/antigravity/plugin/`）。
  - `dist/cursor/`：Cursor `.mdc` 规则（可直接用 `npx rulesx add` 安装）与 `.cursor/commands/` 命令。
  - `dist/codex/`：自动拼接的 `AGENTS.md` 与覆盖全部命令/条件规则/技能的 Codex 兼容技能层（`dist/codex/skills/`）。
- **同步与自检脚本升级**：`scripts/sync_to_local.sh` 与 `scripts/doctor.sh` 新增 `--sync-antigravity-rules` / `--check-antigravity-rules`，并改用自动生成的 `dist/codex/AGENTS.md`。

### 文档质量

- 全量技能、规则、命令与说明文档重译为清晰、自然的简体中文，消除僵硬翻译腔与冗余官话。
