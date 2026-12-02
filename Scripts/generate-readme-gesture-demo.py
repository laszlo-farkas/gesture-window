#!/usr/bin/env python3
"""Render the README's short, illustrative Gesture Window animation."""

from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/gesture-demo.gif"
S = 2
W, H = 1100, 650
FPS = 10
CYCLE = 10.0
FONT_PATH = "/System/Library/Fonts/HelveticaNeue.ttc"

def font(size, bold=False):
    # SF/Helvetica Neue are both included with macOS; use the medium family face.
    return ImageFont.truetype(FONT_PATH, int(size * S), index=1 if bold else 0)

def rr(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(tuple(int(v * S) for v in box), radius=int(radius * S), fill=fill,
                           outline=outline, width=int(width * S))

def text(draw, xy, value, size, fill, bold=False, anchor=None):
    draw.text((int(xy[0] * S), int(xy[1] * S)), value, font=font(size, bold), fill=fill, anchor=anchor)

def smooth(value):
    value=max(0.0,min(1.0,value))
    return value*value*(3-2*value)

def between(a,b,p):
    p=smooth(p)
    return tuple(x+(y-x)*p for x,y in zip(a,b))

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
    t=(frame_no/FPS)%CYCLE
    notes_start=(125,145,470,425)
    calendar_start=(635,185,980,450)
    notes_left=(18,38,550,574)
    calendar_right=(550,38,1082,574)
    calendar_max=(18,38,1082,574)
    minimized=(645,584,667,606)

    # One continuous sequence: two desktop windows, left snap, right snap,
    # maximize the right window, then minimize it into the Dock.
    gesture,action,kind="READY","Two windows",None
    progress=0.0
    notes_box=notes_start
    calendar_box=calendar_start
    pointer=None
    if 0.8 <= t < 2.4:
        progress=(t-0.8)/1.6; kind="left"
        gesture,action="SWIPE LEFT","Snap to left half"
        notes_box=between(notes_start,notes_left,progress)
        pointer=(notes_box[0]+notes_box[2])/2,(notes_box[1]+notes_box[3])/2
    elif 2.4 <= t < 4.0:
        progress=(t-2.4)/1.6; kind="right"
        gesture,action="SWIPE RIGHT","Snap to right half"
        notes_box=notes_left
        calendar_box=between(calendar_start,calendar_right,progress)
        pointer=(calendar_box[0]+calendar_box[2])/2,(calendar_box[1]+calendar_box[3])/2
    elif 4.0 <= t < 5.6:
        progress=(t-4.0)/1.6; kind="maximize"
        gesture,action="SWIPE UP","Maximize window"
        notes_box=notes_left
        calendar_box=between(calendar_right,calendar_max,progress)
        pointer=(calendar_box[0]+95,calendar_box[1]+90)
    elif 5.6 <= t < 7.2:
        progress=(t-5.6)/1.6; kind="minimize"
        gesture,action="SWIPE DOWN","Minimize to Dock"
        notes_box=notes_left
        calendar_box=between(calendar_max,minimized,progress)
        pointer=(calendar_box[0]+90,calendar_box[1]+80)
    elif 7.2 <= t < 8.3:
        notes_box=notes_left; calendar_box=minimized
    elif t >= 8.3:
        progress=(t-8.3)/1.7; kind="reset"
        notes_box=between(notes_left,notes_start,progress)
        calendar_box=between(minimized,calendar_start,progress)

    im = Image.new("RGB", (W*S, H*S), (17, 24, 31))
    d = ImageDraw.Draw(im)
    # Stylized, macOS-inspired twilight wallpaper rather than a fake screen recording.
    for y in range(H):
        q = y / H
        c = (int(25 + 13*q), int(31 + 16*q), int(54 + 20*q))
        d.line((0, y*S, W*S, y*S), fill=c)
    glow=Image.new("RGBA",(W*S,H*S),(0,0,0,0))
    gd=ImageDraw.Draw(glow)
    gd.ellipse((500*S,-300*S,1310*S,510*S),fill=(43,128,150,155))
    gd.ellipse((-460*S,300*S,500*S,1180*S),fill=(115,71,143,145))
    gd.ellipse((180*S,340*S,890*S,1060*S),fill=(35,78,120,110))
    glow=glow.filter(ImageFilter.GaussianBlur(105*S))
    im=Image.alpha_composite(im.convert("RGBA"),glow).convert("RGB")
    d=ImageDraw.Draw(im)
    # Full-bleed virtual macOS desktop: menu bar, wallpaper, independent windows, and Dock.
    d.rectangle((0,0,W*S,30*S), fill=(19,30,39))
    text(d, (20, 15), "●", 12, (110, 211, 186), True, "lm")
    text(d, (43, 15), "Gesture Window", 14, (240, 244, 246), True, "lm")
    text(d, (550, 15), "DESKTOP", 11, (176, 195, 207), True, "mm")
    text(d, (1080, 15), "Wed  9:41 PM", 12, (220, 228, 233), False, "rm")

    app_window(d,notes_box,"Notes","notes")
    minimized_hidden=(kind=="minimize" and progress>0.88) or (7.2<=t<8.3) or (kind=="reset" and progress<0.92)
    if not minimized_hidden:
        app_window(d,calendar_box,"Calendar","calendar")
    else:
        # A compact app thumbnail in the Dock represents the minimized window.
        rr(d,(650,584,672,606),5,(225,233,238),(255,255,255),1)
        rr(d,(653,587,669,592),2,(189,202,212))
    if pointer is not None:
        px,py=pointer
        arrow=[(px,py),(px,py+21),(px+5,py+16),(px+10,py+26),(px+14,py+24),(px+9,py+14),(px+17,py+14)]
        pts=[(int(x*S),int(y*S)) for x,y in arrow]
        d.polygon(pts,fill=(255,255,255),outline=(24,36,45))
        d.line(pts+[pts[0]],fill=(24,36,45),width=2*S,joint="curve")

    # Dock at the bottom edge.
    rr(d, (383, 580, 717, 608), 14, (196, 209, 218))
    for n, col in enumerate([(77,155,238),(247,135,90),(102,194,139),(194,137,231),(238,194,77)]):
        x = 405 + n*57
        rr(d, (x, 585, x+22, 603), 6, col)

    # Lower-left touch preview with three live contact dots and swipe direction.
    rr(d, (64, 442, 328, 576), 18, (16,24,31), (126,149,164), 1)
    text(d, (82, 463), "TOUCH PREVIEW", 11, (160,179,191), True, "lm")
    rr(d, (82, 477, 190, 559), 15, (39,53,64), (94,116,130), 1)
    dx,dy = {"left":(-13,0),"right":(13,0),"maximize":(0,-20),"minimize":(0,20)}.get(kind,(0,0))
    sway = math.sin(progress*math.pi*2)*1.5
    for px,py in [(109,509),(136,509),(163,509)]:
        d.ellipse(((px+dx*smooth(progress)+sway-6)*S,(py+dy*smooth(progress)-6)*S,(px+dx*smooth(progress)+sway+6)*S,(py+dy*smooth(progress)+6)*S),
                  fill=(36,137,255), outline=(192,224,255), width=2*S)
    # Direction arrow on the preview.
    ax,ay = {"left":(-1,0),"right":(1,0),"maximize":(0,-1),"minimize":(0,1)}.get(kind,(0,0))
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

frames = [draw_frame(i) for i in range(round(FPS * CYCLE))]
# A shared palette keeps traffic lights and the blue touch dots consistent between frames.
samples=[frame.resize((220,130),Image.Resampling.BOX) for frame in frames[::5]]
palette_source=Image.new("RGB",(220,130*len(samples)))
for n,sample in enumerate(samples):
    palette_source.paste(sample,(0,n*130))
palette=palette_source.quantize(colors=256,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
indexed=[frame.quantize(palette=palette,dither=Image.Dither.NONE) for frame in frames]
indexed[0].save(OUT, save_all=True, append_images=indexed[1:], duration=1000//FPS,
                loop=0, optimize=True, disposal=2)
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
