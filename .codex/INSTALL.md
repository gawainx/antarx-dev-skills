# Codex 安装说明

本仓库不维护任何中间构建目录 `dist/`，Codex 直接通过 `ax-harness codex` 接入仓库源码：

```bash
./bin/ax-harness codex --dry-run
./bin/ax-harness codex
# 如需保留已有 AGENTS.md，仅直连 skills：
./bin/ax-harness codex --no-agents
```

接入明细：

1. **Skills 直连（`~/.codex/skills/<name>` → `<repo>/skills/<name>`）**：包含全部 8 个统一技能（含 `$clarify`、`$design-plan`、`$flavor-review`、`$worktree`、`$merge-worktree` 及 3 个核心能力包），每个目录内置 `agents/openai.yaml`，改源码即时生效并自动清理已删技能的孤儿软链。
2. **全局约束（`~/.codex/AGENTS.md`）**：直接由 `<repo>/rules/*.md` 中 `trigger: always_on` 的规则拼接生成（附带托管标记，绝不静默覆盖非本仓库管理的已有 `AGENTS.md`）。
