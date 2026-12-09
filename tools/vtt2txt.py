"""Convert a Teams .vtt transcript to plain 'Speaker: text' lines, merging consecutive cues by the same speaker.
Handles both cue styles: '<v Speaker>text</v>' and a cue header line like '12 "Speaker" (1234)'.
Usage: python3 -I vtt2txt.py <in.vtt> <out.txt>"""
import re, sys

src, dst = sys.argv[1], sys.argv[2]
out, last_spk, cur_spk = [], None, None
for line in open(src, encoding="utf-8-sig"):
    line = line.strip()
    if not line or line == "WEBVTT" or "-->" in line:
        continue
    hdr = re.fullmatch(r'\d+\s+"([^"]+)"(?:\s+\(\d+\))?', line)
    if hdr:
        cur_spk = hdr.group(1)
        continue
    m = re.match(r"<v ([^>]+)>(.*?)(</v>)?$", line)
    spk, text = (m.group(1), m.group(2)) if m else (cur_spk, line)
    text = re.sub(r"</?v[^>]*>", "", text).strip()
    if not text:
        continue
    if spk == last_spk and out:
        out[-1] += " " + text
    else:
        out.append(f"{spk}: {text}")
        last_spk = spk
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(f"{len(out)} turns, {sum(len(o) for o in out)} chars")
