#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# Drive the Pega Blueprint lifecycle editor (Workflow Details, edit mode) in the user's headed gstack browser.
# The headed browse server was started from $PEGA_STUDIO_DIR, so commands must run from there.
# Open the Blueprint from the dashboard's "Edit <name>" button first; a direct URL can be read-only.
#   bp-actions.sh delete-step  "<Step name>"
#   bp-actions.sh delete-stage "<Stage name>"
#   bp-actions.sh menu         "<aria-label of an Actions button>"     # list its menu items
#   bp-actions.sh lifecycle                                           # print stages and steps of the shown case
set -euo pipefail
B="$GSTACK_BROWSE"
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$PEGA_STUDIO_DIR"

js() { "$B" js "$1" 2>&1 | tail -1; }
q() { printf '%s' "$1" | sed "s/'/\\\\'/g"; }

open_menu() {  # $1 = aria-label of the Actions button
  local r
  r=$(js "(() => { const b=document.querySelector('button[aria-label=\"$(q "$1")\"]'); if(!b) return 'missing'; b.scrollIntoView({block:'center'}); b.click(); return 'ok'; })()")
  [ "$r" = "ok" ] || { echo "ERROR: no button '$1'"; exit 1; }
  sleep 1
}

pick() {  # $1 = menu item text
  local r
  r=$(js "(() => { const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>x.textContent.trim()==='$(q "$1")'); if(!m) return 'missing'; m.click(); return 'ok'; })()")
  [ "$r" = "ok" ] || { echo "ERROR: no menu item '$1'"; "$B" press Escape >/dev/null 2>&1; exit 1; }
  sleep 1
}

confirm_delete() {
  js "(() => { const d=document.querySelector('[role=dialog], [role=alertdialog]'); if(!d) return 'no dialog'; const b=[...d.querySelectorAll('button')].find(x=>x.textContent.trim()==='Delete'); b.click(); return 'ok'; })()" >/dev/null
}

wait_gone() {  # $1 = aria-label that must disappear
  for _ in 1 2 3 4 5 6 7 8; do
    sleep 1
    [ "$(js "!!document.querySelector('button[aria-label=\"$(q "$1")\"]')")" = "false" ] && { echo "deleted: $1"; return 0; }
  done
  echo "ERROR: still present after delete: $1"; exit 1
}

case "${1:-}" in
  delete-step)  open_menu "Actions - $2 step";  pick Delete; confirm_delete; wait_gone "Actions - $2 step" ;;
  delete-stage) open_menu "Actions - $2 stage"; pick Delete; confirm_delete; wait_gone "Actions - $2 stage" ;;
  menu)         open_menu "$2"; js "[...document.querySelectorAll('[role=menuitem]')].map(m=>m.textContent.trim()).join(' | ')"; "$B" press Escape >/dev/null 2>&1 ;;
  lifecycle)    "$B" js "$(cat "$HERE/bp-lc2.js")" 2>&1 | tail -20 ;;
  *) echo "usage: $0 delete-step|delete-stage|menu|lifecycle ..."; exit 2 ;;
esac
