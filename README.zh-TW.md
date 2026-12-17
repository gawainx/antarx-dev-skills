# antarx-dev-skills

面向 **Antigravity（主力）**、**Cursor** 与 **Codex** 的个人工程 Harness 仓库（Antigravity 插件名：`antarx-dev-harness`）。主说明见 [README.md](README.md)。

本仓库不维护任何中间构建目录 `dist/`，源码目录本身即原生 Antigravity Plugin（`plugin.json`、`rules/*.md`、`skills/`），三端直接链接仓库源码，修改即时生效。

## 快速开始

```bash
# 本地开发仓直接接入三端
./bin/ax-harness install

# 外部机器一键安装三端
curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash

# 日常管理
ax-harness status
ax-harness update
ax-harness cursor --project ~/code/my-app
```

详细用法与变更说明请参考 [README.md](README.md) 与 [CHANGELOG.md](CHANGELOG.md)。
