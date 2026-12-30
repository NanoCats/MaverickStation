"""Builds the GAGS layers for the fashion armor vest from the stock slim armor vest.

Colour 1 is the plates, colour 2 is the straps and seams, and the outline stays black.
Run from the repo root: python3 tools/maverick_icons/fashion_vest.py
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from dmi import Dmi  # noqa: E402
from PIL import Image  # noqa: E402

SOURCE_STATE = 'armoralt'
STATE = 'fashion_vest'
OUTLINE = (10, 10, 10)
# stock shade -> (layer, grey level). Grey is multiplied by the layer colour in game.
PLATES = {(37, 36, 38): 200, (57, 56, 59): 255}
STRAPS = {(19, 18, 20): 215, (24, 23, 25): 225}
DEFAULTS = ((0xE5, 0x90, 0xB9), (0x2C, 0x2B, 0x32))


def split(frame):
    w, h = frame.size
    layers = {name: Image.new('RGBA', (w, h)) for name in ('fixed', 'plates', 'straps')}
    for y in range(h):
        for x in range(w):
            r, g, b, a = frame.getpixel((x, y))
            if not a:
                continue
            rgb = (r, g, b)
            if rgb in PLATES:
                v = PLATES[rgb]
                layers['plates'].putpixel((x, y), (v, v, v, a))
            elif rgb in STRAPS:
                v = STRAPS[rgb]
                layers['straps'].putpixel((x, y), (v, v, v, a))
            else:
                layers['fixed'].putpixel((x, y), (r, g, b, a))
    return layers


def tint(layer, colour):
    out = layer.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (r * colour[0] // 255, g * colour[1] // 255, b * colour[2] // 255, a)
    return out


def build(source, layers_out, preview_out=None):
    src = Dmi.from_file(source)
    state = src.get_state(SOURCE_STATE)
    dmi = Dmi(src.width, src.height)
    split_frames = [split(frame) for frame in state.frames]
    for name in ('fixed', 'plates', 'straps'):
        out = dmi.state(f'{STATE}_{name}', dirs=state.dirs)
        for layers in split_frames:
            out.frame(layers[name])
    dmi.to_file(layers_out)
    if preview_out:
        preview = Dmi(src.width, src.height)
        out = preview.state(STATE, dirs=state.dirs)
        for layers in split_frames:
            image = Image.new('RGBA', layers['fixed'].size)
            image.alpha_composite(tint(layers['plates'], DEFAULTS[0]))
            image.alpha_composite(tint(layers['straps'], DEFAULTS[1]))
            image.alpha_composite(layers['fixed'])
            out.frame(image)
        preview.to_file(preview_out)


if __name__ == '__main__':
    build('icons/obj/clothing/suits/armor.dmi', 'modular_~maverick/icons/obj/clothing/fashion_vest_gags.dmi', 'modular_~maverick/icons/obj/clothing/fashion_vest_preview.dmi')
    build('icons/mob/clothing/suits/armor.dmi', 'modular_~maverick/icons/mob/clothing/fashion_vest_gags.dmi')
