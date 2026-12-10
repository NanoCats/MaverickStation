"""Run from any directory with Python 3 and Pillow. See the generated report."""
import argparse
from collections import Counter, defaultdict
from functools import cache
import math
from pathlib import Path
import re
import subprocess

from PIL import Image, ImageChops, ImageDraw

CASING = "/obj/item/ammo_casing"
BOX = "/obj/item/ammo_box"
FIELDS = (
    "parent_type name icon icon_state base_icon_state caliber projectile_type ammo_type "
    "ammo_to_spawn max_ammo multiple_sprites multiple_sprite_use_base ammo_band_color ammo_band_icon "
    "ammo_band_icon_empty greyscale_config greyscale_colors color abstract_type lead_or_laser"
).split()
FIELD = re.compile(r"\t(?:var/(?:\w+/)*)?(" + "|".join(FIELDS) + r")\s*=\s*(.+)")
TYPE = re.compile(r"(/(?:\w+/)*\w+)(?:/(?:proc/)?(\w+)\(.*)?$")
SIMPLE = re.compile(r"""(?:'[^']*'|"[^"\[\]]*"|/\w[\w/]*|\d+|TRUE|FALSE|null)""")
R10_REMOVAL = "61031f6cfb9f00020a30a099a6cd3f592933ee94"
R10_PARENT = "8c543dc24e7b2dc91e4fc0574f860485f34785a8"
R10_EARLIER = "5acd25e0f5c224f6e92b9d62efeaf75ac30be76f"
R10_VARIANTS = ("", "/rubber", "/fire", "/ap", "/hp", "/ihdf")
R10_TYPES = {
    prefix + variant
    for prefix in (CASING + "/c10mm", BOX + "/c10mm/speedloader")
    for variant in R10_VARIANTS
} | {BOX + "/magazine/internal/cylinder/nt_sec"}

BAND_MACROS = ("MAGAZINE_TYPE_INCENDIARY", "MAGAZINE_TYPE_HOLLOWPOINT", "MAGAZINE_TYPE_ARMORPIERCE")


def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()


def sources(root):
    files = set(git(root, "ls-files", "*.dm").splitlines())
    includes = []

    def visit(path):
        for line in (root / path).read_text(errors="replace").splitlines():
            match = re.match(r'#include "([^"]+)"', line)
            if not match:
                continue
            child = Path(match[1].replace("\\", "/"))
            if not (root / child).is_file():
                child = Path(path).parent / child
            if child.suffix == ".dme" and (root / child).is_file():
                visit(child)
            if child.as_posix() in files:
                includes.append(child.as_posix())

    visit("tgstation.dme")
    return includes, sorted(files - set(includes))


def inventory(root):
    included, remaining = sources(root)
    included_set = set(included)
    definitions = defaultdict(dict)
    procedures = defaultdict(dict)
    locations = defaultdict(list)
    constants = defaultdict(set)
    macros = defaultdict(set)
    for path in included + remaining:
        current = method = None
        comment = False
        source_lines = (root / path).read_text(errors="replace").splitlines()
        for index, raw in enumerate(source_lines, 1):
            if comment or raw.lstrip().startswith("/*"):
                comment = "*/" not in raw
                continue
            line = raw.split("//", 1)[0].rstrip()
            if not line:
                continue
            source = f"{path}:{index}"
            match = re.fullmatch(r"#define (\w+)\s+(.+)", line)
            if match and path in included_set:
                key, value = match.groups()
                if SIMPLE.fullmatch(value):
                    constants[key].add(value)
                if key in BAND_MACROS:
                    body = source_lines[index]
                    band = re.fullmatch(r"\s*ammo_band_color = (COLOR_AMMO_\w+);\s*\\", body)
                    if band:
                        macros[key].add(band[1])
            if line.startswith("#"):
                continue
            if not line[0].isspace():
                header = TYPE.fullmatch(line.removesuffix(" {"))
                current, method = header.groups() if header else (None, None)
                if current and method is None:
                    locations[current].append((source, path in included_set))
                if current and method and path in included_set:
                    procedures[current][method] = (source, [])
                continue
            if not current or path not in included_set:
                continue
            if method:
                procedures[current][method][1].append((line.strip(), source))
                continue
            match = FIELD.fullmatch(line)
            if match:
                definitions[current][match[1]] = (match[2], source)
            elif line.strip() in BAND_MACROS:
                definitions[current]["ammo_band_color"] = (line.strip(), source)
    return definitions, procedures, locations, constants, macros


