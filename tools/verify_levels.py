#!/usr/bin/env python3
"""Independent verifier for Compile Errors: The Bit Loom (Book 19).

Does not import the generator. Re-derives row patterns, checks every stored
board against the Binairo rules, counts completions with a row-pattern DFS,
and cross-checks that DFS against naive 2^blanks enumeration on tiny boards.
"""
import datetime as dt
import itertools
import json
import os
import random
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
LEVELS = os.path.join(APP, "data", "levels.json")


def row_patterns(cols):
    half = cols // 2
    out = []
    for bits in itertools.product((0, 1), repeat=cols):
        if sum(bits) != half:
            continue
        if any(bits[i] == bits[i + 1] == bits[i + 2] for i in range(cols - 2)):
            continue
        out.append(bits)
    return out


def validate_board(vals, rows, cols):
    if any(v not in (0, 1) for v in vals):
        return False
    for r in range(rows):
        row = vals[r * cols:(r + 1) * cols]
        if sum(row) * 2 != cols:
            return False
        if any(row[i] == row[i + 1] == row[i + 2] for i in range(cols - 2)):
            return False
    for c in range(cols):
        col = [vals[r * cols + c] for r in range(rows)]
        if sum(col) * 2 != rows:
            return False
        if any(col[i] == col[i + 1] == col[i + 2] for i in range(rows - 2)):
            return False
    return True


def count_naive(givens, rows, cols):
    blanks = [i for i, v in enumerate(givens) if v == -1]
    total = 0
    for assign in itertools.product((0, 1), repeat=len(blanks)):
        vals = list(givens)
        for i, v in zip(blanks, assign):
            vals[i] = v
        if validate_board(vals, rows, cols):
            total += 1
    return total


def count_pattern_dfs(givens, rows, cols, limit=2):
    pats = row_patterns(cols)
    half_rows = rows // 2
    half_cols = cols // 2
    cand = []
    for r in range(rows):
        g = givens[r * cols:(r + 1) * cols]
        rowc = [p for p in pats if all(g[c] == -1 or g[c] == p[c] for c in range(cols))]
        cand.append(rowc)
    chosen = []
    col_ones = [0] * cols
    total = [0]

    def rec(r):
        if total[0] >= limit:
            return
        if r == rows:
            if all(x == half_rows for x in col_ones):
                total[0] += 1
            return
        remaining_after = rows - r - 1
        for p in cand[r]:
            ok = True
            if r >= 2:
                p1 = chosen[r - 1]
                p2 = chosen[r - 2]
                for c in range(cols):
                    if p1[c] == p2[c] == p[c]:
                        ok = False
                        break
            if not ok:
                continue
            for c in range(cols):
                v = col_ones[c] + p[c]
                if v > half_rows or v + remaining_after < half_rows:
                    ok = False
                    break
            if not ok:
                continue
            for c in range(cols):
                col_ones[c] += p[c]
            chosen.append(p)
            rec(r + 1)
            chosen.pop()
            for c in range(cols):
                col_ones[c] -= p[c]
            if total[0] >= limit:
                return

    rec(0)
    return total[0]


def selftest():
    rng = random.Random(1997)
    ok = 0
    pats = row_patterns(4)
    boards = []
    for a in pats:
        for b in pats:
            for c in pats:
                for d in pats:
                    vals = list(a + b + c + d)
                    if validate_board(vals, 4, 4):
                        boards.append(vals)
    tested = 0
    for vals in boards:
        if tested >= 30:
            break
        # blank a random subset of 1..5 cells
        k = rng.randint(1, 5)
        idxs = rng.sample(range(16), k)
        g = list(vals)
        for i in idxs:
            g[i] = -1
        n1 = count_naive(g, 4, 4)
        n2 = count_pattern_dfs(g, 4, 4, 3)
        if n1 != n2:
            raise AssertionError("selftest mismatch naive=%d dfs=%d givens=%s" % (n1, n2, g))
        tested += 1
    # Also verify explicit invalid boards count 0 on both sides.
    for _ in range(10):
        g = [rng.choice((-1, 0, 1)) for _ in range(16)]
        n1 = min(count_naive(g, 4, 4), 3)
        n2 = count_pattern_dfs(g, 4, 4, 3)
        if n1 != n2:
            raise AssertionError("selftest random mismatch naive=%d dfs=%d" % (n1, n2))
        tested += 1
    print("SELFTEST OK: independent row-pattern solver matches naive brute force on %d tiny boards" % tested)


