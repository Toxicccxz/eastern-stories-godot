extends RefCounted

## Herbaceous peonies and the eight little white flowers around a 琼花 head.
## All parts stay in the bed's static batch, including the fallen petals.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const ROSE := ["d43952", "f07a8b", "f4a39e"]
const IVORY := ["fff6df", "f2f4ec"]
const STONE := ["817c70", "a29983", "99968a", "787d74"]


static func build(s: Shapes, parent: Node3D, size: Vector2, look: Dictionary) -> void:
	var rng := Shapes.spot_rng(parent.position, 138)
	var white := String(look["bloom"]) == "snowball"
	var colours: Array = look.get("petals", [])
	if colours.is_empty():
		colours = IVORY if white else ROSE
	_kerb(s, parent, size, String(look.get("earth", "54372a")), rng)
	var cols := maxi(1, roundi(size.x / 0.94))
	var rows := maxi(1, roundi(size.y / 0.94))
	var step := size / Vector2(cols, rows)
	var frame := s.frame
	for row: int in rows:
		for col: int in cols:
			var spot := step * Vector2(col + rng.randf_range(0.39, 0.61), row + rng.randf_range(0.39, 0.61)) - size * 0.5
			var centre := Vector3(spot.x, 0.14, spot.y)
			var height := rng.randf_range(0.68, 1.02) + (0.18 if white else 0.0)
			var dye := String(colours[rng.randi_range(0, colours.size() - 1)])
			_shoot(s, parent, centre, height, dye, rng)
			# Lean each whole flower, keeping the square steps of individual petals.
			var lean := Vector3(rng.randf_range(-0.32, 0.32), rng.randf_range(0, TAU), rng.randf_range(-0.26, 0.26))
			var radius := minf(step.x, step.y) * rng.randf_range(0.28, 0.39)
			var bloom := Basis.from_euler(lean).scaled_local(Vector3.ONE * radius)
			s.frame = frame * Transform3D(bloom, centre + Vector3.UP * height)
			if white:
				_snowball(s, parent, dye, rng)
			else:
				_peony(s, parent, dye, rng)
			s.frame = frame


static func _kerb(s: Shapes, root: Node3D, size: Vector2, earth: String, rng: RandomNumberGenerator) -> void:
	s.box(root, Vector3(0, 0.07, 0), Vector3(size.x - 0.04, 0.14, size.y - 0.04), earth)
	for edge: int in 4:
		var along_x := edge % 2 == 0
		var along := Vector3.RIGHT if along_x else Vector3.BACK
		var across := Vector3.BACK if along_x else Vector3.RIGHT
		var length := size.x if along_x else size.y - 0.22
		var count := maxi(1, roundi(length / 0.47))
		var side := ((size.y if along_x else size.x) - 0.11) * (0.5 if edge < 2 else -0.5)
		for i: int in count:
			var at := along * ((i + 0.5) / count - 0.5) * length + across * side
			var h := rng.randf_range(0.16, 0.23)
			var block := along * (length / count - 0.012) + across * 0.11 + Vector3.UP * h
			s.box(root, at + Vector3.UP * h * 0.5, block, STONE[rng.randi_range(0, STONE.size() - 1)])
			if rng.randf() < 0.3:
				s.box(root, at + Vector3.UP * h + along * 0.08, along * 0.13 + across * 0.09 + Vector3.UP * 0.03, "686e3d")


