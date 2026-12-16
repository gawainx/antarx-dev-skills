#!/usr/bin/env bash
set -euo pipefail

# One-line bootstrap installer for antarx-dev-skills (ax-harness).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- agy
#   curl -fsSL https://raw.githubusercontent.com/gawainx/antarx-dev-skills/master/install.sh | bash -s -- --cli-only

AX_HARNESS_REPO="${AX_HARNESS_REPO:-https://github.com/gawainx/antarx-dev-skills.git}"
AX_HARNESS_REF="${AX_HARNESS_REF:-}"
AX_HARNESS_HOME="${AX_HARNESS_HOME:-$HOME/.local/share/antarx-dev-skills}"
AX_HARNESS_BIN_DIR="${AX_HARNESS_BIN_DIR:-$HOME/.local/bin}"

log() { echo "[ax-harness-install] $*"; }
die() { echo "[ax-harness-install][ERROR] $*" >&2; exit 1; }

command -v git >/dev/null 2>&1 || die "未检测到 git，请先安装 git。"
command -v python3 >/dev/null 2>&1 || die "未检测到 python3，请先安装 python3。"

CLI_ONLY=0
FORWARD_ARGS=()
for arg in "$@"; do
  if [[ "$arg" == "--cli-only" ]]; then
    CLI_ONLY=1
  else
    FORWARD_ARGS+=("$arg")
  fi
done

if [[ -d "${AX_HARNESS_HOME}/.git" ]]; then
  log "更新已有仓库: ${AX_HARNESS_HOME}"
  if [[ -n "$AX_HARNESS_REF" ]]; then
    git -C "$AX_HARNESS_HOME" fetch --tags origin
    git -C "$AX_HARNESS_HOME" checkout "$AX_HARNESS_REF"
  else
    git -C "$AX_HARNESS_HOME" pull --ff-only
  fi
elif [[ -e "$AX_HARNESS_HOME" ]]; then
  die "目录已存在但不是 git 仓库: ${AX_HARNESS_HOME}（可设置 AX_HARNESS_HOME 指定其他目录）"
else
  log "克隆仓库到 ${AX_HARNESS_HOME}..."
  mkdir -p "$(dirname "$AX_HARNESS_HOME")"
  if [[ -n "$AX_HARNESS_REF" ]]; then
    git clone --branch "$AX_HARNESS_REF" --depth 1 "$AX_HARNESS_REPO" "$AX_HARNESS_HOME"
  else
    git clone "$AX_HARNESS_REPO" "$AX_HARNESS_HOME"
  fi
fi

mkdir -p "$AX_HARNESS_BIN_DIR"
ln -sf "${AX_HARNESS_HOME}/bin/ax-harness" "${AX_HARNESS_BIN_DIR}/ax-harness"
chmod +x "${AX_HARNESS_HOME}/bin/ax-harness"
log "已安装 CLI: ${AX_HARNESS_BIN_DIR}/ax-harness"

case ":${PATH}:" in
  *":${AX_HARNESS_BIN_DIR}:"*) ;;
  *)
    echo ""
    echo "[ax-harness-install] 提示: ${AX_HARNESS_BIN_DIR} 尚未加入 PATH，可将其添加到 ~/.zshrc 或 ~/.bashrc："
    echo "  export PATH=\"${AX_HARNESS_BIN_DIR}:\$PATH\""
    echo ""
    ;;
esac

if [[ "$CLI_ONLY" -eq 1 ]]; then
  log "已按 --cli-only 仅安装 CLI，未修改各端配置。后续可运行 ax-harness install 或 ax-harness agy。"
  exit 0
fi

if [[ ${#FORWARD_ARGS[@]} -eq 0 ]]; then
  exec "${AX_HARNESS_BIN_DIR}/ax-harness" install
else
  exec "${AX_HARNESS_BIN_DIR}/ax-harness" "${FORWARD_ARGS[@]}"
fi
