from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[1]
dst=root/'resources/fonts'
fpath='/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'
chars='0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzĄĆĘŁŃÓŚŹŻąćęłńóśźż°%:/ .-+'
def make(name,size,height,condense=1.0,chars=chars):
    font=ImageFont.truetype(fpath,size)
    # Rasterized white alpha glyph coverage, exact fixed cell baseline.
    glyphs=[]
    ascent,descent=font.getmetrics()
    for ch in chars:
        v=font.getlength(ch)
        w=max(1,int(v+1))
        im=Image.new('L',(w,ascent+descent))
        ImageDraw.Draw(im).text((0,0),ch,font=font,fill=255)
        im=im.resize((max(1,int(w*condense)),height),Image.Resampling.LANCZOS)
        glyphs.append((ch,im,max(1,int(v*condense)+1)))
    cellw=max(im.width for _,im,_ in glyphs)+2
    cols=16 if height<=30 else 6
    cellh=height+1
    atlas=Image.new('L',(cellw*cols,cellh*((len(glyphs)+cols-1)//cols)))
    lines=[]
    for i,(ch,im,adv) in enumerate(glyphs):
        x=i%cols*cellw;y=i//cols*cellh
        atlas.paste(im,(x,y))
        lines.append(f'char id={ord(ch)} x={x} y={y} width={im.width} height={height} xoffset=0 yoffset=0 xadvance={adv} page=0 chnl=15')
    atlas.save(dst/f'{name}.png')
    (dst/f'{name}.fnt').write_text(f'info face="{name}" size={size} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0\ncommon lineHeight={height} base={height-3} scaleW={atlas.width} scaleH={atlas.height} pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0\npage id=0 file="{name}.png"\nchars count={len(lines)}\n'+'\n'.join(lines)+'\n')
make('Tiny',12,13,.90)
make('Small',15,17,.91)
make('Metric',24,26,.84)
make('Clock',94,99,.77,'0123456789:')
(dst/'fonts.xml').write_text('<fonts>\n'+''.join(f'<font id="{x}" filename="{x}.fnt" antialias="true"/>\n' for x in ('Tiny','Small','Metric','Clock'))+'</fonts>')
im=Image.new('RGB',(60,60),'black');d=ImageDraw.Draw(im);d.ellipse((2,2,57,57),fill='white');d.text((30,29),'7X',font=ImageFont.truetype(fpath,24),fill='black',anchor='mm');im.save(root/'resources/drawables/icon.png')
