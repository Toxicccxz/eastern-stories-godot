extends RefCounted

## Two-storey hall seen across a gorge. Its foot sits on the summit at
## 'at'. Both camera sides see the terrace to the south (+Z).
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SteppedRoof = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
const TIMBER := "713b33"
const POST := "973d31"
const BACK_SET := Vector3(0, 0, -0.45)


static func draw(s: Shapes, root: Node3D, at: Vector3, tint: String) -> void:
	var saved := s.frame
	s.frame = saved * Transform3D(Basis.IDENTITY, at)
	s.box(root, Vector3.UP * 0.09, Vector3(4.64, 0.18, 3.90), "babbb3")
	s.box(root, Vector3.UP * 0.23, Vector3(4.90, 0.12, 4.06), "ece9d9")
	_storey(s, root, Vector3.UP * 0.29, Vector3(4.12, 1.46, 3.54), true)
	_storey(s, root, BACK_SET + Vector3.UP * 1.75, Vector3(3.62, 1.38, 2.26), false)
	_terrace(s, root)
	_roofs(s, root, s.color(tint))
	s.frame = saved


## Keep the screen openings low enough to clear the eaves at map pitch.
## Windows share the map's day/night material. No lamps on the far peak.
static func _storey(s: Shapes, root: Node3D, foot: Vector3, size: Vector3, gate: bool) -> void:
	s.box(root, foot + Vector3.UP * size.y * 0.5, size, "e8e6d8")
	var beam := foot + Vector3.UP * (size.y - 0.14)
	s.box(root, beam, size * Vector3(1, 0, 1) + Vector3(0.32, 0.26, 0.32), TIMBER)
	for out: Vector3 in [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var front := out == Vector3.BACK
		var across := Vector3(out.z, 0, -out.x)
		var face := foot + out * (size.z if front else size.x) * 0.5
		var span := size.x if front else size.z
		var bays := 5 if front or gate else 3
		var step := span / bays
		for i: int in bays + 1:
			var p := face + across * (step * i - span * 0.5)
			if front or (i != 0 and i != bays) or p.z < foot.z:
				s.box(root, p + Vector3.UP * 0.63, Vector3(0.114, 1.26, 0.114), POST)
				s.box(root, p + Vector3.UP * 1.06, Vector3(0.22, 0.08, 0.22), "d6a461")
			if i == bays:
				break
			var mid := p + across * step * 0.5
			if front and gate and i == 2:
				s.box(root, mid + Vector3.UP * 0.55, Vector3(step, 1.10, 0.10), TIMBER)
				s.box(root, mid + Vector3.UP * 0.95, Vector3(0.56, 0.15, 0.15), "24474b")
				continue
			var pane := mid + Vector3.UP * 0.52
			s.box(root, pane, across.abs() * step * 0.73 + Vector3(0.05, 0.59, 0.05), "493631")
			var glass := across.abs() * step * 0.53 + Vector3(0.03, 0.42, 0.03)
			if (front and i != 3) or (not front and i % 2 == 1):
				s.window(root, pane + out * 0.03, glass)
			else:
				s.box(root, pane + out * 0.03, glass, "778583")
			s.box(root, pane + out * 0.05, Vector3(0.049, 0.45, 0.049), TIMBER)


## A pale balustrade and the five grey-green stones, west to east
## around the south apron (forehall.c).
static func _terrace(s: Shapes, root: Node3D) -> void:
	s.box(root, Vector3(0, 1.80, 1.36), Vector3(4.34, 0.14, 1.14), "dedbd1")
	s.box(root, Vector3(0, 2.10, 1.86), Vector3(4.26, 0.07, 0.075), "f0ede6")
	for i: int in range(-5, 6):
		s.box(root, Vector3(i * 0.42, 2, 1.86), Vector3(0.085, 0.32, 0.085), "e6e3da")
	for side: int in [-1, 1]:
		s.box(root, Vector3(side * 2.1, 2.10, 1.44), Vector3(0.075, 0.07, 0.84), "f0ede6")
		s.box(root, Vector3(side * 2.1, 2, 1.06), Vector3(0.085, 0.32, 0.085), "e6e3da")
	for i: int in range(-2, 3):
		var a := i * PI * 0.25
		var p := Vector3(1.62 * sin(a), 1.87, 1.23 + 0.40 * cos(a))
		s.box(root, p + Vector3.UP * 0.13, Vector3(0.24, 0.27, 0.19), "546862")
		s.box(root, p + Vector3(i * 0.033, 0.29, 0), Vector3(0.18, 0.17 + 0.05 * absi(i), 0.14), "819694")


## Match the full hall's kingfisher tiles and fish-tail ridge, with a
## shallower skirt. The two roof courses use the same pooled glaze.
static func _roofs(s: Shapes, root: Node3D, clay: Color) -> void:
	var tiles := {
		"roof": clay.to_html(false) + ":gloss", "timber": TIMBER,
		"roof_form": "xieshan", "roof_tiles": "glazed_pan",
		"skirt_depth": 0.70, "eave_lift": 0.48, "bell": "bd9657",
	}
	var base := s.frame
	s.frame = base * Transform3D(Basis.from_scale(Vector3(0.91, 0.57, 0.89)), BACK_SET + Vector3.UP * 1.51)
	SteppedRoof.new(s, root, null, tiles).build(Vector2(5.68, 3.26), 0.0, null, true)
	tiles.merge({
		"roof_tiles": "kingfisher_pan", "rise": 1.94, "eave_lift": 0.65,
		"ridge_ends": "6bc7bc", "gable": "276468",
		"worn": 0.10, "worn_colors": ["79b5ab", "2e5666", "529d90"],
	}, true)
	s.frame = base * Transform3D(Basis.from_scale(Vector3(0.75, 0.50, 0.72)), BACK_SET + Vector3.UP * 3.13)
	SteppedRoof.new(s, root, null, tiles).build(Vector2(6.0, 4.14), 0.0)
	s.frame = base
