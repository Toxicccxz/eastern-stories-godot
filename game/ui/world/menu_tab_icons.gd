class_name MenuTabIcons
extends RefCounted
## The game menu's pages as small pictures (DECISIONS「小屏菜单排法」): when the pages' names do
## not fit one row (English and Russian at 1280×720), a tab shows its picture and only the
## shown page keeps its name. Drawn on the pixel grid (UiBlocks.icon: one dot GRID logical
## pixels, the size of the pixel font's own dots) in white; the tab's state tints it.

## One picture a page, in GameMenu.Tab's order: `#` a dot, `+` a fainter one.
const ROWS: Array[Array] = [
	# 角色: a head over shoulders.
	[
		"............",
		"....####....",
		"...######...",
		"...######...",
		"...######...",
		"....####....",
		"............",
		"..########..",
		".##########.",
		".##########.",
		".##########.",
		"............",
	],
	# 武学: a sword, point up.
	[
		".........###",
		"........####",
		".......####.",
		"......####..",
		".....####...",
		".#..####....",
		".######.....",
		"..####......",
		"..#####.....",
		".###.##.....",
		"###.........",
		"##..........",
	],
	# 背包: a tied bundle.
	[
		"...#....#...",
		"...##..##...",
		"....####....",
		"...######...",
		"..########..",
		".##########.",
		".##########.",
		".###++++###.",
		".##########.",
		".##########.",
		"..########..",
		"............",
	],
	# 任务: a hanging scroll with lines of writing.
	[
		".##########.",
		"############",
		".##########.",
		"..#......#..",
		"..#.####.#..",
		"..#......#..",
		"..#.####.#..",
		"..#......#..",
		"..#.###..#..",
		".##########.",
		"############",
		".##########.",
	],
	# 地图: a sheet folded in three, a road across it.
	[
		"............",
		"....####....",
		".###+##+###.",
		".#.#+##+###.",
		".##.+##+###.",
		".###+.#+###.",
		".###+#.+###.",
		".###+##+.##.",
		".###+##+#.#.",
		".###+##+###.",
		".###....###.",
		"............",
	],
	# 声望: a banner on its pole.
	[
		".##.........",
		".#########..",
		".##########.",
		".#########..",
		".########...",
		".#########..",
		".##########.",
		".#########..",
		".##.........",
		".##.........",
		".##.........",
		".##.........",
	],
	# 百科: an open book.
	[
		"............",
		".####..####.",
		"#....##....#",
		"#.++.##.++.#",
		"#....##....#",
		"#.++.##.++.#",
		"#....##....#",
		"#.++.##.++.#",
		"#....##....#",
		"############",
		".####..####.",
		"............",
	],
	# 系统: a cog.
	[
		"....####....",
		".#..####..#.",
		".##########.",
		"..###..###..",
		"####....####",
		"###......###",
		"###......###",
		"####....####",
		"..###..###..",
		".##########.",
		".#..####..#.",
		"....####....",
	],
]

## Dots a side.
const SIDE: int = 12

static var _made: Dictionary[int, Texture2D] = {}


## The picture of page `tab` (GameMenu.Tab), or null for a page without one.
static func texture(tab: int) -> Texture2D:
	if tab < 0 or tab >= ROWS.size():
		return null
	if not _made.has(tab):
		_made[tab] = UiBlocks.icon(image(tab))
	return _made[tab]


static func image(tab: int) -> Image:
	var rows: Array = ROWS[tab]
	var made := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in SIDE:
		var row: String = rows[y]
		for x: int in SIDE:
			match row[x]:
				"#":
					made.set_pixel(x, y, Color.WHITE)
				"+":
					made.set_pixel(x, y, Color(1, 1, 1, 0.55))
	return made
