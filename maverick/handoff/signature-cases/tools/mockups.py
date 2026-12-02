import re, sys
from PIL import Image, ImageDraw, ImageFont
BS = '/tmp/bs'
def read_dmi(path):
    im = Image.open(path); desc = im.info['Description']; im = im.convert('RGBA')
    cols = im.size[0] // 32; out = {}; idx = 0
    for name, body in re.findall(r'state = "([^"]+)"\n((?:\t.*\n)*)', desc):
        x = (idx % cols) * 32; y = (idx // cols) * 32
        out[name] = im.crop((x, y, x + 32, y + 32)); idx += 1
    return out
large = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_gags.dmi')
compact = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_compact_gags.dmi')
def mul(layer, hexcol):
    c = tuple(int(hexcol[i:i+2], 16) for i in (0, 2, 4)); out = layer.copy(); px = out.load()
    for y in range(32):
        for x in range(32):
            p = px[x, y]
            if p[3]: px[x, y] = (round(p[0]*c[0]/255), round(p[1]*c[1]/255), round(p[2]*c[2]/255), p[3])
    return out
def build(shell, suffix, colours):
    sheet, base = (large, 'case_signature') if shell == 'large' else (compact, 'case_signature_compact')
    layers = ['body', 'latch'] + (['mark'] if shell == 'compact' else [])
    out = Image.new('RGBA', (32, 32))
    for layer, col in zip(layers, colours):
        out.alpha_composite(mul(sheet[f'{base}{suffix}_{layer}'], col))
    out.alpha_composite(sheet[f'{base}{suffix}_fixed'])
    return out
CANDIDATES = [
    ('CE A: hazard yellow, large', 'large', ['F5C518', '3C3E44']),
    ('CE B: hazard yellow, compact, orange X', 'compact', ['F5C518', '3C3E44', 'E8792B']),
    ('CE C: engineering orange, large', 'large', ['F08A24', 'F5C518']),
    ('RD A: science purple, large', 'large', ['9B5FC0', 'E6E6EE']),
    ('RD B: science purple, compact, cyan X', 'compact', ['9B5FC0', '5A5D63', '7DF2FF']),
    ('RD C: lab white, compact, purple X', 'compact', ['F2F2F6', '9B5FC0', '9B5FC0']),
    ('Aeri: body white, gold latches, purple X', 'compact', ['E3F1FA', 'FDE793', '9587C2']),
]
S = 4; cell = 34 * S; label_w = 440
img = Image.new('RGBA', (label_w + 3 * cell, len(CANDIDATES) * cell + 70), (54, 57, 63, 255))
d = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 18)
except OSError:
    font = ImageFont.load_default()
for ci, head in enumerate(['locked', 'unlocked', 'open']):
    d.text((label_w + ci * cell + 30, 10), head, fill=(220, 220, 225), font=font)
for ri, (label, shell, cols) in enumerate(CANDIDATES):
    y = 70 + ri * cell
    d.text((12, y + cell // 2 - 10), label, fill=(235, 235, 240), font=font)
    for ci, suf in enumerate(['', '_unlocked', '-open']):
        fr = build(shell, suf, cols).resize((32 * S, 32 * S), Image.NEAREST)
        img.alpha_composite(fr, (label_w + ci * cell, y - 8 * S))
img.save(sys.argv[1])
