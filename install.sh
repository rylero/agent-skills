#!/usr/bin/env bash
# Wire this repo into Cursor (~/.agents/skills) and Claude Code (~/.claude/skills/<name>).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")" && pwd)"
SKILLS_ROOT="$REPO_ROOT/skills"
if [[ ! -f "$SKILLS_ROOT/grill-me/SKILL.md" ]]; then
  echo "Expected skills/ under $REPO_ROOT" >&2
  exit 1
fi

link_dir() {
  local link="$1"
  local target="$2"
  mkdir -p "$(dirname "$link")"
  if [[ -L "$link" ]]; then
    rm "$link"
  elif [[ -e "$link" ]]; then
    echo "$link already exists and is not a symlink. Move it aside, then re-run." >&2
    exit 1
  fi
  ln -s "$target" "$link"
  echo "linked $link -> $target"
}

link_dir "$HOME/.agents/skills" "$SKILLS_ROOT"
mkdir -p "$HOME/.claude/skills"

for skill in "$SKILLS_ROOT"/*/SKILL.md; do
  name="$(basename "$(dirname "$skill")")"
  link_dir "$HOME/.claude/skills/$name" "$SKILLS_ROOT/$name"
done

echo "Done. Cursor reads ~/.agents/skills; Claude Code reads per-skill junctions in ~/.claude/skills."
