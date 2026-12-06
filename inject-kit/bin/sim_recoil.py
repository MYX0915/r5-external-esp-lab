"""sim_recoil.py -- offline recoil compensation simulator

Replays a recorded shooting log and predicts the residual view drift for a
range of multipliers, without entering the game.

Why the naive simulator is wrong
    A common snippet computes

        comp = target
        residual = target - comp        # always 0

    which reports zero residual for every candidate. It also ignores the
    per-tick clamp, which is what actually limited compensation in practice.

Model used here
    The log records the punch series and the real view drift that happened
    while a known multiplier was applied. That gives the true recoil:

        true_drift = observed_drift + applied_effect(old_mul)

    For a candidate multiplier the predicted residual is

        residual(mul) = true_drift - applied_effect(mul)

    where applied_effect replays the same punch series through the same
    incremental accumulator AND the same per-tick clamp, so clamping is
    modelled instead of assumed away.

Usage
    python sim_recoil.py --log C:\\ProgramData\\recoil_final2.txt --old-mul 0.045
    python sim_recoil.py --log ... --plot chart.png
"""

import argparse
import sys

DEG_PER_COUNT = 0.055          # 0.022 * sens(2.5)


def load_log(path):
    """Parse the TSV written by recoil.py --log."""
    rows = []
    with open(path, "r", encoding="utf-8") as f:
        header = f.readline()
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) < 11:
                continue
            try:
                rows.append({
                    "t": float(p[0]),
                    "px": float(p[1]),      # smoothed punch pitch
                    "py": float(p[2]),      # smoothed punch yaw
                    "vp": float(p[4]),      # view pitch
                    "vy": float(p[5]),      # view yaw
                })
            except ValueError:
                continue
    return rows


def split_bursts(rows, amp_thr=0.5, gap_ms=250, min_frames=15):
    bursts = []
    cur = None
    last = -1e9
    for r in rows:
        if max(abs(r["px"]), abs(r["py"])) > amp_thr:
            if cur is not None and (r["t"] - last) > gap_ms:
                if len(cur) >= min_frames:
                    bursts.append(cur)
                cur = None
            if cur is None:
                cur = []
            cur.append(r)
            last = r["t"]
    if cur is not None and len(cur) >= min_frames:
        bursts.append(cur)
    return bursts


def applied_counts(burst, mul, maxstep, dead=0.01, axis="px"):
    """Replay the incremental accumulator and return total counts moved."""
    prev = 0.0
    total = 0.0
    for r in burst:
        p = r[axis]
        if abs(p) < dead:
            p = 0.0
        d = p - prev
        if d < 0:
            d = 0.0            # inc mode: decay never pulls the mouse back
        prev = p
        cnt = d * mul / DEG_PER_COUNT
        if cnt > maxstep:
            cnt = maxstep
        if cnt < -maxstep:
            cnt = -maxstep
        total += int(round(cnt))
    return total


def evaluate(bursts, old_mul, old_maxstep, cand_mul, cand_maxstep, axis,
             vkey, deg_to_punch):
    """Return predicted mean |residual| over the bursts, in degrees."""
    res = []
    for b in bursts:
        observed = b[-1][vkey] - b[0][vkey]
        old_cnt = applied_counts(b, old_mul, old_maxstep, axis=axis)
        cand_cnt = applied_counts(b, cand_mul, cand_maxstep, axis=axis)
        # view change produced by our own mouse movement, in degrees
        old_eff = old_cnt * DEG_PER_COUNT
        cand_eff = cand_cnt * DEG_PER_COUNT
        true_drift = observed + old_eff
        res.append(true_drift - cand_eff)
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--log", required=True)
    ap.add_argument("--old-mul", type=float, required=True,
                    help="multiplier that was active while recording")
    ap.add_argument("--old-maxstep", type=float, default=40.0)
    ap.add_argument("--maxstep", type=float, default=40.0,
                    help="clamp to simulate")
    ap.add_argument("--plot", default=None)
    ap.add_argument("--lo", type=float, default=0.0)
    ap.add_argument("--hi", type=float, default=0.15)
    ap.add_argument("--n", type=int, default=31)
    ap.add_argument("--skip", default="", help="burst indices to skip, e.g. 2 or 2,4")
    args = ap.parse_args()

    rows = load_log(args.log)
    if not rows:
        print("[!] empty log")
        return 1
    bursts = split_bursts(rows)
    if args.skip:
        drop = {int(x) for x in args.skip.split(",") if x.strip()}
        bursts = [b for i, b in enumerate(bursts, 1) if i not in drop]
        print(f"[+] skipped bursts {sorted(drop)}")
    print(f"[+] {len(rows)} samples, {len(bursts)} bursts, "
          f"deg/count {DEG_PER_COUNT}")
    if not bursts:
        print("[!] no burst found")
        return 1

    print(f"\n  old multiplier {args.old_mul}  clamp {args.old_maxstep}")
    for i, b in enumerate(bursts, 1):
        print(f"    burst {i}: {len(b)} frames, observed dVP "
              f"{b[-1]['vp'] - b[0]['vp']:+.2f}  dVY "
              f"{b[-1]['vy'] - b[0]['vy']:+.2f}")

    step = (args.hi - args.lo) / max(1, args.n - 1)
    cands = [args.lo + step * i for i in range(args.n)]

    print(f"\n  {'mul':>8} {'pitch resid':>14} {'yaw resid':>12}")
    best_p = (1e9, None)
    best_y = (1e9, None)
    curve = []
    for m in cands:
        rp = evaluate(bursts, args.old_mul, args.old_maxstep, m,
                      args.maxstep, "px", "vp", True)
        ry = evaluate(bursts, args.old_mul, args.old_maxstep, m,
                      args.maxstep, "py", "vy", True)
        mp = sum(abs(x) for x in rp) / len(rp)
        my = sum(abs(x) for x in ry) / len(ry)
        curve.append((m, mp, my))
        if mp < best_p[0]:
            best_p = (mp, m)
        if my < best_y[0]:
            best_y = (my, m)
        print(f"  {m:8.4f} {mp:14.3f} {my:12.3f}")

    print(f"\n  best pitch mul = {best_p[1]:.4f}  "
          f"(mean |residual| {best_p[0]:.3f} deg)")
    print(f"  best yaw   mul = {best_y[1]:.4f}  "
          f"(mean |residual| {best_y[0]:.3f} deg)")

    if args.plot:
        try:
            import matplotlib
            matplotlib.use("Agg")
            import matplotlib.pyplot as plt
            xs = [c[0] for c in curve]
            fig, ax = plt.subplots(figsize=(8, 4.5), dpi=120)
            ax.plot(xs, [c[1] for c in curve], label="pitch residual")
            ax.plot(xs, [c[2] for c in curve], label="yaw residual")
            ax.axvline(best_p[1], ls="--", lw=1, color="C0")
            ax.axvline(best_y[1], ls="--", lw=1, color="C1")
            ax.set_xlabel("multiplier")
            ax.set_ylabel("mean |residual| (deg)")
            ax.set_title("recoil residual vs multiplier")
            ax.grid(alpha=0.3)
            ax.legend()
            fig.tight_layout()
            fig.savefig(args.plot)
            print(f"[+] chart written to {args.plot}")
        except ImportError:
            print("[!] matplotlib not installed, skipping chart")

    return 0


if __name__ == "__main__":
    sys.exit(main())
