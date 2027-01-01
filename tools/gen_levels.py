#!/usr/bin/env python3
"""Deterministic single-source generator for Compile Errors: The Bit Loom (Book 19).

Puzzle family: Binairo / Takuzu binary parity grids.
Each board is R x C with R and C even. Every row and column holds the same
number of 0 and 1 symbols and no line contains three equal symbols in a row.
A puzzle is a set of fixed givens with exactly one completion.

Outputs data/levels.json with 90 campaign patterns, 366 daily patterns,
6 chapters and 8 press notes. Pure standard library, fixed seeds.
"""
import datetime as dt
import json
import os
import random
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
OUT = os.path.join(APP, "data", "levels.json")

CAMPAIGN_SEED = 20270131
DAILY_SEED = 20270132

# Tier ladder: rows, cols, campaign count, daily count.
TIERS = [(6, 6, 15, 122), (6, 8, 30, 122), (8, 8, 45, 122)]
CHAPTER_TITLES = [
    "First Warp",
    "Double Heddle",
    "Twill Turning",
    "Crossed Weft",
    "Tight Selvage",
    "The Final Bolt",
]
DAILY_START = dt.date(2027, 1, 1)
DAILY_END = dt.date(2028, 1, 1)

NOTES = [
    ("n01", "Warp Day", "Kestrel Looms opens before the mill bell. The pattern room smells of oiled reed and raw silk, and the first warp waits on the frame."),
    ("n02", "Double Heddle", "Two heddles lift in turn, never three together. A weft thread follows the same patience: two alike, then a change."),
    ("n03", "Twill Turning", "The loom girl marks every second pick on her slate. Half the row must lean each way, no more and no less."),
    ("n04", "Crossed Weft", "A shadow falls across the draw-boys. When one column runs rich with ones, the opposite column borrows its zeros."),
    ("n05", "Tight Selvage", "The foreman tests the cloth edge. Loose threads tell the truth faster than any tally sheet."),
    ("n06", "The Reed Room", "Behind the reeds, a ledger of patterns records which threads were fixed and which were left to the weaver."),
    ("n07", "One True Pattern", "Every cloth on the bench carries a single valid weave. Change one thread and another line must answer for it."),
    ("n08", "The Bit Loom", "The final bolt comes off the beam at dawn. Zero and one lie side by side, balanced in every row and every crossing, and the pattern holds."),
]
NOTE_UNLOCKS = [1, 12, 26, 40, 54, 68, 80, 90]


def valid_rows(cols):
    half = cols // 2
    out = []
    for mask in range(1 << cols):
        bits = tuple((mask >> (cols - 1 - c)) & 1 for c in range(cols))
        if sum(bits) != half:
            continue
        run = 1
        good = True
        for c in range(1, cols):
            if bits[c] == bits[c - 1]:
                run += 1
                if run >= 3:
                    good = False
                    break
            else:
                run = 1
        if good:
            out.append(bits)
    return out


def generate_solved(rows, cols, rng):
    """Randomized backtracking over valid row patterns."""
    patterns = valid_rows(cols)
    half_col = rows // 2
    grid = []

    def rec(r):
        if r == rows:
            return all(sum(grid[i][c] for i in range(rows)) == half_col for c in range(cols))
        cand = list(patterns)
        rng.shuffle(cand)
        for p in cand:
            if r >= 2:
                bad = False
                for c in range(cols):
                    if grid[r - 1][c] == grid[r - 2][c] == p[c]:
                        bad = True
                        break
                if bad:
                    continue
            ok = True
            remaining = rows - r - 1
            for c in range(cols):
                ones = sum(grid[i][c] for i in range(r)) + p[c]
                if ones > half_col or ones + remaining < half_col:
                    ok = False
                    break
            if not ok:
                continue
            grid.append(p)
            if rec(r + 1):
                return True
            grid.pop()
        return False

    if rec(0):
        return [grid[r][c] for r in range(rows) for c in range(cols)]
    return None


