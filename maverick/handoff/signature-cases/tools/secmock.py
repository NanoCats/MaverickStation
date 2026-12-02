import re, sys
from PIL import Image, ImageDraw, ImageFont
BS = '/tmp/bsnew'
def read_dmi(path):
    im = Image.open(path); desc = im.info['Description']; im = im.convert('RGBA')
    cols = im.size[0] // 32; out = {}; idx = 0
    for name, body in re.findall(r'state = "([^"]+)"\n((?:\t.*\n)*)', desc):
        n = int(re.search(r'dirs = (\d+)', body).group(1)) * int(re.search(r'frames = (\d+)', body).group(1))
        x = (idx % cols) * 32; y = (idx // cols) * 32
        out[name] = im.crop((x, y, x + 32, y + 32)); idx += n
    return out
compact = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_compact_gags.dmi')
bespoke = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_cases.dmi')
def hexrgb(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def mul(layer, h):
    c = hexrgb(h); out = layer.copy(); px = out.load()
    for y in range(32):
        for x in range(32):
            p = px[x, y]
            if p[3]: px[x, y] = (round(p[0]*c[0]/255), round(p[1]*c[1]/255), round(p[2]*c[2]/255), p[3])
    return out
N = ['X...X', 'XX..X', 'X.X.X', 'X..XX', 'X...X']
def shade(h, f): return tuple(max(0, min(255, round(v * f))) for v in hexrgb(h)) + (255,)
def case(suf, body, latch, glyph):
    out = Image.new('RGBA', (32, 32))
    out.alpha_composite(mul(compact[f'case_signature_compact{suf}_body'], body))
    out.alpha_composite(mul(compact[f'case_signature_compact{suf}_latch'], latch))
    out.alpha_composite(compact[f'case_signature_compact{suf}_fixed'])
    if suf != '-open':
        for gy, row in enumerate(N):
            for gx, ch in enumerate(row):
                if ch == 'X':
                    out.putpixel((19 + gx, 10 + gy), shade(glyph, 1.0))
                    below = N[gy + 1][gx + 1] if gy + 1 < 5 and gx + 1 < 5 else '.'
                    if below != 'X':
                        out.putpixel((20 + gx, 11 + gy), shade(body, 0.62))
    return out
SUF = ['', '_unlocked', '-open']
rows = [
    ('A: grey, gunmetal latches, blue N', ['B3B3B3', '4A4E56', '3B6FD4']),
    ('B: grey, security red latches, blue N', ['B3B3B3', 'A8242E', '3B6FD4']),
    ('C: light grey, blue latches, blue N', ['D2D4D8', '2E4F9A', '3B6FD4']),
    ('D: dark grey, gunmetal latches, blue N', ['6E7178', '3A3D44', '5B8CFF']),
    ('Aeri: white, gold latches, cyan N', ['E3F1FA', 'FDE793', '7DF2FF']),
]
S = 4; cell = 36 * S; label_w = 470; top = 50
W = label_w + 4 * cell; H = top + (len(rows) + 1) * cell
img = Image.new('RGBA', (W, H), (40, 42, 48, 255)); d = ImageDraw.Draw(img)
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 19)
chk = 8
for y in range(top, H, chk):
    for x in range(label_w, W, chk):
        light = ((x - label_w) // chk + (y - top) // chk) % 2 == 0
        d.rectangle([x, y, x + chk - 1, y + chk - 1], fill=(205, 205, 210, 255) if light else (160, 160, 168, 255))
for ci, head in enumerate(['locked', 'unlocked', 'open', 'for scale: HoS']):
    d.text((label_w + ci * cell + 14, 14), head, fill=(230, 230, 235), font=font)
for ri, (label, cols) in enumerate(rows):
    y = top + ri * cell
    d.text((14, y + cell // 2 - 12), label, fill=(235, 235, 240), font=font)
    for ci, suf in enumerate(SUF):
        img.alpha_composite(case(suf, *cols).resize((128, 128), Image.NEAREST), (label_w + ci * cell + 8, y + 8))
    img.alpha_composite(bespoke['case_hos'].resize((128, 128), Image.NEAREST), (label_w + 3 * cell + 8, y + 8))
y = top + len(rows) * cell
d.text((14, y + cell // 2 - 12), 'Generic compact for comparison', fill=(235, 235, 240), font=font)
for ci, suf in enumerate(SUF):
    out = Image.new('RGBA', (32, 32))
    for layer, col in zip(['body', 'latch', 'mark'], ['B3B3B3', '5A5D63', '4A86D8']):
        out.alpha_composite(mul(compact[f'case_signature_compact{suf}_{layer}'], col))
    out.alpha_composite(compact[f'case_signature_compact{suf}_fixed'])
    img.alpha_composite(out.resize((128, 128), Image.NEAREST), (label_w + ci * cell + 8, y + 8))
img.save(sys.argv[1])
