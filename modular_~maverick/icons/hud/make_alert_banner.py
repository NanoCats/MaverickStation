"""
Makes alert_banner.dmi: the pieces of the Payday style alert banner, drawn white so the game can tint them.

Every state is a 128x32 canvas, and the pieces sit where they belong on it, so every screen object of the banner can
share one screen_loc. The bar is 112x22 and its bottom edge is 5 pixels up from the bottom of the canvas. The icon box
is 13x13, a little over half the bar's height, 2 pixels right of the bar with its top level with the bar's top edge.

States:
    bar_fill       the bar, solid white (tinted to the kind's dark colour)
    bar_brackets   the four corner brackets (tinted to the kind's bright colour)
    box            the icon box, solid white (tinted to the kind's bright colour)
    icon_<name>    a dark 11x11 glyph that sits inside the box, drawn in its final colour

It also makes alert_notice.dmi, the station notice panel: a 128x40 canvas with the panel (112x34, 3 rows down), its
2 pixel coloured edge, the thin line under the heading, and the same box and icons at its top right.

To add an icon, add an 11x11 grid to GLYPHS and run this again from anywhere: python3 make_alert_banner.py
"""
import os
from PIL import Image
from PIL.PngImagePlugin import PngInfo

HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 128, 32
BAR_W, BAR_H, BAR_BOTTOM = 112, 22, 5
BAR_TOP = H - BAR_BOTTOM - BAR_H  # row of the bar's top edge, counting down from the top
BOX = 13
BOX_X = BAR_W + 2
BOX_TOP = BAR_TOP
BRACKET = 4
INK = (12, 14, 18, 255)
WHITE = (255, 255, 255, 255)

# 11x11 glyphs, # is ink, drawn pixel for pixel at the size they show in game. Keep them centred on the middle column
# so they sit straight in the box, and leave single pixel gaps between shapes so they read at 1x.
GLYPHS = {
	"warning": [
		".....#.....",
		"....###....",
		"....#.#....",
		"...##.##...",
		"...##.##...",
		"..###.###..",
		"..###.###..",
		".#########.",
		".####.####.",
		"###########",
		"...........",
	],
	"padlock": [
		"...#####...",
		"..##...##..",
		"..#.....#..",
		"..#.....#..",
		".#########.",
		".#########.",
		".####.####.",
		".####.####.",
		".#########.",
		".#########.",
		"...........",
	],
	"runner": [
		"......###..",
		"......###..",
		"....####...",
		"...######..",
		"..#.####.#.",
		"....###....",
		"...##.##...",
		"..##...##..",
		".##.....#..",
		".#......##.",
		"...........",
	],
	"radiation": [
		"##.......##",
		"###.....###",
		"####...####",
		"####.#.####",
		"....###....",
		".....#.....",
		"....###....",
		"...#####...",
		"...#####...",
		"..#######..",
		"...........",
	],
	"biohazard": [
		"....#.#....",
		"...#...#...",
		"...#.#.#...",
		"....#.#....",
		".#...#...#.",
		"#.#.###.#.#",
		"#..#...#..#",
		".#..#.#..#.",
		"..##...##..",
		"...........",
		"...........",
	],
	"wizard": [
		"........#..",
		".......##..",
		"......###..",
		".....####..",
		".....####..",
		"....######.",
		"...#......#",
		"...#######.",
		".##########",
		"...........",
		"...........",
	],
	"skull": [
		"...#####...",
		"..#######..",
		".#########.",
		".#########.",
		".##..#..##.",
		".##..#..##.",
		".#########.",
		"..###.###..",
		"...#####...",
		"...#.#.#...",
		"...#####...",
	],
	"eye": [
		"...........",
		"....###....",
		"..##...##..",
		".#..###..#.",
		"#..#####..#",
		"#..##.##..#",
		"#..#####..#",
		".#..###..#.",
		"..##...##..",
		"....###....",
		"...........",
	],
	"void": [
		".....#.....",
		".....#.....",
		"....#.#....",
		"....#.#....",
		"..##...##..",
		"##...#...##",
		"..##...##..",
		"....#.#....",
		"....#.#....",
		".....#.....",
		".....#.....",
	],
	"cog": [
		"....#.#....",
		".#.#####.#.",
		"..##...##..",
		".##.....##.",
		".#...#...#.",
		"##..###..##",
		".#...#...#.",
		".##.....##.",
		"..##...##..",
		".#.#####.#.",
		"....#.#....",
	],
	"check": [
		"...........",
		"..........#",
		".........##",
		"........##.",
		"#......##..",
		"##....##...",
		".##..##....",
		"..####.....",
		"...##......",
		"...........",
		"...........",
	],
}