static func _shoot(s: Shapes, root: Node3D, at: Vector3, h: float, dye: String, rng: RandomNumberGenerator) -> void:
	s.box(root, at + Vector3.UP * h * 0.5, Vector3(0.055, h, 0.055), "55602d")
	var phase := rng.randf_range(0, TAU)
	# Broad leaves alternate around the stem, with young tips in the light.
	for i: int in 11:
		var angle := phase + i * 2.4
		var out := Vector3(cos(angle), 0, -sin(angle))
		var base := at + Vector3.UP * h * (0.15 + 0.059 * i)
		var reach := rng.randf_range(0.32, 0.48) - 0.08 * (i / 10.0)
		var leaf := base + out * reach * 0.49
		var tilt := Vector3(0, angle, rng.randf_range(-0.21, 0.26))
		var green: String = ["214537", "316044", "46774a", "678842"][i / 3]
		s.tilted_box(root, leaf, Vector3(reach, 0.095, 0.19), green, tilt)
		s.tilted_box(root, leaf + out * reach * 0.33, Vector3(reach * 0.62, 0.07, 0.11), green, tilt)
		if i >= 5:
			s.tilted_box(root, leaf + Vector3.UP * 0.05, Vector3(reach * 0.9, 0.018, 0.022), "86a150", tilt)
	# The shorter side branch carries a bud in its green calyx.
	var dir := Vector3(cos(phase), 0, -sin(phase))
	var bud := at + dir * 0.32 + Vector3.UP * h * 0.73
	s.tilted_box(root, bud - dir * 0.16 - Vector3.UP * 0.12, Vector3(0.41, 0.04, 0.04), "516832", Vector3(0, phase, 0.64))
	s.box(root, bud, Vector3(0.15, 0.13, 0.15), "638042")
	s.box(root, bud + Vector3.UP * 0.08, Vector3(0.115, 0.12, 0.115), dye)
	s.box(root, bud + Vector3.UP * 0.14, Vector3(0.073, 0.05, 0.084), Color(dye).lightened(0.32).to_html(false))
	s.box(root, at - dir * 0.31, Vector3(0.09, 0.024, 0.058), dye)


## A cup of wide red guards with smaller, paler, crinkled petals folding in.
static func _peony(s: Shapes, root: Node3D, dye: String, rng: RandomNumberGenerator) -> void:
	var shadow := Color(dye).darkened(0.28).to_html(false)
	var blush := Color(dye).lightened(0.32).to_html(false)
	s.box(root, Vector3.ZERO, Vector3(1.18, 0.37, 1.18), shadow)
	for ring: int in 2:
		for i: int in 8:
			var angle := (i + 0.5 * ring) * PI / 4.0
			var pos := Vector3(cos(angle), 0, sin(angle)) * (0.69 - 0.27 * ring)
			pos.y = rng.randf_range(0.04, 0.17) + 0.2 * ring
			var tint := dye if ring == 0 else blush
			var width := 0.61 - 0.21 * ring
			s.box(root, pos, Vector3(width, 0.36, width), shadow if ring == 0 else dye)
			var lip := pos + Vector3(0.09 * sin(angle), 0.2, -0.09 * cos(angle))
			s.box(root, lip, Vector3(width * 0.72, 0.14, width * 0.8), tint)
	s.box(root, Vector3(0, 0.32, 0), Vector3(0.44, 0.33, 0.44), "dd8428")
	for i: int in 4:
		var pos := Vector3(cos(i * PI / 2) * 0.13, 0.51 + i % 2 * 0.06, sin(i * PI / 2) * 0.13)
		s.box(root, pos, Vector3(0.14, 0.19, 0.14), "ffda64")


## 琼花: a low branching head of fertile florets trimmed with eight larger white ones.
static func _snowball(s: Shapes, root: Node3D, dye: String, rng: RandomNumberGenerator) -> void:
	s.box(root, Vector3.ZERO, Vector3(0.88, 0.24, 0.88), "95a458")
	var cool := Color(dye).lerp(Color("719495"), 0.32).to_html(false)
	for i: int in 8:
		var angle := i * PI / 4.0
		var out := Vector3(cos(angle), 0, -sin(angle))
		var at := out * 0.72 + Vector3.UP * rng.randf_range(0.09, 0.25)
		var twig := at - out * 0.26
		s.tilted_box(root, at - twig * 0.5, Vector3(twig.length(), 0.13, 0.12), "77924c", Vector3(0, angle, atan2(at.y, 0.46)))
		s.box(root, at, Vector3(0.51, 0.14, 0.26), cool)
		s.box(root, at + Vector3.UP * 0.07, Vector3(0.25, 0.17, 0.53), dye)
		s.box(root, at + Vector3.UP * 0.09, Vector3(0.49, 0.1, 0.22), dye)
		s.box(root, at + Vector3.UP * 0.17, Vector3(0.13, 0.08, 0.13), "ebcd70")
		s.box(root, out * 0.34 + Vector3.UP * 0.21, Vector3(0.21, 0.25, 0.21), "e0e4aa" if i % 3 else dye)
	s.box(root, Vector3(0, 0.27, 0), Vector3(0.42, 0.26, 0.42), "f6e7ac")
