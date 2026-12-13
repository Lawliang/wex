# shoot-app.py <name> <out-dir> [--now]: the app's side of shoot-artifact.py. Drives a running test copy
# (app.sh <name> start ...) into the artifact's shot states a01-a11 and saves window captures, cropped as the
# artifact's are (the side menu, the top bar, each card), at 2x.
#
# It waits for the fixture's shot time T (home/plan.json: start + WEX_SHOT_DELAY, about 12.5 minutes) so waits and
# task times read as the artifact's; --now shoots at once. It drives the copy only by AX and its own pid: presses
# (side-menu rows, Zone/Status, the logo, search, zone pages, task rows), focus set on a terminal, and one click
# posted to the pid for the empty-canvas tap (a05). Nothing goes to the screen or the keyboard.
#
# A copy whose window is under other windows draws only the terminals that were in view at launch: cards it pans to
# afterwards (c5-c7, a04) keep a stale frame. --raise puts its window in front first (AXRaise: no focus change, but it
# covers the screen while it shoots; untested). Without it, shoot those cards from a copy started with WEX_VIEW=c5
# (or c6, c7): fixture.py then centres the first view on that card.
import json, os, re, subprocess, sys, time
import Quartz
from PIL import Image
NAME, OUT = sys.argv[1], sys.argv[2]
NOW = '--now' in sys.argv
TOOLS = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(TOOLS, 'app.sh')
KIT = f'/private/tmp/claude-501/s/928343410144/scratchpad/wexkit/{NAME}'
RUN = open(f'{KIT}/run').read().strip()
HOME = f'{RUN}/home'
PID = int(open(f'{KIT}/pid').read().strip())
PLAN = json.load(open(f'{HOME}/plan.json'))
os.makedirs(OUT, exist_ok=True)
# The fixture's cards (fixture.py): world frame, and the title their header's AX label ends with.
CARDS = {'c1': (60, 60, 760, 760, 'side menu'), 'c2': (880, 60, 740, 700, 'sharpen'), 'c3': (120, 940, 900, 560, 'Gemini 3: self-check'),
         'c4': (1080, 940, 480, 560, 'canvas pan perf'), 'c5': (1960, 140, 740, 760, 'contacts sync'),
         'c6': (1960, 960, 740, 640, 'push fix'), 'c7': (360, 1820, 780, 480, 'custom page')}
SIDE_W, TOP = 270, (0, 0, 269, 40)  # the artifact's #side width and #top box, in window points

def ax(*args):
    return subprocess.run([APP, NAME, 'ax', *args], capture_output=True, text=True).stdout.strip()
def press(label, wait=0.4, quiet=False):
    r = ax('press', label); time.sleep(wait)
    if r != 'pressed' and not quiet: print(f'  ! press {label!r}: {r}')
    return r == 'pressed'
def window():
    best = None
    for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionAll, Quartz.kCGNullWindowID):
        if w.get('kCGWindowOwnerPID') != PID or w.get('kCGWindowLayer') != 0: continue
        b = w['kCGWindowBounds']
        if best is None or b['Width'] * b['Height'] > best[0]: best = (b['Width'] * b['Height'], w['kCGWindowNumber'], b)
    return best[1], best[2]
def shot(name):
    num, b = window()
    path = os.path.join(OUT, f'{name}.png')
    subprocess.run(['screencapture', '-x', '-o', '-l', str(num), path])
    print('  ', name)
    return path, b
def crop(src, name, box):
    path, b = src
    im = Image.open(path); s = im.width / b['Width']
    im.crop(tuple(round(v * s) for v in (box[0], box[1], box[0] + box[2], box[1] + box[3]))).save(os.path.join(OUT, f'{name}.png'))
    print('  ', name)
def zoom():
    m = re.search(r'Zoom (\d+)%', ax('tree', '6'))
    return int(m.group(1)) / 100 if m else 0.6
