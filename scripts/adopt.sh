#!/usr/bin/env bash
# Install this research template into an existing (or empty) repo. Never overwrites:
# files that already exist and differ are put in <target>/.template_conflicts/ for Claude to merge.
# Usage (from inside the kit): scripts/adopt.sh /path/to/target_repo
set -euo pipefail
src=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dst=$(cd "${1:?usage: scripts/adopt.sh /path/to/target_repo}" && pwd)
[ "$src" != "$dst" ] || { echo "ERROR: target is the template itself" >&2; exit 2; }

# Kit files to install. Not copied: .git, README.md, LICENSE, scripts/adopt.sh.
files=(CLAUDE.md AGENTS.md STATE.md RESEARCH.md EXPERIMENTS.md PAPER.md
       experiments/SPEC_TEMPLATE.md scripts/delegate.sh)
while IFS= read -r f; do files+=("$f"); done < <(cd "$src" && find .opencode -type f ! -path '*/node_modules/*' | sort)
added=() conflicts=()
for f in "${files[@]}"; do
  if [ ! -e "$dst/$f" ]; then
    mkdir -p "$(dirname "$dst/$f")"; cp -p "$src/$f" "$dst/$f"; added+=("$f")
  elif ! cmp -s "$src/$f" "$dst/$f"; then
    mkdir -p "$(dirname "$dst/.template_conflicts/$f")"; cp -p "$src/$f" "$dst/.template_conflicts/$f"; conflicts+=("$f")
  fi
done
chmod +x "$dst/scripts/delegate.sh"
mkdir -p "$dst/experiments"; touch "$dst/experiments/results.jsonl"

# .gitignore: append template entries that are missing
touch "$dst/.gitignore"
missing=$(sed -n '/^# Research template/,$p' "$src/.gitignore" | grep -v '^#' | grep . | grep -vxFf "$dst/.gitignore" || true)
[ -z "$missing" ] || printf '\n# Research template\n%s\n' "$missing" >> "$dst/.gitignore"
grep -qxF '.template_conflicts/' "$dst/.gitignore" || echo '.template_conflicts/' >> "$dst/.gitignore"

echo "Added: ${added[*]:-none}"
echo "Conflicts (template copy in .template_conflicts/): ${conflicts[*]:-none}"
echo
guide=CLAUDE.md; [ -e "$dst/.template_conflicts/CLAUDE.md" ] && guide=.template_conflicts/CLAUDE.md
echo "Next: open Claude Code in $dst and say:"
echo "  \"Read $guide and run its Onboarding section.\""
