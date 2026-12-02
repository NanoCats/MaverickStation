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
C = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_compact_gags.dmi')
bespoke = read_dmi(f'{BS}/modular_zubbers/icons/obj/signature_cases.dmi')
voucher = Image.open(__import__('os').path.join(__import__('os').path.dirname(__file__), 'voucher_reference.png')).convert('RGBA')
def h(x): return tuple(int(x[i:i+2], 16) for i in (1, 3, 5)) + (255,)
NAVY = [h('#1A2A3C'), h('#22374D'), h('#334566'), h('#465B80')]
CREAM = [h('#A49995'), h('#C5BBB7'), h('#DCD5D2'), h('#EEE9E7')]
CYAN = [h('#2C8FA0'), h('#4CC3D2'), h('#7DF2FF'), h('#C6FBFF')]
GOLD = [h('#9C7F2E'), h('#D9BE5C'), h('#FDE793')]
BODY_KEY = {74: 0, 137: 1, 199: 2, 255: 3}
LATCH_KEY = {89: 0, 153: 1, 255: 2}
def stripe_mask(x, y, style):
    if not (9 <= y <= 16):
        return None
    if style == 'diag':
        s = x + y
        if s in (27, 28): return 'main'
        if s == 29: return 'edge'
        if s in (32, 33): return 'main'
    if style == 'flat':
        if y in (12, 13): return 'main'
        if y == 14: return 'edge'
    return None
def build(suf, body, latch, stripe, style):
    out = Image.new('RGBA', (32, 32))
    b = C[f'case_signature_compact{suf}_body']; l = C[f'case_signature_compact{suf}_latch']
    for y in range(32):
        for x in range(32):
            p = b.getpixel((x, y))
            if p[3]:
                out.putpixel((x, y), body[BODY_KEY[p[0]]])
            elif suf != '-open' and 19 <= x <= 24 and 10 <= y <= 15:
                out.putpixel((x, y), body[2])
            q = l.getpixel((x, y))
            if q[3]:
                out.putpixel((x, y), latch[LATCH_KEY[q[0]]])
    if suf != '-open' and stripe:
        for y in range(32):
            for x in range(6, 26):
                if out.getpixel((x, y)) != body[2]:
                    continue
                m = stripe_mask(x, y, style)
                if m == 'main': out.putpixel((x, y), stripe[2])
                elif m == 'edge': out.putpixel((x, y), stripe[1])
    out.alpha_composite(C[f'case_signature_compact{suf}_fixed'])
    return out
ROWS = [
    ('V1: navy, cream diagonal stripes', NAVY, CREAM, CREAM, 'diag'),
    ('V2: navy, cream band', NAVY, CREAM, CREAM, 'flat'),
    ('V3: cream, navy diagonal stripes', CREAM, NAVY, NAVY, 'diag'),
    ('V4: navy, plain, cream latches', NAVY, CREAM, None, None),
    ('Aeri: white, cyan stripes, gold latches', [h('#A8B6C2'), h('#DAE4F1'), h('#E3F1FA'), h('#EFF7FF')], GOLD, CYAN, 'diag'),
]
S = 4; cell = 36 * S; label_w = 440; top = 50
W = label_w + 5 * cell; H = top + len(ROWS) * cell
img = Image.new('RGBA', (W, H), (40, 42, 48, 255)); d = ImageDraw.Draw(img)
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 19)
chk = 8
for y in range(top, H, chk):
    for x in range(label_w, W, chk):
        light = ((x - label_w) // chk + (y - top) // chk) % 2 == 0
        d.rectangle([x, y, x + chk - 1, y + chk - 1], fill=(205, 205, 210, 255) if light else (160, 160, 168, 255))
for ci, head in enumerate(['voucher', 'locked', 'unlocked', 'open', 'HoS']):
    d.text((label_w + ci * cell + 30, 14), head, fill=(230, 230, 235), font=font)
for ri, (label, body, latch, stripe, style) in enumerate(ROWS):
    y = top + ri * cell
    d.text((14, y + cell // 2 - 12), label, fill=(235, 235, 240), font=font)
    img.alpha_composite(voucher.resize((128, 128), Image.NEAREST), (label_w + 8, y + 8))
    for ci, suf in enumerate(['', '_unlocked', '-open']):
        img.alpha_composite(build(suf, body, latch, stripe, style).resize((128, 128), Image.NEAREST), (label_w + (ci + 1) * cell + 8, y + 8))
    img.alpha_composite(bespoke['case_hos'].resize((128, 128), Image.NEAREST), (label_w + 4 * cell + 8, y + 8))
img.save(sys.argv[1])
