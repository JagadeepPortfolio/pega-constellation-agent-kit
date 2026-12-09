set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# pegalog.sh [FILTER] [LINES] [LOGTYPE] [TAB] — print the newest LINES lines of a Pega log, filtered by FILTER.
# Uses the Dev Studio log viewer (pyStream=LogViewer) inside the logged-in session, so no download and no Basic-auth prompt.
# Do NOT fetch /prweb/DiagnosticData: it hangs behind HTTP Basic auth.
# FILTER: plain substring the viewer matches (default author@sl). LOGTYPE: PEGA (default), ALERT, SECURITYEVENT, CLUSTER...
# TAB: browse tab id of a logged-in Pega tab (default: current tab). Stack traces are kept with their log line.
# Example: bash pegalog.sh "SaveReferenceRecord" 80
. "$KIT_ROOT"/scripts/pega-lib.sh
F="${1:-author@sl}"; N="${2:-60}"; T="${3:-PEGA}"
[ -n "$4" ] && "$B" tab "$4" >/dev/null
"$B" frame main >/dev/null
FJ=$(printf %s "$F" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))')
jsawait "(async()=>{const base=location.pathname;const p=new URLSearchParams({pyStream:'LogViewer',linesPerPage:'5000',pagesPerChapter:'1000',filterString:$FJ,selectedPage:'0',currentChapter:'0',prevLinesPerPage:'5000',prevPagesPerChapter:'1000',logType:'$T',initDisplay:'false'});const r=await fetch(base+'?pyStream=LogViewer',{method:'POST',credentials:'include',body:p});const t=await r.text();const d=new DOMParser().parseFromString(t,'text/html');d.querySelectorAll('script,style,form').forEach(e=>e.remove());const L=d.body.innerText.split('\n').map(s=>s.replace(/\s+$/,'')).filter(s=>s.trim());return encodeURIComponent('HTTP '+r.status+' matched-lines='+L.length+'\n'+L.slice(-$N).map(s=>s.slice(0,400)).join('\n'))})()" 30 \
  | python3 -c "import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read()))"
