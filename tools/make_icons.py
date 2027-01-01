from pathlib import Path
import subprocess
root=Path(__file__).resolve().parents[1]
dst=root/'resources/drawables'
source=dst/'icons';source.mkdir(exist_ok=True)
def write(name,w,h,body):
    svg=source/(name+'.svg')
    svg.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 28" width="{w}" height="{h}">{body}</svg>')
    subprocess.run(['inkscape',str(svg),'--export-filename='+str(dst/(name+'.png')),'--export-width='+str(w),'--export-height='+str(h)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
# Minimal yet expressive vector symbols with balanced stroke widths.
heart='<path fill="#000" d="M14 25C10.8 22.2 2 15.8 2 8.6 2 2.4 10.1 0.6 14 6.1 17.9 0.6 26 2.4 26 8.6 26 15.8 17.2 22.2 14 25Z"/><path d="M3.3 13.2h5.2l2.4-4.1 3.2 8.2 3.3-6.1 1.9 2h5.2" fill="none" stroke="#fff" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round"/>'
write('PulseHeart',24,23,heart)
# Two separated anatomically styled footprints; heel and sole in different parts.
foot='<g fill="#000"><g transform="translate(7.5 9.5) rotate(-23)"><path d="M-3.1-7.3C-6.3-5.8-6-1.6-4.2 1.4-3 3.4-1.5 3.5.2 2.2 2.3.8 3.8-3.8 2.1-6.1.9-7.7-1.8-8-3.1-7.3Z"/><path d="M-2.7 4.1C-5 3.9-5.7 6.9-3.5 8.9-1.3 11 1.1 8.5.6 6.5.3 5.2-.7 4.4-2.7 4.1Z"/><path d="M-4.1-3.5l5.2 1.1M-3.2-.3l3.4.7" fill="none" stroke="#fff" stroke-width="1.1" stroke-linecap="round"/></g><g transform="translate(20.3 16.8) rotate(23)"><path d="M3.1-7.3C6.3-5.8 6-1.6 4.2 1.4 3 3.4 1.5 3.5-.2 2.2-2.3.8-3.8-3.8-2.1-6.1-.9-7.7 1.8-8 3.1-7.3Z"/><path d="M2.7 4.1C5 3.9 5.7 6.9 3.5 8.9 1.3 11-1.1 8.5-.6 6.5-.3 5.2.7 4.4 2.7 4.1Z"/><path d="M4.1-3.5l-5.2 1.1M3.2-.3l-3.4.7" fill="none" stroke="#fff" stroke-width="1.1" stroke-linecap="round"/></g></g>'
write('Footprints',27,24,foot)
base='<g stroke="#000" stroke-width="1.8" fill="none" stroke-linecap="round" stroke-linejoin="round"><path d="M2 23h24M7 21a7 7 0 0 1 14 0M3.4 15.6l3.2 2M8 11l1.8 3M20 11l-1.8 3M24.6 15.6l-3.2 2"/>{arrow}</g>'
write('Sunrise',28,26,base.format(arrow='<path d="M14 11V2m-4 4 4-4 4 4"/>'))
write('Sunset',28,26,base.format(arrow='<path d="M14 2v9m-4-4 4 4 4-4"/>'))
body='<g stroke="#000" stroke-width="2.7" fill="none" stroke-linecap="butt"><path d="M3.9 19.7a11 11 0 0 1 1.8-12"/><path d="M8 5a11 11 0 0 1 12 0"/><path d="M22.3 7.7a11 11 0 0 1 1.8 12"/></g><path fill="#000" d="M16.5 7.5 9.3 15.2h4.4L11 24l8-10h-4.6z"/>'
write('BodyGauge',23,23,body)
bt='<g fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2V26l7-6.1L6.5 7m7.5-5 7 6.1L6.5 21"/></g>'
write('BtOn',17,20,bt)
write('BtOff',17,20,bt+'<path d="M3 3 25 25" stroke="#fff" stroke-width="4"/><path d="M3 3 25 25" stroke="#000" stroke-width="1.8"/>')
