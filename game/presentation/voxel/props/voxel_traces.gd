extends RefCounted

## Small traces left on a floor. Both use the static prop batch and its local frame.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

## One end doubles back under the knot. The other lies in a loose S, ending
## in strands torn to different lengths. Coordinates in a 44 by 16 weave.
const FOLD: Array[int] = [
	-2, -3, -4, -4, -5, -5, -5, -5, -4, -3, -2, 0, 2, 3, 4,
	4, 5, 5, 5, 4, 4, 3, 2, 1, 0, -1, -1, -1, -1,
]


static func cord(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var dye := s.color(String(data.get("color", "101529")))
	var silk := dye.to_html(false)
	var underside := dye.darkened(0.54).to_html(false)
	var edge := dye.lerp(Color("88afd7"), 0.35).to_html(false)
	var glint := dye.lerp(Color("b3d9f0"), 0.58).to_html(false) + ":gloss"
	var dx := w / 44.0
	var dz := d / 16.0
	# The doubled loop, short end tucked underneath and a raised crossing.
	var loop: Array[Vector2i] = [
		Vector2i(1, -3), Vector2i(3, -2), Vector2i(5, -1), Vector2i(7, 1),
		Vector2i(8, 3), Vector2i(8, 5), Vector2i(6, 6), Vector2i(4, 6),
		Vector2i(3, 4), Vector2i(4, 2), Vector2i(5, 1), Vector2i(6, 0), Vector2i(7, -1),
	]
	for i: int in loop.size():
		var lift := maxf(0.0, 1.0 - absf(i - 11.0) * 0.36)
		var base := 0.028 if i < 5 else 0.031
		var p := Vector3((loop[i].x - 21.5) * dx, base + lift * 0.055, loop[i].y * dz)
		s.box(root, p, Vector3(dx * (2.9 if i < 5 else 3.1), 0.055, 3.1 * dz), underside if i < 5 else silk)
		if i in [1, 6, 7, 10, 11, 12]:
			s.box(root, p + Vector3.UP * 0.029, Vector3(dx * 1.6, 0.011, dz), glint if i == 11 else edge)
	# A twist narrows the band, then the other selvedge catches the light.
	for i: int in FOLD.size():
		var twist := maxf(0.0, 1.0 - absf(i - 10.0) * 0.22)
		var h := 0.041 + 0.023 * twist + 0.005 * cos(i * 0.68)
		var p := Vector3((i - 12.5) * dx, h * 0.5, FOLD[i] * dz)
		s.box(root, p, Vector3(dx, h, dz * (3.5 - twist)), silk if i < 11 else underside)
		var side := clampf((i - 10.0) * 0.41, -1.0, 1.0)
		var thread := p + Vector3(0, h * 0.5, dz * side)
		var tone := glint if i in [4, 5, 10, 21] else (edge if i < 14 or i > 18 else silk)
		s.box(root, thread, Vector3(dx, 0.012, dz * 0.83), tone)
	for strand: int in 4:
		var length: int = [4, 6, 3, 5][strand]
		for i: int in length:
			var spread := 0.67 + 0.36 * floorf((i + 1) * 0.5)
			var z := -1.0 + (strand - 1.5) * spread
			var p := Vector3((16.5 + i) * dx, 0.013, z * dz)
			s.box(root, p, Vector3(dx, 0.023, dz * 0.62), edge if strand == 1 else silk)


## Right soles, toe towards -Z. Pressure increases from 1 to 3. Loose
## clods (+) break away from the rim. A little water stays in the pits (*).
const BOOT: Array[String] = [
	"..+++..+.", ".+23332+.", "+2333332+", ".2322232.", ".3333333+",
	"+2321132.", ".2333332.", ".+23332+.", "...1222..", ".....1...",
	"......+..", ".+22222..", ".2333332+", ".233*332.", "+2333332.",
	".+23332+.", "...++....",
]
const CLOTH: Array[String] = [
	"...++....", "..+23+...", "..23332..", ".+33332+.", ".233*332.",
	"+2333232+", ".+232332.", "..12232..", "....122+.", ".....12..",
	"....+12..", "....122..", "...2332+.", "..+3332..", "..23332..",
	"...232+..", "...++....",
]


static func footprint(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var rows: Array[String] = BOOT if data.get("sole", "boot") == "boot" else CLOTH
	var hand := -1.0 if data.get("left", false) else 1.0
	var mud := s.color(String(data.get("mud", "72513c")))
	var rng := Shapes.spot_rng(root.position, 463)
	var dx := w / rows[0].length()
	var dz := d / rows.size()
	var clod := mud.to_html(false)
	var wet := mud.lerp(Color("8da7ab"), 0.51).to_html(false) + ":gloss"
	var shades: Array[String] = [clod, mud.darkened(0.40).to_html(false),
		mud.darkened(0.56).to_html(false), mud.darkened(0.72).to_html(false)]
	for z: int in rows.size():
		for x: int in rows[z].length():
			var mark: String = rows[z][x]
			if mark == "." or (mark == "+" and rng.randf() < 0.28):
				continue
			var pressure := 3 if mark == "*" else (0 if mark == "+" else mark.to_int())
			var height := 0.029 - pressure * 0.005 + rng.randf_range(-0.002, 0.002)
			var tone := shades[pressure]
			if mark == "+":
				height = rng.randf_range(0.027, 0.048)
				tone = Shapes.tinted(clod, rng, 0.09)
			elif mark == "*":
				tone = wet
			var p := Vector3(hand * ((x + 0.5) * dx - w * 0.5), height * 0.5, (z + 0.5) * dz - d * 0.5)
			s.box(root, p, Vector3(dx, height, dz), tone)
