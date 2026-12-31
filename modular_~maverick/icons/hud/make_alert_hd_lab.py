"""
Makes alert_hd_lab.dmi: test art for the "Alert Banner HD Lab" admin verb (alert_banner/hd_lab.dm).

The lab asks one question of the real game client: does a sprite drawn at three times the game's resolution, then
shrunk to a third of its size on screen, keep its detail? Each state here is a whole banner (option B's size: a 120x22
bar, a 2 px gap and a 21x21 icon box) drawn at 3x, so 432x66 pixels for a 144x22 banner.

States:
* "sprite_banner": the wizard banner with its words, in Barlow Condensed Bold.
* "sprite_bar": the same banner with no words, under the lab's maptext rows.

The icon is today's 11x11 wizard art stretched into the 17x17 space. It is a stand-in until the renderer is picked.

Needs Pillow. Run it from anywhere: python3 make_alert_hd_lab.py
"""

import os
from PIL import Image, ImageDraw, ImageFont
from PIL.PngImagePlugin import PngInfo

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "..", "interface", "fonts")

SCALE = 3
LOGICAL_W, LOGICAL_H = 144, 22
W, H = LOGICAL_W * SCALE, LOGICAL_H * SCALE
BAR_W, BAR_H = 120, 22
BOX_X, BOX = 122, 21
ART = 17
BRACKET = 4
MARGIN = 4

# The wizard preset's colours (presets.dm): light purple words, blue bar at the in-game bar's alpha
TEXT = (0xD8, 0xB8, 0xFF, 255)
BAR = (0x1C, 0x3A, 0x9C, 0xE6)
INK = (12, 14, 18, 255)

WIZARD = [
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
]

def px(value):
	return round(value * SCALE)

def banner(words):
	im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	draw = ImageDraw.Draw(im)
	draw.rectangle([0, 0, px(BAR_W) - 1, px(BAR_H) - 1], fill=BAR)
	# corner brackets, 1 game pixel thick
	t, arm = px(1), px(BRACKET)
	right, bottom = px(BAR_W), px(BAR_H)
	for x0, y0, sx, sy in [(0, 0, 1, 1), (right, 0, -1, 1), (0, bottom, 1, -1), (right, bottom, -1, -1)]:
		xs = sorted([x0, x0 + sx * arm])
		ys = sorted([y0, y0 + sy * t])
		draw.rectangle([xs[0], ys[0], xs[1] - 1, ys[1] - 1], fill=TEXT)
		xs = sorted([x0, x0 + sx * t])
		ys = sorted([y0, y0 + sy * arm])
		draw.rectangle([xs[0], ys[0], xs[1] - 1, ys[1] - 1], fill=TEXT)
	# icon box and its art, drawn 8x larger again and shrunk so the stretched cells get smooth edges
	draw.rectangle([px(BOX_X), 0, px(BOX_X + BOX) - 1, px(BOX) - 1], fill=TEXT)
	big = 8
	side = px(ART) * big
	art = Image.new("RGBA", (side, side), (0, 0, 0, 0))
	art_draw = ImageDraw.Draw(art)
	cell = side / len(WIZARD)
	for r, row in enumerate(WIZARD):
		for c, ch in enumerate(row):
			if ch == "#":
				art_draw.rectangle([round(c * cell), round(r * cell), round((c + 1) * cell) - 1, round((r + 1) * cell) - 1], fill=INK)
	art = art.resize((px(ART), px(ART)), Image.LANCZOS)
	inset = px((BOX - ART) / 2)
	im.alpha_composite(art, (px(BOX_X) + inset, inset))
	if words:
		font = ImageFont.truetype(os.path.join(FONTS, "MaverickBannerBarlow.ttf"), round(px(9) / 0.7))
		layer = Image.new("RGBA", (px(BAR_W - MARGIN * 2), px(BAR_H)), (0, 0, 0, 0))
		ImageDraw.Draw(layer).text((0, px(BAR_H) / 2 + px(9) / 2), words, font=font, fill=TEXT, anchor="ls")
		im.alpha_composite(layer, (px(MARGIN), 0))
	return im

def write_dmi(path, states):
	sheet = Image.new("RGBA", (W * len(states), H), (0, 0, 0, 0))
	description = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % W, "\theight = %d" % H]
	for index, (name, image) in enumerate(states):
		sheet.paste(image, (index * W, 0))
		description += ['state = "%s"' % name, "\tdirs = 1", "\tframes = 1"]
	description.append("# END DMI")
	info = PngInfo()
	info.add_text("Description", "\n".join(description) + "\n", zip=True)
	sheet.save(path, "PNG", pnginfo=info, optimize=True)

def main():
	states = [
		("sprite_banner", banner("/// WIZARD FEDERATION ASSAULT")),
		("sprite_bar", banner(None)),
	]
	write_dmi(os.path.join(HERE, "alert_hd_lab.dmi"), states)

if __name__ == "__main__":
	main()
