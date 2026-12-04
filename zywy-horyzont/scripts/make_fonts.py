#!/usr/bin/env python3
"""Regenerate the deliberately small 1-bit BMFont resources with Pillow."""
from pathlib import Path
import math
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1]
out=root/'resources'/'fonts'
out.mkdir(parents=True,exist_ok=True)
font_file='/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'

def export(name,size,charset,clock=False):
    f=ImageFont.truetype(font_file,size)
    cells=[]
    for c in charset:
        l,t,r,b=f.getbbox(c)
        advance=round(f.getlength(c))
        if clock and c.isdigit(): advance=36
        if clock and c==':': advance=22
        cells.append((c,(l,t,r,b),advance))
    top=min(t for c,(l,t,r,b),a in cells if b>t)
    bottom=max(b for c,(l,t,r,b),a in cells if b>t)
    height=bottom-top+2
    width=max(r-l for c,(l,t,r,b),a in cells)+2
    cols=16 if not clock else 11
    rows=math.ceil(len(cells)/cols)
    img=Image.new('RGBA',(width*cols, height*rows),(0,0,0,0))
    docs=[]
    for i,(c,(l,t,r,b),advance) in enumerate(cells):
        x=(i%cols)*width
        y=(i//cols)*height
        ink=Image.new('L',(max(1,r-l),max(1,b-t)),0)
        if r>l and b>t:
            ImageDraw.Draw(ink).text((-l,-t),c,font=f,fill=255)
            ink=ink.point(lambda v: 255 if v>=115 else 0)
            img.paste((255,255,255), (x,y,x+r-l,y+b-t),ink)
        xoffset=max(l,0) if not clock else (advance-(r-l))//2
        docs.append(f'char id={ord(c)} x={x} y={y} width={max(1,r-l)} height={max(1,b-t)} xoffset={xoffset} yoffset={max(0,t-top)+1} xadvance={advance} page=0 chnl=15')
    img.save(out/f'{name}.png', optimize=True)
    (out/f'{name}.fnt').write_text('\n'.join([
        f'info face="{name}" size={size} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',
        f'common lineHeight={height} base={height-1} scaleW={img.width} scaleH={img.height} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4',
        f'page id=0 file="{name}.png"',f'chars count={len(docs)}',*docs,'']),encoding='utf-8')

export('clock',55,'0123456789:',True)
chars=' %+-./0123456789:ABCDEFGHIJKLMNOPQRSTUVWXYZ°ĄĆĘŁŃÓŚŹŻ—'
export('stat',20,chars)
export('small',16,chars)
