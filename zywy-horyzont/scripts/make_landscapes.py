#!/usr/bin/env python3
"""Build indexed artwork for the 64-color Fēnix MIP panel from the originals.

All output is disposable. Only original landscape masters and optionally
skyline.json (14 equal spans across the viewport) are inputs kept in Git.
"""
from pathlib import Path
from math import exp, sin
from PIL import Image
import argparse
import json

ROOT = Path(__file__).resolve().parents[1]
W, H = 280, 118
SCENES = ('city', 'town', 'mountains', 'coast', 'fields', 'mazury', 'tatry', 'forest')
FOG_MASTER_SCENES = ()  # Keep the landmarks and crop fixed in every weather grade.
# Order: spring, summer, autumn, winter. Phase: night, dawn, day, pre-sunset, civil dusk.
# Atmosphere: normal, cloud/rain, fog, snow; 4 is the dedicated storm grade.
BASE_SKYLINES = {
    # Conservative default. Use skyline.json when the artwork silhouette varies.
    'city': [61,61,61,58,58,52,48,48,55,54,57,58,62,62],
    'town': [46,48,54,57,55,53,52,51,53,56,59,57,56,49],
    'mountains': [46,43,47,55,50,45,46,48,53,56,55,59,55,46],
    'coast': [48,57,63,64,65,66,66,66,66,66,66,66,66,66],
    'fields': [48,49,56,61,66,66,65,63,61,60,55,56,56,54],
    'mazury': [0,0,0,28,37,44,43,43,45,46,46,45,43,42],
    'tatry': [20,19,22,18,15,12,10,11,16,20,19,17,13,16],
    'forest': [13,20,16,17,18,19,25,30,30,29,25,20,19,18],
}
PALETTE = tuple((r,g,b) for r in (0,85,170,255) for g in (0,85,170,255) for b in (0,85,170,255))
# Small ordered dither, only in the picture layer. Text is crisp one-bit.
DITHER = (0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5)
PAL_LINEAR = [channel for rgb in PALETTE for channel in rgb] + [0]*(768-64*3)

def read_skyline(artdir):
    p=artdir/'skyline.json'
    encoded=json.loads(p.read_text()) if p.is_file() else {}
    for key,vals in encoded.items():
        if not isinstance(vals,list) or len(vals)!=14 or any(not isinstance(v,int) or not 0<=v<=100 for v in vals):
            raise ValueError(f'Skyline {key}: expected 14 integer cutoffs in y=0..100')
    return {**BASE_SKYLINES, **encoded}

def open_master(p):
    im=Image.open(p)
    if im.size != (W,H): raise ValueError(f'{p.name}: expected {W}×{H}, got {im.size}')
    if im.convert('RGBA').getchannel('A').getextrema() != (255,255): raise ValueError(f'{p.name}: art must be opaque')
    im=im.convert('RGB')
    return list(im.get_flattened_data() if hasattr(im,'get_flattened_data') else im.getdata())

def sstep(v):
    v=max(0.0,min(1.0,v))
    return v*v*(3.0-2.0*v)

