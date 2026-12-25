"""
Rebuilds modular_~maverick/icons/obj/machines/heat_pump.dmi, the wall mounted heat pump with emissive states.

The heat pump art comes from the colony fabricator module (originally Skyrat's space heater art). The space
heater code asks for "<base>-<mode>-emissive" whenever the machine is on, and the upstream file has none of
those states, so every running heat pump logged a missing icon state.

Nothing is drawn here. The five upstream states are copied pixel for pixel, with one change: the heat frames'
red coils and button are hue rotated to orange (leadership's pick, 2026-12-25), keeping each shade's saturation
and value, so the shading ramp is the same. The glow cannot carry a colour of its own (emissives only use alpha),
so the colour has to live in the sprite. Each emissive frame is the set of
pixels where that frame differs from "heat_pump-off", which is exactly the lit coils and the power button.
Those pixels keep their own colours at full alpha; everything else is transparent. Frame counts and delays
match the base states, so the glow blinks in step with the button.

  heat_pump-heat-emissive     orange coils, plus the button on frame 2
  heat_pump-cool-emissive     blue coils, plus the button on frame 2
  heat_pump-standby-emissive  nothing on frame 1, the amber button on frame 2

"heat_pump-off" and "heat_pump-open" get no emissive: the code never asks for one while the machine is off,
and the open panel already draws an emissive blocker.

Run from the repo root: python3 tools/maverick_icons/heat_pump_emissive.py
"""
import colorsys
import re
import sys
from PIL import Image, PngImagePlugin

SOURCE_DMI = "modular_skyrat/modules/colony_fabricator/icons/heat_pump.dmi"
OUTPUT_DMI = "modular_~maverick/icons/obj/machines/heat_pump.dmi"
OFF_STATE = "heat_pump-off"
LIT_STATES = ("heat_pump-heat", "heat_pump-cool", "heat_pump-standby")
HEAT_STATE = "heat_pump-heat"
# the three red shades of the heat coils and button, and how far round the hue wheel they move
HEAT_REDS = ((205, 68, 86), (167, 51, 91), (84, 42, 76))
HEAT_HUE_SHIFT = 33


def read_dmi(path):
    """Returns (width, height, [(state, body, [frames])])."""
    image = Image.open(path)
    desc = image.info["Description"]
    image = image.convert("RGBA")
    width = int(re.search(r"width = (\d+)", desc).group(1))
    height = int(re.search(r"height = (\d+)", desc).group(1))
    cols = image.size[0] // width
    states, index = [], 0
    for match in re.finditer(r'state = "([^"]*)"\n((?:\t.*\n?)*)', desc):
        body = match.group(2)
        count = int(re.search(r"dirs = (\d+)", body).group(1)) * int(re.search(r"frames = (\d+)", body).group(1))
        frames = []
        for _ in range(count):
            x, y = (index % cols) * width, (index // cols) * height
            frames.append(image.crop((x, y, x + width, y + height)))
            index += 1
        states.append((match.group(1), body if body.endswith("\n") else body + "\n", frames))
    return width, height, states


def write_dmi(path, width, height, states):
    total = sum(len(frames) for _, _, frames in states)
    cols = 1
    while cols * cols < total:
        cols += 1
    rows = (total + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * width, rows * height), (0, 0, 0, 0))
    desc = f"# BEGIN DMI\nversion = 4.0\n\twidth = {width}\n\theight = {height}\n"
    index = 0
    for name, body, frames in states:
        desc += f'state = "{name}"\n{body}'
        for frame in frames:
            sheet.paste(frame, ((index % cols) * width, (index // cols) * height))
            index += 1
    desc += "# END DMI\n"
    info = PngImagePlugin.PngInfo()
    info.add_text("Description", desc, zip=True)
    sheet.save(path, format="PNG", pnginfo=info)


def hue_shift(colour, degrees):
    h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in colour))
    return tuple(round(c * 255) for c in colorsys.hsv_to_rgb((h + degrees / 360) % 1, s, v))


def recolour_heat(frame):
    """Moves the heat frame's red shades to orange. Returns the new frame and how many pixels changed."""
    swap = {red: hue_shift(red, HEAT_HUE_SHIFT) for red in HEAT_REDS}
    frame = frame.copy()
    px = frame.load()
    changed = 0
    for y in range(frame.size[1]):
        for x in range(frame.size[0]):
            r, g, b, a = px[x, y]
            if (r, g, b) in swap:
                px[x, y] = swap[(r, g, b)] + (a,)
                changed += 1
    return frame, changed


def lit_mask(frame, off):
    """Keeps the pixels of frame that differ from the off frame, as they are. Clears the rest."""
    mask = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    src, base, out = frame.load(), off.load(), mask.load()
    lit = 0
    for y in range(frame.size[1]):
        for x in range(frame.size[0]):
            if src[x, y] != base[x, y]:
                out[x, y] = src[x, y]
                lit += 1
    return mask, lit


def main():
    width, height, states = read_dmi(SOURCE_DMI)
    recoloured = []
    for name, body, frames in states:
        if name == HEAT_STATE:
            new_frames = []
            for number, frame in enumerate(frames, 1):
                frame, changed = recolour_heat(frame)
                print(f"{name} frame {number}: {changed} red pixels moved to orange")
                new_frames.append(frame)
            frames = new_frames
        recoloured.append((name, body, frames))
    by_name = {name: (body, frames) for name, body, frames in recoloured}
    off = by_name[OFF_STATE][1][0]
    output = [state for state in recoloured if not state[0].endswith("-emissive")]
    for name in LIT_STATES:
        body, frames = by_name[name]
        masks = []
        for number, frame in enumerate(frames, 1):
            mask, lit = lit_mask(frame, off)
            print(f"{name}-emissive frame {number}: {lit} lit pixels")
            masks.append(mask)
        output.append((f"{name}-emissive", body, masks))
    write_dmi(OUTPUT_DMI, width, height, output)

    # the base art must come through untouched, apart from the heat recolour
    _, _, written = read_dmi(OUTPUT_DMI)
    copied = {name: frames for name, _, frames in written}
    for name, _, frames in recoloured:
        for a, b in zip(frames, copied[name]):
            if a.tobytes() != b.tobytes():
                sys.exit(f"{name} changed while copying")
    print(f"Wrote {OUTPUT_DMI}: {len(states)} states copied, heat recoloured, {len(LIT_STATES)} emissive states added")


if __name__ == "__main__":
    main()
