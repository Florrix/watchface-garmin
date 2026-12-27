"""Creates the bitmap fonts (BMFont format) from TTF files, for every size in sizes.py.
Usage: python3 tools/make_fonts.py <folder with ttfs> <mdi.ttf>
TTFs: Saira Condensed 300/500/600 and Saira Semi Condensed 500 (npm @fontsource/..., latin, converted
from woff2 with fontTools), icons from npm @mdi/font. Needs Pillow."""
import sys, os
from PIL import Image, ImageDraw, ImageFont
from sizes import BASE, SIZES, folder
src, mdi = sys.argv[1:3]

def build(out, name, path, glyphs, cap=None, size=None, tabular="", pad=0):
    """glyphs: {target character: source character}. cap = wanted digit height in px."""
    if cap:
        f = ImageFont.truetype(path, 1000); b = f.getbbox("0", anchor="ls")
        size = round(cap * 1000 / (b[3] - b[1]))
    f = ImageFont.truetype(path, size)
    if cap: b = f.getbbox("0", anchor="ls"); top, line = b[1], b[3] - b[1]
    else:   top, line = None, size
    adv = max((f.getlength(c) for c in tabular), default=0)
    items = []
    for dst, s in glyphs.items():
        g = f.getbbox(s, anchor="ls"); w, h = max(1, g[2]-g[0]), max(1, g[3]-g[1])
        im = Image.new("L", (w, h), 0)
        ImageDraw.Draw(im).text((-g[0], -g[1]), s, 255, font=f, anchor="ls")
        a = f.getlength(s)
        if cap:
            xo, yo = g[0], g[1] - top
            if dst in tabular: xo += (adv - a) / 2; a = adv
        else: a = size; xo, yo = (size - w) // 2, (size - h) // 2
        items.append((ord(dst), im, round(xo), round(yo), round(a) + pad))
    W, x, y, row, pos = 512, 1, 1, 0, []
    for i in items:
        w, h = i[1].size
        if x + w + 1 > W: x, y, row = 1, y + row + 1, 0
        pos.append((x, y)); x += w + 1; row = max(row, h)
    H = 1
    while H < y + row + 1: H *= 2
    sheet = Image.new("L", (W, H), 0); rows = []
    for (cid, im, xo, yo, a), (px, py) in zip(items, pos):
        sheet.paste(im, (px, py))
        rows.append(f"char id={cid} x={px} y={py} width={im.width} height={im.height} xoffset={xo} yoffset={yo} xadvance={a} page=0 chnl=15")
    sheet.save(f"{out}/{name}.png")
    # Descenders (comma, g) belong to the line, otherwise the watch cuts them off
    line = max([line] + [yo + im.height for _, im, _, yo, _ in items])
    with open(f"{out}/{name}.fnt", "w") as o:
        o.write(f'info face="{name}" size={line} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0\n'
                f'common lineHeight={line} base={line} scaleW={W} scaleH={H} pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0\n'
                f'page id=0 file="{name}.png"\nchars count={len(rows)}\n' + "\n".join(rows) + "\n")
    print(os.path.basename(os.path.dirname(out)), name, "line height", line, "atlas", W, H)

same = lambda s: {c: c for c in s}
D = "0123456789"
t = lambda w: os.path.join(src, f"saira-semi-condensed-latin-{w}-normal.ttf")
n = lambda w: os.path.join(src, f"saira-condensed-latin-{w}-normal.ttf")
SMALL = "".join(sorted(set(D + " .,vorhago" + "SoMoDiMiDoFrSaJanFebMärAprMaiJunJulAugSepOktNovDez" + "SunMonTueWedThuFriSatMarMayOctDec")))
W = {"A":0xF0599,"B":0xF0594,"C":0xF0595,"D":0xF0F31,"E":0xF0590,"F":0xF0591,"G":0xF0597,"H":0xF0596,"I":0xF0598,"J":0xF067F,"K":0xF067E,"L":0xF059D}
S = {"a":0xF02D1,"b":0xF15C8,"c":0xF140B,"d":0xF0079}
FONTS = (("TimeBold", "time_bold"), ("TimeMid", "time_mid"), ("TimeLight", "time_light"), ("Temp", "temp"),
         ("Value", "value"), ("Small", "small"), ("WeatherIcons", "weather"), ("Icons", "icons"))

for display in SIZES:
    out = folder(display, "fonts")
    px = lambda v: int(v * display / BASE + .5)     # same rounding as px() in KlarView.mc
    build(out, "time_bold",  n(600), same(D), cap=px(100), tabular=D)
    build(out, "time_mid",   n(500), same(D), cap=px(100), tabular=D)
    build(out, "time_light", n(300), same(D + ":"), cap=px(100), tabular=D)
    build(out, "temp",  t(500), {**same(D + "-°"), "-": "–"}, cap=px(34))
    build(out, "value", t(500), same(D + ".,%-"), cap=px(27))
    build(out, "small", t(500), same(SMALL), cap=px(19))
    build(out, "weather", mdi, {k: chr(v) for k, v in W.items()}, size=px(50))
    build(out, "icons",   mdi, {k: chr(v) for k, v in S.items()}, size=px(32))
    with open(f"{out}/fonts.xml", "w") as o:
        o.write("<fonts>\n" + "".join(f'    <font id="{i}" filename="{f}.fnt" antialias="true"/>\n' for i, f in FONTS) + "</fonts>\n")
