"""Read public docs.pega.com pages as text via the site's JSON backend (docs.pega.com itself is JS-rendered).
Usage:
  python3 -I pega_docs.py search "<query>" [n] [version]   # version e.g. 25 -> only platform-<version> hits
  python3 -I pega_docs.py page <bundle>/page/<path.html> [max_chars]
     e.g. page platform-25/page/platform/user-experience/best-practices-constellation.html
Source: helper scripts written by a research subagent on 2026-10-30, merged here."""
import html, json, re, sys, urllib.parse, urllib.request

UA = {"User-Agent": "Mozilla/5.0", "Accept": "application/json"}
BE = "https://docs-be.pega.com"

def get(url):
    return json.loads(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60).read())

def search(q, n=12, version=None):
    params = {"q": q, "rpp": n}
    if version:
        params["labelkey"] = version
    for r in get(f"{BE}/search?" + urllib.parse.urlencode(params)).get("SearchResults", []):
        if version and f"platform-{version}/" not in r.get("link", ""):
            continue
        link = r.get("link", "").replace(f"{BE}/bundle/", "")
        print(f"{r.get('title')} | {link} | {(r.get('updatedOn') or r.get('addedOn') or '')[:10]}")

def page(path, max_chars=20000):
    d = get(f"{BE}/api/bundle/{path}")
    t = d.get("topic_html", "")
    t = re.sub(r"(?is)<(script|style).*?</\1>", "", t)
    t = re.sub(r"(?i)<li[^>]*>", "\n- ", t)
    t = re.sub(r"(?i)</?(p|div|h\d|tr|br|ul|ol|table|section)[^>]*>", "\n", t)
    t = html.unescape(re.sub(r"<[^>]+>", "", t))
    t = re.sub(r"\n\s*\n+", "\n", t)
    print(f"TITLE: {d.get('title')}\n{t[:max_chars]}")

if __name__ == "__main__":
    cmd, arg = sys.argv[1], sys.argv[2]
    if cmd == "search":
        search(arg, int(sys.argv[3]) if len(sys.argv) > 3 else 12, sys.argv[4] if len(sys.argv) > 4 else None)
    elif cmd == "page":
        page(arg, int(sys.argv[3]) if len(sys.argv) > 3 else 20000)
