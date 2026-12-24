#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd -P)"
AGENTS_SKILLS="${HOME}/.agents/skills"
AGENTS_COMMANDS="${HOME}/.agents/commands"
CLAUDE_SKILLS="${HOME}/.claude/skills"

resolve() {
  realpath "$1" 2>/dev/null || true
}

owned_commands() {
  if git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$REPO" ls-files -z -- 'commands/*.md' |
      while IFS= read -r -d '' f; do
        [ -f "$REPO/$f" ] || continue
        basename "$f"
      done
    return
  fi
  local c
  shopt -s nullglob
  for c in "$REPO"/commands/*.md; do
    basename "$c"
  done
}

is_owned() {
  local needle="$1"
  shift
  local name
  for name in "$@"; do
    [ "$name" = "$needle" ] && return 0
  done
  return 1
}

# Do not replace a real directory/file.
link_one() {
  local src="$1"
  local dest="$2"
  local src_abs
  src_abs="$(resolve "$src")"
  if [ -z "$src_abs" ]; then
    echo "missing $src" >&2
    return 1
  fi

  if [ -L "$dest" ]; then
    if [ "$(resolve "$dest")" = "$src_abs" ]; then
      echo "ok   $dest"
      return 0
    fi
    rm -f "$dest"
  elif [ -e "$dest" ]; then
    echo "skip $dest (exists, not a symlink)" >&2
    return 0
  fi

  ln -s "$src_abs" "$dest"
  echo "link $dest -> $src_abs"
}

prune_stale() {
  local dest_dir="$1"
  shift
  local path resolved name

  [ -d "$dest_dir" ] || return 0
  shopt -s nullglob
  for path in "$dest_dir"/*; do
    [ -L "$path" ] || continue
    resolved="$(resolve "$path")"
    if [ -z "$resolved" ]; then
      case "$(readlink "$path" || true)" in
        "$REPO"/*) ;;
        *) continue ;;
      esac
    else
      case "$resolved" in
        "$REPO"/*) ;;
        *) continue ;;
      esac
    fi
    name="$(basename "$path")"
    if ! is_owned "$name" "$@"; then
      rm -f "$path"
      echo "prune $path"
    fi
  done
}

clean_links() {
  local dest_dir="$1"
  local path resolved target

  [ -d "$dest_dir" ] || return 0
  shopt -s nullglob
  for path in "$dest_dir"/*; do
    [ -L "$path" ] || continue
    resolved="$(resolve "$path")"
    target="$(readlink "$path" || true)"
    case "${resolved:-$target}" in
      "$REPO"/*)
        rm -f "$path"
        echo "clean $path"
        ;;
    esac
  done
}

if [ $# -eq 1 ] && [ "$1" = "--clean" ]; then
  clean_links "$CLAUDE_SKILLS"
  clean_links "$AGENTS_SKILLS"
  clean_links "$AGENTS_COMMANDS"
  echo "done"
  exit 0
elif [ $# -ne 0 ]; then
  echo "usage: $0 [--clean]" >&2
  exit 1
fi

mkdir -p "$AGENTS_COMMANDS"

commands=()
while IFS= read -r name; do
  [ -n "$name" ] || continue
  commands+=("$name")
done < <(owned_commands)

status=0

for name in "${commands[@]+"${commands[@]}"}"; do
  link_one "$REPO/commands/$name" "$AGENTS_COMMANDS/$name" || status=1
done

prune_stale "$AGENTS_COMMANDS" "${commands[@]+"${commands[@]}"}"

if [ "$status" -ne 0 ]; then
  echo "done with errors" >&2
  exit "$status"
fi
echo "done"