def grade(rgb, prepared, season, phase, atmosphere, original_fog=False):
    output=bytearray(W*H)
    for i, (src, position) in enumerate(zip(rgb,prepared)):
        sr,sg,sb = src
        x,y,sky,falloff,bayer,lowmist,fog,stratum,cloud,pale = position
        luma=(sr*3+sg*5+sb*2)/10.
        tree=(1.0-sky)*max(0.0,min(1.0,(sg-sr+6)/42.0,(sg-sb+14)/40.0))
        autumn_tree=tree if tree>0 else (0.25 if sky<0.20 and sr>sg+20 and sg>sb+7 else 0)
        if season==0: # selectively warms foliage, roofs retain their color
            r,g,b=sr+tree*5,sg+tree*25,sb+tree*8
        elif season==2 and not original_fog:
            r,g,b=sr+autumn_tree*45,sg-autumn_tree*9,sb-autumn_tree*19
        elif season==3:
            winter=(0.11+0.29*stratum+0.24*tree)*max(0,min(1,(luma-27)/102))*(1-sky*0.75)
            r,g,b=sr*(1-winter)+185*winter,sg*(1-winter)+216*winter,sb*(1-winter)+241*winter
        else: r,g,b=sr,sg,sb
        if original_fog:
            # The custom illustration already contains real fog and copper
            # windows. Keep its lighting structure, rather than frosting it.
            if phase==0: r,g,b=r*0.50+1,g*0.57+3,b*0.74+12
            elif phase==2: r,g,b=r*0.97+16,g*1.05+25,b*1.02+11
            elif phase==1: r,g,b=r*0.94+6,g*1.02+10,b*1.05+7
            else: r,g,b=r*1.04+6,g*1.02+6,b+4
            if y>54 and sr>151 and sr>sg+18 and sg>sb+26:
                r+=16;g+=9
        else:
            if phase==0: # reflective MIP still needs enough contrast at night
                r,g,b=r*0.36, g*0.37+3, b*0.62+20
                r*=1-0.39*sky;g*=1-0.33*sky;b=b*(1-0.15*sky)+11*sky
                if sky<0.20 and sr>sg+13 and sg>sb+28 and sr>152:
                    r+=53;g+=32
            elif phase==4:
                # After sunset: cool light persists, but direct warm light is gone.
                r=r*0.49+5;g=g*0.52+9;b=b*0.64+23
            elif phase==1 or phase==3:
                warm=falloff * ((1.0-x) if phase==1 else x)
                if phase==1:
                    rs,gs,bs=r*0.68+125*warm+24,g*0.78+29*warm,b*0.82+20-22*warm
                else:
                    rs,gs,bs=r*0.50+200*warm+45,g*0.58+45*warm,b*0.62+24-102*warm
                r=(r*0.83+34*warm)*(1-sky)+rs*sky
                g=(g*0.77+12*warm)*(1-sky)+gs*sky
                b=(b*0.85+4)*(1-sky)+bs*sky
            elif sky>0.0:
                r=r*(1-0.15*sky)+9*sky;g=g*(1-0.06*sky)+6*sky;b=b*(1-0.04*sky)+13*sky
            elif atmosphere==0:
                r*=1.02;g*=1.02;b*=1.02
            if atmosphere==1 or atmosphere==4:
                # Clouds roll in as large coherent shallow banks, not rectilinear
                # painted bands. Storm is distinctly darker than ordinary rain;
                # the source silhouettes and foreground texture remain readable.
                over=max(sky,pale*0.72)
                l=(r*3+g*5+b*2)/10.
                if atmosphere==4:
                    mix=0.29+0.66*over
                    intensity=0.70-0.15*cloud
                    shade=l*intensity+12
                    r=r*(1-mix)+(shade*0.84+5)*mix
                    g=g*(1-mix)+(shade*0.90+8)*mix
                    b=b*(1-mix)+(shade+28)*mix
                    # A tightly graded slate sky avoids isolated turquoise
                    # channels after the Fenix's coarse RGB quantization.
                    skyblend=sstep((over-0.15)/0.67)
                    slate=max(24,min(91,67-45*cloud+(l-145)*0.13))
                    r=r*(1-skyblend)+slate*skyblend
                    g=g*(1-skyblend)+slate*skyblend
                    b=b*(1-skyblend)+(slate+60)*skyblend
                    if phase==0:
                        r*=0.80;g*=0.80;b*=0.87
                else:
                    mix=0.23+0.59*over
                    shade=l*(0.96-0.15*cloud)+4
                    r=r*(1-mix)+(shade*0.90+2)*mix
                    g=g*(1-mix)+(shade*0.96+3)*mix
                    b=b*(1-mix)+(shade+20)*mix
            elif atmosphere==2:
                mix=min(0.94,0.10+0.57*fog+0.14*lowmist+0.11*sky)
                if phase==0: tr,tg,tb=62,73,102;mix*=0.56
                elif phase==4: tr,tg,tb=67,84,124;mix*=0.86
                elif phase==1 or phase==3: tr,tg,tb=159+(falloff*21),166,187
                else: tr,tg,tb=161,177,190
                r=r*(1-mix)+tr*mix;g=g*(1-mix)+tg*mix;b=b*(1-mix)+tb*mix
            elif atmosphere==3:
                ground=max(0.05,min(0.80,0.12+0.41*stratum+(luma-45)/295.))
                mix=ground+(0.31-ground)*sky
                tr,tg,tb=217-42*sky,230-43*sky,245-40*sky
                if phase==0: tr,tg,tb=(72,101,132);mix*=0.71
                elif phase==4: tr,tg,tb=(101,115,148);mix*=0.84
                r=r*(1-mix)+tr*mix;g=g*(1-mix)+tg*mix;b=b*(1-mix)+tb*mix
        # Apply last, so fog, clouds and snow cannot bring back a bright
        # daytime sky. Keep some luminance in the mist/far buildings, and
        # preserve warm lamps in the foreground on the coarse MIP palette.
        if phase in (0,4):
            upper=max(sky,0.65*pale)
            if phase==0:
                r*=0.76-0.31*upper;g*=0.73-0.28*upper;b=b*(0.78-0.12*upper)+10*upper
            else:
                r*=0.92-0.30*upper;g*=0.91-0.26*upper;b=b*(0.91-0.16*upper)+9*upper
        bayer=42.5+(bayer-42.5)*(0.35 if original_fog else 1.0)
        ri=max(0,min(3,int((r+bayer)/85.)))
        gi=max(0,min(3,int((g+bayer)/85.)))
        bi=max(0,min(3,int((b+bayer)/85.)))
        output[i]=(ri<<4)|(gi<<2)|bi
    return output

