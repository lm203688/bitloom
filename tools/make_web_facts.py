#!/usr/bin/env python3
"""Build docs/web_facts.json from data/levels.json using the Bit Loom rules."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data", "levels.json")
OUT = os.path.join(ROOT, "docs", "web_facts.json")


def hint_at_open(lv):
    cols = lv["cols"]
    giv = lv["givens"]
    sol = lv["solution"]
    for idx, val in enumerate(giv):
        if int(val) == -1:
            r, c = divmod(idx, cols)
            return "ROW %d COL %d: SET %d." % (r + 1, c + 1, int(sol[idx]))
    return ""


def puzzle_fact(lv):
    return {
        "rows": lv["rows"],
        "cols": lv["cols"],
        "clue_count": lv["clues"],
        "blank_count": lv["blanks"],
        "par": lv["par"],
        "budget": lv["budget"],
        "hint_message": hint_at_open(lv),
        "ones": sum(int(x) for x in lv["solution"]),
    }


def main():
    d = json.load(open(DATA, encoding="utf-8"))
    levels = d["campaign"]
    daily = {x["date"]: x for x in d["daily"]}
    unlocked = {}
    for lv in levels:
        if lv.get("note"):
            unlocked[lv["note"]] = lv["index"]
    facts = {
        "title": d["meta"]["title"],
        "series": d["meta"]["series"],
        "book": d["meta"]["book"],
        "campaign_count": len(levels),
        "chapter_count": len(d["chapters"]),
        "daily_count": len(d["daily"]),
        "daily_start": d["meta"]["daily_start"],
        "daily_end": d["meta"]["daily_end"],
        "note_count": len(d["notes"]),
        "tiers": d["meta"]["tiers"],
        "chapters": d["chapters"],
        "notes": [{"id": n["id"], "kicker": n["kicker"], "title": n["title"], "unlock_pattern": unlocked.get(n["id"], 0)} for n in d["notes"]],
        "pattern1": puzzle_fact(levels[0]),
        "pattern2": puzzle_fact(levels[1]),
        "pattern8": puzzle_fact(levels[7]),
        "pattern16": puzzle_fact(levels[15]),
        "pattern46": puzzle_fact(levels[45]),
        "pattern61": puzzle_fact(levels[60]),
        "pattern90": puzzle_fact(levels[89]),
        "daily20270101": puzzle_fact(daily["2027-01-01"]),
        "daily20280101": puzzle_fact(daily["2028-01-01"]),
    }
    facts["daily20270101"]["date"] = "2027-01-01"
    facts["daily20280101"]["date"] = "2028-01-01"
    facts["par_range_campaign"] = [min(x["par"] for x in levels), max(x["par"] for x in levels)]
    facts["par_range_daily"] = [min(x["par"] for x in d["daily"]), max(x["par"] for x in d["daily"])]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="ascii") as fh:
        json.dump(facts, fh, indent=2, sort_keys=True)
        fh.write("\n")
    print("wrote", OUT)
    print(json.dumps({k: facts[k] for k in ("pattern1", "pattern2", "pattern8", "pattern16", "pattern46", "pattern61", "pattern90", "daily20270101", "daily20280101")}, indent=2))


if __name__ == "__main__":
    main()
