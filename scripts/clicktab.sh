set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# usage: clicktab.sh <frameName> <role> <exact text>
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null; case "$1" in main) ;; Developer) _devsub;; pxExpress) asframe;; *) "$B" frame --name "$1" >/dev/null;; esac
"$B" js "(()=>{const els=[...document.querySelectorAll('[role=\"$2\"],a,button')].filter(e=>e.offsetParent&&(e.innerText||e.getAttribute('aria-label')||'').trim()==='$3');if(!els.length)return 'none';els[0].click();return 'clicked '+els.length})()" | tail -1