@cache
def frames(path):
    with Image.open(path) as png:
        metadata = png.info.get("Description", "")
        tiles = png.convert("RGBA")
    states = {}
    size = {"width": 32, "height": 32}
    cursor = 0
    for line in metadata.splitlines():
        dim = re.fullmatch(r"\s*(width|height)\s*=\s*(\d+)", line)
        if dim:
            size[dim[1]] = int(dim[2])
        state = re.fullmatch(r'state\s*=\s*"(.*)"', line.strip())
        if state:
            cursor += directions * count if states else 0
            states.setdefault(state[1], cursor)
            directions = count = 1
        layout = re.fullmatch(r"\s*(dirs|frames)\s*=\s*(\d+)", line)
        if layout:
            if layout[1] == "dirs":
                directions = int(layout[2])
            else:
                count = int(layout[2])
    return tiles, states, size["width"], size["height"]


def frame(root, icon, state):
    tiles, states, width, height = frames(root / icon)
    row, column = divmod(states[state], tiles.width // width)
    left, top = column * width, row * height
    return tiles.crop((left, top, left + width, top + height))


def colour(pixels):
    histogram = Counter(pixel[:3] for pixel in pixels if pixel[3] > 0)
    if not histogram:
        return ""
    rgb = min(histogram, key=lambda value: (-histogram[value], value))
    return "#" + bytes(rgb).hex().upper()


def tint_overlay(base, overlay, tint):
    digits = tint.removeprefix("#")
    rgba = bytes.fromhex(digits if len(digits) == 8 else digits + "FF")
    tinted = ImageChops.multiply(overlay, Image.new("RGBA", overlay.size, tuple(rgba)))
    composite = Image.alpha_composite(base, tinted)
    sample = [pixel for pixel, mask in zip(composite.get_flattened_data(), tinted.get_flattened_data()) if mask[3]]
    return composite, colour(sample)


KIND_PATTERNS = (
    ("Spent", r"\bspent\b"),
    ("Hollow point", r"hollow[ _-]?point|dumdum|\bhp\b"),
    ("Armour piercing", r"armou?r[ _-]?pierc|\bpiercing\b|\bap\b"),
    ("Rubber", r"rubber|\bbouncy\b"),
    ("Incendiary", r"incendiary|dragon.?s?breath|hotshot|hot shot|hellfire|\bfire\b|/inc\b"),
    ("Cryogenic", r"iceblox|cryogenic|\bcryo\b"),
    ("Tracking", r"\btrac\b|tracking"),
    ("IHDF", r"\bihdf\b"),
    ("Compressed", r"\bcompressed\b"),
    ("Match", r"\bmatch\b"),
    ("True Strike", r"true strike|/true\b"),
    ("Phasic", r"phasic"),
    ("Homing", r"heartseeker|\bhoming\b"),
    ("Buckshot", r"buckshot"),
    ("Beanbag", r"beanbag"),
    ("Foam", r"foam|donksoft"),
    ("Explosive", r"explosive|frag12|frag-12|\bexplosive\b|\bhe\b"),
    ("Stun", r"stunslug|taser|\bstun\b"),
    ("Flechette", r"flechette"),
    ("Flare", r"flare"),
    ("Ion", r"\bion\b"),
    ("Dart", r"\bdart\b|syringe"),
    ("Slug", r"\bslug\b|shotgun_slug"),
    ("Energy", r"/(?:beam|energy)/|laser|plasma"),
    ("Arrow", r"arrow"),
)


def round_kind(path, projectile, name):
    text = f"{path} {projectile} {name}".lower()
    for kind, pattern in KIND_PATTERNS:
        if re.search(pattern, text):
            if kind == "Match" and re.search(r"/true\b|true strike", text):
                return "True Strike"
            return kind
    if projectile in {f"/obj/projectile/bullet/{calibre}" for calibre in ("c10mm", "c9mm", "c45", "c38", "c357", "c46x30mm", "n762")}:
        return "Lethal"
    if projectile.startswith("/obj/projectile/bullet/"):
        return "Ballistic, unspecified"
    return "Unclassified"


def full_state(values, state, body):
    base = values("base_icon_state")
    capacity = values("max_ammo")
    assignment = [line for line, _ in body if line.startswith("icon_state = ")]
    if assignment:
        expression = assignment[-1].removeprefix("icon_state = ")
        rounded = re.fullmatch(r'"\[base_icon_state\]-\[round\(ammo_count\(\), (\d+)\)\]"', expression)
        scaled = re.fullmatch(r'"\[base_icon_state\]-\[round\(ammo_count\(\)/(\d+), (\d+)\)\]"', expression)
        if scaled and base and capacity.isdecimal():
            divisor, step = map(int, scaled.groups())
            return f"{base}-{int(capacity) // (divisor * step) * step}"
        if rounded and base and capacity.isdecimal():
            step = int(rounded[1])
            return f"{base}-{int(capacity) // step * step}"
        if expression == '"[base_icon_state]-[LAZYLEN(stored_ammo) ? "full" : "empty"]"' and base:
            return base + "-full"
        if expression == '"[base_icon_state][ammo_count() ? "-ammo" : ""]"' and base:
            return base + "-ammo"
        if expression == '"[base_icon_state]-base"' and base:
            return base + "-base"
        if expression == '"[base_icon_state]-[ceil(ammo_count(FALSE)/8)*8]"' and base and capacity.isdecimal():
            return f"{base}-{math.ceil(int(capacity) / 8) * 8}"
        if expression == '"a7mm-[min(round(ammo_count(), 10), 50)]"' and capacity.isdecimal():
            return f"a7mm-{min(int(capacity) // 10 * 10, 50)}"
        return ""
    if body:
        return ""
    mode = values("multiple_sprites", raw=True)
    if mode in ("AMMO_BOX_FULL_EMPTY", "AMMO_BOX_PER_BULLET"):
        prefix = base if values("multiple_sprite_use_base") == "TRUE" else state
        suffix = "full" if mode == "AMMO_BOX_FULL_EMPTY" else capacity
        return f"{prefix}-{suffix}" if prefix and suffix else ""
    return state if mode in ("", "AMMO_BOX_ONE_SPRITE") else ""


def survey(root, historical=None):
    definitions, procedures, locations, constants, macros = inventory(root)

    @cache
    def ancestry(path):
        if not path:
            return ()
        parent, _ = definitions.get(path, {}).get("parent_type", (path.rpartition("/")[0], ""))
        return (path,) + ancestry(parent if parent.startswith("/") else "")

    def scalar(raw):
        if raw in macros and len(macros[raw]) == 1:
            raw = next(iter(macros[raw]))
        if raw in constants and len(constants[raw]) == 1:
            raw = next(iter(constants[raw]))
        return raw.strip('"\'') if raw != "null" and SIMPLE.fullmatch(raw) else ""

    def lookup(path, field):
        for ancestor in ancestry(path):
            if field in definitions.get(ancestor, {}):
                return definitions[ancestor][field]
        return "", ""

    def proc(path, method):
        for ancestor in ancestry(path):
            if method in procedures.get(ancestor, {}):
                return ancestor, *procedures[ancestor][method]
        return "", "", []

    rows = []
    for path, declarations in sorted(locations.items()):
        parents = ancestry(path)
        casing = CASING in parents
        _, population_source, population = proc(path, "PopulateContents")
        direct_loads = sorted({
            match[0] for line, _ in population
            for match in re.finditer(r"/obj/item/ammo_(?:box|casing)(?:/\w+)+", line)
        })
        storage = path.startswith("/obj/item/storage/") and (
            "/obj/item/storage/box/ammo_box" in parents
            or any(ancestor.startswith("/obj/item/storage/toolbox/ammobox") for ancestor in parents)
            or (path.startswith("/obj/item/storage/box/") and direct_loads)
        )
        if not casing and BOX not in parents and not storage:
            continue
        if historical is not None and path not in historical:
            continue
        source, included = next((entry for entry in reversed(declarations) if entry[1]), declarations[0])
        subtype = "Casing" if casing else "Ammo box"
        for prefix, label in (
            (BOX + "/magazine", "Magazine"),
            (BOX + "/speedloader", "Speed loader"),
            (BOX + "/advanced/s12gauge", "Shell box"),
        ):
            if prefix in parents or ("/speedloader" in path and label == "Speed loader"):
                subtype = label
        issues = []

        def get(field, raw=False, subject=path):
            expression, location = lookup(subject, field)
            if raw:
                return expression
            value = scalar(expression)
            if expression and expression not in ('null', '""') and not value:
                issues.append(f"{field} `{expression}` at `{location}`")
            return value

        ammo = path if casing else get("ammo_type")
        if storage:
            contents = get("ammo_to_spawn") or (direct_loads[0] if len(direct_loads) == 1 else "")
            ammo = get("ammo_type", subject=contents) if BOX in ancestry(contents) else contents
        projectile = get("projectile_type", subject=ammo)
        caliber = get("caliber") or get("caliber", subject=ammo)
        name = get("name", subject=ammo)
        kind = round_kind(ammo, projectile, name)
        if not included:
            issues.append(f"declaration outside tgstation.dme at `{source}`")
        if lookup(path, "abstract_type")[0] == path:
            issues.append(f"abstract base at `{lookup(path, 'abstract_type')[1]}`")
        if kind == "Unclassified":
            issues.append(f"round kind at `{lookup(ammo, 'projectile_type')[1] or source}`")
        if not caliber:
            issues.append(f"no resolved calibre at `{lookup(ammo, 'caliber')[1] or source}`")
        if not casing and (not ammo or ammo == CASING):
            issues.append(f"no specific default load at `{lookup(path, 'ammo_type')[1] or population_source or source}`")

        icon, state = get("icon"), get("icon_state")
        owner, state_source, body = proc(path, "update_icon_state")
        if casing:
            if owner == CASING and state and projectile:
                state += "-live"
            elif owner and owner != CASING:
                state = ""
        elif state:
            state = full_state(get, state, body if owner != BOX else [])
        if not state:
            issues.append(f"full/live state at `{state_source or lookup(path, 'icon_state')[1] or source}`")
        tint, band, empty = (get(field) for field in ("ammo_band_color", "ammo_band_icon", "ammo_band_icon_empty"))
        if tint and not band:
            issues.append(f"band tint without an active band state at `{lookup(path, 'ammo_band_color')[1]}`")
        dynamic = False
        for field in ("greyscale_config", "greyscale_colors", "color"):
            expression, location = lookup(path, field)
            if expression and expression not in ('null', '""'):
                dynamic = True
                issues.append(f"{field} affects rendered colour at `{location}`")
        for ancestor in parents:
            for method in ("Initialize", "New"):
                if method not in procedures.get(ancestor, {}):
                    continue
                _, initial = procedures[ancestor][method]
                for line, location in initial:
                    if re.match(r"(?:src\.)?(?:icon|icon_state|color|ammo_type|ammo_band_\w+|greyscale_\w+)\s*=|apply_generic_art\(", line):
                        dynamic = True
                        issues.append(f"runtime appearance or load at `{location}`")
        colour_source, measured, art = "", "", None
        if all((included, icon, state)) and not dynamic:
            try:
                art = frame(root, icon, state)
            except (OSError, KeyError, ZeroDivisionError):
                issues.append(f"DMI state unavailable at `{state_source or lookup(path, 'icon_state')[1] or source}`")

        overlay_owner, overlay_source, _ = proc(path, "update_overlays")
        other_overlay = overlay_owner not in ("", BOX, BOX + "/speedloader/c38")
        if other_overlay:
            issues.append(f"additional overlays at `{overlay_source}`")
        if art is not None and overlay_owner == BOX + "/speedloader/c38":
            lead = get("lead_or_laser", subject=ammo)
            capacity = get("max_ammo")
            try:
                if not lead or not capacity.isdecimal():
                    raise KeyError("unresolved positional overlay")
                for number in range(1, int(capacity) + 1):
                    art = Image.alpha_composite(art, frame(root, icon, f"38-{lead}-{number}"))
            except (OSError, KeyError, ValueError):
                other_overlay = True
                issues.append(f"positional round overlays at `{overlay_source}`")

        if tint and band:
            colour_source = "ammo_band_color"
            if art is not None and not other_overlay:
                try:
                    art, measured = tint_overlay(art, frame(root, icon, band), tint)
                    if not measured:
                        raise ValueError("empty band mask")
                except (OSError, KeyError, ValueError):
                    issues.append(f"band pixels unresolved at `{lookup(path, 'ammo_band_icon')[1]}`")
            elif icon and state and not dynamic and not other_overlay:
                # The configured band can survive removal of the full base state in historical art.
                try:
                    mask = frame(root, icon, band)
                    _, measured = tint_overlay(Image.new("RGBA", mask.size), mask, tint)
                    if measured:
                        colour_source = "ammo_band_color (overlay only)"
                except (OSError, KeyError, ValueError):
                    issues.append(f"band state unavailable at `{lookup(path, 'ammo_band_icon')[1]}`")
        elif art is not None and not other_overlay and not any(
            lookup(path, field)[0] and not get(field) and lookup(path, field)[0] != "null"
            for field in ("ammo_band_color", "ammo_band_icon")
        ):
            # These hulls share the same diagonal primer/tip geometry in ammo.dmi.
            hulls = {"blshell", "gshell", "ishell", "ishell2", "rshell", "bshell", "stunshell"}
            if icon == "icons/obj/weapons/guns/ammo.dmi" and state.removesuffix("-live") in hulls:
                measured = colour(art.crop((11, 16, 15, 20)).get_flattened_data())
                colour_source = "Sprite hull"
            elif icon == "icons/obj/weapons/guns/ammo.dmi" and state == "s-casing-live":
                measured = colour(art.crop((12, 15, 14, 17)).get_flattened_data())
                colour_source = "Sprite tip (shared)"
            else:
                measured = colour(art.get_flattened_data())
                colour_source = "Sprite body (proxy)" if measured else ""
            if not measured:
                issues.append(f"no visible pixels at `{source}`")
        rows.append(dict(path=path, source=source, kind=kind, subtype=subtype, ammo=ammo,
                         caliber=caliber, icon=icon, state=state, tint=tint, band=band,
                         empty=empty, colour_source=colour_source, measured=measured,
                         issues=list(dict.fromkeys(issues)), art=art, historical=historical is not None))
    by_type = {row["path"]: row for row in rows}
    for row in rows:
        if row["colour_source"] != "Sprite body (proxy)":
            continue
        parent = next((by_type[key] for key in ancestry(row["path"])[1:] if key in by_type), None)
        if parent and parent["icon"] == row["icon"] and parent["colour_source"] == "Sprite body (proxy)":
            art, reference = row["art"], parent["art"]
            pixels, original = art.get_flattened_data(), reference.get_flattened_data()
            visible = sum(pixel[3] > 0 for pixel in pixels)
            changed = [pixel for pixel, before in zip(pixels, original) if pixel != before]
            if art.getbbox() == reference.getbbox() and 0 < len(changed) <= visible / 3 and all(pixel[3] for pixel in changed):
                row["measured"] = colour(changed)
                row["colour_source"] = "Sprite variant pixels"
                row["reference"] = parent["path"]
        if row["colour_source"] == "Sprite body (proxy)":
            row["issues"].append(f"no isolated marking sample at `{row['source']}`")
    return rows


def contact_sheet(rows, target):
    width, cell_width, cell_height = 1100, 220, 168
    groups = defaultdict(list)
    for row in rows:
        if row["art"] is not None:
            groups[row["kind"]].append(row)
    height = 52 + sum(32 + cell_height * math.ceil(len(group) / 5) for group in groups.values())
    sheet = Image.new("RGB", (width, height), "#20252B")
    draw = ImageDraw.Draw(sheet)
    draw.text((12, 14), "Ammo colour survey | 4x | IDs match the report", fill="white")
    top = 44
    for kind, group in groups.items():
        draw.text((12, top), kind, fill="#FFFFFF")
        top += 32
        for index, row in enumerate(group):
            x = (index % 5) * cell_width
            y = top + (index // 5) * cell_height
            art = row["art"]
            art = art.resize((art.width * 4, art.height * 4), Image.Resampling.NEAREST)
            sheet.paste(art, (x + 8, y), art)
            label = row["path"].split("/")[-1]
            draw.text((x + 8, y + 132), f"{row['id']}  {label}"[:39], fill="white")
            draw.text((x + 8, y + 147), f"{row['caliber'] or '?'}  {row['measured'] or '?'}"[:39], fill="#D6DEE6")
        top += cell_height * math.ceil(len(group) / 5)
    sheet.save(target)


def report(rows, revision, history, out):
    rows.sort(key=lambda row: (row["kind"], row["historical"], row["path"]))
    for index, row in enumerate(rows, 1):
        row["id"] = f"A{index:03}"
    groups = defaultdict(list)
    for row in rows:
        groups[row["kind"]].append(row)

    lines = [
        "# Ammo colour survey", "",
        f"MaverickStation source commit `{revision}`.", "",
        f"{len(rows)} type rows. "
        f"{sum(r['colour_source'] in ('ammo_band_color', 'ammo_band_color (earlier full art)') and bool(r['measured']) for r in rows)} have measured runtime bands. "
        f"{sum(r['colour_source'] == 'Sprite body (proxy)' for r in rows)} have a body swatch with no isolated marking. "
        f"{sum(not r['measured'] for r in rows)} have no defensible pixel sample.", "",
        "Default full containers and live casings only. DMI previews use the first frame and direction. The standard shell hull uses pixel rectangle x=11–14, y=16–19. "
        "The shared live casing tip uses x=12–13, y=15–16. Variant pixels are localized changes against the listed parent art and may include decorative details. "
        "Runtime-band hex is the most frequent RGB under the tinted mask after alpha compositing. "
        "The configured tint is listed separately, including alpha where present. An overlay-only sample "
        "uses a transparent background when the full base state is missing. "
        "Sprite body is the most frequent visible RGB across the frame. It is a proxy for appearance "
        "and may represent the case or housing instead of a tip or printed mark. "
        "Round-kind groups use casing and projectile identifiers. Ballistic, unspecified retains "
        "projectiles without a more specific identified effect.", "",
        "Rerun from the checkout with Python 3 and Pillow 12.1 or later installed. "
        "Run `python3 maverick/notes/tasks/ammo-colour-survey.py` "
        "for MaverickStation. To include the historical rows, pass "
        "`--historical-checkout /path/to/Bubberstation` with that checkout at the pre-removal revision below. Pass `--historical-art-checkout /path/to/earlier/Bubberstation` for the earlier full-loader art.", "",
        "## Bubberstation R10", "", history, "",
    ]
    historical_bands = [row for row in rows if row["historical"] and row["tint"]]
    if historical_bands:
        lines += ["| ID | Round kind | Configured tint | Measured band |",
                  "| --- | --- | --- | --- |"]
        for row in historical_bands:
            lines.append(f"| {row['id']} | {row['kind']} | {row['tint'].upper()} | {row['measured'] or '-'} |")
        lines.append("")
    lines += ["## Contact sheets", ""]
    for kind, subset in groups.items():
        visible = [row for row in subset if row["art"] is not None]
        if not visible:
            continue
        slug = re.sub(r"[^a-z0-9]+", "-", kind.lower()).strip("-")
        filename = f"ammo-colour-survey-contact-{slug}.png"
        contact_sheet(visible, out / filename)
        lines.append(f"- [{kind} at 4×]({filename})")
    lines += ["", "## Conflicts", "",
              "Exact RGB matches. The configured tint comparison includes known tints whose full appearance is unresolved.", ""]
    for origin in ("Configured tint", "Rendered marks", "Sprite body (proxy)"):
        by_kind, by_hex = defaultdict(lambda: defaultdict(list)), defaultdict(lambda: defaultdict(list))
        for row in rows:
            source = row["colour_source"]
            value = ""
            if origin == "Configured tint" and source.startswith("ammo_band_color"):
                value = row["tint"].upper()
            if origin == "Rendered marks" and source in ("ammo_band_color", "ammo_band_color (earlier full art)", "Sprite hull", "Sprite tip (shared)", "Sprite variant pixels"):
                value = row["measured"]
            if origin == source == "Sprite body (proxy)":
                value = row["measured"]
            if value and row["kind"] != "Unclassified":
                by_kind[row["kind"]][value].append(row["id"])
                by_hex[value][row["kind"]].append(row["id"])
        lines += [f"### {origin}", ""]
        for heading, mapping in (("One kind, multiple colours", by_kind), ("One colour, multiple kinds", by_hex)):
            lines.extend([f"**{heading}**", ""])
            conflicts = {key: values for key, values in mapping.items() if len(values) > 1}
            for key, values in sorted(conflicts.items()):
                detail = ", ".join(f"{value} ({', '.join(ids)})" for value, ids in sorted(values.items()))
                lines.append(f"- **{key}** · {detail}")
            if not conflicts:
                lines.append("None measured.")
            lines.append("")
    lines += ["## Inventory", ""]
    for kind, group in groups.items():
        lines += [f"### {kind}", "",
                  "| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |",
                  "| --- | --- | --- | --- | --- | --- | --- | --- |"]
        for row in group:
            path = row["path"] + (" (historical)" if row["historical"] else "")
            cells = [
                row["id"], f"`{path}`", row["subtype"], row["caliber"],
                f"`{row['ammo']}`" if row["ammo"] != row["path"] and row["ammo"] else "",
                f"`{row['icon']}` · `{row['state'] or '?'}`" if row["icon"] else "",
                " · ".join(filter(None, (row["measured"], row["colour_source"],
                                         f"vs `{row['reference']}`" if "reference" in row else ""))),
                " / ".join((row["band"] or "-", row["tint"] or "-", row["empty"] or "-"))
                if any(row[field] for field in ("band", "tint", "empty")) else "",
            ]
            lines.append("| " + " | ".join(cell.replace("|", "\\|") or "-" for cell in cells) + " |")
        lines.append("")
    lines += ["## Unresolved details", ""]
    for row in rows:
        if row["issues"]:
            lines.append(f"- **{row['id']}** `{row['path']}` · " + " · ".join(row["issues"]))
    (out / "ammo-colour-survey-results.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    root = Path(__file__).resolve().parents[3]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, help="Directory for the report and contact sheets")
    parser.add_argument("--historical-art-checkout", type=Path, help="Earlier Bubberstation checkout with the intact 38-6 state")
    parser.add_argument("--historical-checkout", type=Path, help="Bubberstation checkout at the R10 source revision")
    args = parser.parse_args()
    rows = survey(root)
    history = f"Removal found with `git log -S'R10'` at [`{R10_REMOVAL[:11]}`](https://github.com/Bubberstation/Bubberstation/commit/{R10_REMOVAL}). "
    if args.historical_art_checkout and not args.historical_checkout:
        parser.error("--historical-art-checkout requires --historical-checkout")
    if args.historical_checkout:
        upstream = args.historical_checkout.resolve()
        if git(upstream, "rev-parse", "HEAD") != R10_PARENT:
            parser.error(f"Historical checkout must be at {R10_PARENT}")
        historical = survey(upstream, R10_TYPES)
        if args.historical_art_checkout:
            earlier = args.historical_art_checkout.resolve()
            if git(earlier, "rev-parse", "HEAD") != R10_EARLIER:
                parser.error(f"Earlier art checkout must be at {R10_EARLIER}")
            loader_types = {path for path in R10_TYPES if "/speedloader" in path}
            earlier_rows = {row["path"]: row for row in survey(earlier, loader_types)}
            for row in historical:
                previous = earlier_rows.get(row["path"])
                if not previous or previous["colour_source"] != "ammo_band_color":
                    continue
                fields = ("ammo", "icon", "state", "tint", "band", "empty")
                if any(row[key] != previous[key] for key in fields):
                    continue
                row.update(
                    art=previous["art"], measured=previous["measured"],
                    colour_source="ammo_band_color (earlier full art)",
                )
        rows.extend(historical)
        history += (
            f"Historical rows use the [pre-removal revision](https://github.com/Bubberstation/Bubberstation/tree/{R10_PARENT}). "
            "The revolver loaded the six-round 10mm Auto cylinder. Its dedicated speed loaders "
            "use the `+38_ammo_band` overlay. The load-count rule requests `38-6`, which is absent from "
            "the pre-removal DMI. "
        )
        if args.historical_art_checkout:
            history += (
                f"The [earlier revision](https://github.com/Bubberstation/Bubberstation/tree/{R10_EARLIER}) "
                "has `38-6`. The six earlier loader rows use that revision's full sprite and overlay. "
                "All six agree with the pre-removal definitions on the load, icon, state, and tint. "
                "The unresolved list retains the missing state at removal."
            )
        else:
            history += "The loader rows show the overlay on transparency."
    else:
        history += "Historical DMI measurements require the pre-removal checkout."
    base = git(root, "merge-base", "HEAD", "master")
    out = args.output_dir or Path(__file__).resolve().parent
    out.mkdir(parents=True, exist_ok=True)
    report(rows, base, history, out)


if __name__ == "__main__":
    main()