def geom(pixels, scene):
    # The conservative skyline used by the watch should not be a color mask:
    # its 20-px sampling would introduce rectangular seams. Distinguish open
    # daylight sky by the original cyan hue, and blend rather than cut off.
    ceiling={'city':64,'krakow':74,'town':36,'town-fog':43,'mountains':37,'coast':44,'fields':41,
             'mazury':50,'mazury-fog':57,'tatry':58,'forest':50}[scene]
    result=[]
    for y in range(H):
        altitude=(1.0 if y<ceiling-4 else sstep((ceiling+2-y)/6.))
        for x in range(W):
            sr,sg,sb=pixels[y*W+x]
            sky=altitude*sstep((sb-187)/50.)*sstep((sg-134)/51.)*sstep((sb-sr-58)/84.)
            falloff=max(0.,min(1.,(y+24.)/(ceiling+8.)))
            cx=x/279.
            s=sin(cx*10.)
            lowmist=exp(-0.5*((y-(ceiling+16+6*s))/13.)**2)
            fog=max(exp(-0.5*((y-(67+4*sin(cx*5.+1.3)))/6.7)**2)*0.85,
                    exp(-0.5*((y-(96+3*s))/5.)**2)*0.94)
            stratum=max(0.,min(1.,(y-ceiling)/41.))
            bayer=42.5+(DITHER[(y%4)*4+x%4]-7.5)*(0.21+0.49*(1-sky))
            cloud=sstep(0.49+0.28*sin(cx*11.+y*0.11)+0.17*sin(cx*24.+y*0.06)+0.16*sin(y*0.23-cx*3.))
            # Pale upper clouds are not cyan, but should also darken in rain
            # and thunder; the altitude fade avoids rough masking of buildings.
            pale=sstep((ceiling-3-y)/30.)*sstep((min(sr,sg,sb)-130)/83.)*(1.0-sstep((max(sr,sg,sb)-min(sr,sg,sb)-10)/50.))
            result.append((cx,y,sky,falloff,bayer,lowmist,fog,stratum,cloud,pale))
    return result

def ordinal(scene, season, phase, atmosphere):
    return ((scene*4+season)*4+phase)*4+atmosphere

