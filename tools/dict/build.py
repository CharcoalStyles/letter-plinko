#!/usr/bin/env python3
"""Build the game dictionary (assets/data/words.txt) from SCOWL.

Usage:
    python3 tools/dict/build.py [--scowl PATH_TO_TARBALL] [--level 80]

With no --scowl, downloads the pinned SCOWL release and checks its SHA-256.
Only uses the Python standard library.

What it keeps:
  * SCOWL "words" lists for english + american + british + australian
    spellings, at size levels <= LEVEL (default 80). That's a big list
    (about 250k words) with plenty of obscure and technical words, on purpose:
    if a player can spell it from their rack, they've earned it.
  * Lowercase a-z only, 3+ letters. That drops proper nouns (SCOWL
    capitalises them), possessives, abbreviations and accented words.
  * Plus the everyday capitalised words in tools/dict/allowlist-capitalised.txt
    (days, months, holidays), lowercased.
What it removes:
  * SCOWL's own taboo lists: misc/offensive.1, misc/offensive.2,
    misc/profane.1 (slurs and strong swearing).
  * tools/dict/blocklist-extra.txt (more slurs, ableist and adult words; exact
    words, prefix stems and substrings, see there).
  * tools/dict/blocklist-ldnoobw.txt (the LDNOOBW bad-words list, CC BY 4.0).
  * Except tools/dict/blocklist-exceptions.txt (everyday words those catch).

Output format (front-coded, sorted, UTF-8/ASCII, "\n" line ends):
  line 1:  "#letter-plinko-words 1 <count>"
  then one line per word: a single digit 0-9 giving how many leading
  letters are shared with the previous word, then the rest of the word.
  e.g. "0aah", "3ed", "3ing" -> aah, aahed, aahing.
Decoders: source/words/WordList.hx (game), tools/plinko/dict.js (bots).
"""
import argparse
import hashlib
import io
import os
import re
import sys
import tarfile
import urllib.request

SCOWL_VERSION = "2020.12.07"
SCOWL_URL = f"https://downloads.sourceforge.net/wordlist/scowl-{SCOWL_VERSION}.tar.gz"
SCOWL_SHA256 = "5587667caa20c4891390c2d42dbb4d5c4c3f41bee77af1457ece3ba23fb859cc"
SPELLINGS = ("english", "american", "british", "australian")
TABOO = ("misc/offensive.1", "misc/offensive.2", "misc/profane.1")
MIN_LEN = 3

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "assets", "data", "words.txt")
WORD_RE = re.compile(r"^[a-z]+$")


def load_tar(path):
    if path:
        data = open(path, "rb").read()
    else:
        print(f"downloading {SCOWL_URL}", file=sys.stderr)
        data = urllib.request.urlopen(SCOWL_URL).read()
    digest = hashlib.sha256(data).hexdigest()
    if digest != SCOWL_SHA256:
        sys.exit(f"SHA-256 mismatch: got {digest}, expected {SCOWL_SHA256}")
    return tarfile.open(fileobj=io.BytesIO(data), mode="r:gz")


def read_member(tar, m):
    return tar.extractfile(m).read().decode("iso-8859-1").splitlines()


def load_blocklist(path):
    """exact words, prefix stems ("slut*") and substrings ("*fuck*")."""
    exact, stems, subs = set(), [], []
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("*") and line.endswith("*"):
            subs.append(line[1:-1])
        elif line.endswith("*"):
            stems.append(line[:-1])
        else:
            exact.add(line)
    return exact, stems, subs


def load_ldnoobw(path):
    """Single-word entries of the vendored LDNOOBW list, plus their -s plurals."""
    out = set()
    for line in open(path, encoding="utf-8"):
        w = line.strip().lower()
        if w and not w.startswith("#") and WORD_RE.match(w):
            out.update((w, w + "s"))
    return out


def load_allowlist(path):
    with open(path, encoding="utf-8") as fh:
        return {l.strip() for l in fh if l.strip() and not l.startswith("#")}


def front_code(words):
    out, prev = [], ""
    for w in words:
        p = 0
        lim = min(len(w), len(prev), 9)
        while p < lim and w[p] == prev[p]:
            p += 1
        out.append(f"{p}{w[p:]}")
        prev = w
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--scowl", help="path to scowl-%s.tar.gz (skips download)" % SCOWL_VERSION)
    ap.add_argument("--level", type=int, default=80)
    ap.add_argument("--out", default=OUT)
    args = ap.parse_args()

    tar = load_tar(args.scowl)
    words, upper, taboo = set(), set(), set()
    final_re = re.compile(r"/final/(%s)-words\.(\d+)$" % "|".join(SPELLINGS))
    upper_re = re.compile(r"/final/(%s)-upper\.(\d+)$" % "|".join(SPELLINGS))
    for m in tar.getmembers():
        if not m.isfile():
            continue
        f = final_re.search(m.name)
        if f and int(f.group(2)) <= args.level:
            words.update(read_member(tar, m))
        elif (u := upper_re.search(m.name)) and int(u.group(2)) <= args.level:
            upper.update(read_member(tar, m))
        elif any(m.name.endswith("/" + t) for t in TABOO):
            taboo.update(w.lower() for w in read_member(tar, m))

    kept = {w for w in words if len(w) >= MIN_LEN and WORD_RE.match(w)}
    # everyday capitalised words (days, months, holidays), kept lowercased
    allow = load_allowlist(os.path.join(HERE, "allowlist-capitalised.txt"))
    caps = {w.lower() for w in words | upper if w[:1].isupper() and w.lower() in allow}
    kept |= caps
    exact, stems, subs = load_blocklist(os.path.join(HERE, "blocklist-extra.txt"))
    exact |= load_ldnoobw(os.path.join(HERE, "blocklist-ldnoobw.txt"))
    allowed = set(load_allowlist(os.path.join(HERE, "blocklist-exceptions.txt")))
    blocked = {w for w in kept if w not in allowed and (w in taboo or w in exact or any(w.startswith(s) for s in stems)
                                                         or any(x in w for x in subs))}
    final = sorted(kept - blocked)

    lines = [f"#letter-plinko-words 1 {len(final)}"] + front_code(final)
    with open(args.out, "w", encoding="ascii", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")

    raw = sum(len(w) + 1 for w in final)
    print(f"SCOWL {SCOWL_VERSION} level<={args.level}: {len(words)} entries, "
          f"{len(kept)} lowercase a-z 3+ (incl. {len(caps)} allowlisted capitalised), {len(blocked)} blocked, {len(final)} kept", file=sys.stderr)
    print(f"wrote {args.out}: {os.path.getsize(args.out)} bytes (plain list would be {raw})", file=sys.stderr)


if __name__ == "__main__":
    main()
