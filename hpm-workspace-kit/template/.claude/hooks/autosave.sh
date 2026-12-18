#!/usr/bin/env bash
# AUTOSAVE: after Claude changes anything, record it in Git with one line saying what and why.
# Runs automatically (see .claude/settings.json). Never blocks Claude: always exits 0.
cd "${CLAUDE_PROJECT_DIR:-$(dirname "$0")/../..}" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
[ -z "$(git status --porcelain 2>/dev/null)" ] && exit 0          # nothing changed
input="$(cat 2>/dev/null)"
tool="$(printf '%s' "$input" | python3 -c 'import sys,json
try:
  d=json.load(sys.stdin); t=d.get("tool_name",""); i=d.get("tool_input",{})
  w=i.get("file_path") or i.get("notebook_path") or (i.get("description") or i.get("command","")[:60])
  print((t+": "+str(w)).strip())
except Exception: print("change")' 2>/dev/null)"
git add -A >/dev/null 2>&1
git -c user.name="${GIT_AUTHOR_NAME:-Claude autosave}" -c user.email="${GIT_AUTHOR_EMAIL:-autosave@localhost}" \
  commit -q -m "autosave: ${tool:-change}" >/dev/null 2>&1
exit 0
