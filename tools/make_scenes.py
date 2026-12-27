"""Draws the background scenes (6 weather moods x 4 times of day) for every size in sizes.py.
Usage: python3 tools/make_scenes.py   (needs numpy, Pillow, resvg-py)"""
import random, io, math
import numpy as np
from PIL import Image
import resvg_py
from sizes import SIZES, folder
BASE = 300

# sky: gradient top->horizon; far/mid/peak: mountains (light, shadow); hill: hills back->front
P = {
 "dawn": dict(sky=["#2B3A78","#70528F","#BE6B7E","#F2A884"], far=("#B07FA6","#97699A"), mid=("#8A5F92","#6F4C80"), peak=("#6A4A80","#493463"),
              snow=("#FFE3D6","#D9A9B8"), hill=["#5B4378","#43325F","#30264C","#211B3A"], tree="#2C2450", cloud="#FFD5C2", co=.6, lit=1),
 "day":  dict(sky=["#1257A6","#1C6DB8","#3787C4","#8CC6E0"], far=("#86B6D3","#70A2C4"), mid=("#4C88AE","#3B7499"), peak=("#3F7096","#28557A"),
              snow=("#FFFFFF","#C5DDEB"), hill=["#2F7F6C","#23685C","#184F4A","#0F3A3A"], tree="#164C48", cloud="#FFFFFF", co=.8, lit=0),
 "dusk": dict(sky=["#241B52","#6B2C72","#D9505F","#FFA552"], far=("#B04E70","#94406A"), mid=("#7F3765","#672C59"), peak=("#5B2A5C","#3E1D47"),
              snow=("#FFC4A0","#C9708A"), hill=["#552550","#3D1C42","#2B1535","#1D0F27"], tree="#26112F", cloud="#FF9C86", co=.6, lit=1),
 "night":dict(sky=["#050B22","#0B1840","#173061","#2C5080"], far=("#2B4A78","#223E69"), mid=("#203A64","#182E53"), peak=("#1C3259","#10213F"),
              snow=("#B9CDEB","#7F9AC4"), hill=["#142A4A","#0F203B","#0A172C","#060F1F"], tree="#081329", cloud="#5C7CAB", co=.4, lit=1),
}
GREY = {
 "dawn": ["#3A3F5C","#5E5C78","#8D7F90","#B9A5A4"], "day": ["#3C5367","#50697E","#7390A2","#A9BCC6"],
 "dusk": ["#2A2640","#4B3B57","#7A5566","#A87A74"], "night":["#080D18","#121B2B","#1F2C40","#34455B"],
}
STORM = {
 "dawn": ["#1D1B33","#37304F","#5B4A68","#8A6A78"], "day": ["#1B2638","#2E3D55","#4A5D76","#71869A"],
 "dusk": ["#1A1430","#33213F","#5A3350","#87505C"], "night":["#04060F","#0B1020","#161D33","#262F4A"],
}
SNOWHILL = {  # snowy foreground, dark enough for white text
 "dawn": ["#8C7FA3","#73688F","#5B5279","#453E62"], "day": ["#7F9DB8","#64839F","#4C6B88","#3A566F"],
 "dusk": ["#80627F","#69506F","#523F5E","#3D2F4A"], "night":["#4A6388","#384E70","#293C59","#1C2B43"],
}
def mix(a, b, t):
    A = [int(a[i:i+2],16) for i in (1,3,5)]; B = [int(b[i:i+2],16) for i in (1,3,5)]
    return "#%02x%02x%02x" % tuple(round(x+(y-x)*t) for x, y in zip(A, B))
poly = lambda pts, c, o=1: f'<path d="M{" L".join(f"{x:.1f} {y:.1f}" for x,y in pts)}Z" fill="{c}" opacity="{o}"/>'

