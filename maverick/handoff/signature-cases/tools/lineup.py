import re, sys
from PIL import Image, ImageDraw, ImageFont
BS = '/tmp/bs'
def read_dmi(path):
    im = Image.open(path); desc = im.info['Description']; im = im.convert('RGBA')
    cols = im.size[0] // 32; out = {}; idx = 0
    for name, body in re.findall(r'state = "([^"]+)"\n((?:\t.*\n)*)', desc):
        n = int(re.search(r'dirs = (\d+)', body).group(1)) * int(re.search(r'frames = (\d+)', body).group(1))
        x = (idx % cols) * 32; y = (idx // cols) * 32
        out[name] = im.crop((x, y, x + 32, y + 32)); idx += n
    return out
large = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_gags.dmi')
compact = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_compact_gags.dmi')
bespoke = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_cases.dmi')
szot = read_dmi(f'{BS}/modular_zubbers/icons/obj/szot_case.dmi')
def mul(layer, hexcol):
    c = tuple(int(hexcol[i:i+2], 16) for i in (0, 2, 4)); out = layer.copy(); px = out.load()
    for y in range(32):
        for x in range(32):
            p = px[x, y]
            if p[3]: px[x, y] = (round(p[0]*c[0]/255), round(p[1]*c[1]/255), round(p[2]*c[2]/255), p[3])
    return out
def gags(sheet, base, layers, cols, suf):
    out = Image.new('RGBA', (32, 32))
    for layer, col in zip(layers, cols):
        out.alpha_composite(mul(sheet[f'{base}{suf}_{layer}'], col))
    out.alpha_composite(sheet[f'{base}{suf}_fixed'])
    return out
SUF = ['', '_unlocked', '-open', '-broken']
rows = [
    ('Grey surplus case (maint loot, assistants only)', lambda s: gags(large, 'case_signature', ['body', 'latch'], ['B3B3B3', '5A5D63'], s)),
    ('Quartermaster: Szot Dynamica', lambda s: szot[f'case_szot{s}']),
    ('Head of Security', lambda s: bespoke[f'case_hos{s}']),
    ('Warden', lambda s: bespoke[f'case_warden{s}']),
    ('Blueshield', lambda s: bespoke[f'case_blueshield{s}']),
    ('NT Consultant', lambda s: bespoke[f'case_consultant{s}']),
    ('Generic compact (unused, for later)', lambda s: gags(compact, 'case_signature_compact', ['body', 'latch', 'mark'], ['B3B3B3', '5A5D63', '4A86D8'], s)),
]
S = 4; cell = 36 * S; label_w = 470; top = 50
W = label_w + 4 * cell; H = top + len(rows) * cell
img = Image.new('RGBA', (W, H), (40, 42, 48, 255))
d = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 19)
except OSError:
    font = ImageFont.load_default()
# checkerboard behind the sprite columns only
chk = 8
for y in range(top, H, chk):
    for x in range(label_w, W, chk):
        light = ((x - label_w) // chk + (y - top) // chk) % 2 == 0
        d.rectangle([x, y, x + chk - 1, y + chk - 1], fill=(205, 205, 210, 255) if light else (160, 160, 168, 255))
for ci, head in enumerate(['locked', 'unlocked', 'open', 'lock broken']):
    d.text((label_w + ci * cell + 22, 14), head, fill=(230, 230, 235), font=font)
for ri, (label, getf) in enumerate(rows):
    y = top + ri * cell
    d.text((14, y + cell // 2 - 12), label, fill=(235, 235, 240), font=font)
    for ci, suf in enumerate(SUF):
        fr = getf(suf).resize((32 * S, 32 * S), Image.NEAREST)
        img.alpha_composite(fr, (label_w + ci * cell + 2 * S, y + 2 * S))
img.save(sys.argv[1])
