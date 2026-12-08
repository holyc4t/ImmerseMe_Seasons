"""Precisely aligned faction year rail, medallions and tiny environmental particles.

These are programmatically drawn UI glyphs, not generated/painted texture art.
Requires Pillow; geometry corresponds to UI.lua's original year arc.
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
M = Path(__file__).resolve().parents[1] / "Media"
YEAR_R, YEAR_TEX = 1.36, 1.45
YEAR_FROM, YEAR_SPAN = 240, 56
PALETTES = {
    "alliance": {"shadow":"#2c2117","edge":"#72502c","metal":"#c99a47","light":"#f4d58b","inset":"#3c3424","gem":"#85c9f4"},
    "horde": {"shadow":"#231d1b","edge":"#674538","metal":"#b18160","light":"#e3b897","inset":"#342b2a","gem":"#d76148"},
}

def pt(f,r, c=512):
    a=math.radians(YEAR_FROM+YEAR_SPAN*f)
    return c+r*math.cos(a), c-r*math.sin(a)

def diamond(d,x,y,r,fill,outline=None,width=1):
    d.polygon([(x,y-r),(x+r,y),(x,y+r),(x-r,y)],fill=fill)
    if outline:
        d.line([(x,y-r),(x+r,y),(x,y+r),(x-r,y),(x,y-r)],fill=outline,width=width,joint="curve")

def rail(faction):
    p=PALETTES[faction]
    im=Image.new("RGBA",(1024,1024));d=ImageDraw.Draw(im)
    R=YEAR_R/YEAR_TEX*512
    points=lambda r:[pt(i/240,r) for i in range(241)]
    # Dark recessed channel with a bevel. A slim outer highlight and shadow
    # carry the same bronze / iron material as the player's painted frame.
    d.line(points(R),fill=(18,15,12,180),width=29,joint="curve")
    d.line(points(R),fill=p["shadow"],width=24,joint="curve")
    d.line(points(R),fill=p["metal"],width=20,joint="curve")
    d.line(points(R),fill=p["edge"],width=16,joint="curve")
    d.line(points(R),fill=p["inset"],width=11,joint="curve")
    d.line(points(R-8),fill=p["light"],width=3,joint="curve")
    d.line(points(R+8),fill=p["shadow"],width=3,joint="curve")
    # Twelve subtle engraved month divisions (approximate month boundaries,
    # the authoritative calendar/festival positions remain in Lua).
    for i in range(1,12):
        a,b=pt(i/12,R-5),pt(i/12,R+5)
        d.line([a,b],fill=p["metal"],width=2)
    for f in (0,1):
        x,y=pt(f,R);diamond(d,x,y,15,p["shadow"]);diamond(d,x,y,11,p["metal"],p["light"],2)
        diamond(d,x,y,5,p["inset"])
    im.save(M/f"yeararc_hd_{faction}.tga")

def glyph(draw,season,cx,cy,snowbound=False):
    # Icons use compact colored pictograms with a dark outline, unlike large
    # cartoon stickers. Each icon is painted in a 128px medallion.
    d=draw
    def line(points,fill,width):d.line([(cx+x,cy+y) for x,y in points],fill=fill,width=width,joint="curve")
    if season=="winter":
        for i in range(6):
            a=math.tau*i/6; x,y=math.cos(a),math.sin(a)
            p=(int(x*30),int(y*30)); q=(int(x*18),int(y*18))
            line([(0,0),p],"#446783",8);line([(0,0),p],"#dbf1ff",5)
            for sign in (-1,1):
                b=a+sign*math.pi/4
                line([q,(int(q[0]-math.cos(b)*9),int(q[1]-math.sin(b)*9))],"#bbdcee",4)
        d.ellipse((cx-5,cy-5,cx+5,cy+5),fill="#ffffff")
    elif season=="spring":
        for i in range(5):
            a=math.tau*i/5-math.pi/2;x=cx+math.cos(a)*17;y=cy+math.sin(a)*17
            d.ellipse((x-13,y-13,x+13,y+13),fill="#f1b5c4" if not snowbound else "#d3e9f4",outline="#ffe6ea",width=2)
        d.ellipse((cx-7,cy-7,cx+7,cy+7),fill="#ffe29a",outline="#ac7a35",width=2)
    elif season=="summer":
        for i in range(8):
            a=math.tau*i/8;x,y=math.cos(a),math.sin(a)
            line([(x*23,y*23),(x*32,y*32)],"#ffdb78",5)
        d.ellipse((cx-21,cy-21,cx+21,cy+21),fill="#f6b84b",outline="#ffe3a1",width=4)
        d.ellipse((cx-12,cy-12,cx+8,cy+8),fill="#ffcf69")
    else:
        pts=[(-30,-6),(-12,-9),(-19,-26),(-3,-17),(2,-31),(11,-13),(27,-20),(19,-3),(33,3),(15,14),(18,26),(-1,20),(-15,32),(-12,12),(-31,9)]
        d.polygon([(cx+x,cy+y) for x,y in pts],fill="#cc7b3d" if not snowbound else "#c6b39e",outline="#f5bf78")
        line([(-15,32),(13,-16)],"#f3c08b",4)
        line([(-4,11),(-19,-5)],"#eaa468",3);line([(4,-1),(19,5)],"#eaa468",3)

def icons(faction):
    p=PALETTES[faction]
    atlas=Image.new("RGBA",(512,256))
    for row in range(2):
        for i,season in enumerate(("winter","spring","summer","autumn")):
            # Render at 2x then downsample for clean bevel and edges.
            im=Image.new("RGBA",(256,256));d=ImageDraw.Draw(im)
            d.ellipse((15,15,241,241),fill=p["shadow"])
            d.ellipse((23,23,233,233),fill=p["metal"],outline=p["light"],width=4)
            d.ellipse((38,38,218,218),fill=p["edge"])
            d.ellipse((44,44,212,212),fill=p["inset"],outline=p["shadow"],width=5)
            d.arc((28,28,228,228),195,325,fill=p["light"],width=4)
            # Glyph is drawn at doubled scale via a separate transparent image.
            g=Image.new("RGBA",(128,128));gd=ImageDraw.Draw(g);glyph(gd,season,64,64,row==1)
            im.alpha_composite(g.resize((256,256),Image.Resampling.LANCZOS))
            atlas.paste(im.resize((128,128),Image.Resampling.LANCZOS),(128*i,128*row))
    atlas.save(M/f"yearicons_hd_{faction}.tga")

def notch():
    im=Image.new("RGBA",(64,64));d=ImageDraw.Draw(im)
    diamond(d,32,32,20,"#35291d");diamond(d,32,32,15,"#b88d4c","#f3daa3",2)
    diamond(d,32,32,7,"#fff1b9");im.save(M/"yearnotch_hd.tga")

def particles():
    # Tiny soft-edged shapes. Artwork itself stays untouched.
    for name in ("petal","leaf","pollen"):
        im=Image.new("RGBA",(128,128));d=ImageDraw.Draw(im)
        if name=="pollen":
            for r in range(45,0,-1):
                a=round(220*(1-r/46)**1.3)
                d.ellipse((64-r,64-r,64+r,64+r),fill=(255,212,105,a))
        elif name=="petal":
            d.ellipse((33,18,96,106),fill="#e6a4b6",outline="#f9d8e1",width=4)
            d.ellipse((43,22,80,89),fill="#f6becb")
            d.line([(61,98),(68,40)],fill="#ffdae3",width=3)
        else:
            d.polygon([(31,30),(56,17),(92,23),(107,42),(100,71),(78,96),(51,111),(46,86),(25,65)],fill="#bc7435",outline="#f6b86f")
            d.line([(43,111),(81,30)],fill="#f3b36c",width=5)
            d.line([(60,83),(37,59)],fill="#dd9149",width=3);d.line([(69,62),(96,49)],fill="#dd9149",width=3)
        im.resize((64,64),Image.Resampling.LANCZOS).save(M/f"season_particle_{name}.tga")

if __name__=="__main__":
    for f in PALETTES:rail(f);icons(f)
    notch();particles()
