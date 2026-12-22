extends RefCounted

## A wayside board cut with a trigram. The foot stays on the post's blocked
## cell. Tip the writing up so both fixed views see the gaps in the lines.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BRASS := "d69a50"
const GILT := "e4b45f:glow"
var s: Shapes
var root: Node3D
var wear: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D) -> void:
	s = shapes
	root = parent
	wear = Shapes.spot_rng(root.position, 801)


func build(look: Dictionary, wood: Array) -> void:
	var post := String(wood[0])
	var edge := String(wood[1])
	s.shard(root, Vector3(0, 0.105, 0), Vector3(0.48, 0.23, 0.46), "595048", 4, 0.05)
	s.shard(root, Vector3(0, 0.245, 0), Vector3(0.37, 0.13, 0.35), "82745d", 1, -0.07)
	s.box(root, Vector3(0, 0.86, 0), Vector3(0.195, 1.28, 0.18), post)
	s.box(root, Vector3(0.065, 0.63, 0.09), Vector3(0.024, 0.61, 0.015), edge)
	for y: float in [0.33, 0.72, 0.785]:
		s.box(root, Vector3(0, y, 0), Vector3(0.222, 0.041, 0.21), BRASS if y > 0.75 else edge)
	for side: int in [-1, 1]:
		s.tilted_box(root, Vector3(side * 0.235, 0.905, 0), Vector3(0.075, 0.575, 0.09), edge, Vector3(0, 0, -side * 0.83))
	var saved := s.frame
	s.frame *= Transform3D(Basis(Vector3.RIGHT, -0.54), Vector3(0, 1.19, 0.039))
	s.box(root, Vector3.ZERO, Vector3(1.43, 0.81, 0.14), post)
	for side: int in [-1, 1]:
		s.box(root, Vector3(0, side * 0.36, 0.059), Vector3(1.49, 0.078, 0.083), edge)
		s.box(root, Vector3(side * 0.668, 0, 0.056), Vector3(0.071, 0.79, 0.077), edge)
		for end: int in [-1, 1]:
			s.box(root, Vector3(side * 0.665, end * 0.33, 0.102), Vector3(0.065, 0.065, 0.033), BRASS)
		# Scrapes on the binding stay clear of the inlay.
		for nick: int in 5:
			var at := Vector3(wear.randf_range(-0.57, 0.57), side * wear.randf_range(0.33, 0.39), 0.102)
			s.box(root, at, Vector3(wear.randf_range(0.04, 0.16), 0.016, 0.01), post)
	var bits := int(look["trigram"])
	_inlay(bits)
	_nameplate(String(look.get("text", "")), String(look.get("paper", "edd092")))
	s.frame = saved
	_hood(String(look.get("eaves", "slate")), String(wood[2]), post, (bits & 1) == 0)


## The low bit is 初爻, at the foot. Keep the central break wide at walking scale.
func _inlay(bits: int) -> void:
	for line: int in 3:
		var at := Vector3(0.317, (line - 1) * 0.166, 0.087)
		if bits & (1 << line):
			s.box(root, at, Vector3(0.513, 0.084, 0.038), GILT)
		else:
			for side: int in [-1, 1]:
				s.box(root, at + Vector3.RIGHT * side * 0.163, Vector3(0.187, 0.084, 0.038), GILT)


## The mesh, like the board, gives way when a person walks behind it.
func _nameplate(text: String, paper: String) -> void:
	s.box(root, Vector3(-0.312, 0, 0.078), Vector3(0.58, 0.589, 0.018), paper + ":glow")
	if text.is_empty():
		return
	var ink := Inscription.new()
	ink.source = text
	ink.face = s.frame.translated_local(Vector3(-0.312, 0, 0.093))
	ink.material_override = s.material("251918")
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.refresh()
	root.add_child(ink)


class Inscription extends MeshInstance3D:
	var source: String
	var face: Transform3D

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED and not source.is_empty():
			refresh()

	func refresh() -> void:
		var letters := TextMesh.new()
		letters.font = ThemeDB.get_project_theme().get_font(&"font", &"Label3D")
		letters.text = tr(source).get_slice("—", 0).strip_edges()
		letters.font_size = 56
		letters.depth = 0.0
		var bounds := letters.get_aabb()
		var factor := 0.475 / maxf(0.01, maxf(bounds.size.x, bounds.size.y))
		transform = face * Transform3D(Basis.from_scale(Vector3.ONE * factor), -bounds.get_center() * factor)
		mesh = letters


