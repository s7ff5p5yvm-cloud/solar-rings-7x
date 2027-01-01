from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[1]
dst=root/'resources/fonts'
fontroot=Path('/usr/share/fonts/truetype/artifacts')
barlow=fontroot/'barlow-condensed/BarlowCondensed_700Bold.ttf'
oswald=fontroot/'oswald/Oswald_700Bold.ttf'
chars='0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzĄĆĘŁŃÓŚŹŻąćęłńóśźż°%:/ .-+'
def make(name, path, size, height, xscale, chars=chars):
    font=ImageFont.truetype(str(path),size)
    # Get a shared baseline, crop the entire character set to actual ink height.
    bounds=[font.getbbox(c,anchor='ls') for c in chars if c!=' ']
    top=min(b[1] for b in bounds); bottom=max(b[3] for b in bounds)
    pad=1
    glyphs=[]
    for ch in chars:
        v=font.getlength(ch)
        w=max(1,int(v+2))
        im=Image.new('L',(w,bottom-top+2*pad))
        ImageDraw.Draw(im).text((0,pad-top),ch,font=font,fill=255,anchor='ls')
        im=im.resize((max(1,int(w*xscale)),height),Image.Resampling.LANCZOS)
        glyphs.append((ch,im,max(1,int(v*xscale)+1)))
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
    (dst/f'{name}.fnt').write_text(f'info face="{name}" size={size} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0\ncommon lineHeight={height} base={height-2} scaleW={atlas.width} scaleH={atlas.height} pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0\npage id=0 file="{name}.png"\nchars count={len(lines)}\n'+'\n'.join(lines)+'\n')
make('Tiny',barlow,13,12,1.0)
make('Small',barlow,18,16,1.0)
make('Metric',barlow,25,22,1.0)
make('Clock',oswald,101,70,0.93,'0123456789:')
(dst/'fonts.xml').write_text('<fonts>\n'+''.join(f'<font id="{x}" filename="{x}.fnt" antialias="true"/>\n' for x in ('Tiny','Small','Metric','Clock'))+'</fonts>')
im=Image.new('RGB',(60,60),'black');d=ImageDraw.Draw(im);d.ellipse((2,2,57,57),fill='white');d.text((30,29),'7X',font=ImageFont.truetype(str(oswald),24),fill='black',anchor='mm');im.save(root/'resources/drawables/icon.png')
