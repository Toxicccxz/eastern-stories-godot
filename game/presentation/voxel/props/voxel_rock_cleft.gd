extends RefCounted

## A split in a cliff, seen either under an overhang or from above the
## broken roof. In local space the cliff is at z = 0 and the road at +z.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
## 先天八卦 clockwise from the top. The innermost line is the low bit.
const TRIGRAMS: Array[int] = [7, 6, 2, 4, 0, 1, 5, 3]
const REVEAL: Array[float] = [0.14, 0.42, 0.91]
var s: Shapes
var root: Node3D
var wear: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D) -> void:
	s = shapes
	root = parent
	wear = Shapes.spot_rng(parent.position, 571)


func mouth(size: Vector3, rock: Array, cleft: String, open_top: bool) -> void:
	var dark := s.color(cleft)
	if open_top:
		_split_lip(size, rock, dark)
	else:
		_recess(size, rock, dark)
		_brow(size, rock)
	# Loose shale at the two feet never spans the way in.
	for side: int in [-1, 1]:
		for i: int in 9:
			var at := Vector3(side * size.x * wear.randf_range(0.36, 0.63), 0.032, wear.randf_range(0.43, 1.26))
			var chip := Vector3(wear.randf_range(0.13, 0.38), wear.randf_range(0.05, 0.16), 0.17)
			s.tilted_box(root, at, chip, rock[i % rock.size()], Vector3(0, i * 0.38, side * 0.087))


func _recess(size: Vector3, rock: Array, dark: Color) -> void:
	var bed := s.color(rock[0])
	# A crooked seam, with progressively wider reveals. The rear plane sits
	# just proud of the cliff mesh. No black box pokes through the crown.
	var rows := 9
	var ledge := size.y / rows
	var y := 0.0
	for row: int in rows:
		var top := ledge * (row + wear.randf_range(0.78, 1.22)) if row < rows - 1 else size.y
		var rise := top - y
		var t := (y + rise * 0.5) / size.y
		var shift := size.x * (0.066 * sin(t * 5.2) - 0.009)
		var pinch := smoothstep(0.59, 1.0, t) * 0.25
		var half := size.x * (0.328 - pinch + wear.randf_range(-0.023, 0.023))
		var centre := Vector3(shift, y + rise / 2, 0.06 * size.z)
		var shade := dark.lerp(bed, (1.0 - t) * 0.13)
		s.box(root, centre - Vector3.BACK * 0.09, Vector3(half * 2.12, rise + 0.006, 0.19), shade.to_html(false))
		for side: int in [-1, 1]:
			var edge := shift * side + half
			var face := s.color(rock[wear.randi_range(0, rock.size() - 1)])
			for layer: int in REVEAL.size():
				var reach := size.z * (0.16 + 0.30 * layer + wear.randf_range(-0.055, 0.11))
				var span := size.x * wear.randf_range(0.078, 0.128)
				if layer == 2:
					span = size.x * wear.randf_range(0.31, 0.49)
				var at := Vector3(side * (edge + span / 2), centre.y, reach / 2 - 0.12)
				var block := Vector3(span + 0.01, rise + 0.012, reach + 0.24)
				var tone := dark.lerp(face, REVEAL[layer])
				s.box(root, at, block, tone.to_html(false))
				if layer == 2 and row % 3 != side + 1:
					_flake(at, block, face)
				edge += span
		y = top


func _flake(at: Vector3, block: Vector3, face: Color) -> void:
	var lip := at + block * Vector3(wear.randf_range(-0.21, 0.21), 0.27, 0.49)
	var size := block * Vector3(wear.randf_range(0.42, 0.79), 0.26, 0.27)
	s.box(root, lip, size, face.lightened(0.09).to_html(false))
	if wear.randf() < 0.4:
		for i: int in 3:
			var spot := lip + Vector3((i - 1) * size.x * 0.18, size.y * 0.49, 0.036)
			s.box(root, spot, Vector3(0.22, wear.randf_range(0.06, 0.14), 0.14), "738049" if i == 1 else "446045")


