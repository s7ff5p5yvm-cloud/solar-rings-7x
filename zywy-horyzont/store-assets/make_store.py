"""Generate original Connect IQ store graphics with Pillow 10+. No network."""
from pathlib import Path
import math
import sys
import random

from PIL import Image, ImageChops, ImageCms, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
SRGB = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()
NAVY = "#162c45"
SUN = "#ffc478"
CREAM = "#f4ecd8"
LAND = "#172f3d"
GREEN = "#3e6864"

def export(img, fname, **kw):
    img.save(HERE / fname, icc_profile=SRGB, optimize=True, **kw)

def landscape(draw, x, y, w, h, limited=False):
    """Original mountain/lake silhouette, coordinates relative to the frame."""
    def poly(pts, fill):
        draw.polygon([(round(x+a*w),round(y+b*h)) for a,b in pts], fill)
    def rect(a,b,c,e,fill):
        draw.rectangle((round(x+a*w),round(y+b*h),round(x+c*w),round(y+e*h)),fill)
    def moon(cx, cy, r, color):
        draw.ellipse([round(x+(cx-r)*w),round(y+cy*h-r*w),round(x+(cx+r)*w),round(y+cy*h+r*w)],fill=color)
    ridge=[(0,.57),(.082,.55),(.148,.5),(.213,.504),(.278,.455),
           (.325,.458),(.398,.39),(.463,.435),(.50,.426),(.568,.485),
           (.605,.472),(.679,.52),(.737,.508),(.795,.452),(.846,.479),
           (.887,.462),(.94,.493),(1,.484)]
    p=("#005555","#555555","#ffaa55","#555500","#005555","#000055","#005555","#ffffaa") if limited else (
        "#2e4e63","#335a69","#ffc778","#786f79","#527d80","#1b3946","#162c45","#f4bd7c")
    rect(0,0,1,1,p[0])
    rect(0,.61,1,1,p[1])
    moon(.656,.414,.126,p[2])
    poly(ridge+[(1,.69),(0,.69)],p[3])
    poly([(0,.623),(.102,.573),(.156,.599),(.229,.546),(.274,.568),
          (.381,.538),(.494,.59),(.533,.589),(.614,.629),(.715,.611),
          (.774,.634),(.839,.605),(.902,.642),(1,.628),(1,.68),(0,.685)],p[4])
    poly([(0,.63),(.079,.6),(.16,.631),(.259,.588),(.342,.606),(.421,.643),
          (.465,.636),(.519,.668),(.62,.672),(.709,.681),(.816,.662),
          (.916,.652),(1,.625),(1,.69),(.915,.7),(.819,.709),(.674,.709),
          (.512,.695),(.413,.737),(.268,.746),(.166,.718),(0,.765)],p[5])
    poly([(0,.76),(.127,.736),(.242,.767),(.315,.819),(.372,.84),(.567,.911),
          (.71,.929),(.853,.979),(1,.996),(1,1),(0,1)],p[6])
    tones=[p[7],p[2],p[4]]
    for n,(a,b,c) in enumerate([(.605,.704,.692),(.568,.724,.729),(.63,.749,.756),(.537,.777,.658),
                                 (.61,.808,.787),(.51,.845,.594),(.644,.856,.739),(.551,.888,.676)]):
        rect(a,b,c,b+.005,tones[n%3])
    def pine(cx,by,ht,span,color):
        poly([(cx,by-ht),(cx+span*.49,by-ht*.60),(cx+span*.26,by-ht*.59),
              (cx+span*.78,by-ht*.28),(cx+span*.55,by-ht*.29),(cx+span,by-ht*.065),
              (cx+span*.13,by-ht*.065),(cx+span*.13,by),(cx-span*.13,by),
              (cx-span*.13,by-ht*.06),(cx-span,by-ht*.06),(cx-span*.5,by-ht*.29),
              (cx-span*.76,by-ht*.28),(cx-span*.23,by-ht*.59),(cx-span*.45,by-ht*.58)],color)
    for args in ((.112,.787,.248,.076),(.071,.782,.194,.053),(.21,.789,.151,.049),(.273,.817,.121,.043)):
        pine(*args,p[6])

def icon(side,limited=False):
    k=1 if limited else 3
    c=Image.new("RGB",(side*k,side*k),"#000055" if limited else NAVY)
    d=ImageDraw.Draw(c)
    margin=int(side*k*.056)
    n=c.width-2*margin
    # Circle masked; solid square ensures consistent listing background.
    sc=Image.new("RGB",(n,n))
    landscape(ImageDraw.Draw(sc),0,0,n,n,limited)
    mask=Image.new("L",sc.size)
    ImageDraw.Draw(mask).ellipse((0,0,n-1,n-1),fill=255)
    c.paste(sc,(margin,margin),mask)
    c.resize((side,side),Image.Resampling.LANCZOS).save(
        HERE/("ikona-mip-128.png" if limited else "ikona-connect-iq-500.png"),
        icc_profile=SRGB,optimize=True)

def get_font(name,size):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/"+name+".ttf",size)

def spaced(draw,xy,string,font,fill,spacing):
    x,y=xy
    for ch in string:
        draw.text((x,y),ch,font=font,fill=fill)
        x+=draw.textlength(ch,font=font)+spacing

def circular_paste(dest, img, cx, cy, side):
    img=img.convert('RGB').resize((side,side),Image.Resampling.NEAREST)
    mask=Image.new("L",img.size)
    ImageDraw.Draw(mask).ellipse((0,0,side-1,side-1),fill=255)
    dest.paste(img,(cx-side//2,cy-side//2),mask)

def hero(screens):
    # Illustration is branding, not a purported screenshot.
    im=Image.new("RGB",(1440,720),NAVY)
    d=ImageDraw.Draw(im)
    d.polygon([(0,626),(239,601),(467,625),(699,592),(885,650),(1057,654),
               (1259,588),(1440,611),(1440,720),(0,720)],fill="#152840")
    for a,b,c in [(0,640,223),(271,626,396),(436,652,646),(694,627,858),(892,658,1080),(1122,637,1396)]:
        d.line((a,b,c,b),fill="#2b485b",width=1)
    d.rounded_rectangle((76,110,147,115),radius=2,fill=SUN)
    d.text((76,156),"Żywy",font=get_font("DejaVuSans-Bold",105),fill=CREAM)
    d.text((76,253),"Horyzont",font=get_font("DejaVuSans-Bold",105),fill=CREAM)
    d.text((80,405),"Pogoda i światło",font=get_font("DejaVuSans",30),fill="#bbcbd1")
    d.text((80,452),"w zmieniającym się krajobrazie",font=get_font("DejaVuSans",30),fill="#bbcbd1")
    d.line((80,553,512,553),fill="#426074",width=2)
    spaced(d,(80,580),"TARCZA ZEGARKA",get_font("DejaVuSans-Bold",16),"#ddae87",4)
    if screens:
        s=518
        d.ellipse((997-s//2-9,360-s//2-9,997+s//2+9,360+s//2+9),fill="#27495c")
        circular_paste(im,Image.open(screens[0]),997,360,s)
    else:
        s=548
        x,y=755,87
        d.ellipse((x-10,y-10,x+s+10,y+s+10),fill="#27495c")
        sc=Image.new("RGB",(s,s))
        landscape(ImageDraw.Draw(sc),0,0,s,s)
        circular_paste(im,sc,x+s//2,y+s//2,s)
    export(im,"grafika-hero-1440x720.png")

if __name__=="__main__":
    icon(500)
    icon(128,limited=True)
    hero(sys.argv[1:])
