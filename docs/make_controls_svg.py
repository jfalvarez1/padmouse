"""Draws docs/controls.svg: a generic controller outline labelled with padmouse's default mapping.

The outline is an original, generic gamepad shape, not a drawing of any real product.
Run:  python docs/make_controls_svg.py
It checks the layout (right-angle leader lines, no overlapping text, lines, boxes or loose
line ends) and refuses to write the file if any check fails.
"""
import os
import sys
from html import escape

W, H = 1240, 1160
SANS = "Segoe UI, Helvetica, Arial, sans-serif"
MONO = "Consolas, Menlo, monospace"

KIND = {  # fill, stroke, text colour
    "mouse": ("#e3f4e8", "#2f9e57", "#14532d"),
    "move": ("#ece6fb", "#7c5cd6", "#3b2a7a"),
    "mode": ("#e3edff", "#3b6fd8", "#1e3a8a"),
    "free": ("#f3f4f6", "#9aa1ab", "#6b7280"),
}

svg = []
texts = []    # (x0, y0, x1, y1, owner) estimated text boxes
shapes = {}   # name -> (x0, y0, x1, y1) button / label boxes
leaders = []  # (name, [(x, y), ...])


def text_box(x, y, s, size, anchor="start", bold=False, mono=False):
    per = 0.62 if mono else (0.60 if bold else 0.56)
    w = len(s) * size * per
    x0 = x if anchor == "start" else x - w / 2 if anchor == "middle" else x - w
    return (x0, y - size * 0.80, x0 + w, y + size * 0.25)


def text(x, y, s, size=14, colour="#1f2328", anchor="start", bold=False, mono=False, owner=None):
    texts.append(text_box(x, y, s, size, anchor, bold, mono) + (owner,))
    weight = ' font-weight="600"' if bold else ""
    fam = MONO if mono else SANS
    svg.append(f'<text x="{x:.1f}" y="{y:.1f}" font-family="{fam}" font-size="{size}"{weight} '
               f'fill="{colour}" text-anchor="{anchor}" xml:space="preserve">{escape(s)}</text>')