## The crest echoes 初爻. A divided line has two peaks, a solid line
## has one. Keep the drip edge back from the name and the upper line.
func _hood(style: String, hue: String, beam: String, split: bool) -> void:
	s.box(root, Vector3(0, 1.603, -0.16), Vector3(1.52, 0.164, 0.228), beam)
	if style == "slate":
		# Lapped stone, the upper courses breaking into crags.
		s.shard(root, Vector3(0, 1.71, -0.185), Vector3(1.65, 0.145, 0.465), hue, 2)
		for peak: int in ([-1, 1] if split else [0]):
			for row: int in (2 if peak < 0 else 3):
				var span := (0.69 if split else 1.31) * (1.0 - row * 0.32)
				var at := Vector3(0.38 * peak + wear.randf_range(-0.053, 0.053), 1.815 + row * 0.104, -0.19)
				var stone := s.color(hue).lightened(0.091 * (row + 1))
				s.shard(root, at, Vector3(span, 0.125, 0.396 - row * 0.08), stone.to_html(false), row, wear.randf_range(-0.16, 0.16))
		return
	if style == "shingle":
		# Ragged ends of the shakes over a dark fascia. Each is pinned
		# to its rafter, with the split peaks swept up at either side.
		for i: int in range(-4, 5):
			var crown := absi(i) if split else 4 - absi(i)
			var at := Vector3(i * 0.176, 1.751 + crown * 0.023, -0.209)
			var slope := Vector3(0.42 + crown * 0.063, 0, (i - 1) * 0.03)
			var turn := Basis.from_euler(slope)
			var shake := Vector3(0.18, 0.082, wear.randf_range(0.454, 0.588))
			var dye := Shapes.tinted(hue, wear, 0.14)
			s.tilted_box(root, at, Vector3(0.195, 0.161, 0.56), beam, slope)
			s.tilted_box(root, at + turn.y * 0.089, shake, dye, slope)
			s.tilted_box(root, at + turn * Vector3(0, 0.139, 0.116), Vector3(0.039, 0.027, 0.039), BRASS, slope)
		return
	var straw := style == "thatch"
	var count := 17 if straw else 13
	var width := 1.64 / count
	for i: int in count:
		var x := (i - (count - 1) * 0.5) * width
		var lift: float = pow(absf(x) / 0.77, 3) * (0.151 if split else 0.061)
		if straw:
			lift = (absf(x) if split else 0.77 - absf(x)) * 0.13
		var ridge := Vector3(x, (1.891 if straw else 1.833) + lift, -0.214)
		var pitch := 0.703 if straw else 0.46
		for side: int in [-1, 1]:
			var at := ridge + Vector3(0, -0.113 if straw else -0.086, side * 0.121)
			var reach := wear.randf_range(0.343, 0.41) if straw else 0.319
			var dye := Shapes.tinted(hue, wear, 0.124)
			var slope := Vector3(side * pitch, 0, 0)
			s.tilted_box(root, at, Vector3(width * 1.047, 0.154, reach), dye, slope)
			if straw and i % 4 == 2:
				s.tilted_box(root, at + Vector3.UP * 0.084, Vector3(0.034, 0.041, 0.342), beam, slope)
			if not straw and i % 2 == 0:
				var glaze := s.color(hue).lightened(0.17).to_html(false)
				s.tilted_box(root, at + Vector3.UP * 0.084, Vector3(0.073, 0.081, 0.343), glaze, slope)
		s.box(root, ridge, Vector3(width * 1.03, 0.102, 0.135), beam)
		if straw:
			if i % 4 == 2:
				s.box(root, ridge, Vector3(0.043, 0.138, 0.17), "dead60")
		elif (split and (i == 0 or i == count - 1)) or (not split and is_zero_approx(x)):
			s.box(root, ridge + Vector3.UP * 0.077, Vector3(0.127, 0.086, 0.122), BRASS)
			s.tilted_box(root, ridge + Vector3.UP * 0.129, Vector3(0.089, 0.089, 0.109), BRASS, Vector3(0, 0, PI / 4))
