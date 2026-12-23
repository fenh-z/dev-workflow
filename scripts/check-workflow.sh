#!/usr/bin/env bash
# dev-workflow 校验——契约与强制分离的防漂移层
# 安装（项目根目录执行）：
#   ln -s "$PWD/scripts/check-workflow.sh" .git/hooks/pre-commit
#   ln -s "$PWD/scripts/check-workflow.sh" .git/hooks/commit-msg
# 分级策略：安全红线（密钥/私钥）→ 阻断 exit 1；流程项（清单同步/任务号/越界）→ 警告不阻断 exit 0
# 白名单来源：PROJECT_STATUS.md 中首个未完成任务的「范围：」行（自动解析，无需传参，hook 友好）
set -u

warn() { echo "[dev-workflow] 警告: $*" >&2; }
fail() { echo "[dev-workflow] 阻断: $*" >&2; exit 1; }

STATUS_FILE="PROJECT_STATUS.md"

# ---- commit-msg 模式：commit message 必须绑定 #T<n> ----
if [ -n "${1:-}" ] && [ -f "${1:-}" ]; then
  grep -qE '#T[0-9]+' "$1" || warn "commit message 未绑定 #T<n>（PROJECT_STATUS.md 任务号）"
  exit 0
fi

# ---- pre-commit 模式 ----
staged=$(git diff --cached --name-only 2>/dev/null)
[ -z "$staged" ] && exit 0

# 1) 状态同步（真实现）：代码已暂存但 PROJECT_STATUS.md 未同步更新 → 警告
code_staged=$(echo "$staged" | grep -vE '^(docs/|scripts/|PROJECT_STATUS\.md|README|\.gitignore)' || true)
if [ -n "$code_staged" ] && ! echo "$staged" | grep -q "^${STATUS_FILE}$"; then
  warn "代码已暂存但 PROJECT_STATUS.md 未更新（清单未勾选/未记录验证证据）"
fi

# 2) 白名单越界：解析首个未完成任务的「范围：」行（逗号/顿号分隔的路径前缀）
if [ -f "$STATUS_FILE" ]; then
  scope_line=$(awk '/^- \[ \]/{f=1} f && /范围：/{print; exit}' "$STATUS_FILE")
  if [ -n "$scope_line" ]; then
    prefixes=$(printf '%s' "$scope_line" \
      | sed -E 's/.*范围：//' | sed -E 's/[｜|].*//' \
      | tr ',，、' '\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -v '^$' || true)
    if [ -n "$prefixes" ]; then
      while IFS= read -r f; do
        [ -z "$f" ] && continue
        allowed=0
        while IFS= read -r prefix; do
          [ -z "$prefix" ] && continue
          case "$f" in $prefix*) allowed=1 ;; esac
        done <<< "$prefixes"
        if [ "$allowed" -eq 0 ]; then
          warn "越界文件（不在当前任务范围白名单）: $f"
        fi
      done <<< "$code_staged"
    fi
  fi
fi

# 3) 敏感信息粗筛（安全红线，阻断）：密钥/Token/私钥禁止进仓
if git diff --cached 2>/dev/null | grep -nE '^\+.*(sk-[A-Za-z0-9_-]{16,}|Bearer [A-Za-z0-9._-]{20,}|BEGIN (RSA|EC|OPENSSH) PRIVATE KEY|ghp_[A-Za-z0-9]{20,})' >/dev/null; then
  fail "暂存内容疑似包含密钥/Token/私钥——请脱敏后再提交"
fi

exit 0
