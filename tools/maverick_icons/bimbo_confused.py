"""
Rebuilds the "bimbo_confused" alert icon in modular_~maverick/icons/hud/bimbo_alert.dmi.

The icon is derived, not drawn: the question mark comes from icons/hud/radial_fishing.dmi
("misaligned_question_mark"), recoloured into the pinks of the "bimbo_heat" thermometer, then given the
thermometer's light rim and dark outer edge so the two alerts read as a set.

Run from the repo root: python3 tools/maverick_icons/bimbo_confused.py
"""
import re
from PIL import Image, PngImagePlugin

ALERT_DMI = "modular_~maverick/icons/hud/bimbo_alert.dmi"
SOURCE_DMI = "icons/hud/radial_fishing.dmi"
SOURCE_STATE = "misaligned_question_mark"
NEW_STATE = "bimbo_confused"
RIM = (241, 241, 241, 255)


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


def frame_of(states, name):
    return next(frames[0] for state, _, frames in states if state == name)


def outline(image, color):
    result = image.copy()
    src, dst = image.load(), result.load()
    for y in range(image.size[1]):
        for x in range(image.size[0]):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < image.size[0] and 0 <= ny < image.size[1] and src[nx, ny][3]:
                    dst[x, y] = color
                    break
    return result


def main():
    width, height, alert_states = read_dmi(ALERT_DMI)
    heat = frame_of(alert_states, "bimbo_heat")
    palette = sorted({p for p in getattr(heat, "get_flattened_data", heat.getdata)() if p[3]}, key=lambda c: sum(c[:3]))
    darkest = palette[0]
    pinks = [c for c in palette if abs(c[0] - c[1]) >= 20]

    _, _, source_states = read_dmi(SOURCE_DMI)
    mark = frame_of(source_states, SOURCE_STATE)
    body = Image.new("RGBA", mark.size)
    src, dst = mark.load(), body.load()
    for y in range(mark.size[1]):
        for x in range(mark.size[0]):
            r, g, b, a = src[x, y]
            if not a:
                continue
            light = (0.299 * r + 0.587 * g + 0.114 * b) / 255
            dst[x, y] = pinks[min(len(pinks) - 1, 2 + int(light * (len(pinks) - 2)))]
    icon = outline(outline(body, RIM), darkest)

    alert_states = [s for s in alert_states if s[0] != NEW_STATE]
    alert_states.append((NEW_STATE, "\tdirs = 1\n\tframes = 1\n", [icon]))
    write_dmi(ALERT_DMI, width, height, alert_states)
    print(f"Wrote {NEW_STATE} to {ALERT_DMI}")


if __name__ == "__main__":
    main()