def card_box(card, b):
    """The card's frame in window points: its header's AX position, the fixture's size at the canvas zoom."""
    x, y, w, h, title = CARDS[card]
    found = None
    for line in ax('tree', '9').splitlines():
        m = re.match(r'\s*AX\w+ (.*), ' + re.escape(title) + r'(, Hide helpers)?(, Waiting \d+m|, Asleep)? \((-?\d+),(-?\d+) ', line)
        if m: found = (int(m.group(4)), int(m.group(5))); break
    if not found: print(f'  ! no header for {card}'); return None
    z = zoom()
    return (found[0] - b['X'], found[1] - b['Y'], w * z, h * z)
def focus_c1():
    print('  focus c1:', ax('focus', 'Search the commits about shells'))

if not NOW:
    left = PLAN['T'] - time.time()
    if left > 0:
        print(f'waiting {int(left)} s for the fixture\'s shot time (ages as the artifact\'s); --now to skip')
        time.sleep(left)
print('shooting', NAME, 'pid', PID)
if '--raise' in sys.argv: print('  raise:', ax('raise')); time.sleep(1)
else:
    num, b = window()
    above = [w['kCGWindowBounds'] for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenAboveWindow, num) if w.get('kCGWindowLayer') == 0]
    if any(a['X'] <= b['X'] and a['Y'] <= b['Y'] and a['X'] + a['Width'] >= b['X'] + b['Width'] and a['Y'] + a['Height'] >= b['Y'] + b['Height'] for a in above):
        print('  ! the window is covered: cards panned to will show stale terminals (see --raise, WEX_VIEW)')
focus_c1(); time.sleep(0.6)
a01 = shot('a01-initial')
crop(a01, 'a02-side', (0, 0, SIDE_W, a01[1]['Height']))
for c in ('c1', 'c2', 'c3', 'c4'):
    box = card_box(c, a01[1])
    if box: crop(a01, f'a10-card-{c}', box)
# c5-c7 sit outside the first view: a row press pans there (and focuses that card), then c1 takes focus back.
for c in ('c5', 'c6', 'c7'):
    press(CARDS[c][4], 1.4); focus_c1(); time.sleep(0.4)
    if c == 'c5':
        open(f'{HOME}/fake/end-e1', 'w').close(); time.sleep(0.8)  # 'Find every caller' ends: its done row stays 5 s
    s = shot(f'_pan-{c}'); box = card_box(c, s[1])
    if box: crop(s, f'a10-card-{c}', box)
    if c == 'c5':
        # a11 at once, while the done row is still there: the row press focuses c5, then its 'swift test' row opens.
        press('contacts sync', 0.6)
        r = ax('tree', '9')
        m = re.search(r'AXButton (Working, Shell, swift test.*?) \(-?\d+,-?\d+ ', r)
        if m: press(m.group(1).strip(), 0.5)
        else: print('  ! no swift test row')
        s = shot('_a11'); box = card_box('c5', s[1])
        if box: crop(s, 'a11-taskview', box)
        if m: press(m.group(1).strip(), 0.3, quiet=True)  # closes it, when its row still shows
# a03: the Status grouping.
press('Status', 0.6); s = shot('_a03'); crop(s, 'a03-side-status', (0, 0, SIDE_W, s[1]['Height'])); press('Zone', 0.4)
# a04: a row click pans to its card ('push fix').
press('push fix', 1.2); shot('a04-rowclick')
# a05: a tap on empty canvas clears the focus (the artifact taps at (1500, 950) of its page, its body at (17, 35)).
num, b = window()
print('  ', ax('click', str(b['X'] + 1483), str(b['Y'] + 915))); time.sleep(0.6)
shot('a05-nofocus')
# a06: the side menu hidden, then back.
press('Hide Side Menu', 0.7); shot('a06-hidden')
press('Show Side Menu', 0.7)
# a07: the logo toggles its tile and block forms.
press('wexLogo', 0.4); s = shot('_a07b'); crop(s, 'a07-logo-block', TOP)
press('wexLogo', 0.4); s = shot('_a07t'); crop(s, 'a07-logo-tile', TOP)
# a08: search open.
press('Search or ask', 0.8); shot('a08-search')
# a09: the wex zone page (the zone header's ⋯).
press('Search or ask', 0.4, quiet=True)  # closes search, when its button still shows
press('Open wex', 0.8); s = shot('_a09'); crop(s, 'a09-zonepage', (0, 0, SIDE_W, s[1]['Height']))
print('done:', OUT)
