"""Prints what a terminal knows as a card, from JSON on stdin.

{"title": "What this terminal knows", "where": "wt-7 · sleep-cover",
 "rows": [{"area": "Wex rename", "did": "Lostty to Wex", "state": "done", "note": "installed"}],
 "fits": "canvas cards, task rows", "next": "keep test windows hidden?"}

state is done (✓), waiting (◐) or idea (○). Plain text: Wex's turn view
colors it by its marks; other terminals show it as it is.
"""
import json
import sys
import textwrap

MARKS = {"done": "✓", "waiting": "◐", "idea": "○"}
AREA_MAX, DID_MAX, WIDTH = 22, 40, 72


def cut(text, width):
    text = " ".join(str(text).split())
    return text if len(text) <= width else text[: width - 1] + "…"


def card(data):
    rows = data.get("rows") or []
    area = min(AREA_MAX, max([len("AREA")] + [len(cut(r.get("area", ""), AREA_MAX)) for r in rows]))
    did = min(DID_MAX, max([len("WHAT I DID")] + [len(cut(r.get("did", ""), DID_MAX)) for r in rows]))
    out = [f"● {cut(data.get('title') or 'What this terminal knows', 48)}" + (f"  {data['where']}" if data.get("where") else ""), ""]
    out.append(f"  {'AREA'.ljust(area)}  {'WHAT I DID'.ljust(did)}  STATE")
    for r in rows:
        mark = MARKS.get(r.get("state"), "○")
        note = r.get("note") or {"done": "done", "waiting": "waiting", "idea": "your call"}.get(r.get("state"), "")
        out.append(f"  {cut(r.get('area', ''), area).ljust(area)}  {cut(r.get('did', ''), did).ljust(did)}  {mark} {note}")
    for label in ("fits", "next"):
        if data.get(label):
            name = "Good fits:" if label == "fits" else "Next:"
            lines = textwrap.wrap(f"{name} {data[label]}", WIDTH - 2) or [name]
            out.append("" if label == "fits" else None)
            out.extend(f"  {line}" for line in lines)
    return "\n".join(line for line in out if line is not None)


if __name__ == "__main__":
    print(card(json.load(sys.stdin)))
