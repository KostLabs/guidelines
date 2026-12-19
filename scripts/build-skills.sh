#!/usr/bin/env bash
# Packages skills/<name>/ into downloadable zips under downloads/skills/:
#   - kostlabs-skills.zip   all skills, one folder per skill (unzip into ~/.claude/skills)
#   - <name>.zip            a single skill (upload to Claude.ai > Settings > Capabilities > Skills)
# Output is deterministic (fixed mtimes, sorted entries, no extra attrs), so the zips only
# change when the skills change. Run after editing anything in skills/ and commit the result.
set -euo pipefail
export TZ=UTC

root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/skills"
out="$root/downloads/skills"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

rm -rf "$out"
mkdir -p "$out"
cp -R "$src"/. "$stage"/
find "$stage" -name '.DS_Store' -delete
find "$stage" -exec touch -t 202001010000 {} +

cd "$stage"
skills=$(find . -mindepth 1 -maxdepth 1 -type d | sed 's|^\./||' | LC_ALL=C sort)

for skill in $skills; do
  [ -f "$skill/SKILL.md" ] || { echo "missing $skill/SKILL.md" >&2; exit 1; }
  find "$skill" | LC_ALL=C sort | zip -X -q -D "$out/$skill.zip" -@
done

find $skills | LC_ALL=C sort | zip -X -q -D "$out/kostlabs-skills.zip" -@

echo "Built:"
ls -1 "$out"
