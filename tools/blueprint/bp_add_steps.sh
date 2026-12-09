#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# bp_add_steps.sh "slug|procIndex|ProcessLabel or -|Type|Name" ... — append steps to Blueprint processes (edit mode, Workflow Details,
# case shown). Checks the tagged Add Step belongs to the expected process ("-" = single-process stage) before clicking; stops on mismatch.
# 2026-11-14 (Blueprint alignment). Uses bp-tag-addstep.js + bp_add_step.py.
cd "${PEGA_WORKDIR:?source config/pega.env}" || exit 1; B=$GSTACK_BROWSE; T="$(cat tools/blueprint/bp-tag-addstep.js)"
for x in "$@"; do IFS='|' read slug i proc typ name <<< "$x"
  (cd "$PEGA_STUDIO_DIR"; "$B" js "($T)('$slug',$i)" >/dev/null 2>&1)
  lbl=$(cd "$PEGA_STUDIO_DIR"; "$B" js '(()=>{const t=document.querySelector("[data-pick=addstep]");if(!t)return "notag";const p=t.closest("[data-testid$=\":process:\"]");const b=p&&p.querySelector("button[aria-label$=\" process\"]:not([aria-label^=\"Actions\"])");return b?b.getAttribute("aria-label").replace(/ process$/,""):"-"})()' 2>&1 | tail -1)
  [ "$lbl" = "$proc" ] || { echo "STOP $name: tagged process '$lbl', wanted '$proc'"; exit 1; }
  (cd "$PEGA_STUDIO_DIR"; "$B" click '[data-pick=addstep]' >/dev/null 2>&1); sleep 2
  echo "== $slug / $proc: $name [$typ]"; python3 -I tools/blueprint/bp_add_step.py "$typ" "$name" || exit 1
done