def generate(artdir,outdir):
    scenes=list(SCENES)
    if (artdir/'krakow.png').is_file(): scenes.append('krakow')
    skylines=read_skyline(artdir)
    masters={name:open_master(artdir/f'{name}.png') for name in scenes}
    fog_masters={name:open_master(artdir/f'{name}-fog.png') for name in FOG_MASTER_SCENES
                    if (artdir/f'{name}-fog.png').is_file()}
    resources=outdir/'resources'
    src=outdir/'source'
    resources.mkdir(parents=True,exist_ok=True)
    src.mkdir(exist_ok=True)
    for artifact in resources.glob('Landscape_*.png'):
        if artifact.stem.removeprefix('Landscape_').isdigit(): artifact.unlink()
    decls=['<drawables>']
    funcs=['// Generated from the packaged image variants. Do not edit.',
           'function hzPremiumResource(key) {',
           '    switch (key) {']
    for id_,scene in enumerate(scenes):
        pos=geom(masters[scene],scene)
        fog_master=fog_masters.get(scene)
        fog_pos=geom(fog_master,scene+'-fog') if fog_master else None
        for season in range(4):
            for phase in range(4):
                for atm in range(4):
                    key=ordinal(id_,season,phase,atm)
                    name=f'Landscape_{key:03}'
                    if atm==2 and fog_pos:
                        data=grade(fog_master,fog_pos,season,phase,atm,original_fog=True)
                    else:
                        data=grade(masters[scene],pos,season,phase,atm)
                    pm=Image.frombytes('P',(W,H),bytes(data))
                    pm.putpalette(PAL_LINEAR)
                    pm.save(resources/(name+'.png'),optimize=True,bits=8)
                    decls.append(f'  <bitmap id="{name}" filename="{name}.png" compress="true" dithering="none"/>')
                    funcs.append(f'        case {key}: return Rez.Drawables.{name};')
        for season in range(4):
            for phase in range(4):
                key=len(scenes)*64+id_*16+season*4+phase
                name=f'Landscape_{key:03}'
                data=grade(masters[scene],pos,season,phase,4)
                pm=Image.frombytes('P',(W,H),bytes(data))
                pm.putpalette(PAL_LINEAR)
                pm.save(resources/(name+'.png'),optimize=True,bits=8)
                decls.append(f'  <bitmap id="{name}" filename="{name}.png" compress="true" dithering="none"/>')
                funcs.append(f'        case {key}: return Rez.Drawables.{name};')
        for season in range(4):
            for atm in range(5):
                key=len(scenes)*80+id_*20+season*5+atm
                name=f'Landscape_{key:03}'
                data=grade(masters[scene],pos,season,4,atm)
                pm=Image.frombytes('P',(W,H),bytes(data))
                pm.putpalette(PAL_LINEAR)
                pm.save(resources/(name+'.png'),optimize=True,bits=8)
                decls.append(f'  <bitmap id="{name}" filename="{name}.png" compress="true" dithering="none"/>')
                funcs.append(f'        case {key}: return Rez.Drawables.{name};')
    decls.append('</drawables>')
    funcs.extend(
        ['    }','    return Rez.Drawables.Landscape_000;', '}',
         'function hzStormResourceKey(scene,season,light) {',
         f'    return {len(scenes)*64}+scene*16+season*4+light;',
         '}',
         'function hzDuskResourceKey(scene,season,atmosphere) {',
         f'    return {len(scenes)*80}+scene*20+season*5+atmosphere;',
         '}',
         'function hzPremiumScene(scene,landmark) {',
         *( [f'    if (scene==1 && landmark==1) {{ return {scenes.index("krakow")}; }}'] if 'krakow' in scenes else []),
         '    if (scene==7) { return 5; }',
         '    if (scene>=8 && scene<=9) { return scene-2; }',
         '    return scene>=1 && scene<=6 ? scene-1 : 4;',
         '}',
         'function hzPremiumSkyline(scene,isFog) {'])
    for name in fog_masters:
        funcs.append(f'    if (scene=={scenes.index(name)} && isFog) {{ return {json.dumps(skylines.get(name+"-fog",skylines[name]))}; }}')
    funcs.append('    switch(scene) {')
    for idx,sc in enumerate(scenes):
        funcs.append(f'        case {idx}: return {json.dumps(skylines.get(sc,skylines["city"]))};')
    funcs+=['    }', f'    return {json.dumps(skylines["fields"])};', '}']
    (resources/'landscapes.xml').write_text('\n'.join(decls)+'\n')
    (src/'HorizonPremiumAssets.mc').write_text('\n'.join(funcs)+'\n')
    print(f'Generated {len(scenes)*100} indexed bitmaps from {len(scenes)} landscapes'
          f' ({sum(p.stat().st_size for p in resources.glob("*.png"))} PNG bytes)')

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--assets', type=Path, default=ROOT/'resources'/'landscapes')
    parser.add_argument('--output', type=Path, default=ROOT/'build-landscapes')
    p=parser.parse_args()
    generate(p.assets,p.output)

if __name__=='__main__': main()
