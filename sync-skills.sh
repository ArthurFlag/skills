#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_ROOT="$REPO_ROOT/skills"
MANIFEST="$REPO_ROOT/enabled-skills.txt"
AGY_CONFIG="$HOME/.gemini/config/skills.json"

TARGET_DIRS=(
  "$HOME/.claude/skills"
  "$HOME/.agents/skills"
  "$HOME/.codex/skills"
)

if [[ ! -f "$MANIFEST" ]]; then
  echo "Error: manifest not found at $MANIFEST" >&2
  exit 1
fi

# Parse and validate enabled skills
ENABLED=()
while IFS= read -r raw_line || [[ -n "$raw_line" ]]; do
  line="${raw_line%%#*}"
  line="$(echo "$line" | xargs)"
  [[ -z "$line" ]] && continue

  skill_dir="$SKILLS_ROOT/$line"
  if [[ ! -f "$skill_dir/SKILL.md" ]]; then
    echo "Error: skill not found or missing SKILL.md: $line ($skill_dir)" >&2
    exit 1
  fi
  ENABLED+=("$line")
done < "$MANIFEST"

# 1. Update Antigravity ~/.gemini/config/skills.json (preserving external entries)
mkdir -p "$(dirname "$AGY_CONFIG")"
python3 - "$AGY_CONFIG" "$SKILLS_ROOT" "${ENABLED[@]}" << 'PYEOF'
import json, os, sys
from collections import defaultdict

config_path = sys.argv[1]
skills_root = os.path.realpath(sys.argv[2])
enabled = sys.argv[3:]

by_bucket = defaultdict(list)
for item in enabled:
    bucket, name = item.split("/", 1)
    by_bucket[bucket].append(name)

data = {}
if os.path.exists(config_path):
    with open(config_path, "r", encoding="utf-8") as f:
        data = json.load(f)

existing_entries = data.get("entries", [])
kept_entries = []
for entry in existing_entries:
    p = entry.get("path", "")
    expanded = os.path.realpath(os.path.expanduser(p))
    if expanded == skills_root or expanded.startswith(skills_root + os.sep):
        continue
    kept_entries.append(entry)

new_entries = []
for bucket in sorted(by_bucket.keys()):
    new_entries.append({
        "path": os.path.join(skills_root, bucket),
        "include_only": sorted(by_bucket[bucket]),
    })

data["entries"] = kept_entries + new_entries
with open(config_path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PYEOF

echo "Updated $AGY_CONFIG (${#ENABLED[@]} skills across buckets)"

# 2. Sync symlinks for Claude Code, ~/.agents, and Codex
for target_dir in "${TARGET_DIRS[@]}"; do
  mkdir -p "$target_dir"

  # Prune stale symlinks that point into this repo's skills/ directory
  for existing in "$target_dir"/*; do
    [[ -L "$existing" ]] || continue
    link_target="$(readlink "$existing")"
    if [[ "$link_target" == "$SKILLS_ROOT/"* ]]; then
      rel="${link_target#"$SKILLS_ROOT/"}"
      keep=false
      for item in "${ENABLED[@]}"; do
        if [[ "$item" == "$rel" ]]; then
          keep=true
          break
        fi
      done
      if [[ "$keep" == false ]]; then
        rm "$existing"
        echo "  Pruned $existing"
      fi
    fi
  done

  # Create or update symlinks for enabled skills
  linked=0
  for item in "${ENABLED[@]}"; do
    name="${item#*/}"
    src="$SKILLS_ROOT/$item"
    dst="$target_dir/$name"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
      echo "  Warning: skipping $dst (exists and is not a symlink)" >&2
      continue
    fi
    ln -sfn "$src" "$dst"
    linked=$((linked + 1))
  done
  echo "Synced $linked symlinks in $target_dir"
done
