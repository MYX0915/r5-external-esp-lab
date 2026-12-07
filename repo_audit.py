"""repo_audit.py -- one-pass repository health check (ASCII output only)."""

import os
import re
import subprocess
import sys
from collections import defaultdict

ROOT = r"E:\Users\MYX\Desktop\test-game"


def git(*args):
    r = subprocess.run(["git"] + list(args), cwd=ROOT, capture_output=True,
                       text=True, encoding="utf-8", errors="replace")
    return r.stdout


def main():
    tracked = [l for l in git("ls-files").splitlines() if l.strip()]
    print(f"tracked files: {len(tracked)}")

    pat = re.compile(r"\.(exe|dll|sys|obj|pkg|pdb|zip|lib|bin|so|dylib|onnx|msi)$",
                     re.I)
    bins = [t for t in tracked if pat.search(t)]
    print(f"\n[1] tracked binaries: {len(bins)}")
    by_ext = defaultdict(list)
    for b in bins:
        by_ext[os.path.splitext(b)[1].lower()].append(b)
    for ext, items in sorted(by_ext.items(), key=lambda x: -len(x[1])):
        print(f"    {ext:6s} {len(items):3d}")
    total = 0
    for b in bins:
        p = os.path.join(ROOT, b)
        if os.path.exists(p):
            total += os.path.getsize(p)
    print(f"    total size on disk: {total / 1024 / 1024:.1f} MB")

    print("\n[2] .cmd referenced targets")
    missing = []
    for base, _dirs, files in os.walk(ROOT):
        if "\\.git" in base:
            continue
        for fn in files:
            if not fn.lower().endswith(".cmd"):
                continue
            fp = os.path.join(base, fn)
            try:
                txt = open(fp, encoding="utf-8", errors="replace").read()
            except OSError:
                continue
            for m in re.finditer(r"([\w\-.\\]+\.(?:exe|sys|dll|py|cpp|onnx))", txt):
                t = m.group(1)
                if t.startswith("%") or ":" in t:
                    continue
                cands = [os.path.join(base, t), os.path.join(ROOT, t),
                         os.path.join(base, "bin", t),
                         os.path.join(ROOT, "inject-kit", t),
                         os.path.join(base, "..", t)]
                if not any(os.path.exists(os.path.normpath(c)) for c in cands):
                    missing.append((os.path.relpath(fp, ROOT), t))
    if missing:
        for s, t in missing[:25]:
            print(f"    [MISSING] {s} -> {t}")
        print(f"    total {len(missing)}")
    else:
        print("    [OK] all targets exist")

    print("\n[3] duplicate .py (esp-dll vs bin)")
    src = os.path.join(ROOT, "inject-kit", "esp-dll")
    dst = os.path.join(ROOT, "inject-kit", "bin")
    ndup = 0
    if os.path.isdir(src) and os.path.isdir(dst):
        for fn in sorted(os.listdir(src)):
            if not fn.endswith(".py"):
                continue
            a, b = os.path.join(src, fn), os.path.join(dst, fn)
            if os.path.exists(b):
                ha = open(a, "rb").read()
                hb = open(b, "rb").read()
                state = "identical" if ha == hb else "DIFFERENT"
                print(f"    {fn:20s} {len(ha) / 1024:6.1f} KB  {state}")
                ndup += 1
    print(f"    total {ndup}")

    print("\n[4] large files on disk (>20MB)")
    big = []
    for base, _dirs, files in os.walk(ROOT):
        if "\\.git" in base:
            continue
        for fn in files:
            fp = os.path.join(base, fn)
            try:
                sz = os.path.getsize(fp)
            except OSError:
                continue
            if sz > 20 * 1024 * 1024:
                rel = os.path.relpath(fp, ROOT)
                big.append((sz, rel, rel.replace("\\", "/") in tracked))
    for sz, rel, tr in sorted(big, reverse=True):
        print(f"    {sz / 1024 / 1024:8.1f} MB  "
              f"{'tracked' if tr else 'ignored'}  {rel}")

    print("\n[5] superseded candidates")
    for name in ("yolo_esp_fast.py", "esp_detector.py"):
        for sub in ("esp-dll", "bin"):
            p = os.path.join(ROOT, "inject-kit", sub, name)
            if os.path.exists(p):
                refs = git("grep", "-l", name)
                n = len([l for l in refs.splitlines() if l.strip()])
                print(f"    inject-kit/{sub}/{name:22s} referenced by {n} file(s)")

    print("\n[6] git packfile composition")
    try:
        out = subprocess.run(["git", "count-objects", "-vH"], cwd=ROOT,
                             capture_output=True, text=True).stdout
        for line in out.splitlines():
            if "size-pack" in line or "count" in line or "in-pack" in line:
                print(f"    {line}")
    except Exception as e:
        print("    ", e)


if __name__ == "__main__":
    sys.exit(main())
