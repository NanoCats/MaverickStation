"""Builds the signature case sprites: the GAGS layer sheet for the grey base and the bespoke role cases."""
import re, sys
from PIL import Image
from PIL.PngImagePlugin import PngInfo

BS = '/tmp/bs'

def read_dmi(path):
    im = Image.open(path)
    desc = im.info['Description']
    im = im.convert('RGBA')
    w = int(re.search(r'width = (\d+)', desc).group(1)); h = int(re.search(r'height = (\d+)', desc).group(1))
    cols = im.size[0] // w
    out = {}; idx = 0
    for name, body in re.findall(r'state = "([^"]+)"\n((?:\t.*\n)*)', desc):
        n = int(re.search(r'dirs = (\d+)', body).group(1)) * int(re.search(r'frames = (\d+)', body).group(1))
        x = (idx % cols) * w; y = (idx // cols) * h
        out[name] = im.crop((x, y, x + w, y + h))
        idx += n
    return out

def write_dmi(path, states):
    names = list(states)
    cols = min(len(names), 8); rows = (len(names) + cols - 1) // cols
    sheet = Image.new('RGBA', (cols * 32, rows * 32), (0, 0, 0, 0))
    lines = ['# BEGIN DMI', 'version = 4.0', '\twidth = 32', '\theight = 32']
    for i, n in enumerate(names):
        sheet.paste(states[n], ((i % cols) * 32, (i // cols) * 32))
        lines += [f'state = "{n}"', '\tdirs = 1', '\tframes = 1']
    lines.append('# END DMI')
    meta = PngInfo(); meta.add_text('Description', '\n'.join(lines) + '\n', zip=True)
    sheet.save(path, format='PNG', pnginfo=meta)

szot = read_dmi(f'{BS}/modular_zubbers/icons/obj/szot_case.dmi')
sets = read_dmi(f'{BS}/modular_skyrat/modules/modular_weapons/icons/obj/gunsets.dmi')

# role names for the four states, keyed by the suffix after the base name
SUFFIXES = ['', '_unlocked', '-open', '-broken']

# large shell = the Szot case (carwo shape with the LED bezel already on it)
LARGE_BODY = [(34, 43, 31, 255), (57, 61, 44, 255), (94, 97, 65, 255), (131, 130, 94, 255)]
LARGE_LATCH = [(30, 30, 50, 255), (52, 52, 66, 255), (84, 84, 97, 255)]
large = {s: szot[f'case_szot{s}'] for s in SUFFIXES}

# compact shell = trappiste, with its logo scrubbed and the Szot LED transplanted on
SMALL_BODY = [(112, 63, 41, 255), (183, 121, 49, 255), (222, 182, 61, 255), (234, 219, 131, 255)]
SMALL_LATCH = [(89, 26, 42, 255), (136, 36, 45, 255), (165, 47, 41, 255)]
LED = {
    '': ((110, 20, 20, 255), (255, 80, 70, 255)),
    '_unlocked': ((25, 95, 30, 255), (110, 240, 110, 255)),
    '-broken': ((21, 21, 22, 255), (59, 59, 62, 255)),
}
LED_BEZEL = (84, 84, 97, 255)

def compact_state(suffix):
    if suffix == '-open':
        return sets['case_trappiste-open'].copy()
    fr = sets['case_trappiste'].copy()
    # scrub the five-square logo back to plain lid
    for y in range(10, 16):
        for x in range(19, 25):
            if fr.getpixel((x, y))[3] and fr.getpixel((x, y)) not in SMALL_BODY:
                fr.putpixel((x, y), SMALL_BODY[2])
    dark, bright = LED[suffix]
    # 3x3 lamp with a bezel, same layout as the Szot case: dark frame, two lit pixels
    for dy in range(3):
        for dx in range(3):
            fr.putpixel((21 + dx, 11 + dy), dark)
    fr.putpixel((22, 12), bright); fr.putpixel((23, 12), bright)
    for x in range(20, 25):
        fr.putpixel((x, 10), SMALL_BODY[1])
    return fr

compact = {s: compact_state(s) for s in SUFFIXES}

N_GLYPH = ['X...X', 'XX..X', 'X.X.X', 'X..XX', 'X...X']
SHIELD_GLYPH = ['XXXXX', 'XXXXX', 'XXXXX', '.XXX.', '..X..']

def stamp(fr, glyph, ox, oy, colour, shadow):
    for gy, row in enumerate(glyph):
        for gx, ch in enumerate(row):
            if ch != 'X':
                continue
            fr.putpixel((ox + gx, oy + gy), colour)
            sx, sy = ox + gx + 1, oy + gy + 1
            below_right = glyph[gy + 1][gx + 1] if gy + 1 < len(glyph) and gx + 1 < len(row) else '.'
            if below_right != 'X':
                fr.putpixel((sx, sy), shadow)

def recolour(fr, body_from, body_to, latch_from, latch_to):
    out = fr.copy(); px = out.load()
    table = dict(zip(body_from, body_to)) | dict(zip(latch_from, latch_to))
    for y in range(out.size[1]):
        for x in range(out.size[0]):
            p = px[x, y]
            if p[3] and p in table:
                px[x, y] = table[p]
    return out

def rgba(*rgb):
    return tuple(rgb) + (255,)

ROLES = {
    # name: (shell, body ramp outline/shade/main/hi, latch ramp dark/mid/hi, glyph, glyph colour)
    'hos': ('compact', [rgba(16, 20, 38), rgba(28, 35, 66), rgba(40, 52, 96), rgba(64, 80, 132)],
            [rgba(42, 44, 50), rgba(74, 78, 86), rgba(112, 118, 128)], N_GLYPH, rgba(196, 202, 212)),
    'consultant': ('large', [rgba(26, 60, 44), rgba(40, 88, 64), rgba(49, 110, 74), rgba(68, 148, 85)],
            [rgba(130, 84, 20), rgba(184, 132, 48), rgba(222, 182, 61)], N_GLYPH, rgba(222, 182, 61)),
    'blueshield': ('large', [rgba(20, 30, 62), rgba(36, 56, 110), rgba(52, 84, 156), rgba(84, 120, 196)],
            [rgba(90, 96, 108), rgba(140, 146, 158), rgba(196, 202, 212)], SHIELD_GLYPH, rgba(220, 226, 236)),
    'warden': ('large', [rgba(48, 10, 14), rgba(88, 20, 26), rgba(128, 32, 38), rgba(168, 52, 56)],
            [rgba(24, 25, 27), rgba(40, 41, 45), rgba(70, 72, 78)], N_GLYPH, rgba(196, 202, 212)),
}

bespoke = {}
for role, (shell, body, latch, glyph, glyph_colour) in ROLES.items():
    for s in SUFFIXES:
        if shell == 'large':
            fr = recolour(large[s], LARGE_BODY, body, LARGE_LATCH, latch)
            gx, gy = 13, 11
        else:
            fr = recolour(compact[s], SMALL_BODY, body, SMALL_LATCH, latch)
            gx, gy = 10, 10
        if s != '-open':
            stamp(fr, glyph, gx, gy, glyph_colour, body[1])
        bespoke[f'case_{role}{s}'] = fr

# GAGS base: large shell split into body (colour 1), latch (colour 2) and fixed layers.
# Default body colour #B3B3B3 is the brightest body tone, default latch #5A5D63 the brightest latch tone.
BODY_GREY = [74, 137, 199, 255]
LATCH_GREY = [89, 153, 255]
gags = {}
for s in SUFFIXES:
    src = large[s]
    body = Image.new('RGBA', (32, 32)); latch = Image.new('RGBA', (32, 32)); fixed = Image.new('RGBA', (32, 32))
    for y in range(32):
        for x in range(32):
            p = src.getpixel((x, y))
            if not p[3]:
                continue
            if p in LARGE_BODY:
                v = BODY_GREY[LARGE_BODY.index(p)]; body.putpixel((x, y), (v, v, v, 255))
            elif p in LARGE_LATCH:
                v = LATCH_GREY[LARGE_LATCH.index(p)]; latch.putpixel((x, y), (v, v, v, 255))
            else:
                fixed.putpixel((x, y), p)
    gags[f'case_signature{s}_body'] = body
    gags[f'case_signature{s}_latch'] = latch
    gags[f'case_signature{s}_fixed'] = fixed


# GAGS compact: the trappiste shell with its X kept as a third colour. The LED goes top left so it clears the X.
LOGO_BOX = (19, 10, 25, 16)
X_GREY = {SMALL_LATCH[0]: 138, SMALL_LATCH[1]: 210, SMALL_LATCH[2]: 255}

def compact_gags_source(suffix):
    if suffix == '-open':
        return sets['case_trappiste-open'].copy()
    fr = sets['case_trappiste'].copy()
    dark, bright = LED[suffix]
    for dy in range(3):
        for dx in range(3):
            fr.putpixel((8 + dx, 11 + dy), dark)
    fr.putpixel((9, 12), bright); fr.putpixel((10, 12), bright)
    return fr

compact_gags = {}
for s in SUFFIXES:
    src = compact_gags_source(s)
    body = Image.new('RGBA', (32, 32)); latch = Image.new('RGBA', (32, 32))
    mark = Image.new('RGBA', (32, 32)); fixed = Image.new('RGBA', (32, 32))
    for y in range(32):
        for x in range(32):
            p = src.getpixel((x, y))
            if not p[3]:
                continue
            in_logo = s != '-open' and LOGO_BOX[0] <= x < LOGO_BOX[2] and LOGO_BOX[1] <= y < LOGO_BOX[3]
            if p in SMALL_BODY:
                v = BODY_GREY[SMALL_BODY.index(p)]; body.putpixel((x, y), (v, v, v, 255))
            elif p in SMALL_LATCH and in_logo:
                v = X_GREY[p]; mark.putpixel((x, y), (v, v, v, 255))
            elif p in SMALL_LATCH:
                v = LATCH_GREY[SMALL_LATCH.index(p)]; latch.putpixel((x, y), (v, v, v, 255))
            else:
                fixed.putpixel((x, y), p)
    compact_gags[f'case_signature_compact{s}_body'] = body
    compact_gags[f'case_signature_compact{s}_latch'] = latch
    compact_gags[f'case_signature_compact{s}_mark'] = mark
    compact_gags[f'case_signature_compact{s}_fixed'] = fixed

write_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_compact_gags.dmi', compact_gags)
write_dmi(f'{BS}/modular_zubbers/icons/obj/signature_cases.dmi', bespoke)
write_dmi(f'{BS}/modular_zubbers/icons/obj/signature_case_gags.dmi', gags)

# preview: composite the GAGS base at default colours next to the bespoke cases
def multiply(layer, hexcol):
    c = tuple(int(hexcol[i:i + 2], 16) for i in (0, 2, 4))
    out = layer.copy(); px = out.load()
    for y in range(32):
        for x in range(32):
            p = px[x, y]
            if p[3]:
                px[x, y] = (round(p[0] * c[0] / 255), round(p[1] * c[1] / 255), round(p[2] * c[2] / 255), p[3])
    return out

def compose(s, c1, c2):
    out = Image.new('RGBA', (32, 32))
    out.alpha_composite(multiply(gags[f'case_signature{s}_body'], c1))
    out.alpha_composite(multiply(gags[f'case_signature{s}_latch'], c2))
    out.alpha_composite(gags[f'case_signature{s}_fixed'])
    return out

rows = [[compose(s, 'B3B3B3', '5A5D63') for s in SUFFIXES]]

def compose_compact(s, c1, c2, c3):
    out = Image.new('RGBA', (32, 32))
    out.alpha_composite(multiply(compact_gags[f'case_signature_compact{s}_body'], c1))
    out.alpha_composite(multiply(compact_gags[f'case_signature_compact{s}_latch'], c2))
    out.alpha_composite(multiply(compact_gags[f'case_signature_compact{s}_mark'], c3))
    out.alpha_composite(compact_gags[f'case_signature_compact{s}_fixed'])
    return out

rows += [[compose_compact(s, 'B3B3B3', '5A5D63', '4A86D8') for s in SUFFIXES]]
rows += [[large[s] for s in SUFFIXES]]
rows += [[bespoke[f'case_{r}{s}'] for s in SUFFIXES] for r in ROLES]
scale = 5
prev = Image.new('RGBA', (4 * 34 * scale, len(rows) * 34 * scale), (54, 57, 63, 255))
for ri, row in enumerate(rows):
    for ci, fr in enumerate(row):
        big = fr.resize((32 * scale, 32 * scale), Image.NEAREST)
        prev.alpha_composite(big, (ci * 34 * scale, ri * 34 * scale - 8 * scale if ri else ri))
prev.save(sys.argv[1] if len(sys.argv) > 1 else 'preview.png')