## A cliff on the south side of a road would hide its own entrance.
## End the broken beds at a diagonal gash visible from both high views.
func _split_lip(size: Vector3, rock: Array, dark: Color) -> void:
	var step := size.z / 11
	for i: int in 11:
		var t := i / 10.0
		var half := size.x * (0.45 - t * 0.33 + wear.randf_range(-0.05, 0.04))
		var floor_y := size.y * (0.45 + 0.34 * t)
		var at := Vector3(size.x * (0.11 * sin(t * 4) - 0.08), floor_y, (0.65 - i) * step)
		var throat := dark.lerp(s.color(rock[0]), 0.10 * (1 - t))
		s.box(root, at + Vector3.DOWN * floor_y / 2, Vector3(half * 2, floor_y, step * 1.05), throat.to_html(false))
		for side: int in [-1, 1]:
			var x := at.x + side * half
			var base := s.color(rock[posmod(i + side, rock.size())])
			for k: int in 3:
				var width := size.x * wear.randf_range(0.06, 0.12) * (1.0 + k * 0.41)
				var height := floor_y + (k + 1) * wear.randf_range(0.066, 0.21)
				var chip := Vector3(width + 0.01, height, step * wear.randf_range(1.08, 1.74))
				var lip := Vector3(x + side * width / 2, height / 2, at.z)
				s.box(root, lip, chip, dark.lerp(base, REVEAL[k]).to_html(false))
				if k == 2 and i % 3 == 1:
					_lichen(lip + Vector3.UP * height / 2, width)
				x += side * width
	# Outlying beds taper into the hillside down to ground level.
	for side: int in [-1, 1]:
		_spur(size * Vector3(side * 0.68, 1.38, -0.19), Vector2(size.x * 0.47, size.z * 0.48), rock)
		_spur(size * Vector3(side * 0.49, 1.17, -0.72), Vector2(size.x * 0.41, size.z * 0.68), rock)
	_spur(size * Vector3(-0.17, 1.09, -0.99), Vector2(size.x * 0.66, size.z * 0.38), rock)


## Split vertical ribs share the cliff's courses. Cap each at a different
## height so the outside reads as natural rock from the back of the pass.
func _spur(tip: Vector3, span: Vector2, rock: Array, behind_mouth: bool = false) -> void:
	var rows := ceili(tip.y / 0.43)
	var step := tip.y / rows
	var shear := wear.randf_range(-0.19, 0.19)
	var offset := Vector3(wear.randf_range(-0.24, 0.24), 0, wear.randf_range(-0.23, 0.23))
	for i: int in rows:
		var t := float(i + 1) / rows
		var r := (1.24 - 0.48 * t) * wear.randf_range(0.89, 1.15)
		var about := tip + offset * (t - 1.0)
		about.y = (i + 0.5) * step
		var slab := Vector3(span.x * r, step + 0.029, span.y * r)
		if behind_mouth:
			# Even the outer edge of a projecting bed must stay behind the
			# dark plane at z = 0, including the turn of its broad face.
			var reach := (slab.z * cos(shear) + slab.x * absf(sin(shear))) * 0.54
			about.z = minf(about.z, -reach)
		var hue := s.color(rock[wear.randi_range(0, rock.size() - 1)])
		var angle := Vector3(0, shear, 0)
		s.tilted_box(root, about, slab, hue.darkened((1 - t) * 0.32).to_html(false), angle)
		if wear.randf() < 0.54:
			var lip := about + Vector3.UP * step * 0.26
			s.tilted_box(root, lip, slab * Vector3(1.07, 0.14, 1.05), hue.lightened(0.09).to_html(false), angle)
	_lichen(tip, minf(span.x, span.y) * 0.68)


func _lichen(at: Vector3, width: float) -> void:
	for i: int in 5:
		var offset := Vector3(wear.randf_range(-0.42, 0.42), 0, wear.randf_range(-0.33, 0.33)) * width
		var reach := width * wear.randf_range(0.21, 0.49)
		s.box(root, at + offset, Vector3(reach, 0.11 + 0.02 * i, reach * 0.76), "4e6136" if i % 2 else "798445")
	if width < 0.64:
		return
	for i: int in 5:
		var leaf := Vector3.UP.rotated(Vector3.BACK, (i - 2) * 0.39) * wear.randf_range(0.17, 0.38)
		s.tilted_box(root, at + leaf / 2, Vector3(0.057, leaf.length(), 0.08), "788e41" if i % 2 else "4b6a3a", Vector3(0, 0, (i - 2) * 0.39))


## A long limestone shelf broken along one rising fault, with a heavier
## shoulder on one side. Leave the depth of the doorway visible beneath.
func _brow(size: Vector3, rock: Array) -> void:
	for row: int in 6:
		var start := -size.x * (0.94 - 0.041 * row)
		var fault := size.x * (0.038 * row - 0.20)
		for end: float in [fault, size.x * (0.94 - row * 0.085)]:
			var span := end - start
			var depth := size.z * wear.randf_range(1.16, 1.39)
			var y := size.y * (1.0 + (row + 0.36) * 0.119)
			# One half is sheared back far enough to expose the cut face above.
			var offset := 0.12 if end == fault else -0.18
			var at := Vector3(start + span * 0.5, y, size.z * (offset - 0.11 * row))
			var block := Vector3(span - 0.031, size.y * 0.122, depth)
			var stone := s.color(rock[wear.randi_range(0, rock.size() - 1)])
			s.box(root, at, block, stone.darkened(0.24 if row == 0 else 0.04).to_html(false))
			_flake(at, block, stone)
			start = end
	_spur(size * Vector3(-0.41, 1.81, -0.61), Vector2(size.x * 0.68, size.z * 1.29), rock, true)
	_spur(size * Vector3(0.05, 1.96, -0.84), Vector2(size.x * 0.51, size.z * 1.21), rock, true)
	_spur(size * Vector3(0.45, 1.75, -0.61), Vector2(size.x * 0.44, size.z * 1.47), rock, true)
	for side: int in [-1, 1]:
		_spur(size * Vector3(side * 0.81, 1.36 - 0.13 * side, -0.14), Vector2(size.x * 0.46, size.z * 1.45), rock)
		_spur(size * Vector3(side * 0.88, 0.61 - 0.14 * side, 0.66), Vector2(size.x * 0.43, size.z * 0.53), rock)


