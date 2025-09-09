#!/usr/bin/env python3
import re, sys, unicodedata
def load_text(p):
    with open(p, "r", encoding="utf-8", errors="replace") as f:
        return f.read()
def normalize_srt_text(s):
    blocks, cur = [], []
    for line in s.splitlines():
        if re.match(r"^\d+\s*$", line):  # index
            continue
        if "-->" in line:  # time
            continue
        if line.strip() == "":
            if cur:
                blocks.append(" ".join(cur)); cur=[]
            continue
        cur.append(line.strip())
    if cur: blocks.append(" ".join(cur))
    text = " ".join(blocks)
    text = unicodedata.normalize("NFKC", text).lower()
    text = re.sub(r"\s+", " ", text).strip()
    return text
def jaccard(a, b):
    sa, sb = set(a.split()), set(b.split())
    if not sa or not sb: return 0.0
    return len(sa & sb) / len(sa | sb)
if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("usage: compare_srt.py reference.srt candidate.srt [threshold]", file=sys.stderr); sys.exit(2)
    ref = normalize_srt_text(load_text(sys.argv[1]))
    cand = normalize_srt_text(load_text(sys.argv[2]))
    thr = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5
    sim = jaccard(ref, cand)
    print(f"similarity={sim:.3f} (threshold={thr})")
    sys.exit(0 if sim >= thr else 1)