def rect(x0, y0, x1, y1, fill, stroke, rx=8, sw=1.5, name=None):
    svg.append(f'<rect x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}" rx="{rx}" '
               f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')
    if name:
        shapes[name] = (x0, y0, x1, y1)


def circle(cx, cy, r, fill, stroke, name=None, sw=1.5):
    svg.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')
    if name:
        shapes[name] = (cx - r, cy - r, cx + r, cy + r)


def button_colours(kind):
    if kind == "free":
        return "#d9dce1", "#4b5563"
    return KIND[kind][0], KIND[kind][1]


# ---- page -------------------------------------------------------------------------------
svg.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="16" fill="#ffffff" stroke="#d0d7de"/>')
text(40, 52, "padmouse: default controls", 26, bold=True)
text(40, 82, "Mouse mode. In controller mode only Capture does anything; games see the controller as usual.", 15,
     "#57606a")

# ---- controller outline (generic) -------------------------------------------------------
svg.append('<path d="M 450 300 H 790 Q 840 300 850 350 L 880 530 Q 888 585 840 590 Q 805 592 785 555 '
           'L 755 500 H 485 L 455 555 Q 435 592 400 590 Q 352 585 360 530 L 390 350 Q 400 300 450 300 Z" '
           'fill="#f1f3f5" stroke="#4b5563" stroke-width="2"/>')
BODY = (352, 300, 888, 592)

# buttons: name -> kind
b = {"ZL": "free", "L": "mouse", "ZR": "free", "R": "mouse", "LSTICK": "move", "RSTICK": "move",
     "DPAD": "free", "FACE": "free", "MINUS": "free", "PLUS": "free", "CAPTURE": "mode", "HOME": "free",
     "C": "free"}

f, s = button_colours(b["ZL"]); rect(435, 256, 525, 276, f, s, 8, name="ZL")
f, s = button_colours(b["L"]); rect(425, 280, 540, 300, f, s, 8, name="L")
f, s = button_colours(b["ZR"]); rect(715, 256, 805, 276, f, s, 8, name="ZR")
f, s = button_colours(b["R"]); rect(700, 280, 815, 300, f, s, 8, name="R")
f, s = button_colours(b["LSTICK"]); circle(480, 370, 34, f, s, "LSTICK", 2)
circle(480, 370, 20, "#ffffff", s)
f, s = button_colours(b["RSTICK"]); circle(705, 455, 32, f, s, "RSTICK", 2)
circle(705, 455, 19, "#ffffff", s)
f, s = button_colours(b["DPAD"])
svg.append(f'<path d="M 538 427 H 562 V 443 H 578 V 467 H 562 V 483 H 538 V 467 H 522 V 443 H 538 Z" '
           f'fill="{f}" stroke="{s}" stroke-width="1.5"/>')
shapes["DPAD"] = (522, 427, 578, 483)
f, s = button_colours(b["FACE"])
for letter, cx, cy in (("X", 770, 338), ("A", 802, 370), ("B", 770, 402), ("Y", 738, 370)):
    circle(cx, cy, 14, f, s)
    text(cx, cy + 5, letter, 13, "#374151", "middle", bold=True, owner="FACE")
shapes["FACE"] = (724, 324, 816, 416)
f, s = button_colours(b["MINUS"]); circle(600, 340, 9, f, s, "MINUS")
text(600, 345, "−", 13, "#374151", "middle", bold=True, owner="MINUS")
f, s = button_colours(b["PLUS"]); circle(650, 340, 9, f, s, "PLUS")
text(650, 345, "+", 13, "#374151", "middle", bold=True, owner="PLUS")
f, s = button_colours(b["CAPTURE"]); rect(582, 372, 598, 388, f, s, 3, name="CAPTURE")
f, s = button_colours(b["HOME"]); circle(660, 380, 9, f, s, "HOME")
f, s = button_colours(b["C"]); circle(625, 405, 8, f, s, "C")
text(625, 409, "C", 10, "#374151", "middle", bold=True, owner="C")

# ---- labels and leader lines ------------------------------------------------------------
LX0, LX1, RX0, RX1 = 40, 330, 910, 1200


def label(name, side, cy, title, lines, kind, route):
    h = 22 + 20 * len(lines) + 4
    y0, y1 = cy - h / 2, cy + h / 2
    x0, x1 = (LX0, LX1) if side == "L" else (RX0, RX1)
    fill, stroke, tcol = KIND[kind]
    rect(x0, y0, x1, y1, fill, stroke, 10, name="label:" + name)
    text(x0 + 14, y0 + 22, title, 15, tcol, bold=True, owner="label:" + name)
    for i, line in enumerate(lines):
        text(x0 + 14, y0 + 42 + 20 * i, line, 14, tcol, owner="label:" + name)
    leaders.append((name, route))


FREE = ["free (not mapped)"]
label("MINUS", "L", 150, "−  (minus)", FREE, "free", [(600, 331), (600, 150), (330, 150)])
label("ZL", "L", 225, "ZL", FREE, "free", [(435, 266), (410, 266), (410, 225), (330, 225)])
label("L", "L", 290, "L", ["Left click (hold to drag)"], "mouse", [(425, 290), (330, 290)])
label("LSTICK", "L", 370, "Left stick", ["Move the cursor", "Press in: Ctrl+click"], "move",
      [(446, 370), (330, 370)])
label("DPAD", "L", 455, "D-pad", FREE, "free", [(522, 455), (330, 455)])
label("CAPTURE", "L", 540, "Capture", ["Toggle mouse / controller mode"], "mode",
      [(590, 388), (590, 540), (330, 540)])

label("PLUS", "R", 150, "+  (plus)", FREE, "free", [(650, 331), (650, 150), (910, 150)])
label("ZR", "R", 225, "ZR", FREE, "free", [(805, 266), (830, 266), (830, 225), (910, 225)])
label("R", "R", 290, "R", ["Right click"], "mouse", [(815, 290), (910, 290)])
label("FACE", "R", 370, "A   B   X   Y", FREE, "free", [(816, 370), (910, 370)])
label("RSTICK", "R", 455, "Right stick", ["Scroll up / down", "Scroll left / right"], "move",
      [(737, 455), (910, 455)])
label("HOME", "R", 540, "Home", FREE, "free", [(660, 389), (660, 540), (910, 540)])
label("C", "R", 610, "C", FREE, "free", [(625, 413), (625, 610), (910, 610)])

for name, pts in leaders:
    d = " ".join(f"{x},{y}" for x, y in pts)
    svg.append(f'<polyline points="{d}" fill="none" stroke="#57606a" stroke-width="1.5"/>')
    svg.append(f'<circle cx="{pts[0][0]}" cy="{pts[0][1]}" r="3" fill="#57606a"/>')

# ---- legend -----------------------------------------------------------------------------
ly = 690
lx = 40
for kind, words in (("mouse", "Mouse button"), ("move", "Cursor / scroll"), ("mode", "Mode toggle"),
                    ("free", "Free: does nothing until you map it")):
    fill, stroke, _ = KIND[kind]
    rect(lx, ly - 13, lx + 18, ly + 5, fill, stroke, 4)
    text(lx + 26, ly, words, 14)
    lx += 26 + int(len(words) * 14 * 0.56) + 34
text(40, ly + 30, "Back buttons GL and GR: free. A dot marks the button a line belongs to.", 14, "#57606a")

# ---- how to change ----------------------------------------------------------------------
cy0 = 750
rect(30, cy0, W - 30, H - 30, "#f6f8fa", "#d0d7de", 12, name="callout")
text(54, cy0 + 36, "How to change it", 19, bold=True, owner="callout")
text(54, cy0 + 64, "Right-click the padmouse tray icon → Edit settings. Change padmouse.ini, save, and padmouse", 15,
     owner="callout")
text(54, cy0 + 86, "picks it up within a second. Each line is  button = action.", 15, owner="callout")
code = [
    "[buttons]",
    "L = left_click",
    "R = right_click",
    "LSTICK = ctrl+left_click",
    "CAPTURE = toggle",
    "ZR = mouse_forward    ; add a line to map a free button",
    "",
    "[sticks]",
    "cursor = left         ; left, right or none",
    "scroll = right",
]
rect(54, cy0 + 104, 640, H - 54, "#ffffff", "#d0d7de", 8, name="codebox")
for i, line in enumerate(code):
    if line:
        text(70, cy0 + 130 + 22 * i, line, 14, "#1f2328", mono=True, owner="codebox")
notes = [
    ("Actions you can use", True),
    ("left_click  right_click  middle_click", False),
    ("mouse_back  mouse_forward  toggle", False),
    ("keys a-z, 0-9, f1-f24, enter, esc, tab,", False),
    ("space, arrows, volume_up, play_pause ...", False),
    ("combos with +:  ctrl+t   alt+tab", False),
    ("", False),
    ("Buttons: A B X Y L R ZL ZR PLUS MINUS", False),
    ("HOME CAPTURE C GL GR LSTICK RSTICK", False),
    ("UP DOWN LEFT RIGHT", False),
    ("Full list: README, section Configuration.", False),
]
for i, (line, bold) in enumerate(notes):
    if line:
        text(664, cy0 + 130 + 22 * i, line, 14, "#1f2328", bold=bold, owner="callout")


# ---- checks -----------------------------------------------------------------------------
def overlap(a, b, pad=0.0):
    return a[0] < b[2] - pad and b[0] < a[2] - pad and a[1] < b[3] - pad and b[1] < a[3] - pad


def seg_hits_box(p, q, box, pad=1.0):
    x0, y0, x1, y1 = box[0] + pad, box[1] + pad, box[2] - pad, box[3] - pad
    if p[1] == q[1]:
        lo, hi = sorted((p[0], q[0]))
        return y0 < p[1] < y1 and lo < x1 and hi > x0
    lo, hi = sorted((p[1], q[1]))
    return x0 < p[0] < x1 and lo < y1 and hi > y0


def near_edge(pt, box, tol=1.5):
    x, y = pt
    inside_x = box[0] - tol <= x <= box[2] + tol
    inside_y = box[1] - tol <= y <= box[3] + tol
    on_x = abs(x - box[0]) <= tol or abs(x - box[2]) <= tol
    on_y = abs(y - box[1]) <= tol or abs(y - box[3]) <= tol
    return (inside_x and inside_y) and (on_x or on_y)


problems = []
segs = []
for name, pts in leaders:
    for p, q in zip(pts, pts[1:]):
        if p[0] != q[0] and p[1] != q[1]:
            problems.append(f"DIAGONAL {name} {p}->{q}")
        segs.append((name, p, q))
    if not near_edge(pts[0], shapes[name], 2.5):
        problems.append(f"FLOATING-END {name} start {pts[0]} not on button {shapes[name]}")
    if not near_edge(pts[-1], shapes["label:" + name]):
        problems.append(f"FLOATING-END {name} end {pts[-1]} not on its label box")

for name, p, q in segs:
    for other, box in shapes.items():
        if other in (name, "label:" + name):
            continue
        if seg_hits_box(p, q, box):
            problems.append(f"LINE-THROUGH {name} segment {p}->{q} crosses {other}")
    for t in texts:
        if t[4] in (name, "label:" + name):
            continue
        if seg_hits_box(p, q, t[:4], pad=0):
            problems.append(f"LINE-ON-TEXT {name} segment {p}->{q} crosses text owned by {t[4]}")

for i, (n1, p1, q1) in enumerate(segs):
    for n2, p2, q2 in segs[i + 1:]:
        if n1 == n2:
            continue
        h1, h2 = p1[1] == q1[1], p2[1] == q2[1]
        if h1 and h2 and p1[1] == p2[1]:
            a, b2 = sorted((p1[0], q1[0])), sorted((p2[0], q2[0]))
            if a[0] < b2[1] and b2[0] < a[1]:
                problems.append(f"WIRE-OVERLAP {n1}/{n2} at y={p1[1]}")
        elif not h1 and not h2 and p1[0] == p2[0]:
            a, b2 = sorted((p1[1], q1[1])), sorted((p2[1], q2[1]))
            if a[0] < b2[1] and b2[0] < a[1]:
                problems.append(f"WIRE-OVERLAP {n1}/{n2} at x={p1[0]}")
        elif h1 != h2:
            hp, hq, vp, vq = (p1, q1, p2, q2) if h1 else (p2, q2, p1, q1)
            if (min(hp[0], hq[0]) < vp[0] < max(hp[0], hq[0])
                    and min(vp[1], vq[1]) < hp[1] < max(vp[1], vq[1])):
                problems.append(f"CROSSING {n1}/{n2} at ({vp[0]},{hp[1]})")

for i, t1 in enumerate(texts):
    for t2 in texts[i + 1:]:
        if overlap(t1, t2):
            problems.append(f"TEXT-OVERLAP {t1[4]} / {t2[4]} near ({t1[0]:.0f},{t1[1]:.0f})")
    for other, box in shapes.items():
        if other == t1[4]:
            continue
        if overlap(t1, box) and not (box[0] <= t1[0] and t1[2] <= box[2] and box[1] <= t1[1] and t1[3] <= box[3]):
            problems.append(f"TEXT-ON-SHAPE text of {t1[4]} partly over {other}")
    owner = shapes.get(t1[4]) if t1[4] else None
    if owner and not (owner[0] <= t1[0] and t1[2] <= owner[2] and owner[1] <= t1[1] and t1[3] <= owner[3]):
        problems.append(f"TEXT-SPILL text of {t1[4]} near ({t1[0]:.0f},{t1[1]:.0f}) sticks out of its box")
    if t1[0] < 30 or t1[2] > W - 30 or t1[1] < 10 or t1[3] > H - 10:
        problems.append(f"TEXT-OFF-PAGE near ({t1[0]:.0f},{t1[1]:.0f})")

for n1, b1 in shapes.items():
    for n2, b2 in shapes.items():
        if n1 < n2 and n1.startswith("label:") and n2.startswith("label:") and overlap(b1, b2):
            problems.append(f"BOX-OVERLAP {n1} / {n2}")
    if n1.startswith("label:") and overlap(b1, BODY):
        problems.append(f"BOX-ON-CONTROLLER {n1}")

if problems:
    print("\n".join(problems))
    print(f"{len(problems)} problem(s); controls.svg not written")
    sys.exit(1)

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "controls.svg")
with open(out, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
             f'role="img" aria-label="padmouse default controls">\n')
    fh.write("\n".join(svg))
    fh.write("\n</svg>\n")
print(f"PASS: {len(leaders)} leader lines, {len(texts)} text items, wrote {out}")