def check_puzzle(p, kind):
    rows, cols = p["rows"], p["cols"]
    assert rows in (6, 8) and cols in (6, 8) and rows % 2 == 0 and cols % 2 == 0
    givens = p["givens"]
    sol = p["solution"]
    assert len(givens) == rows * cols and len(sol) == rows * cols
    assert all(v in (-1, 0, 1) for v in givens)
    assert all(v in (0, 1) for v in sol)
    for g, s in zip(givens, sol):
        assert g == -1 or g == s, "%s given differs from solution" % p["id"]
    assert validate_board(sol, rows, cols), "%s stored solution invalid" % p["id"]
    assert p["clues"] == sum(1 for v in givens if v != -1)
    assert p["blanks"] == sum(1 for v in givens if v == -1)
    par = sum((1 if s == 0 else 2) for g, s in zip(givens, sol) if g == -1)
    assert p["par"] == par, "%s par" % p["id"]
    assert p["budget"] == par + 10, "%s budget" % p["id"]
    cnt = count_pattern_dfs(givens, rows, cols, 2)
    assert cnt == 1, "%s solutions=%d" % (p["id"], cnt)
    key = (rows, cols, tuple(givens))
    return key


def main():
    t0 = time.time()
    selftest()
    with open(LEVELS, "r", encoding="ascii") as f:
        data = json.load(f)
    meta = data["meta"]
    assert meta["book"] == 19
    assert meta["campaign_count"] == 90 and meta["daily_count"] == 366
    assert meta["daily_start"] == "2027-01-01" and meta["daily_end"] == "2028-01-01"
    assert len(data["chapters"]) == 6 and len(data["notes"]) == 8
    assert len(data["campaign"]) == 90 and len(data["daily"]) == 366
    assert sorted(c["index"] for c in data["chapters"]) == list(range(6))
    assert sorted(n["unlock_pattern"] for n in data["notes"]) == [1, 12, 26, 40, 54, 68, 80, 90]
    seen = set()
    tiers = {1: (6, 6), 2: (6, 8), 3: (8, 8)}
    camp_tier_count = {1: 0, 2: 0, 3: 0}
    for i, p in enumerate(data["campaign"], start=1):
        assert p["index"] == i and p["id"] == "pattern_%02d" % i and p["name"] == "Pattern %02d" % i
        assert p["chapter"] == (i - 1) // 15 and p["no"] == (i - 1) % 15 + 1
        expected_tier = 1 if i <= 15 else (2 if i <= 45 else 3)
        camp_tier_count[expected_tier] += 1
        assert (p["rows"], p["cols"]) == tiers[expected_tier]
        key = check_puzzle(p, "campaign")
        assert key not in seen, "duplicate %s" % p["id"]
        seen.add(key)
    assert camp_tier_count == {1: 15, 2: 30, 3: 45}
    # campaign ordering within each tier by difficulty_nodes ascending
    for lo, hi in ((0, 15), (15, 45), (45, 90)):
        seq = [p["difficulty_nodes"] for p in data["campaign"][lo:hi]]
        assert seq == sorted(seq), "campaign tier not sorted by difficulty_nodes"
    daily_tier_count = {1: 0, 2: 0, 3: 0}
    for d, p in enumerate(data["daily"], start=1):
        date = (dt.date(2027, 1, 1) + dt.timedelta(days=d - 1)).isoformat()
        assert p["day"] == d and p["date"] == date and p["id"] == "daily_" + date
        tier = (d - 1) % 3 + 1
        assert p["tier"] == tier and (p["rows"], p["cols"]) == tiers[tier]
        daily_tier_count[tier] += 1
        key = check_puzzle(p, "daily")
        assert key not in seen, "duplicate %s" % p["id"]
        seen.add(key)
    assert daily_tier_count == {1: 122, 2: 122, 3: 122}
    assert data["daily"][-1]["date"] == dt.date(2028, 1, 1).isoformat()
    # every campaign note unlocks on the right pattern and no other
    unlocks = {p["index"]: p.get("note") for p in data["campaign"] if p.get("note")}
    assert sorted(unlocks) == [1, 12, 26, 40, 54, 68, 80, 90]
    for n in data["notes"]:
        assert unlocks[n["unlock_pattern"]] == n["id"]
    print("VERIFY OK: campaign 90/90, daily 366/366, total %d, all unique (%.2fs)" % (len(seen), time.time() - t0))


if __name__ == "__main__":
    main()
