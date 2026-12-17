# 仓库开发指南

## 三层单一事实源结构

本仓库采用「Rules / Commands / Skills」三层架构维护单一事实源，所有内容用清晰、自然、面向行动的简体中文编写（保留必要的英文技术专有名词）：

- **Rules（`rules/global/*.md`、`rules/scoped/*.md`）**：被动生效的工程纪律与约束。使用统一 YAML frontmatter（`description`、`alwaysApply`，条件规则补 `globs`）。文件名全小写加连字符。
- **Commands（`commands/*.md`）**：由人显式触发的标准化工作流（斜杠命令）。使用 `name` 与 `description` frontmatter，绝不靠模型猜测自动触发。
- **Skills（`skills/<skill-name>/SKILL.md`）**：真正带外部 CLI 协议、脚本或重型领域参考的按需能力包，配套 `agents/openai.yaml` 和辅助文件放在同一目录下。
- **Templates（`templates/`）**：命令或技能按需引用的参考模板。
- **Shell 脚本（`scripts/*.sh`）**：统一使用 Bash，开头加 `set -euo pipefail`。

不要直接修改目标端已安装的副本；所有改动都在本仓库源码里完成。

## 三端产物构建与安装

- 运行 `./scripts/build-adapters.sh` 从源码生成 `dist/` 下的三端适配产物（`dist/` 已加入 `.gitignore`，不提交进仓库）：
  - `dist/antigravity/`：带原生 `trigger: always_on / glob / model_decision` frontmatter 的规则、统一 `skills/`（含原生技能与由 `commands/` 转换的斜杠命令技能），以及可直接挂载的 Plugin 包（`dist/antigravity/plugin/`）。
  - `dist/cursor/`：带 Cursor frontmatter 的 `.mdc` 规则（`dist/cursor/rules/*.mdc`）、`.cursor/commands/` 命令与 3 个原生核心技能（`dist/cursor/skills/`）。
  - `dist/codex/`：由 `rules/global/*.md` 自动拼接的 `AGENTS.md`，以及将 `commands/`、`skills/`、`rules/scoped/` 统一封装的兼容技能目录（`dist/codex/skills/`）。
- Cursor 规则手动安装使用 `npx rulesx add ./dist/cursor/rules --rule '*.mdc'`，务必带上 `--rule '*.mdc'`；本文件（`AGENTS.md`）绝不能作为安装源。
- 三端软链安装、更新、卸载与状态自检统一通过 `bin/ax-harness` 完成，各端严格写入各自私有目录（`~/.gemini/config/`、`~/.cursor/`、`~/.codex/`），绝不写入跨工具公共目录 `~/.agents/skills/`。
- 任何安装、同步或覆盖本机全局配置的操作，都必须先拿到用户对本次操作的明确授权，先核对范围和影响。改动源码、检查报错或历史安装记录，都不算授权。

## 完成标准

核对所有改动、格式、脚本构建结果与引用链接，然后提交并成功推送到远端，才算完成。