def blank():
	return Image.new("RGBA", (W, H), (0, 0, 0, 0))

def bar_fill():
	im = blank()
	for x in range(BAR_W):
		for y in range(BAR_TOP, BAR_TOP + BAR_H):
			im.putpixel((x, y), WHITE)
	return im

def bar_brackets():
	im = blank()
	left, right, top, bottom = 0, BAR_W - 1, BAR_TOP, BAR_TOP + BAR_H - 1
	for (cx, cy, dx, dy) in [(left, top, 1, 1), (right, top, -1, 1), (left, bottom, 1, -1), (right, bottom, -1, -1)]:
		for i in range(BRACKET):
			im.putpixel((cx + dx * i, cy), WHITE)
			im.putpixel((cx, cy + dy * i), WHITE)
	return im

def box():
	im = blank()
	for x in range(BOX_X, BOX_X + BOX):
		for y in range(BOX_TOP, BOX_TOP + BOX):
			im.putpixel((x, y), WHITE)
	return im

def glyph(rows):
	assert len(rows) == 11 and all(len(row) == 11 for row in rows)
	im = blank()
	for r, row in enumerate(rows):
		for c, ch in enumerate(row):
			if ch == "#":
				im.putpixel((BOX_X + 1 + c, BOX_TOP + 1 + r), INK)
	return im

# The station notice panel: its own canvas, taller than the banner's, with the same box and icons at its top right
NOTICE_H = 40
NOTICE_TOP = 3
NOTICE_PANEL_H = 34
NOTICE_DIVIDER_ROW = 16

def notice_states():
	def blank_n():
		return Image.new("RGBA", (W, NOTICE_H), (0, 0, 0, 0))
	fill_im = blank_n()
	edge = blank_n()
	divider = blank_n()
	for y in range(NOTICE_TOP, NOTICE_TOP + NOTICE_PANEL_H):
		for x in range(BAR_W):
			fill_im.putpixel((x, y), WHITE)
		for x in range(2):
			edge.putpixel((x, y), WHITE)
	for x in range(6, BAR_W - 6):
		divider.putpixel((x, NOTICE_DIVIDER_ROW), WHITE)
	box_im = blank_n()
	for x in range(BOX_X, BOX_X + BOX):
		for y in range(NOTICE_TOP, NOTICE_TOP + BOX):
			box_im.putpixel((x, y), WHITE)
	states = [("panel_fill", fill_im), ("panel_edge", edge), ("panel_divider", divider), ("box", box_im)]
	for name, rows in GLYPHS.items():
		im = blank_n()
		size = len(rows)
		off = (BOX - size) // 2
		for r, row in enumerate(rows):
			for c, ch in enumerate(row):
				if ch == "#":
					im.putpixel((BOX_X + off + c, NOTICE_TOP + off + r), INK)
		states.append(("icon_" + name, im))
	return states

def write_dmi(path, states, height):
	sheet = Image.new("RGBA", (W * len(states), height), (0, 0, 0, 0))
	description = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % W, "\theight = %d" % height]
	for index, (name, image) in enumerate(states):
		sheet.paste(image, (index * W, 0))
		description += ['state = "%s"' % name, "\tdirs = 1", "\tframes = 1"]
	description.append("# END DMI")
	info = PngInfo()
	info.add_text("Description", "\n".join(description) + "\n", zip=True)
	sheet.save(path, "PNG", pnginfo=info, optimize=True)

def main():
	states = [("bar_fill", bar_fill()), ("bar_brackets", bar_brackets()), ("box", box())]
	states += [("icon_" + name, glyph(rows)) for name, rows in GLYPHS.items()]
	sheet = Image.new("RGBA", (W * len(states), H), (0, 0, 0, 0))
	description = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % W, "\theight = %d" % H]
	for index, (name, image) in enumerate(states):
		sheet.paste(image, (index * W, 0))
		description += ['state = "%s"' % name, "\tdirs = 1", "\tframes = 1"]
	description.append("# END DMI")
	info = PngInfo()
	info.add_text("Description", "\n".join(description) + "\n", zip=True)
	sheet.save(os.path.join(HERE, "alert_banner.dmi"), "PNG", pnginfo=info, optimize=True)
	print("Wrote %d states." % len(states))
	notice = notice_states()
	write_dmi(os.path.join(HERE, "alert_notice.dmi"), notice, NOTICE_H)
	print("Wrote %d notice states." % len(notice))

if __name__ == "__main__":
	main()
