#!/usr/bin/env bash
# MANUAL SAVE: mark a finished, good state you can always come back to.
# Usage: tools/save-point.sh "SOP-12 cleaning revision approved"
cd "$(dirname "$0")/.." || exit 1
msg="${*:-save point}"
git add -A
git commit -q -m "SAVE POINT: $msg" >/dev/null 2>&1 || echo "(no new changes; marking the current state)"
tag="save-$(date +%Y%m%d-%H%M%S)"
git tag -a "$tag" -m "$msg"
echo "Saved as $tag: $msg"
echo "All save points:"; git tag -l 'save-*' -n1 | tail -10
