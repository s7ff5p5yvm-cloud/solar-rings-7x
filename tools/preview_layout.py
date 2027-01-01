from PIL import Image,ImageDraw
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
r=root/'resources/fonts'
fonts={}
for f in r.glob('*.fnt'):
 a={};im=Image.open(f.with_suffix('.png'))
 for l in f.read_text().splitlines():
  if l.startswith('char '):
   v={k:int(x) for k,x in re.findall(r'(\w+)=(\d+)',l)}
   a[chr(v['id'])]=(im.crop((v['x'],v['y'],v['x']+v['width'],v['y']+v['height'])),v['xadvance'])
 fonts[f.stem]=a
img=Image.new('RGB',(280,280),'white');d=ImageDraw.Draw(img)
def txt(x,y,font,s,maxw):
 for f in [font,'Small','Tiny']:
  if sum(fonts[f][c][1] for c in s)<=maxw:break
 else: f='Tiny';s='--'
 g=fonts[f];w=sum(g[c][1] for c in s);px=int(x-w/2);py=int(y-g[s[0]][0].height/2)
 for c in s:
  mask,adv=g[c];img.paste((0,0,0),(px,py,px+mask.width,py+mask.height),mask);px+=adv
def line(*xy,w=1):d.line(xy,fill='black',width=w)
def sun(x,y,up):
 for a,b,c,e in [(-13,10,13,10),(-9,8,-7,3),(-7,3,-3,0),(-3,0,3,0),(3,0,7,3),(7,3,9,8),(-15,2,-11,4),(-10,-5,-7,-2),(10,-5,7,-2),(15,2,11,4),(0,-4,0,-13)]:line(x+a,y+b,x+c,y+e,w=2)
 for dx in [-4,4]:line(x,y-13 if up else y-4,x+dx,y-9 if up else y-8,w=2)
def bar(x,y,w,h,frac,n):
 d.rectangle((x,y,x+w-1,y+h-1),outline='black')
 for i in range(int(frac*n)):
  x0=x+2+int((w-4)*i/n);x1=x+2+int((w-4)*(i+1)/n)-1
  d.rectangle((x0,y+2,x1-1,y+h-3),fill='black')
for l in [(102,8,109,30),(109,30,171,30),(171,30,178,8)]:line(*l)
for l in [(140,12,140,27),(140,12,145,16),(145,16,135,24),(135,15,145,22),(145,22,140,27)]:line(*l,w=2)
txt(140,42,'Small','1 STY',102);txt(140,60,'Small','PIĄTEK',102)
sun(64,46,True);sun(216,46,False)
txt(60,65,'Small','07:39',56);txt(220,65,'Small','15:48',56)
d.polygon([(0,56),(39,76),(18,82),(0,82)],fill='black');d.polygon([(280,56),(241,76),(262,82),(280,82)],fill='black');d.polygon([(0,145),(22,149),(9,167),(0,167)],fill='black');d.polygon([(280,145),(258,149),(271,167),(280,167)],fill='black');line(18,76,262,76);d.line([(15,149),(134,149),(140,153),(146,149),(265,149)],fill='black');txt(140,112,'Clock','10:47',239)
line(140,153,140,191);line(18,191,262,191)
d.ellipse((26,155,32,165),fill='black');d.ellipse((35,163,41,173),fill='black')
txt(40,182,'Tiny','KROKI',48);txt(92,163,'Metric','7456',88);bar(61,177,67,10,.75,12)
txt(166,161,'Tiny','TĘTNO',46);txt(213,162,'Metric','97',48);d.ellipse((238,153,248,163),fill='black');d.ellipse((246,153,256,163),fill='black');d.polygon([(238,159),(256,159),(247,169)],fill='black');txt(247,178,'Tiny','BPM',28)
d.line([(151+i*4,179+(i*7%8)) for i in range(20)],fill='black')
line(95,191,95,246);line(185,191,185,246)
txt(65,203,'Tiny','Słonecznie',59);txt(66,222,'Metric','2°C',59);txt(140,204,'Tiny','MIN INT.',84);txt(140,223,'Metric','95/150',86);bar(102,237,76,8,95/150,10)
txt(214,202,'Tiny','BODY',58);txt(214,214,'Tiny','BATTERY',58);txt(201,230,'Metric','68',30)
for a,b,c,e in [(-9,3,-8,-2),(-8,-2,-5,-6),(-3,-8,3,-8),(5,-6,8,-2),(8,-2,9,3)]:line(225+a,229+b,225+c,229+e,w=3)
d.polygon([(227,224),(221,231),(225,231),(223,238),(230,229),(226,229)],fill='black')
for l in [(95,246,86,252),(86,252,76,265),(185,246,194,252),(194,252,204,265),(95,246,185,246)]:line(*l)
txt(140,253,'Tiny','80% BATERIA',100);bar(103,260,74,6,.8,10)
import math
d.ellipse((0,0,279,279),outline='black',width=8)
for i in range(60):
 a=math.tau*i/60-math.pi/2;r=133 if i%5==0 else 136
 d.line((round(140+r*math.cos(a)),round(140+r*math.sin(a)),round(140+138*math.cos(a)),round(140+138*math.sin(a))),fill='white',width=2 if i%5==0 else 1)
mask=Image.new('L',(280,280),0);ImageDraw.Draw(mask).ellipse((0,0,279,279),fill=255)
out=Image.new('RGB',(280,280),'black');out.paste(img,mask=mask)
out.save(root/'preview-280.png');out.resize((840,840),Image.Resampling.LANCZOS).save(root/'preview-840.png')
