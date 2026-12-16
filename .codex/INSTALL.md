# Codex 安装说明

使用官方 CLI 安装和管理技能：

```bash
npx skills add gawainx/antarx-dev-skills -g -a codex
npx skills list -g -a codex
npx skills update requirement-clarification -g
npx skills remove requirement-clarification -g -a codex
```

安装时按需勾选需要的技能；去掉 `-g` 就是装到当前项目里。已安装的技能由 CLI 统一管理，不会软链接到本仓库源码。

`DESIGN.md` 和 `AGENTS.md` 是单独的全局配置文件，需要时按 [README.md](../README.md#全局-codex-与-claude-文件) 的步骤手动安装。`scripts/sync_to_local.sh` 和 `scripts/doctor.sh` 不会安装、更新、卸载或检查技能。
