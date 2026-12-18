"""Scout a codebase before a multi-agent review, and prove afterwards that the review was read-only.

Subcommands
  inventory ROOT OUTDIR [--ext .py,.ipynb] [--skip DIR,...]
      Lists the code files under ROOT, then writes to OUTDIR:
        inventory.tsv  path, bytes, lines, md5
        families.tsv   files with the same name in two or more folders, with how many distinct
                       versions each family has (a family whose copies all differ is a drift lead)
        writers.tsv    files that write output when run (savefig, .save(, open(..., 'w'), ...)
        abspaths.tsv   string literals that hold an absolute path: a scratch copy of such a script
                       still writes into the real project
      Prints counts only, so the scout's own context stays small.
  snapshot ROOT OUT.tsv [--skip DIR,...]
      md5 and modification time of every file under ROOT (all types), for the before/after proof.
  compare BEFORE.tsv AFTER.tsv
      Prints files added, removed and changed between two snapshots, each with its modification
      time, so changes can be told apart (the review's own report, the user's own edits, IDE state).

Standard library only. Run from any folder; nothing is written outside OUTDIR / OUT.tsv.
"""
import hashlib
import os
import re
import sys
from collections import defaultdict
from datetime import datetime

WRITE_PATTERNS = [
    r"\.savefig\(", r"\.save\(", r"\.to_(?:csv|excel|json|parquet|pickle|html)\(",
    r"\bopen\([^)\n]*['\"][wax]b?\+?['\"]", r"\.write_(?:text|bytes)\(",
    r"\bim(?:save|write)\(", r"\bnp\.save(?:txt|z)?\(", r"\bjson\.dump\(",
    r"\bshutil\.(?:copy|copy2|copyfile|move)\(", r"\bos\.makedirs\(", r"\.mkdir\(",
]
WRITE_RE = re.compile("|".join(WRITE_PATTERNS))
# A quote followed by a drive letter, a common Unix home/root, or ~ .
ABS_RE = re.compile(r"""['"](?:[A-Za-z]:[\\/]|/(?:home|Users|mnt|tmp|var|opt|srv)/|~[\\/])""")
DEFAULT_SKIP = {".git", "__pycache__", ".ipynb_checkpoints", ".idea", ".vscode", "node_modules", ".venv", "venv"}


def md5(path):
    h = hashlib.md5()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def walk(root, skip, exts=None):
    for d, dirs, files in os.walk(root):
        dirs[:] = sorted(x for x in dirs if x not in skip)
        for name in sorted(files):
            if exts and os.path.splitext(name)[1].lower() not in exts:
                continue
            full = os.path.join(d, name)
            yield full, os.path.relpath(full, root).replace("\\", "/")


def parse_opts(args):
    opts, pos, i = {}, [], 0
    while i < len(args):
        if args[i].startswith("--"):
            opts[args[i][2:]] = args[i + 1]
            i += 2
        else:
            pos.append(args[i])
            i += 1
    skip = DEFAULT_SKIP | set(filter(None, opts.get("skip", "").split(",")))
    return pos, opts, skip


def inventory(root, outdir, exts, skip):
    os.makedirs(outdir, exist_ok=True)
    rows, by_name = [], defaultdict(list)
    writers, abspaths = [], []
    for full, rel in walk(root, skip, exts):
        with open(full, "r", encoding="utf-8", errors="replace") as f:
            lines = f.read().splitlines()
        digest = md5(full)
        rows.append((rel, os.path.getsize(full), len(lines), digest))
        by_name[os.path.basename(rel)].append((rel, digest))
        hits = [n for n, line in enumerate(lines, 1) if WRITE_RE.search(line)]
        if hits:
            writers.append((rel, len(hits), ",".join(map(str, hits[:10]))))
        for n, line in enumerate(lines, 1):
            if ABS_RE.search(line):
                abspaths.append((rel, n, line.strip()[:160]))

    def write(name, header, data):
        with open(os.path.join(outdir, name), "w", encoding="utf-8") as f:
            f.write("\t".join(header) + "\n")
            for r in data:
                f.write("\t".join(map(str, r)) + "\n")

    write("inventory.tsv", ["path", "bytes", "lines", "md5"], rows)
    fams = []
    for name, members in sorted(by_name.items()):
        if len(members) > 1:
            distinct = len({m[1] for m in members})
            fams.append((name, len(members), distinct, "; ".join(m[0] for m in members)))
    write("families.tsv", ["name", "copies", "distinct_versions", "paths"], fams)
    write("writers.tsv", ["path", "write_lines", "first_lines"], writers)
    write("abspaths.tsv", ["path", "line", "text"], abspaths)

    drift = [f for f in fams if f[2] > 1]
    all_differ = [f for f in fams if f[2] == f[1]]
    print(f"files: {len(rows)}, {sum(r[1] for r in rows) // 1024} KB")
    print(f"copy families: {len(fams)} ({len(drift)} with differing copies, {len(all_differ)} where every copy differs)")
    for f in all_differ:
        print(f"  every copy differs: {f[0]} x{f[1]}")
    print(f"files that write when run: {len(writers)} of {len(rows)}")
    print(f"absolute-path literals: {len(abspaths)} in {len({a[0] for a in abspaths})} files")
    print(f"details in {outdir}")


def snapshot(root, out, skip):
    n, locked = 0, []
    with open(out, "w", encoding="utf-8") as f:
        f.write("path\tmd5\tmtime\n")
        for full, rel in walk(root, skip):
            n += 1
            try:
                f.write(f"{rel}\t{md5(full)}\t{os.path.getmtime(full):.0f}\n")
            except OSError as e:  # e.g. an Office lock file (~$name) of a document open right now
                f.write(f"{rel}\tUNREADABLE:{e.__class__.__name__}\t0\n")
                locked.append(rel)
    print(f"snapshot: {n} files -> {out}")
    for rel in locked:
        print(f"  unreadable (open in another program?): {rel}")


def load(path):
    with open(path, encoding="utf-8") as f:
        next(f)
        return {p: (h, float(t)) for p, h, t in (line.rstrip("\n").split("\t") for line in f)}


def compare(before, after):
    a, b = load(before), load(after)
    when = lambda t: datetime.fromtimestamp(t).strftime("%Y-%m-%d %H:%M") if t else "?"
    added = sorted(set(b) - set(a))
    removed = sorted(set(a) - set(b))
    changed = sorted(p for p in set(a) & set(b) if a[p][0] != b[p][0])
    print(f"added {len(added)}, removed {len(removed)}, changed {len(changed)} (of {len(a)} before)")
    for label, paths, src in (("ADDED", added, b), ("REMOVED", removed, a), ("CHANGED", changed, b)):
        for p in paths:
            print(f"{label}\t{when(src[p][1])}\t{p}")


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in {"inventory", "snapshot", "compare"}:
        sys.exit(__doc__)
    cmd = sys.argv[1]
    pos, opts, skip = parse_opts(sys.argv[2:])
    if cmd == "inventory":
        exts = {e if e.startswith(".") else "." + e for e in opts.get("ext", ".py,.ipynb").lower().split(",")}
        inventory(pos[0], pos[1], exts, skip)
    elif cmd == "snapshot":
        snapshot(pos[0], pos[1], skip)
    else:
        compare(pos[0], pos[1])
