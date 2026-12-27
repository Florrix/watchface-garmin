"""Rendert die Bilder für den Connect-IQ-Store nach store/. Rechnet das Layout aus KlarView.mc nach."""
import re,sys
import numpy as np
from PIL import Image,ImageDraw
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','')
K={k:int(v,0) for k,v in re.findall(r'const (\w+) = (0x\w+|\d+);',open(R+'source/KlarView.mc').read())}
def rgb(c): return (c>>16,c>>8&255,c&255)
class F:
    def __init__(s,n):
        s.im=Image.open(R+f'resources/fonts/{n}.png');s.g={}
        for l in open(R+f'resources/fonts/{n}.fnt'):
            if l.startswith('char '): d={k:int(v) for k,v in re.findall(r'(\w+)=(-?\d+)',l)};s.g[d['id']]=d
    def w(s,t): return sum(s.g[ord(c)]['xadvance'] for c in t)
fo={n:F(n) for n in 'time_bold time_mid time_light temp value small weather icons'.split()}
def text(im,x,y,f,t,c):
    for ch in t:
        g=fo[f].g[ord(ch)];m=fo[f].im.crop((g['x'],g['y'],g['x']+g['width'],g['y']+g['height']))
        im.paste(rgb(c),(x+g['xoffset'],y+g['yoffset']),m);x+=g['xadvance']
