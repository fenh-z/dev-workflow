#!/usr/bin/env bash
# dev-workflow 安装器：把 skill 安装/更新到各 coding agent 的 skills 目录
# 用法：
#   ./install.sh opencode|claude|codex|all [--force] [--link]
#   ./install.sh --dir <skills根目录> [--force] [--link]
# 说明：
#   覆盖已安装版本时自动备份为 dev-workflow.bak.<时间戳>；--link 为符号链接（开发调试用）
set -eo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_NAME="dev-workflow"
FORCE=0
LINK=0
N_TARGETS=0
TARGETS=""
CUSTOM_DIR=""

usage() {
  sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

while [ $# -gt 0 ]; do
  case "$1" in
    opencode|claude|codex|all)
      TARGETS="$TARGETS $1"; N_TARGETS=$((N_TARGETS + 1)) ;;
    --dir)     [ $# -ge 2 ] || { echo "错误: --dir 需要路径参数" >&2; exit 1; }; CUSTOM_DIR="$2"; shift ;;
    --force)   FORCE=1 ;;
    --link)    LINK=1 ;;
    -h|--help) usage 0 ;;
    *) echo "错误: 未知参数 $1" >&2; usage 1 ;;
  esac
  shift
done

[ "$N_TARGETS" -gt 0 ] || [ -n "$CUSTOM_DIR" ] || usage 1

# 解析各 agent 的 skills 根目录（换行分隔，规避 bash3.2 空数组问题）
ROOTS=""
add_root() { ROOTS="$ROOTS$1
"; }
for t in $TARGETS; do
  case "$t" in
    opencode) add_root "$HOME/.config/opencode/skills" ;;
    claude)   add_root "$HOME/.claude/skills" ;;
    codex)    add_root "$HOME/.codex/skills" ;;
    all)
      add_root "$HOME/.config/opencode/skills"
      add_root "$HOME/.claude/skills"
      add_root "$HOME/.codex/skills" ;;
  esac
done
[ -n "$CUSTOM_DIR" ] && add_root "$CUSTOM_DIR"

install_to() {
  local root="$1" dest="$1/$SKILL_NAME"
  mkdir -p "$root"

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    if [ "$FORCE" -eq 0 ]; then
      echo "[跳过] $dest 已存在（加 --force 覆盖，旧版自动备份）"
      return 0
    fi
    # 备份放到 skills 根目录之外——skills 加载器会把根目录下所有子目录当 skill 扫描
    local bak_root="$(dirname "$root")/${SKILL_NAME}-backups"
    local bak="$bak_root/$SKILL_NAME.$(date +%Y%m%d%H%M%S)"
    mkdir -p "$bak_root"
    mv "$dest" "$bak"
    echo "[备份] 旧版本 → $bak"
  fi

  if [ "$LINK" -eq 1 ]; then
    ln -s "$SRC_DIR" "$dest"
    echo "[链接] $dest → $SRC_DIR"
  else
    mkdir -p "$dest"
    cp -R "$SRC_DIR/SKILL.md" "$SRC_DIR/templates" "$SRC_DIR/scripts" "$dest/"
    echo "[安装] $dest"
  fi

  # 完整性校验
  for f in SKILL.md templates/spec.md templates/decision.md scripts/check-workflow.sh; do
    [ -f "$dest/$f" ] || { echo "[FAIL] 缺少 $dest/$f" >&2; exit 1; }
  done
  chmod +x "$dest/scripts/check-workflow.sh" 2>/dev/null || true
  echo "[OK] $SKILL_NAME 就绪（SKILL.md + 2 模板 + 门禁脚本）"
}

printf '%s' "$ROOTS" | while IFS= read -r root; do
  [ -z "$root" ] && continue
  install_to "$root"
done

echo "完成。可选：在项目根目录挂上门禁脚本（见 README「门禁脚本」）。"
