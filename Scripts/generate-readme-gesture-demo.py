#!/usr/bin/env python3
"""Render the README's short, illustrative Gesture Window animation."""

from PIL import Image, ImageDraw, ImageFont
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/gesture-demo.gif"
S = 2
W, H = 1100, 650
FPS = 10
PHASE = 2.2
PHASES = [
    ("SWIPE LEFT", "Move to left half", "left"),
    ("SWIPE RIGHT", "Move to right half", "right"),
    ("SWIPE UP", "Maximize window", "maximize"),
    ("SWIPE DOWN", "Minimize window", "minimize"),
]
FONT_PATH = "/System/Library/Fonts/HelveticaNeue.ttc"

def font(size, bold=False):
    # SF/Helvetica Neue are both included with macOS; use the medium family face.
    return ImageFont.truetype(FONT_PATH, int(size * S), index=1 if bold else 0)

def rr(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(tuple(int(v * S) for v in box), radius=int(radius * S), fill=fill,
                           outline=outline, width=int(width * S))

def text(draw, xy, value, size, fill, bold=False, anchor=None):
    draw.text((int(xy[0] * S), int(xy[1] * S)), value, font=font(size, bold), fill=fill, anchor=anchor)

def app_window(draw, box, title, mode):
    x0,y0,x1,y1=box
    rr(draw, box, 15, (238,242,245), (255,255,255), 1)
    rr(draw, (x0,y0,x1,y0+35), 15, (226,232,237))
    for ox, c in [(18,(255,95,86)),(36,(255,190,46)),(54,(40,200,64))]:
        draw.ellipse(((x0+ox)*S,(y0+13)*S,(x0+ox+9)*S,(y0+22)*S), fill=c)
    text(draw, ((x0+x1)/2,y0+18), title, 13, (71,83,93), True, "mm")
    pad=25
    if mode == "calendar":
        text(draw,(x0+pad,y0+61),"This week",17,(37,49,59),True)
        for r in range(5):
            yy=y0+83+r*48
            if yy+34<y1:
                rr(draw,(x0+pad,yy,x1-pad,yy+34),7,(249,250,251))
                rr(draw,(x0+pad+9,yy+8,x0+pad+14,yy+26),2,(49,145,246))
                rr(draw,(x0+pad+23,yy+9,x0+pad+110,yy+15),3,(145,158,168))
                rr(draw,(x0+pad+23,yy+19,x0+pad+177,yy+25),3,(204,212,218))
    else:
        text(draw,(x0+pad,y0+61),"Notes",17,(37,49,59),True)
        for r in range(7):
            yy=y0+88+r*28
            if yy+8<y1:
                rr(draw,(x0+pad,yy,x1-pad-(r%3)*28,yy+7),4,(194,204,211))

def draw_frame(frame_no):
    t = (frame_no / FPS) % (PHASE * len(PHASES))
    idx = int(t // PHASE)
    local = (t % PHASE) / PHASE
    gesture, action, kind = PHASES[idx]
    # Brief travel, then hold the result long enough to read.
    if local < 0.36:
        progress = local / 0.36
    elif local < 0.78:
        progress = 1.0
    else:
        progress = 1.0 - (local - 0.78) / 0.22
    ease = progress * progress * (3 - 2 * progress)

    im = Image.new("RGB", (W*S, H*S), (17, 24, 31))
    d = ImageDraw.Draw(im)
    # Calm blue/teal wallpaper with a soft radial glow.
    for y in range(H):
        q = y / H
        c = (int(24 + 14*q), int(51 + 14*q), int(70 + 10*q))
        d.line((0, y*S, W*S, y*S), fill=c)
    d.ellipse((520*S, -290*S, 1290*S, 470*S), fill=(31, 83, 100))
    d.ellipse((-380*S, 350*S, 440*S, 1070*S), fill=(34, 57, 78))
    # Full-bleed virtual macOS desktop: menu bar, wallpaper, independent windows, and Dock.
    d.rectangle((0,0,W*S,30*S), fill=(19,30,39))
    text(d, (20, 15), "●", 12, (110, 211, 186), True, "lm")
    text(d, (43, 15), "Gesture Window", 14, (240, 244, 246), True, "lm")
    text(d, (1080, 15), "Wed  9:41 PM", 12, (220, 228, 233), False, "rm")

    # Active window transitions from its centered starting size to a snap target.
    start = (355, 174, 745, 432)
    targets = {
        "left": (18, 38, 550, 574),
        "right": (550, 38, 1082, 574),
        "maximize": (18, 38, 1082, 574),
        "minimize": (542, 520, 558, 532),
    }
    target = targets[kind]
    # Show the neighboring app occupying the opposite half for side-by-side snapping.
    if kind == "left":
        app_window(d, (550, 38, 1082, 574), "Calendar", "calendar")
    elif kind == "right":
        app_window(d, (18, 38, 550, 574), "Notes", "notes")
    else:
        app_window(d, (95, 116, 425, 350), "Notes", "notes")
        app_window(d, (688, 112, 1008, 335), "Calendar", "calendar")
    geom = tuple(a + (b-a)*ease for a,b in zip(start,target))
    x0,y0,x1,y1 = geom
    hidden = kind == "minimize" and progress >= 0.78
    if not hidden:
        rr(d, geom, 15, (247,248,249), (255,255,255), 1)
        rr(d, (x0,y0,x1,y0+35), 15, (235,239,243))
        for ox, c in [(18,(255,95,86)),(36,(255,190,46)),(54,(40,200,64))]:
            d.ellipse(((x0+ox)*S,(y0+13)*S,(x0+ox+9)*S,(y0+22)*S), fill=c)
        text(d, ((x0+x1)/2, y0+18), "Window", 13, (85,95,105), True, "mm")
        # A few simple content lines make the window read as an app.
        pad = min(28, (x1-x0)*0.07)
        text(d, (x0+pad, y0+62), "Your workspace", 18, (32,42,50), True)
        text(d, (x0+pad, y0+91), "Arrange windows with a three-finger swipe.", 12, (96,107,117))
        content_y = y0 + 122
        for row in range(3):
            yy = content_y + row*30
            if yy + 11 < y1-8:
                rr(d, (x0+pad, yy, x1-pad, yy+12), 5, (226,232,236))

    # Dock at the bottom edge.
    rr(d, (383, 580, 717, 608), 14, (196, 209, 218))
    for n, col in enumerate([(77,155,238),(247,135,90),(102,194,139),(194,137,231),(238,194,77)]):
        x = 405 + n*57
        rr(d, (x, 585, x+22, 603), 6, col)

    # Lower-left touch preview with three live contact dots and swipe direction.
    rr(d, (64, 442, 328, 576), 18, (16,24,31), (126,149,164), 1)
    text(d, (82, 463), "TOUCH PREVIEW", 11, (160,179,191), True, "lm")
    rr(d, (82, 477, 190, 559), 15, (39,53,64), (94,116,130), 1)
    dx,dy = {"left":(-13,0),"right":(13,0),"maximize":(0,-20),"minimize":(0,20)}[kind]
    sway = math.sin(local*math.pi*2)*2
    for px,py in [(109,509),(136,509),(163,509)]:
        d.ellipse(((px+dx*ease+sway-6)*S,(py+dy*ease-6)*S,(px+dx*ease+sway+6)*S,(py+dy*ease+6)*S),
                  fill=(36,137,255), outline=(192,224,255), width=2*S)
    # Direction arrow on the preview.
    ax,ay = {"left":(-1,0),"right":(1,0),"maximize":(0,-1),"minimize":(0,1)}[kind]
    cx,cy=136,536
    ex,ey=cx+ax*24,cy+ay*14
    d.line((cx*S,cy*S,ex*S,ey*S), fill=(77,170,255), width=3*S)
    d.polygon([((ex-5*ax+4*ay)*S,(ey-5*ay-4*ax)*S),(ex*S,ey*S),((ex-5*ax-4*ay)*S,(ey-5*ay+4*ax)*S)], fill=(77,170,255))
    text(d, (207, 499), gesture, 13, (245,248,250), True)
    text(d, (207, 523), action, 12, (160,179,191))
    # Small progress track to signal a continuous demo.
    rr(d, (207, 548, 309, 553), 3, (62,78,90))
    rr(d, (207, 548, 207+102*progress, 553), 3, (47,145,255))

    return im.resize((W,H), Image.Resampling.LANCZOS)

frames = [draw_frame(i) for i in range(round(FPS * PHASE * len(PHASES)))]
frames[0].save(OUT, save_all=True, append_images=frames[1:], duration=1000//FPS,
               loop=0, optimize=True, disposal=2)
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