def it(im,cx,cy,fi,hi,i,ci,f,h,t,c,gap):
    wi=fo[fi].w(i);x=cx-(wi+gap+fo[f].w(t))//2
    text(im,x,cy-hi//2,fi,i,ci);text(im,x+wi+gap,cy-h//2,f,t,c)
TS='.'
def face(hh,mm,temp,icon,ic,steps,bat,hr,scene,old=None,sec=7,goal=10000,date='So, 27. Dez',moon=.62):
    b=Image.open(R+f'resources/drawables/{scene}.png').convert('RGB').resize((1664,1664),0);d=ImageDraw.Draw(b);S=4
    X=lambda p:[(a*S,b_*S) for a,b_ in p]
    if scene in('clear_night','cloudy_night'):
        mx,my,r=K['X_MOON'],K['Y_MOON'],K['MOON_R'];d.ellipse(((mx-r)*S,(my-r)*S,(mx+r)*S,(my+r)*S),'#1B2A50')
        if .02<=moon<=.98:
            sd=1 if moon<.5 else -1;inn=np.cos(2*np.pi*moon);tl=sd*.42;P1,P2=[],[]
            for i in range(15):
                a=np.pi*i/14-np.pi/2;y=r*np.sin(a);w=r*np.cos(a)*sd;rot=lambda x:(mx+x*np.cos(tl)-y*np.sin(tl),my+x*np.sin(tl)+y*np.cos(tl))
                P1.append(rot(w));P2.append(rot(w*inn))
            d.polygon(X(P1+P2[::-1]),'#FFF3CF')
    if icon in 'GHJK':
        for i in range(60 if icon=='H' else 34):
            x=(i*i*37+i*101+sec*31)%416;y=(i*i*23+i*59+sec*83)%262;d.line(X([(x,y),(x-4,y+13)]),(0x9c,0xc4,0xde),8)
    if icon in 'IJ':
        for i in range(46):
            x=(i*i*37+i*89+sec*5)%416;y=(i*i*23+i*57+sec*17)%272;r=1+i%3;d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),'white')
    if icon=='K': d.polygon(X([[318,62],[300,92],[312,92],[304,116],[330,84],[317,84],[328,62]]),'#FFE27A')
    def arc(a0,a1,c):
        r=(K['RING_R']+K['RING_W']/2)*S;m=208*S;d.arc((m-r,m-r,m+r,m+r),a0,a1,rgb(c),K['RING_W']*S)
    p=min(1,steps/goal);bc=K['C_LOW'] if bat<=15 else K['C_BATTERY']
    arc(135,225,K['C_TRACK']);arc(135,135+90*p,K['C_STEPS']);arc(-45,45,K['C_TRACK']);arc(45-90*bat/100,45,bc)
    t=.05+p*.9;x=int(44+328*t);y=int(244-22*t+56*t*(1-t))
    q=lambda x0,y0,w,h:(x0*S,y0*S,(x0+w)*S-1,(y0+h)*S-1)
    d.line(X([(x,y-2),(x,y+9)]),'#1B202B',8);d.rectangle(q(x-5,y-2,11,3),'#1B202B');d.rounded_rectangle(q(x-12,y+8,25,18),16,'#F0503C');d.rectangle(q(x-9,y+12,8,6),'#FFF3D6');d.rectangle(q(x+2,y+12,8,6),'#FFF3D6')
    im=b.resize((416,416),Image.LANCZOS);T=K['Y_TIME']-50;g=K['PEAK_GAP']//2
    text(im,208-g-fo['time_bold'].w(hh),T,'time_bold',hh,0xffffff);text(im,208+g,T,'time_mid',mm,0xffffff)
    H=K['H_SMALL'];text(im,208-fo['small'].w(date)//2,K['Y_DATE']-H//2,'small',date,0xffffff);cx=208
    if old:
        wl=fo['weather'].w(icon)+9+fo['temp'].w(temp);cx=208-(fo['small'].w(old)+9)//2
        text(im,cx+wl//2+9,K['Y_WEATHER']+K['H_TEMP']//2-H,'small',old,K['C_OLD'])
    it(im,cx,K['Y_WEATHER'],'weather',50,icon,K['C_DIM'] if old else ic,'temp',34,temp,K['C_DIM'] if old else 0xffffff,9)
    it(im,K['X_STEPS'],K['Y_ROW'],'icons',32,'b',K['C_STEPS'],'value',27,f'{steps:,}'.replace(',',TS),0xffffff,7)
    it(im,K['X_BATTERY'],K['Y_ROW'],'icons',32,'d',bc,'value',27,f'{bat}%',0xffffff,3)
    it(im,208,K['Y_PULSE'],'icons',32,'a',K['C_PULSE'],'value',27,str(hr),0xffffff,7)
    return im

if __name__!='__main__': raise SystemExit
import io, subprocess
import sys; sys.argv=['x', os.devnull]
src=open(R+'tools/make_scenes.py').read().split('WX = (')[0]; ns={}; exec(src, ns)
mask=Image.new('L',(1664,1664)); ImageDraw.Draw(mask).ellipse((0,0,1663,1663),fill=255); mask=mask.resize((416,416),Image.LANCZOS)
shots=[('1-abend',face('17','45','9°','A',0xFFDC73,8432,52,92,'clear_dusk')),('2-tag',face('17','45','18°','C',0xFFDC73,8432,52,92,'cloudy_day')),
 ('3-schnee',face('17','45','-4°','I',0xBFE9FF,8432,52,92,'snow_day')),('4-nacht',face('17','45','3°','B',0xFFF3CF,8432,52,92,'clear_night',moon=.12)),('5-gewitter',face('17','45','21°','K',0xFFDC73,8432,52,92,'storm_dusk'))]
def rnd(f):
    o=Image.new('RGB',(416,416)); o.paste(f,(0,0),mask); return o
for n,f in shots: rnd(f).save(R+f'store/screenshot-{n}.jpg',quality=92)
svg=lambda s,w,h: Image.open(io.BytesIO(subprocess.run(['rsvg-convert','-w',str(w),'-h',str(h)],input=s.encode(),capture_output=True,check=True).stdout)).convert('RGB')
# Icon: Hauptgipfel mit Fahne und Gondel auf einfarbigem Grund
scene=ns['scene']('day','clear'); g=scene[scene.index('<path d="M208.0 112.0'):]; g=g[:g.index('fill="#F0503C"/>')+len('fill="#F0503C"/>')]
icon='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 500 500"><rect width="500" height="500" fill="#2F8FD6"/><g transform="translate(-126 -118) scale(1.81)">'+g+'</g><rect y="424" width="500" height="76" fill="#2F7F6C"/><path d="M0 262 Q250 372 500 236" fill="none" stroke="#1B202B" stroke-width="6"/><g transform="translate(352 296)"><rect x="-4" y="-6" width="8" height="30" fill="#1B202B"/><rect x="-46" y="22" width="92" height="66" rx="14" fill="#F0503C"/><rect x="-34" y="36" width="29" height="24" rx="3" fill="#FFF3D6"/><rect x="5" y="36" width="29" height="24" rx="3" fill="#FFF3D6"/></g></svg>'
i=svg(icon,500,500); i.save(R+'store/icon-500.png'); svg(icon,512,512).resize((128,128),Image.LANCZOS).save(R+'store/icon-128.png')
# Titelbild
d=ns['scene']('dusk','clear'); body=d[d.index('>')+1:d.rindex('</svg>')]
hero=svg('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1440 720"><defs><linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#241B52"/><stop offset=".45" stop-color="#6B2C72"/><stop offset=".85" stop-color="#D9505F"/><stop offset="1" stop-color="#FFA552"/></linearGradient></defs><rect width="1440" height="720" fill="url(#h)"/>'
 +''.join(f'<path d="M{x-w} 720 L{x} {y} L{x+w*.12} 720Z" fill="{a}"/><path d="M{x} {y} L{x+w} 720 L{x+w*.12} 720Z" fill="{b}"/>' for x,y,w,a,b in ((120,360,330,'#94406A','#7F3765'),(1310,340,340,'#94406A','#7F3765'),(480,420,300,'#7F3765','#672C59'),(980,410,310,'#7F3765','#672C59'),(720,300,420,'#5B2A5C','#3E1D47')))
 +'<path d="M0 640 Q360 600 720 645 T1440 625 V720 H0Z" fill="#3D1C42"/><path d="M0 690 Q400 660 760 692 T1440 680 V720 H0Z" fill="#2B1535"/></svg>',1440,720)
for (n,f),x,s in ((shots[1],110,400),(shots[2],930,400),(shots[0],470,500)):
    big=Image.new('RGB',(s+24,s+24),(12,12,16)); m=Image.new('L',((s+24)*4,)*2); ImageDraw.Draw(m).ellipse((0,0,(s+24)*4-1,(s+24)*4-1),fill=255); m=m.resize((s+24,s+24),Image.LANCZOS)
    big.paste(f.resize((s,s),Image.LANCZOS),(12,12),mask.resize((s,s),Image.LANCZOS)); hero.paste(big,(x-12,(720-s)//2-12),m)
hero.save(R+'store/hero-1440x720.jpg',quality=90)