def propagate(vals, rows, cols):
    half_r = cols // 2  # per row
    half_c = rows // 2  # per column
    changed = True
    while changed:
        changed = False
        for r in range(rows):
            base = r * cols
            c0 = c1 = 0
            for c in range(cols):
                v = vals[base + c]
                if v == 0:
                    c0 += 1
                elif v == 1:
                    c1 += 1
            if c0 > half_r or c1 > half_r:
                return False
            force = -1
            if c0 == half_r:
                force = 1
            elif c1 == half_r:
                force = 0
            if force >= 0:
                for c in range(cols):
                    if vals[base + c] == -1:
                        vals[base + c] = force
                        changed = True
            for c in range(cols - 2):
                a, b, d = vals[base + c], vals[base + c + 1], vals[base + c + 2]
                if a != -1 and a == b == d:
                    return False
                if a != -1 and a == b and d == -1:
                    vals[base + c + 2] = 1 - a
                    changed = True
                elif b != -1 and b == d and a == -1:
                    vals[base + c] = 1 - b
                    changed = True
                elif a != -1 and a == d and b == -1:
                    vals[base + c + 1] = 1 - a
                    changed = True
        for c in range(cols):
            c0 = c1 = 0
            for r in range(rows):
                v = vals[r * cols + c]
                if v == 0:
                    c0 += 1
                elif v == 1:
                    c1 += 1
            if c0 > half_c or c1 > half_c:
                return False
            force = -1
            if c0 == half_c:
                force = 1
            elif c1 == half_c:
                force = 0
            if force >= 0:
                for r in range(rows):
                    idx = r * cols + c
                    if vals[idx] == -1:
                        vals[idx] = force
                        changed = True
            for r in range(rows - 2):
                a, b, d = vals[r * cols + c], vals[(r + 1) * cols + c], vals[(r + 2) * cols + c]
                if a != -1 and a == b == d:
                    return False
                if a != -1 and a == b and d == -1:
                    vals[(r + 2) * cols + c] = 1 - a
                    changed = True
                elif b != -1 and b == d and a == -1:
                    vals[r * cols + c] = 1 - b
                    changed = True
                elif a != -1 and a == d and b == -1:
                    vals[(r + 1) * cols + c] = 1 - a
                    changed = True
    return True


def count_solutions(givens, rows, cols, limit=2):
    """Count completions up to limit; returns (count, nodes)."""
    vals = list(givens)
    nodes = [0]

    def dfs(v):
        nodes[0] += 1
        if not propagate(v, rows, cols):
            return 0
        # pick blank with fewest feasible candidates
        best = -1
        best_cands = None
        for i, x in enumerate(v):
            if x != -1:
                continue
            cands = []
            for sym in (0, 1):
                trial = list(v)
                trial[i] = sym
                if propagate(trial, rows, cols):
                    cands.append(sym)
            if not cands:
                return 0
            if best_cands is None or len(cands) < len(best_cands):
                best = i
                best_cands = cands
                if len(cands) == 1:
                    break
        if best == -1:
            return 1
        total = 0
        for sym in best_cands:
            nv = list(v)
            nv[best] = sym
            total += dfs(nv)
            if total >= limit:
                return total
        return total

    if not propagate(vals, rows, cols):
        return 0, 1
    if all(x != -1 for x in vals):
        return 1, 1
    return dfs(vals), nodes[0]


def key_of(givens):
    return "".join("." if x == -1 else str(x) for x in givens)


def par_of(givens, solution):
    # clean tap count under cycle blank -> 0 -> 1 -> blank
    total = 0
    for g, s in zip(givens, solution):
        if g == -1:
            total += 1 if s == 0 else 2
    return total


def make_puzzle(rows, cols, rng):
    for attempt in range(1, 500):
        sol = generate_solved(rows, cols, rng)
        if sol is None:
            continue
        givens = list(sol)
        order = list(range(rows * cols))
        rng.shuffle(order)
        for idx in order:
            saved = givens[idx]
            givens[idx] = -1
            cnt, _ = count_solutions(givens, rows, cols, 2)
            if cnt != 1:
                givens[idx] = saved
        cnt, nodes = count_solutions(givens, rows, cols, 2)
        if cnt == 1:
            return {
                "rows": rows,
                "cols": cols,
                "givens": givens,
                "solution": sol,
                "clues": sum(1 for x in givens if x != -1),
                "blanks": sum(1 for x in givens if x == -1),
                "par": par_of(givens, sol),
                "budget": par_of(givens, sol) + 10,
                "difficulty_nodes": nodes,
                "trial": attempt,
            }
    raise RuntimeError("could not generate puzzle")