def peak(x, y, wl, wr, col, snow=None, sd=0):
    """Mountain with a lit and a shaded side, optional snow cap"""
    b = BASE; k = (x + wr*.10, b)
    s = poly([(x-wl,b),(x-wl*.55,y+(b-y)*.62),(x-wl*.42,y+(b-y)*.40),(x,y),k], col[0])
    s += poly([(x,y),(x+wr*.38,y+(b-y)*.36),(x+wr*.52,y+(b-y)*.60),(x+wr,b),k], col[1])
    if snow:
        h = sd; L = lambda t: x - wl*.42*t/(.40*(b-y)); R = lambda t: x + wr*.38*t/(.36*(b-y)); m = lambda t: x + wr*.10*t/(b-y)
        s += poly([(x,y),(L(h),y+h),(L(h)+(m(h)-L(h))*.35,y+h*.72),(L(h)+(m(h)-L(h))*.6,y+h*1.15),(m(h*.8),y+h*.8)], snow[0])
        s += poly([(x,y),(m(h*.8),y+h*.8),(m(h)+(R(h)-m(h))*.4,y+h*1.2),(m(h)+(R(h)-m(h))*.65,y+h*.75),(R(h),y+h)], snow[1])
    return s
def cloud(x, y, s, c, o):
    return (f'<g transform="translate({x} {y}) scale({s})" fill="{c}" opacity="{o}"><rect x="-46" y="-10" width="92" height="20" rx="10"/>'
            '<circle cx="-16" cy="-12" r="15"/><circle cx="10" cy="-18" r="20"/><circle cx="30" cy="-7" r="11"/></g>')
def fir(x, b, h, c):
    return "".join(poly([(x-h*w,b-h*lo),(x,b-h*hi),(x+h*w,b-h*lo)], c) for w,lo,hi in((.30,.08,.55),(.23,.34,.78),(.15,.60,1)))+f'<rect x="{x-1}" y="{b-h*.1}" width="2" height="{h*.1+1}" fill="{c}"/>'
def ridge(y0, pts, c):
    """soft hilltop"""
    d = f"M-5 420 L-5 {y0}"; X, Y = -5, y0
    for x, y in pts: d += f" C{(X+x)/2} {Y} {(X+x)/2} {y} {x} {y}"; X, Y = x, y
    return f'<path d="{d} L421 420Z" fill="{c}"/>'

