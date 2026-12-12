# fixture.py <home> <bundle-id>: a canvas laid out like the wex artifact (zones, sub-zone, cards, a split).
import json, base64, os, sys, uuid
home, bid = sys.argv[1], sys.argv[2]
O = 50000
def U(): return str(uuid.uuid4()).upper()
def d(p):
    full = os.path.join(home, p); os.makedirs(full, exist_ok=True); return full
lt = 'projectrepos/lostty'
zones = [
 dict(id=U(), name='wex', color='blue', x=0, y=0, w=1680, h=1600, folder='~/projectrepos/lostty', brief="Mac terminal and iPhone companion on Ghostty's engine.", key='lostty'),
 dict(id=U(), name='Canvas', color='blue', parent='lostty', x=60, y=880, w=1560, h=660, folder='~/projectrepos/lostty', brief='Panning, zoom and card layout.', key='canvasz'),
 dict(id=U(), name='Berry', color='green', x=1900, y=80, w=860, h=1580, folder='~/projectrepos/berry', brief='Contacts app with an iPhone widget.', key='berry'),
 dict(id=U(), name='Website', color='orange', x=300, y=1760, w=900, h=600, folder='~/projectrepos/lostty', brief='The wex site and its Custom page.', key='web'),
]
byKey = {z['key']: z for z in zones}
cards = [
 ('c1', 60, 60, 760, 760, [('side menu', f'{lt}/.claude/worktrees/wt-7')]),
 ('c2', 880, 60, 740, 700, [('sharpen', f'{lt}/.claude/worktrees/wt-5')]),
 ('c3', 120, 940, 900, 560, [('Gemini 3: self-check', f'{lt}/.claude/worktrees/wt-7-7'), ('zsh · build', lt)]),
 ('c4', 1080, 940, 480, 560, [('canvas pan perf', f'{lt}/.claude/worktrees/wt-9')]),
 ('c5', 1960, 140, 740, 760, [('contacts sync', 'projectrepos/berry/.claude/worktrees/sync-deletes')]),
 ('c6', 1960, 960, 740, 640, [('push fix', 'projectrepos/berry/.claude/worktrees/widget-push')]),
 ('c7', 360, 1820, 780, 480, [('custom page', 'projectrepos/lostty/website')]),
 ('c8', 1500, 1820, 560, 380, [('zsh ~', '')]),
]
panes = []; out_cards = []; names = {}
for cid, x, y, w, h, ps in cards:
    views = []
    for name, rel in ps:
        pid = U(); panes.append(pid); names[pid] = (cid, name)
        views.append({'view': {'title': name, 'isUserSetTitle': True, 'pwd': d(rel) if rel else home, 'uuid': pid}})
    root = views[0] if len(views) == 1 else {'split': {'ratio': 0.5, 'direction': {'horizontal': {}}, 'left': views[0], 'right': views[1]}}
    out_cards.append({'frame': [[O + x, O + y], [w, h]], 'tree': {'version': 1, 'root': root}, 'focused': views[0]['view']['uuid']})
out_zones = []
for z in zones:
    e = {'id': z['id'], 'name': z['name'], 'color': z['color'], 'folder': z['folder'], 'brief': z['brief'],
         'frame': [[O + z['x'], O + z['y']], [z['w'], z['h']]]}
    if z.get('parent'): e['parent'] = byKey[z['parent']]['id']
    out_zones.append(e)
# The artifact's tickets, each in its zone, the ones being worked on tied to their pane.
paneOf = {f'{cid}:{i}': pid for pid, (cid, name) in names.items() for i, (n, _) in enumerate(next(c for c in cards if c[0] == cid)[5]) if n == name}
tickets = [('LT-41', 'lostty', 'Side menu', 'working', 'c1:0'), ('LT-39', 'lostty', 'Pasted prompts and Sharpen', 'review', 'c2:0'),
           ('LT-42', 'canvasz', 'wex look: self-check', 'working', 'c3:0'), ('LT-37', 'canvasz', 'Pan stutter at 30%', 'blocked', None),
           ('LT-43', 'lostty', 'Phone shows zones', 'queued', None), ('BE-12', 'berry', 'Sync deletes', 'working', 'c5:0'),
           ('BE-13', 'berry', 'Widget push', 'review', 'c6:0'), ('WE-5', 'web', 'Custom page copy', 'queued', None)]
out_tickets = [dict({'key': k, 'summary': t, 'state': st, 'zone': byKey[z]['id']}, **({'agentPane': paneOf[p]} if p else {})) for k, z, t, st, p in tickets]
saved = {'visible': True, 'zoom': 0.6, 'center': [O + 1000, O + 760], 'zones': out_zones, 'cards': out_cards, 'board': {'panels': [], 'tickets': out_tickets}}
state = base64.b64encode(json.dumps({'saved': saved}).encode()).decode()
sess = {'at': 1797066711.0, 'panes': panes, 'conversations': {},
        'windows': {'groups': [{'selected': 0, 'miniaturized': False, 'tabs': [], 'frame': [[60, 60], [1600, 1000]],
                                'canvas': {'fullscreen': False, 'state': state}}]}}
sup = d('Library/Application Support/Lostty')
json.dump(sess, open(os.path.join(sup, f'last-session-{bid}.json'), 'w'))
json.dump(names, open(os.path.join(home, 'panes.json'), 'w'), indent=1)
print('fixture ok', len(panes), 'panes')
