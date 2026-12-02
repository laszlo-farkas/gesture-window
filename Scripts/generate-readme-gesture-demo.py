#!/usr/bin/env python3
"""Render the README's short, illustrative Gesture Window animation."""

from PIL import Image, ImageDraw, ImageFont
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/gesture-demo-sketch.gif"
S = 2
W, H = 1100, 650
FPS = 20
CYCLE = 10.0
FONT_PATH = "/System/Library/Fonts/HelveticaNeue.ttc"

def font(size, bold=False):
    if size >= 17:
        return ImageFont.truetype('/System/Library/Fonts/Noteworthy.ttc', int(size*S), index=1 if bold else 0)
    return ImageFont.truetype(FONT_PATH, int(size * S), index=1 if bold else 0)

def rr(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(tuple(int(v * S) for v in box), radius=int(radius * S), fill=fill,
                           outline=None, width=int(width * S))
    if outline:
        # Stable, gently imperfect pencil strokes; no per-frame random jitter.
        x0,y0,x1,y1=box
        radius=min(radius,(x1-x0)/2,(y1-y0)/2)
        points=[]
        corners=[(x1-radius,y0+radius,-90,0),(x1-radius,y1-radius,0,90),
                 (x0+radius,y1-radius,90,180),(x0+radius,y0+radius,180,270)]
        for cx,cy,a,b in corners:
            for step in range(9):
                angle=math.radians(a+(b-a)*step/8)
                points.append((cx+radius*math.cos(angle),cy+radius*math.sin(angle)))
        points.append(points[0])
        dense=[]
        for a,b in zip(points,points[1:]):
            steps=max(1,int(math.dist(a,b)/5))
            for i in range(steps):
                q=i/steps
                dense.append((a[0]+(b[0]-a[0])*q,a[1]+(b[1]-a[1])*q))
        for stroke in range(2):
            pts=[]
            for i,(x,y) in enumerate(dense):
                wobble=0.45*math.sin(i*0.39+stroke*1.7)
                pts.append(((x+wobble+stroke*0.45)*S,(y+0.38*math.cos(i*0.31)+stroke*0.25)*S))
            if pts:
                pts.append(pts[0])
                color=outline if stroke==0 else tuple(int(v+(255-v)*0.63) for v in outline)
                draw.line(pts,fill=color,width=max(1,int((width if stroke==0 else 0.45)*S)),joint='curve')

def text(draw, xy, value, size, fill, bold=False, anchor=None):
    draw.text((int(xy[0] * S), int(xy[1] * S)), value, font=font(size, bold), fill=fill, anchor=anchor)

def smooth(value):
    value=max(0.0,min(1.0,value))
    return value*value*(3-2*value)

def between(a,b,p):
    p=smooth(p)
    return tuple(x+(y-x)*p for x,y in zip(a,b))

# Restricted editorial palette: paper, ink, and a single blue accent.
PAPER=(242,240,234)
INK=(48,51,55)
BLUE=(48,99,227)
MUTED=(132,136,140)
LINE=(217,217,212)

def app_window(canvas, box, title, mode):
    draw=ImageDraw.Draw(canvas)
    x0,y0,x1,y1=box
    # Draw the entire app at its own size, then scale it as a unit when minimizing.
    width=max(330,round(x1-x0))
    height=max(270,round(y1-y0))
    app=Image.new("RGBA",(width*S,height*S),(0,0,0,0))
    ad=ImageDraw.Draw(app)
    rr(ad,(1,1,width-2,height-2),13,(253,252,249),INK,1.5)
    ad.line((2*S,42*S,(width-3)*S,42*S),fill=LINE,width=S)
    for x in (20,36,52):
        ad.ellipse((x*S,18*S,(x+7)*S,25*S),outline=INK,width=S)
    text(ad,(width/2,23),title,12,INK,True,"mm")
    if mode == "notes":
        text(ad,(28,73),"A little more space.",24,INK,True)
        text(ad,(28,112),"Ideas for a quieter workspace",12,MUTED)
        for row,label in enumerate(("Make room for what matters", "Keep everything in view", "Move naturally")):
            y=158+row*44
            if y+24<height-20:
                rr(ad,(28,y,42,y+14),4,None,BLUE,1.5)
                text(ad,(54,y-1),label,13,INK)
                ad.line((54*S,(y+23)*S,(width-30)*S,(y+23)*S),fill=LINE,width=S)
    else:
        text(ad,(28,73),"Your week, at a glance.",23,INK,True)
        text(ad,(28,112),"MONDAY  /  DECEMBER",10,MUTED,True)
        for row,(time,label) in enumerate((("09:00","Focus time"),("11:30","Design review"),("14:00","Team catch-up"))):
            y=153+row*64
            if y+48<height-15:
                text(ad,(28,y+9),time,11,MUTED)
                rr(ad,(82,y,width-27,y+47),7,(234,239,252))
                rr(ad,(82,y,85,y+47),1,BLUE)
                text(ad,(98,y+14),label,13,INK,True)
    app=app.resize((max(1,round((x1-x0)*S)),max(1,round((y1-y0)*S))),Image.Resampling.LANCZOS)
    # Crisp offset shadow is intentionally illustrative rather than photorealistic.
    rr(draw,(x0+4,y0+5,x1+4,y1+5),13,(220,219,213))
    canvas.paste(app,(round(x0*S),round(y0*S)),app)

def draw_frame(frame_no):
    t=(frame_no/FPS)%CYCLE
    notes_start=(125,145,470,425)
    calendar_start=(635,185,980,450)
    notes_left=(18,38,550,574)
    calendar_right=(550,38,1082,574)
    calendar_max=(18,38,1082,574)
    minimized=(629,592,654,616)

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
        notes_box=between(notes_start,notes_left,(progress-0.12)/0.5)
        pointer=(notes_start[0]+notes_start[2])/2,(notes_start[1]+notes_start[3])/2
    elif 2.4 <= t < 4.0:
        progress=(t-2.4)/1.6; kind="right"
        gesture,action="SWIPE RIGHT","Snap to right half"
        notes_box=notes_left
        calendar_box=between(calendar_start,calendar_right,(progress-0.12)/0.5)
        pointer=(calendar_start[0]+calendar_start[2])/2,(calendar_start[1]+calendar_start[3])/2
    elif 4.0 <= t < 5.6:
        progress=(t-4.0)/1.6; kind="maximize"
        gesture,action="SWIPE UP","Maximize window"
        notes_box=notes_left
        calendar_box=between(calendar_right,calendar_max,(progress-0.12)/0.5)
        pointer=(calendar_right[0]+95,calendar_right[1]+90)
    elif 5.6 <= t < 7.2:
        progress=(t-5.6)/1.6; kind="minimize"
        gesture,action="SWIPE DOWN","Minimize to Dock"
        notes_box=notes_left
        calendar_box=between(calendar_max,minimized,(progress-0.12)/0.5)
        pointer=(calendar_right[0]+95,calendar_right[1]+90)
    elif 7.2 <= t < 8.3:
        notes_box=notes_left; calendar_box=minimized
    elif t >= 8.3:
        progress=(t-8.3)/1.7; kind="reset"
        notes_box=between(notes_left,notes_start,progress)
        calendar_box=between(minimized,calendar_start,progress)

    im=Image.new("RGBA",(W*S,H*S),(0,0,0,0))
    d=ImageDraw.Draw(im)

    app_window(im,notes_box,"Notes","notes")
    minimized_hidden=(kind=="minimize" and progress>0.88) or (7.2<=t<8.3)
    if not minimized_hidden:
        app_window(im,calendar_box,"Calendar","calendar")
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

    # Outlined Dock with simple drawn app symbols.
    rr(d,(416,582,684,626),14,(253,252,249),INK,1.5)
    for n in range(4):
        x=436+n*61
        rr(d,(x,592,x+25,616),6,(234,239,252) if n==1 else PAPER,INK,1)
        if n==0:
            for yy in (599,604,609):
                d.line(((x+6)*S,yy*S,(x+19)*S,yy*S),fill=INK,width=S)
        elif n==1:
            d.line(((x+5)*S,600*S,(x+20)*S,600*S),fill=BLUE,width=2*S)
            text(d,(x+12,609),"2",10,BLUE,True,"mm")
        elif n==2:
            d.ellipse(((x+7)*S,598*S,(x+18)*S,610*S),outline=INK,width=S)
        else:
            d.line(((x+6)*S,609*S,(x+12)*S,598*S,(x+19)*S,609*S),fill=INK,width=S)

    # Lower-left touch preview with three live contact dots and swipe direction.
    hud=Image.new("RGBA",im.size,(0,0,0,0))
    d=ImageDraw.Draw(hud)
    rr(d, (64, 442, 328, 576), 18, (253,252,249), INK, 1.5)
    text(d, (82, 463), "TOUCH PREVIEW", 11, MUTED, True, "lm")
    rr(d, (82, 477, 190, 559), 15, PAPER, LINE, 1)
    dx,dy = {"left":(-13,0),"right":(13,0),"maximize":(0,-20),"minimize":(0,20)}.get(kind,(0,0))
    # A quarter-second swipe followed by lift-off; contacts do not track window animation.
    swipe=smooth(progress*1.6/0.25)
    if kind in ("left","right","maximize","minimize") and progress*1.6 <= 0.3:
        for px,py in [(109,509),(136,509),(163,509)]:
            d.ellipse(((px+dx*swipe-6)*S,(py+dy*swipe-6)*S,(px+dx*swipe+6)*S,(py+dy*swipe+6)*S),
                      fill=BLUE, outline=(253,252,249), width=2*S)
    # Direction arrow on the preview.
    ax,ay = {"left":(-1,0),"right":(1,0),"maximize":(0,-1),"minimize":(0,1)}.get(kind,(0,0))
    cx,cy=136,536
    ex,ey=cx+ax*24,cy+ay*14
    d.line((cx*S,cy*S,ex*S,ey*S), fill=BLUE, width=3*S)
    d.polygon([((ex-5*ax+4*ay)*S,(ey-5*ay-4*ax)*S),(ex*S,ey*S),((ex-5*ax-4*ay)*S,(ey-5*ay+4*ax)*S)], fill=BLUE)
    text(d, (207, 499), gesture, 13, INK, True)
    text(d, (207, 523), action, 12, MUTED)

    im=im.convert("RGBA")
    im.alpha_composite(hud,(-40*S,50*S))
    return im.resize((W,H), Image.Resampling.LANCZOS)

frames = [draw_frame(i) for i in range(round(FPS * CYCLE))]
# Reserve the final palette entry for GIF's binary transparency.
samples=[frame.resize((220,130),Image.Resampling.BOX) for frame in frames[::5]]
palette_source=Image.new("RGB",(220,130*len(samples)))
for n,sample in enumerate(samples):
    palette_source.paste(sample,(0,n*130))
palette=palette_source.quantize(colors=255,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
indexed=[]
for frame in frames:
    converted=frame.convert("RGB").quantize(palette=palette,dither=Image.Dither.NONE)
    converted.paste(255,mask=frame.getchannel("A").point(lambda alpha: 255 if alpha<128 else 0))
    indexed.append(converted)
indexed[0].save(OUT, save_all=True, append_images=indexed[1:], duration=1000//FPS,
                loop=0, optimize=False, disposal=2, transparency=255, background=255)
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
