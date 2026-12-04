#!/usr/bin/env python3
"""Replay traced HorizonArt/HorizonView drawing operations at native 280×280.

Host-side lookalike, not Garmin simulator or a device photograph. Fonts and
geometry are from the built watch face; host antialias/clip semantics may differ.
"""
from pathlib import Path
import argparse
import json
import re
import subprocess
import tempfile
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
FONT_DIR=ROOT/'resources'/'fonts'

def read_font(name):
    lines=(FONT_DIR/f'{name}.fnt').read_text().splitlines()
    height=int(re.search(r'lineHeight=(\d+)',lines[1]).group(1))
    sprites=Image.open(FONT_DIR/f'{name}.png').convert('RGBA')
    glyphs={}
    for line in lines:
        if not line.startswith('char '): continue
        a={k:int(v) for k,v in re.findall(r'(\w+)=(-?\d+)',line)}
        bounds=(a['x'],a['y'],a['x']+a['width'],a['y']+a['height'])
        glyphs[chr(a['id'])]=(sprites.crop(bounds).getchannel('A'),a['xoffset'],a['yoffset'],a['xadvance'])
    return height,glyphs
FONTS={f:read_font(f) for f in ('clock','stat','small')}

def rgb(n): return ((n>>16)&255,(n>>8)&255,n&255)

def raster(ops):
    im=Image.new('RGB',(280,280))
    target=im
    xy=(0,0)
    for op,color,*a in ops:
        if op=='setClip':
            x,y,w,h=a
            xy=(x,y)
            target=im.crop((x,y,x+w,y+h))
            continue
        if op=='clearClip':
            im.paste(target,xy); target=im; xy=(0,0)
            continue
        c=rgb(color); draw=ImageDraw.Draw(target)
        if op=='drawBitmap':
            x,y,name=a
            target.paste(Image.open(ROOT/'build-landscapes'/'resources'/f'{name}.png').convert('RGB'),(x,y))
        elif op=='drawText':
            x,y,font,s,flags=a
            height,glyphs=FONTS[font]
            width=sum(glyphs[ch][3] for ch in s)
            x=float(x)-width/2; y=round(float(y)-height/2)
            for ch in s:
                mask,dx,dy,w=glyphs[ch]
                xx=round(x)+dx; yy=y+dy
                target.paste(c,(xx,yy,xx+mask.width,yy+mask.height),mask)
                x+=w
        elif op.endswith('Rectangle'):
            x,y,w,h=a; bounds=(x,y,x+w-1,y+h-1)
            if w<=0 or h<=0: continue
            if op.startswith('fill'): draw.rectangle(bounds,fill=c)
            else: draw.rectangle(bounds,outline=c)
        elif op=='fillCircle':
            x,y,r=a; draw.ellipse((x-r,y-r,x+r,y+r),fill=c)
        elif op=='drawLine': draw.line(a,fill=c,width=1)
        elif op=='fillPolygon': draw.polygon([tuple(p) for p in a[0]],fill=c)
        else: raise RuntimeError(op)
    mask=Image.new('L',(280,280),0)
    ImageDraw.Draw(mask).ellipse((0,0,279,279),fill=255)
    im.putalpha(mask)
    return im

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('destination',type=Path)
    p=parser.parse_args()
    p.destination.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        trace=Path(work)/'trace.json'
        subprocess.run(['node',str(ROOT/'tests/render_trace.cjs'),str(trace)],check=True)
        for name,ops in json.loads(trace.read_text()).items():
            im=raster(ops)
            im.save(p.destination/f'{name}.png',optimize=True)

if __name__=='__main__': main()