def build():
    t0 = time.time()
    rng_campaign = random.Random(CAMPAIGN_SEED)
    rng_daily = random.Random(DAILY_SEED)
    seen = set()
    report = {"campaign": [], "daily": []}
    campaign = []
    daily_pools = {}
    for ti, (rows, cols, ccount, dcount) in enumerate(TIERS):
        made = []
        trials = 0
        attempts_sum = 0
        while len(made) < ccount:
            p = make_puzzle(rows, cols, rng_campaign)
            attempts_sum += p.pop("trial")
            k = key_of(p["givens"])
            if k in seen:
                trials += 1
                continue
            seen.add(k)
            made.append(p)
            trials += 1
        made.sort(key=lambda p: (p["difficulty_nodes"], p["givens"]))
        campaign.extend((ti, p) for p in made)
        report["campaign"].append({
            "tier": ti + 1, "rows": rows, "cols": cols, "accepted": len(made),
            "generated": trials, "attempts_sum": attempts_sum,
            "par_min": min(p["par"] for p in made), "par_max": max(p["par"] for p in made),
            "clues_min": min(p["clues"] for p in made), "clues_max": max(p["clues"] for p in made),
            "nodes_min": min(p["difficulty_nodes"] for p in made), "nodes_max": max(p["difficulty_nodes"] for p in made),
        })
        pool = []
        trials = 0
        attempts_sum = 0
        while len(pool) < dcount:
            p = make_puzzle(rows, cols, rng_daily)
            attempts_sum += p.pop("trial")
            k = key_of(p["givens"])
            if k in seen:
                trials += 1
                continue
            seen.add(k)
            pool.append(p)
            trials += 1
        pool.sort(key=lambda p: (p["difficulty_nodes"], p["givens"]))
        daily_pools[ti] = pool
        report["daily"].append({
            "tier": ti + 1, "rows": rows, "cols": cols, "accepted": len(pool),
            "generated": trials, "attempts_sum": attempts_sum,
            "par_min": min(p["par"] for p in pool), "par_max": max(p["par"] for p in pool),
            "clues_min": min(p["clues"] for p in pool), "clues_max": max(p["clues"] for p in pool),
            "nodes_min": min(p["difficulty_nodes"] for p in pool), "nodes_max": max(p["difficulty_nodes"] for p in pool),
        })

    # Campaign records.
    camp_out = []
    chapter_for = [0] * 15 + [1] * 15 + [2] * 15 + [3] * 15 + [4] * 15 + [5] * 15
    note_by_index = {1: "n01", 12: "n02", 26: "n03", 40: "n04", 54: "n05", 68: "n06", 80: "n07", 90: "n08"}
    for i, (ti, p) in enumerate(campaign, start=1):
        rec = {
            "id": "pattern_%02d" % i,
            "index": i,
            "chapter": chapter_for[i - 1],
            "no": (i - 1) % 15 + 1,
            "name": "Pattern %02d" % i,
            "rows": p["rows"], "cols": p["cols"],
            "givens": p["givens"], "solution": p["solution"],
            "clues": p["clues"], "blanks": p["blanks"],
            "par": p["par"], "budget": p["budget"],
            "difficulty_nodes": p["difficulty_nodes"],
        }
        if i in note_by_index:
            rec["note"] = note_by_index[i]
        camp_out.append(rec)

    # Daily records.
    day_count = (DAILY_END - DAILY_START).days + 1
    assert day_count == 366
    cursor = {0: 0, 1: 0, 2: 0}
    daily_out = []
    for d in range(1, 367):
        ti = (d - 1) % 3
        p = daily_pools[ti][cursor[ti]]
        cursor[ti] += 1
        date = (DAILY_START + dt.timedelta(days=d - 1)).isoformat()
        daily_out.append({
            "id": "daily_" + date, "date": date, "day": d,
            "tier": ti + 1,
            "rows": p["rows"], "cols": p["cols"],
            "givens": p["givens"], "solution": p["solution"],
            "clues": p["clues"], "blanks": p["blanks"],
            "par": p["par"], "budget": p["budget"],
            "difficulty_nodes": p["difficulty_nodes"],
        })
    assert all(v == 122 for v in cursor.values())

    chapters = [{"index": i, "title": t} for i, t in enumerate(CHAPTER_TITLES)]
    notes = []
    note_kickers = ["PRESS NOTE I", "PRESS NOTE II", "PRESS NOTE III", "PRESS NOTE IV", "PRESS NOTE V", "PRESS NOTE VI", "PRESS NOTE VII", "PRESS NOTE VIII"]
    for slot, (nid, title, body) in enumerate(NOTES):
        notes.append({"id": nid, "slot": slot, "unlock_pattern": NOTE_UNLOCKS[slot], "kicker": note_kickers[slot], "title": title, "body": body})

    data = {
        "meta": {
            "title": "Compile Errors: The Bit Loom",
            "series": "Compile Errors: Volume II",
            "book": 19,
            "campaign_count": 90,
            "daily_count": 366,
            "daily_start": "2027-01-01",
            "daily_end": "2028-01-01",
            "chapter_titles": CHAPTER_TITLES,
            "tiers": [
                {"rows": r, "cols": c, "campaign": cc, "daily": dc, "daily_tier": i + 1}
                for i, (r, c, cc, dc) in enumerate(TIERS)
            ],
            "seeds": {"campaign": CAMPAIGN_SEED, "daily": DAILY_SEED},
        },
        "chapters": chapters,
        "notes": notes,
        "campaign": camp_out,
        "daily": daily_out,
    }
    return data, report, time.time() - t0


def main():
    data, report, elapsed = build()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="ascii") as f:
        json.dump(data, f, separators=(",", ":"), sort_keys=True)
    print("GEN campaign:")
    for r in report["campaign"]:
        print("  ", r)
    print("GEN daily:")
    for r in report["daily"]:
        print("  ", r)
    print("GEN OK: campaign=%d daily=%d bytes=%d elapsed=%.2fs" % (
        len(data["campaign"]), len(data["daily"]), os.path.getsize(OUT), elapsed))


if __name__ == "__main__":
    main()
