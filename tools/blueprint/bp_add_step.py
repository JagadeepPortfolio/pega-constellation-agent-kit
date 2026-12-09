#!/usr/bin/env python3
"""Fill the open Blueprint "Add Step" dialog (2026-11-14): type + name, Save. Open the dialog first (process Add Step button).
    python3 -I tools/blueprint/bp_add_step.py "<Type>" "<Name>"
"""
import sys, time, os
sys.path.insert(0, os.path.dirname(__file__))
import bp_curate as c

typ, name = sys.argv[1], sys.argv[2]
r = c.js("(() => { const ds=[...document.querySelectorAll('[role=dialog]')]; if(ds.length!==1) return 'dialogs:'+ds.length; "
         "if(!/^Add Step/.test(ds[0].innerText.trim())) return 'title:'+ds[0].innerText.trim().slice(0,30); ds[0].setAttribute('data-curate','1'); return 'ok'; })()")
if r != 'ok':
    sys.exit(f'ERROR: Add Step dialog not open cleanly ({r})')
print('  type →', c.set_combo('lifecycle-step-type', typ)); time.sleep(1)
print('  name →', c.set_value('#lifecycle-step-name', name), 'chars')
print(' ', c.save_dialog())