## The face slopes back into the outcrop. Sparse ochre in deep incisions,
## worn away at some ends. All parts share the rock's occlusion and light.
func carving(y: float, r: float, stone: String, paint: String) -> void:
	var saved := s.frame
	var face := Transform3D(Basis(Vector3.RIGHT, -0.73).scaled(Vector3.ONE * r), Vector3.UP * y)
	s.frame = saved * face
	var slate := s.color(stone)
	var shadow := slate.darkened(0.53).to_html(false)
	var bronze := s.color(paint)
	var pale := bronze.lightened(0.30).lerp(slate, 0.18).to_html(false)
	for row: int in range(-6, 7):
		var half := 1.07 - maxi(0, absi(row) - 3) * 0.147
		var left := -half - wear.randf_range(0.04, 0.33)
		var right := half + wear.randf_range(0.03, 0.24)
		var at := Vector3((left + right) * 0.5, row / 6.0, -0.5)
		var tint := Shapes.tinted(stone, wear, 0.067)
		s.box(root, at, Vector3(right - left, 1.0 / 6, 1.0), tint)
		for x: float in [left, right]:
			var lip := Vector3(x, at.y, -0.13)
			var size := Vector3(wear.randf_range(0.16, 0.38), 0.168, wear.randf_range(0.25, 0.39))
			s.box(root, lip, size, slate.lightened(wear.randf_range(0.04, 0.16)).to_html(false))
			if wear.randf() < 0.31:
				s.box(root, lip + Vector3.BACK * size.z * 0.5, Vector3(0.18, 0.145, 0.07), "56673d")
	var level := s.frame
	for sector: int in TRIGRAMS.size():
		s.frame = level * Transform3D(Basis(Vector3.BACK, -sector * PI / 4), Vector3.ZERO)
		for line: int in 3:
			var whole := (TRIGRAMS[sector] & (1 << line)) != 0
			var width := 0.416 if whole else 0.165
			for piece: int in (1 if whole else 2):
				var x := 0.0 if whole else (piece - 0.5) * 0.251
				var cut := Vector3(x, 0.604 + line * 0.128, 0.008)
				s.box(root, cut, Vector3(width + 0.022, 0.101, 0.028), shadow)
				var gold := bronze.lerp(slate, wear.randf_range(0.0, 0.38))
				var fleck := Vector3(width * wear.randf_range(0.81, 1.0), 0.069, 0.017)
				s.box(root, cut + Vector3(0, -0.005, 0.016), fleck, gold.to_html(false))
		# Part of the scored border has flaked away.
		s.box(root, Vector3(-0.04, 0.97, 0.004), Vector3(wear.randf_range(0.45, 0.71), 0.032, 0.012), shadow)
		s.box(root, Vector3(-0.14, 0.97, 0.012), Vector3(wear.randf_range(0.12, 0.41), 0.019, 0.014), paint)
	s.frame = level
	_taiji(shadow, pale)
	# The tiny inscription has weathered down to four clusters of cuts.
	# Its wording belongs to the inspectable landmark.
	s.box(root, Vector3(-0.04, -1.18, -0.32), Vector3(1.32, 0.24, 0.63), stone)
	for i: int in 4:
		for mark: int in 5:
			var cut := Vector3((i - 1.5) * 0.257 + (mark - 2) * 0.032, -1.16, 0.006)
			var rake := wear.randf_range(-0.68, 0.75) if mark % 2 else 1.51
			cut.y += wear.randf_range(-0.043, 0.043)
			var stroke := Vector3(0.024, wear.randf_range(0.076, 0.149), 0.022)
			s.tilted_box(root, cut, stroke, shadow if mark % 2 else "99815b", Vector3(0, 0, rake))
	s.frame = saved


func _taiji(ink: String, pale: String) -> void:
	for row: int in range(-8, 9):
		var y := row / 8.5
		var edge := sqrt(1.0 - y * y)
		var curve := signf(y) * sqrt(0.25 - pow(absf(y) - 0.5, 2))
		for side: int in [-1, 1]:
			var x := (curve + side * edge) * 0.215
			var span := (edge - side * curve) * 0.43
			s.box(root, Vector3(x, y * 0.43, 0.009), Vector3(span, 0.43 / 8.5, 0.025), ink if side < 0 else pale)
	for side: int in [-1, 1]:
		s.box(root, Vector3(0, side * 0.213, 0.025), Vector3(0.118, 0.118, 0.018), pale if side > 0 else ink)
