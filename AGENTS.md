# 仓库开发指南

## 原生插件与统一源码结构（无 `dist/` 构建层）

本仓库本身即是一个原生 Antigravity Plugin（插件名 `antarx-dev-harness`，声明见根目录 `plugin.json`），所有内容用清晰、自然、面向行动的简体中文编写（保留必要的英文技术专有名词），不维护任何中间构建目录 `dist/`：

- **Plugin 清单（`plugin.json`）**：声明插件名称 `antarx-dev-harness` 与仓库信息，供 Antigravity 单入口直连挂载。
- **Rules（`rules/*.md`）**：平铺存放所有被动生效的工程纪律与约束，直接使用 Antigravity 原生 YAML frontmatter（`trigger: always_on` / `trigger: glob` / `trigger: model_decision`、`description`，按需附带逗号分隔 `globs`）。文件名全小写加连字符。
- **Skills（`skills/<skill-name>/SKILL.md`）**：统一承载核心能力包与显式斜杠工作流（仅手动触发的工作流加 `disable-model-invocation: true`），参考模板放于对应技能的 `references/` 子目录，配套 `agents/openai.yaml` 放于同一技能目录下供 Codex 使用。
- **安装器（`bin/ax-harness`、`install.sh`）**：统一使用 Bash，开头加 `set -euo pipefail`。

不要直接修改目标端渲染出的副本；所有改动都在本仓库源码里完成。

## 三端直连与安装规范

- **Antigravity（主力）**：通过唯一一条软链 `~/.gemini/config/plugins/antarx-dev-harness -> <repo>` 直连本仓库根目录，增删改名即时生效、零死链。
- **Cursor（按需）**：`skills/` 直接软链到 `<repo>/skills/<name>`；`rules/*.md` 由 `ax-harness cursor` 直接按需渲染写入 `~/.cursor/rules/*.mdc`（或 `--project` 下的 `.cursor/rules/*.mdc`），无中间 `dist/` 目录。
- **Codex / Claude（兜底）**：`skills/` 直接软链到 `<repo>/skills/<name>`；`rules/*.md` 中 `trigger: always_on` 的规则由 `ax-harness codex` / `claude` 直接拼接写入 `~/.codex/AGENTS.md` / `~/.claude/CLAUDE.md`。
- 三端严格写入各自私有目录（`~/.gemini/config/`、`~/.cursor/`、`~/.codex/`），绝不写入跨工具公共目录 `~/.agents/skills/`。
- 任何安装、同步或覆盖本机全局配置的操作，都必须先拿到用户对本次操作的明确授权，先核对范围和影响。改动源码、检查报错或历史安装记录，都不算授权。

## 完成标准

核对所有改动、格式、`ax-harness` 只读检查结果与引用链接，然后提交并成功推送到远端，才算完成。