def scene(name, wx):
    """wx: clear, cloudy, grey (overcast/rain), snow, fog, storm"""
    p = P[name]; rnd = random.Random(7); dull = wx in ("grey","snow","fog","storm")
    sky = STORM[name] if wx == "storm" else GREY[name] if dull else p["sky"]
    k = {"grey":.32,"snow":.30,"fog":.42,"storm":.30}.get(wx, 0)
    g = (lambda c: mix(c, sky[1], k)) if dull else (lambda c: c)
    s = '<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in zip((0,.42,.8,1), sky))
    s += '</linearGradient><radialGradient id="g"><stop offset="0" stop-color="#fff" stop-opacity=".75"/><stop offset=".35" stop-color="#FFE9B0" stop-opacity=".32"/><stop offset="1" stop-color="#FFE0A0" stop-opacity="0"/></radialGradient>'
    s += '<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".5" stop-color="#fff" stop-opacity="1"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>'
    s += f'<rect width="416" height="{BASE+4}" fill="url(#s)"/>'
    if not dull:
        if name in ("night","dawn"):
            for _ in range(75 if name == "night" else 22):
                x, y = rnd.uniform(10,406), rnd.uniform(8, 215 if name == "night" else 110); r = rnd.choice((.7,.9,1.2,1.7))
                s += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="#fff" opacity="{rnd.uniform(.35,.95):.2f}"/>'
        # The watch draws the moon in its real phase (drawMoon in KlarView.mc)
        if name == "day":
            s += '<circle cx="326" cy="84" r="62" fill="url(#g)"/><circle cx="326" cy="84" r="19" fill="#FFD95A"/>'
        if name == "dawn":
            s += '<circle cx="66" cy="216" r="110" fill="url(#g)"/><circle cx="66" cy="216" r="24" fill="#FFAA72"/>'
        if name == "dusk":
            s += '<circle cx="346" cy="212" r="115" fill="url(#g)"/><circle cx="346" cy="212" r="26" fill="#FF8246"/>'
        L = ((78,100,.55),(362,146,.45),(36,186,.5))
        if wx == "cloudy": L = ((74,96,.95),(338,102,1.0),(32,168,.85),(392,176,.8),(128,140,.6),(286,150,.55))
        if wx == "cloudy" and name == "night": L = ((74,96,.95),(376,132,.8),(32,168,.85),(128,140,.6),(262,120,.5))
        for x,y,z in L: s += cloud(x,y,z,p["cloud"],p["co"]*(.6 if y < 120 else .38))
    else:
        t0 = .04 if wx == "storm" else .10
        for x,y,z,t,o in ((60,58,1.5,t0,.85),(334,46,1.7,t0,.85),(205,32,1.6,t0+.06,.75),(20,140,1.1,t0+.08,.55),(395,150,1.2,t0+.08,.55)):
            s += cloud(x,y,z,mix(sky[1],"#FFFFFF",t),o)
    sn = tuple(map(g, p["snow"])); white = wx == "snow"
    a, b, c = [tuple(map(g, p[n])) for n in ("far","mid","peak")]
    if white: a, b = [tuple(mix(x, sn[1], .30) for x in m) for m in (a, b)]
    s += peak(110,196,96,88,a,sn,13)+peak(306,192,92,100,a,sn,14)+peak(22,206,70,84,a,sn,11)+peak(396,204,84,70,a,sn,11)
    if wx == "fog": s += '<rect y="180" width="416" height="110" fill="url(#f)" opacity=".26"/>'
    # Main summit: its tip separates hours and minutes
    F = [(208,112),(200,126),(193,136),(187,152),(178,164),(168,186),(150,206),(136,232),(108,262),(66,BASE)]
    R = [(208,112),(214,124),(224,137),(228,151),(240,166),(247,184),(266,207),(279,234),(310,264),(352,BASE)]
    rib = [(208,112),(211,130),(205,150),(214,174),(208,200),(222,232),(214,262),(226,BASE)]
    s += poly(F+rib[::-1], c[0]) + poly(R+rib[::-1], c[1])
    s += poly([(168,186),(187,196),(178,222),(196,250),(172,BASE),(66,BASE),(108,262),(136,232),(150,206)], mix(c[0],c[1],.45))
    s += poly([(247,184),(236,204),(250,232),(240,262),(262,BASE),(352,BASE),(310,264),(279,234),(266,207)], mix(c[1],"#000000",.14))
    h = 1.0
    s += poly([(208,112),(200,126),(193,136),(188,149),(194,146),(199,161),(203,151),(206,157),(205,150),(211,130)], sn[0])
    s += poly([(208,112),(214,124),(224,137),(227,147),(221,146),(216,160),(211,149),(206,157),(205,150),(211,130)], sn[1])
    if white:   # snow gullies, muted because of the digits
        for q in ([(181,176),(186,196),(176,214),(180,196)],[(236,176),(243,200),(236,216),(232,196)],[(204,186),(207,214),(199,236),(200,210)],[(150,226),(158,244),(140,262),(146,244)],[(272,232),(286,258),(270,262)]):
            s += poly(q, sn[1], .55)
    # summit flag
    s += f'<rect x="207" y="93" width="2" height="21" fill="{"#23324A" if name=="day" else "#F2E3C8"}"/><path d="M209 93.5 L224 98.5 L209 104Z" fill="#F0503C"/>'
    # front range, snow caps start below the digits
    s += peak(62,226,88,58,b,sn,17)+peak(352,224,60,92,b,sn,18)
    s += peak(4,240,40,62,b,sn if white else None,10)+peak(412,238,60,40,b,sn if white else None,10)
    if wx == "fog":
        s += '<rect y="140" width="416" height="44" fill="url(#f)" opacity=".16"/><rect y="222" width="416" height="86" fill="url(#f)" opacity=".34"/>'
    hl = SNOWHILL[name] if white else [g(x) if i < 2 else mix(x, sky[0], k*.7) if dull else x for i,x in enumerate(p["hill"])]
    tr = g(p["tree"])
    def firs(L):
        o = ""
        for x,y,h in L:
            o += fir(x,y,h,tr)
            if white: o += poly([(x,y-h),(x-h*.09,y-h*.76),(x+h*.03,y-h*.80),(x+h*.09,y-h*.76)],sn[0])+poly([(x-h*.23,y-h*.34),(x-h*.12,y-h*.52),(x-h*.02,y-h*.40)],sn[0],.9)+poly([(x-h*.30,y-h*.08),(x-h*.17,y-h*.27),(x-h*.04,y-h*.13)],sn[0],.9)
        return o
    s += ridge(278, [(90,290),(208,298),(320,291),(421,274)], hl[0])
    s += firs([(16,284,24),(29,286,32),(44,289,22),(58,291,27),(74,294,17),(402,281,26),(388,284,33),(373,287,22),(359,290,27),(344,293,17)])
    for i in range(34):
        x = 96 + i*7 + rnd.uniform(-2,2)
        if 248 < x < 277: continue
        s += fir(x, 291 + 7*math.sin(math.pi*(x-90)/236), rnd.uniform(9,17), mix(tr, hl[0], .25))
    # mountain hut with light
    dk = lambda c_: mix(c_, sky[1], {"day":0,"dawn":.2,"dusk":.25,"night":.4}[name])
    s += f'<g transform="translate(262 299) scale(.8)"><rect x="-12" y="-11" width="24" height="12" fill="{dk("#7A4B33")}"/><path d="M-16 -10 L0 -22 L16 -10Z" fill="{sn[0] if white else dk("#B5402F")}"/><rect x="-7" y="-8" width="5" height="5" fill="{"#FFE08A" if (p["lit"] or dull) else "#CFE6EE"}"/><rect x="3" y="-8" width="5" height="9" fill="{dk("#4A2C22")}"/></g>'
    s += ridge(299, [(80,304),(200,299),(320,307),(421,297)], hl[1])
    s += ridge(340, [(110,347),(230,341),(340,350),(421,342)], hl[2])
    s += ridge(388, [(100,381),(220,389),(330,382),(421,390)], hl[3])
    if wx == "fog": s += '<rect y="276" width="416" height="40" fill="url(#f)" opacity=".12"/>'
    # Cable car: pylons and sagging cable. The watch draws the cabin (same formula in KlarView.mc)
    st = dk("#1B202B") if name in ("day",) else mix("#0A0C14", sky[1], .15)
    for x, y0, y1 in ((44,246,292),(372,224,290)):
        s += poly([(x-1.4,y0),(x+1.4,y0),(x+3.4,y1),(x-3.4,y1)], st) + f'<rect x="{x-7}" y="{y0-2.5}" width="14" height="3" rx="1" fill="{st}"/>'
    cab = [(44+328*i/40, 244-22*i/40+4*14*(i/40)*(1-i/40)) for i in range(41)]
    s += f'<path d="M{" L".join(f"{x:.1f} {y:.1f}" for x,y in cab)}" fill="none" stroke="{st}" stroke-width="1.8"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 416 416" width="416" height="416">{s}</svg>'

