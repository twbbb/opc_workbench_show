#!/usr/bin/env bash
# 把本库已收录的 skill 软链到 Cursor、CodeBuddy、Kimi、Claude、tclaude 用户目录。
# 用法：./01_skill/script/sync-to-user.sh
set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCES=(
  "$SKILL_ROOT/base_skill/skills"
)

die() { echo "error: $*" >&2; exit 1; }

list_skills() {
  local src_root src name
  shopt -s nullglob
  for src_root in "${SOURCES[@]}"; do
    [[ -d "$src_root" ]] || continue
    for src in "$src_root"/*; do
      [[ -d "$src" && -f "$src/SKILL.md" ]] || continue
      name="$(basename "$src")"
      printf '%s\t%s\n' "$src" "$name"
    done
  done
}

install_one() {
  local src="$1"
  local dest="$2"
  local skip_real="$3"
  local name current
  name="$(basename "$src")"

  if [[ -L "$dest" ]]; then
    current="$(readlink "$dest")"
    if [[ "$current" == "$src" ]]; then
      echo "  ok      ${name}"
      return
    fi
    rm "$dest"
    ln -s "$src" "$dest"
    echo "  replace ${name}  旧: ${current}"
  elif [[ -e "$dest" ]]; then
    if [[ "$skip_real" = 1 ]]; then
      echo "  skip    ${name}  （已有实体，留给市场 skill）"
      return
    fi
    rm -rf "$dest"
    ln -s "$src" "$dest"
    echo "  replace ${name}  删掉已有实体"
  else
    ln -s "$src" "$dest"
    echo "  link    ${name}"
  fi
}

warn_if_cursor_plugin() {
  local dest_root="$1"
  case "$dest_root" in
    */.cursor/skills) ;;
    *) return 0 ;;
  esac
  local cache="${HOME}/.cursor/plugins/cache/code-skill"
  [[ -d "$cache" ]] || return 0
  echo "warning: Cursor 已装插件 code-skill，和 ~/.cursor/skills 软链会双份。"
}

sync_dest() {
  local dest_root="$1"
  local skip_real="$2"
  mkdir -p "$dest_root"

  local src name dest seen=""
  echo "== 同步到 ${dest_root}"
  while IFS=$'\t' read -r src name; do
    [[ -n "$name" ]] || continue
    case " $seen " in
      *" $name "*) die "技能名重复: ${name}  （${src}）" ;;
    esac
    seen+=" $name"
    dest="${dest_root}/${name}"
    install_one "$src" "$dest" "$skip_real"
  done < <(list_skills)

  local p target src_root
  shopt -s nullglob
  for p in "$dest_root"/*; do
    [[ -L "$p" ]] || continue
    target="$(readlink "$p")"
    for src_root in "${SOURCES[@]}"; do
      case "$target" in
        "$src_root"/*)
          if [[ ! -f "$target/SKILL.md" ]]; then
            rm "$p"
            echo "  unlink  $(basename "$p")"
          fi
          ;;
      esac
    done
  done
  warn_if_cursor_plugin "$dest_root"
}

sync_claude() {
  local claude="${CLAUDE_SKILLS:-$HOME/.claude/skills}"
  local tclaude="${TCLAUDE_SKILLS:-$HOME/.tclaude/skills}"
  if [[ -d "$(dirname "$claude")" ]]; then
    sync_dest "$claude" 1
  fi
  if [[ -d "$(dirname "$tclaude")" ]]; then
    sync_dest "$tclaude" 1
  fi
}

main() {
  if [[ -n "${CURSOR_SKILLS:-}" ]]; then
    sync_dest "$CURSOR_SKILLS" 0
  elif [[ -n "${ONLY_CLAUDE:-}" ]]; then
    sync_claude
  else
    sync_dest "$HOME/.cursor/skills" 0
    if [[ -d "$HOME/.codebuddy" ]]; then
      sync_dest "$HOME/.codebuddy/skills" 1
    fi
    local kimi_home="${KIMI_CODE_HOME:-$HOME/.kimi-code}"
    if [[ -d "$kimi_home" ]]; then
      sync_dest "$kimi_home/skills" 0
    fi
    sync_dest "$HOME/.agents/skills" 0
    sync_claude
  fi
  echo "完成。"
}

main "$@"
