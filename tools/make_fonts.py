"""Erzeugt die Bitmap-Fonts (BMFont-Format) aus TTF-Dateien.
Aufruf: python3 make_fonts.py <ordner mit ttfs> <mdi.ttf> <zielordner>"""
import sys, os
from PIL import Image, ImageDraw, ImageFont
src, mdi, out = sys.argv[1:4]

def build(name, path, glyphs, cap=None, size=None, tabular="", pad=0):
    """glyphs: {zielzeichen: quellzeichen}. cap = gewünschte Ziffernhöhe in px."""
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
    # Unterlängen (Komma, g) gehören zur Zeile, sonst schneidet die Uhr sie ab
    line = max([line] + [yo + im.height for _, im, _, yo, _ in items])
    with open(f"{out}/{name}.fnt", "w") as o:
        o.write(f'info face="{name}" size={line} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0\n'
                f'common lineHeight={line} base={line} scaleW={W} scaleH={H} pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0\n'
                f'page id=0 file="{name}.png"\nchars count={len(rows)}\n' + "\n".join(rows) + "\n")
    print(name, "Zeilenhöhe", line, "Atlas", W, H)

same = lambda s: {c: c for c in s}
D = "0123456789"
t = lambda w: os.path.join(src, f"saira-semi-condensed-latin-{w}-normal.ttf")
n = lambda w: os.path.join(src, f"saira-condensed-latin-{w}-normal.ttf")
build("time_bold",  n(600), same(D), cap=100, tabular=D)
build("time_mid",   n(500), same(D), cap=100, tabular=D)
build("time_light", n(300), same(D + ":"), cap=100, tabular=D)
build("temp",  t(500), {**same(D + "-°"), "-": "–"}, cap=34)
build("value", t(500), same(D + ".,%-"), cap=27)
build("small", t(500), same("".join(sorted(set(D + " .,vorhago" + "SoMoDiMiDoFrSaJanFebMärAprMaiJunJulAugSepOktNovDez" + "SunMonTueWedThuFriSatMarMayOctDec")))), cap=19)
W = {"A":0xF0599,"B":0xF0594,"C":0xF0595,"D":0xF0F31,"E":0xF0590,"F":0xF0591,"G":0xF0597,"H":0xF0596,"I":0xF0598,"J":0xF067F,"K":0xF067E,"L":0xF059D}
S = {"a":0xF02D1,"b":0xF15C8,"c":0xF140B,"d":0xF0079}
build("weather", mdi, {k: chr(v) for k, v in W.items()}, size=50)
build("icons",   mdi, {k: chr(v) for k, v in S.items()}, size=32)