def render(svg, width, height):
    """SVG text as an RGB image"""
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg, width=width, height=height)))).convert("RGB")

WX = ("clear","cloudy","grey","snow","fog","storm")
B = np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]) / 16 - .47

def main():
    for size in SIZES:
        out = folder(size, "drawables")
        # dither to the 65,536 colours of the watch, otherwise the sky shows bands
        t = np.tile(B, (size//4+1, size//4+1))[:size, :size, None]; lv = np.array([31,63,31])
        yy, xx = np.mgrid[:size,:size]; c = (size-1)/2; outside = (xx-c)**2+(yy-c)**2 > (size/2+1)**2
        for wx in WX:
            for n in P:
                a = np.asarray(render(scene(n, wx), size, size)).astype(float)
                a = np.clip(np.round(a/255*lv + t*.9), 0, lv) / lv * 255
                a[outside] = 0
                Image.fromarray(np.round(a).astype("uint8")).save(f"{out}/{wx}_{n}.png")
        with open(f"{out}/scenes.xml", "w") as o:
            o.write("<drawables>\n" + "".join(f'    <bitmap id="{wx.title()}{n.title()}" filename="{wx}_{n}.png" packingFormat="jpg"/>\n' for wx in WX for n in P) + "</drawables>\n")

if __name__ == "__main__":
    main()
