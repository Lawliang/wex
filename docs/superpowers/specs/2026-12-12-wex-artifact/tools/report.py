# report.py: builds report.html (dark) from report.json beside it.
# report.json: {"title", "lede", "sections": [{"name", "items": [{"name", "status": matches|close|not done,
#   "line", "artifact": "shots/a..png", "app": "shots/..png"}]}], "left": ["..."]}
import json, html, os, sys
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
data = json.load(open(os.path.join(root, 'report.json')))
chip = {'matches': ('#3FB27F', 'Matches'), 'close': ('#E0A23A', 'Close'), 'not done': ('#E5484D', 'Not done')}
e = html.escape
counts = {}
for s in data['sections']:
    for it in s['items']:
        counts[it['status']] = counts.get(it['status'], 0) + 1
out = [f"""<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>{e(data['title'])}</title>
<style>
:root{{color-scheme:dark}}body{{margin:0;background:#0C0B0E;color:#F4F1F6;font:14px/1.45 -apple-system,system-ui,sans-serif}}
main{{max-width:1500px;margin:0 auto;padding:32px 28px 80px}}h1{{font-size:24px;margin:0 0 6px}}.lede{{color:#A39CAA;margin:0 0 18px}}
.sum{{display:flex;gap:10px;margin:0 0 28px}}.sum span{{padding:4px 12px;border-radius:999px;font-weight:600;font-size:13px}}
h2{{font-size:17px;margin:34px 0 12px;color:#F4F1F6}}
.card{{background:#17151B;border:1px solid #2C2833;border-radius:12px;padding:14px 16px 16px;margin:0 0 14px}}
.hd{{display:flex;align-items:center;gap:10px;margin-bottom:4px}}.hd b{{font-size:15px}}
.chip{{font-size:11.5px;font-weight:700;padding:2px 9px;border-radius:999px}}.line{{color:#A39CAA;margin:0 0 10px}}
.pair{{display:grid;grid-template-columns:1fr 1fr;gap:12px}}.pair figure{{margin:0}}.pair figcaption{{font-size:11.5px;color:#A39CAA;margin-bottom:4px;font-weight:600}}
.pair img,.pair video,.card figure img{{width:100%;border-radius:8px;border:1px solid #2C2833;background:#000;display:block}}
.left li{{margin:4px 0}}details summary{{cursor:pointer;color:#A39CAA}}
</style></head><body><main><h1>{e(data['title'])}</h1><p class="lede">{e(data['lede'])}</p><div class="sum">"""]
for k in ['matches', 'close', 'not done']:
    c, label = chip[k]
    out.append(f'<span style="color:{c};background:{c}22">{counts.get(k, 0)} {label.lower()}</span>')
out.append('</div>')
if data.get('rounds'):
    out.append('<h2>Rounds and blind scores</h2><p class="line">Each scorer worked blind (never saw an earlier score); "held" is what measuring proved real.</p><div class="card"><table style="width:100%;border-collapse:collapse;font-size:13px">')
    out.append('<tr style="color:#A39CAA;text-align:left"><th>Area</th><th>Round</th><th>Gemini</th><th>Claude</th><th>Held up</th></tr>')
    def bar(v, c):
        if v is None: return '<span style="color:#5C5563">—</span>'
        return f'<span style="display:inline-block;width:{v*1.2:.0f}px;height:8px;border-radius:4px;background:{c};margin-right:6px;vertical-align:middle"></span>{v}'
    for r in data['rounds']:
        out.append(f'<tr style="border-top:1px solid #2C2833"><td style="padding:7px 0">{e(r["area"])}</td><td>{r["round"]}</td><td>{bar(r["gemini"], "#6FA8FF")}</td><td>{bar(r["claude"], "#E8875A")}</td><td>{e(r["held"])}</td></tr>')
    out.append('</table></div>')
def media(p):
    if not p: return '<div style="color:#A39CAA;padding:30px;text-align:center;border:1px dashed #2C2833;border-radius:8px">—</div>'
    if p.endswith(('.mp4', '.webm', '.mov')):
        return f'<video src="{e(p)}" autoplay loop muted playsinline></video>'
    return f'<img src="{e(p)}" loading="lazy">'
for s in data['sections']:
    out.append(f"<h2>{e(s['name'])}</h2>")
    for it in s['items']:
        c, label = chip[it['status']]
        out.append(f'<div class="card"><div class="hd"><b>{e(it["name"])}</b><span class="chip" style="color:{c};background:{c}22">{label}</span></div>')
        out.append(f'<p class="line">{e(it.get("line", ""))}</p>')
        if it.get('both'):
            out.append(f'<figure style="margin:0"><figcaption style="font-size:11.5px;color:#A39CAA;font-weight:600;margin-bottom:4px">{e(it.get("caption", "Artifact and app"))}</figcaption>{media(it["both"])}</figure></div>')
        else:
            out.append(f'<div class="pair"><figure><figcaption>Artifact</figcaption>{media(it.get("artifact"))}</figure><figure><figcaption>App</figcaption>{media(it.get("app"))}</figure></div></div>')
out.append('<h2>What\'s left</h2><ul class="left">' + ''.join(f'<li>{e(x)}</li>' for x in data['left']) + '</ul>')
out.append('</main></body></html>')
open(os.path.join(root, 'report.html'), 'w').write('\n'.join(out))
print('report.html written')
