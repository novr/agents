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

# Follow hops one by one so dangling chains are still recognized.
links_to_repo() {
  local path="$1"
  local hops=0 target

  case "$(resolve "$path")" in
    "$REPO"/*) return 0 ;;
  esac
  while [ -L "$path" ] && [ "$hops" -lt 10 ]; do
    target="$(readlink "$path")"
    case "$target" in
      /*) path="$target" ;;
      *) path="$(dirname "$path")/$target" ;;
    esac
    case "$path" in
      "$REPO"/*) return 0 ;;
    esac
    hops=$((hops + 1))
  done
  return 1
}

pruned=0

# Remove links into this repo except the given names.
prune_links() {
  local dest_dir="$1"
  shift
  local path

  shopt -s nullglob
  for path in "$dest_dir"/*; do
    [ -L "$path" ] || continue
    links_to_repo "$path" || continue
    is_owned "$(basename "$path")" "$@" && continue
    rm -f "$path"
    echo "prune $path"
    pruned=$((pruned + 1))
  done
}

if [ $# -eq 1 ] && [ "$1" = "--clean" ]; then
  # CLAUDE_SKILLS may link through AGENTS_SKILLS, so it goes first.
  prune_links "$CLAUDE_SKILLS"
  prune_links "$AGENTS_SKILLS"
  prune_links "$AGENTS_COMMANDS"
  [ "$pruned" -gt 0 ] || echo "no links to $REPO"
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

prune_links "$AGENTS_COMMANDS" "${commands[@]+"${commands[@]}"}"

if [ "$status" -ne 0 ]; then
  echo "done with errors" >&2
  exit "$status"
fi
echo "done"
