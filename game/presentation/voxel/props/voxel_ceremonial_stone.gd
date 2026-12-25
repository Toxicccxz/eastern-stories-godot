extends RefCounted

## A carved square pillar and the drums that receive the flagpoles.
## Plain colours keep the stone, lacquer and bronze in one batch per prop.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BRONZE := "46382f"
const VERDIGRIS := "356461"
const COPPER := "996036"
const BRASS := "d6aa61"
const POLE_TOP := 5.69
## A pair of old cloud scrolls cut from the same stone as the shaft.
## Runs across a row are one raised stone rib, with a shadow in the cut.
const CLOUD: Array[String] = [
	"###############",
	"##.....#.....##",
	"#.###..#..###.#",
	"#.#.#.###.#.#.#",
	"#...#..#..#...#",
	".###..###..###.",
	".....##.##.....",
	"....##...##....",
	".....##.##.....",
	"......###......",
	".......#......."
]
var s: Shapes
var root: Node3D
var look: Dictionary
var wear: RandomNumberGenerator


func _init(shapes: Shapes, parent: Node3D, data: Dictionary) -> void:
	s = shapes
	root = parent
	look = data
	wear = Shapes.spot_rng(root.position, 698)


## Clip each corner in two steps. A worn stone arris still catches light
## all the way down, but no two faces compete in the same plane.
func _course(y: float, span: float, height: float, dye: String, cut: float = 0.13) -> void:
	var lip := span * cut
	s.box(root, Vector3(0, y, 0), Vector3(span, height, span - lip * 2), dye)
	for edge: int in [-1, 1]:
		for i: int in 2:
			var z := (span * 0.5 - (0.75 - i * 0.5) * lip) * edge
			s.box(root, Vector3(0, y, z), Vector3(span - (i + 1) * lip, height, lip * 0.5), dye)


## 擎天柱 (wpath4.c). Leave long runs of pale stone between the incised
## hoops. All the weight of the carving sits at the foot and the capital.
func pillar(span: float) -> void:
	var tones: Array = look.get("colors", ["d8d4c6", "cfcabb", "e2ded1"])
	var bands := String(look.get("bands", "a9a597"))
	var height := float(look.get("height", 7.0))
	var shaft := span * 0.42
	var top := 0.72 + height
	var jade := String(tones[2])
	var stone := String(tones[0])
	var seam := s.color(bands).darkened(0.29).to_html(false)
	for i: int in 3:
		var breadth := span * (1.0 - i * 0.17)
		_course(i * 0.24 + 0.092, breadth * 0.95, 0.184, tones[1])
		_course(i * 0.24 + 0.212, breadth, 0.056, jade)
	_register(shaft, jade, tones[1], bands)
	var bottom := 1.58
	var rise := top - bottom
	_course(bottom + rise / 2, shaft, rise, stone, 0.115)
	for side: int in [-1, 1]:
		for edge: int in [-1, 1]:
			var at := Vector3(side * shaft * 0.413, bottom + rise / 2, edge * shaft * 0.413)
			s.box(root, at, Vector3(shaft * 0.082, rise, shaft * 0.082), jade)
	var hoops := maxi(3, floori(height / 1.4))
	for i: int in hoops:
		var y := bottom + (i + 0.42) * rise / hoops
		_course(y, shaft * 1.035, 0.124, bands)
		_course(y - 0.036, shaft * 1.052, 0.044, seam)
		_course(y + 0.09, shaft * 1.094, 0.063, jade)
		if i == 0 or i == hoops - 1:
			_clouds(shaft, y, i == 0, jade, bands)
			continue
		# Short mineral stains under the lips where the rain ran down.
		var side := i % 3 - 1
		var angle := side * PI / 2
		var x := wear.randf_range(-0.27, 0.22) * shaft
		for streak: int in wear.randi_range(1, 3):
			var length := wear.randf_range(0.09, 0.36)
			var at := Vector3(x + streak * 0.053, y - 0.056 - length / 2, shaft * 0.5)
			s.tilted_box(root, at.rotated(Vector3.UP, angle), Vector3(0.053, length, 0.014), tones[1], Vector3(0, angle, 0))
	for angle: float in [-PI / 2, 0.0, PI / 2]:
		_fissure(shaft, bottom + rise * (0.46 + angle * 0.14), angle, seam, jade)
	_cap(top, shaft, jade, bands, seam)


## Older names on the flanks have lost whole strokes. The latest line
## (look.text) and the empty space below it face up towards the reader.
func _register(shaft: float, jade: String, stone: String, band: String) -> void:
	_course(0.78, shaft * 1.53, 0.12, band)
	var width := shaft * 1.38
	_course(1.10, width, 0.52, stone, 0.09)
	_course(1.397, shaft * 1.54, 0.074, jade)
	_course(1.471, shaft * 1.37, 0.074, band)
	_course(1.544, shaft * 1.2, 0.072, jade)
	for side: int in [-1, 1]:
		for line: int in 3:
			for stroke: int in 8:
				if wear.randf() < 0.32 - 0.13 * line:
					continue
				var z := (stroke - 3.5) * width * 0.085 + wear.randf_range(-0.012, 0.012)
				var at := Vector3(side * width / 2, 1.22 - line * 0.13, z)
				var gouge := Vector3(0.012, wear.randf_range(0.028, 0.092), width * 0.022)
				var ink := band if line == 0 else "898a7e"
				s.box(root, at, gouge, ink)
				var rake := Vector3(wear.randf_range(-0.52, 0.52), 0, 0)
				s.tilted_box(root, at + Vector3.UP * 0.011, Vector3(0.018, 0.021, 0.07), ink, rake)
		# Patches of lichen in the shade of the steps.
		for chip: int in 8:
			var x := side * (shaft * 0.63 + wear.randf_range(-0.19, 0.12))
			var at := Vector3(x, 0.486, wear.randf_range(0.57, 0.69))
			s.box(root, at, Vector3(0.13, wear.randf_range(0.04, 0.15), 0.12), "798052" if chip % 3 else "a5a468")
	if not look.has("text"):
		return
	var tilt := Basis(Vector3.RIGHT, -0.46)
	var plate := Transform3D(tilt, Vector3(0, 1.085, shaft * 0.743))
	s.tilted_box(root, plate.origin, Vector3(shaft * 1.55, 0.61, 0.18), band, tilt.get_euler())
	s.tilted_box(root, plate * (Vector3.BACK * 0.086), Vector3(shaft * 1.44, 0.55, 0.046), jade, tilt.get_euler())
	var name_mesh := _inscription(VoxelLettering.words(look), Vector2(shaft * 1.34, 0.36), "3e3934")
	name_mesh.transform = plate * Transform3D(Basis.IDENTITY, Vector3(0, 0.035, 0.118)) * name_mesh.transform
	root.add_child(name_mesh)


func _clouds(width: float, y: float, up: bool, jade: String, shadow: String) -> void:
	var saved := s.frame
	var pitch := width * 0.05
	var direction := 1 if up else -1
	for face: int in [-1, 0, 1]:
		var turn := Basis(Vector3.UP, face * PI / 2)
		var origin := Vector3.UP * (y + (0.115 if up else -0.054)) + turn.z * (width / 2)
		s.frame = saved * Transform3D(turn, origin)
		for row: int in CLOUD.size():
			var strip := CLOUD[row]
			var start := strip.find("#")
			while start >= 0:
				var end := strip.find(".", start)
				if end < 0:
					end = strip.length()
				var x := (start + end - strip.length()) * pitch / 2
				var at := Vector3(x, direction * (row + 0.5) * pitch * 1.21, 0)
				var size := Vector3((end - start) * pitch, pitch * 1.21, 0.065)
				s.box(root, at - Vector3.UP * 0.033, size * Vector3(1.08, 1.08, 0.48), shadow)
				s.box(root, at, size, jade)
				start = strip.find("#", end)
	s.frame = saved


func _fissure(width: float, y: float, angle: float, seam: String, jade: String) -> void:
	var saved := s.frame
	s.frame = saved * Transform3D(Basis(Vector3.UP, angle), Vector3.UP * y)
	var point := Vector3(-width * 0.365, 0, width * 0.5)
	for i: int in 8:
		var step := Vector3(width * (wear.randf_range(0.065, 0.12) if i != 4 else -0.085), -wear.randf_range(0.033, 0.128), 0)
		var centre := point + step * 0.5
		var turn := Vector3(0, 0, atan2(step.y, step.x))
		var size := Vector3(step.length() + 0.011, 0.024, 0.012)
		s.tilted_box(root, centre + Vector3.DOWN * 0.027, Vector3(size.x, size.y, 0.006), jade, turn)
		s.tilted_box(root, centre, size, seam, turn)
		if i == 3:
			var fork := Vector3(0.042, 0.072, 0)
			s.tilted_box(root, point + fork, Vector3(0.021, 0.166, 0.009), seam, Vector3(0, 0, -0.53))
			s.box(root, point + fork * 2 + Vector3.UP * 0.046, Vector3(0.016, 0.092, 0.008), seam)
		point += step
	s.frame = saved


## Twin cloud hooks under the overhang and a pale jade disc in its
## hammered bronze bezel. The cap still ends 0.44 above the shaft.
func _cap(top: float, width: float, jade: String, band: String, seam: String) -> void:
	_course(top - 0.35, width * 1.12, 0.092, seam)
	_course(top - 0.18, width * 1.15, 0.25, band)
	_course(top - 0.018, width * 1.26, 0.075, seam)
	_course(top + 0.085, width * 1.35, 0.132, jade)
	_course(top + 0.181, width * 1.17, 0.06, band)
	_course(top + 0.246, width * 1.04, 0.07, jade)
	_disc(top + 0.303, width * 0.943, 0.044, VERDIGRIS)
	_disc(top + 0.342, width * 0.798, 0.034, "609384")
	_disc(top + 0.371, width * 0.667, 0.024, BRASS)
	_disc(top + 0.397, width * 0.552, 0.028, "8fae99")
	_disc(top + 0.425, width * 0.386, 0.03, "cee0c4")
	var saved := s.frame
	for i: int in 4:
		s.frame = saved * Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.UP * top)
		for side: int in [-1, 1]:
			var at := Vector3(side * width * 0.23, -0.135, width * 0.568)
			s.box(root, at, Vector3(width * 0.36, 0.119, 0.132), jade)
			s.box(root, at + Vector3(side * 0.062, -0.092, 0), Vector3(width * 0.182, 0.095, 0.112), jade)
			s.box(root, at + Vector3(side * 0.034, -0.045, 0.073), Vector3(0.065, 0.055, 0.041), band)
		s.tilted_box(root, Vector3(0, -0.24, width * 0.57), Vector3(0.188, 0.188, 0.164), VERDIGRIS, Vector3(0, 0, PI / 4))
		s.box(root, Vector3(0, -0.24, width * 0.67), Vector3(0.086, 0.086, 0.06), BRASS)
	s.frame = saved


func _disc(y: float, diameter: float, height: float, colour: String) -> void:
	for i: int in range(-5, 6):
		var span := diameter * sqrt(1.0 - pow(i / 5.5, 2))
		s.box(root, Vector3(0, y, diameter * i / 11), Vector3(span, height, diameter / 11), colour)


## The drum, sleeve and lacquer wear match across the change of flag.
## No cloth when the pole is bare. An empty socket is an option too.
func standard(span: float, air: VoxelAmbience) -> void:
	var stones: Array = look.get("colors", ["b4b0a2", "a4a092", "c2beb0"])
	_course(0.082, span * 0.95, 0.164, stones[1])
	_course(0.201, span * 0.857, 0.074, stones[2])
	_course(0.409, span * 0.666, 0.342, stones[0], 0.205)
	_course(0.372, span * 0.71, 0.092, VERDIGRIS, 0.205)
	_course(0.325, span * 0.734, 0.048, BRONZE, 0.205)
	_course(0.61, span * 0.76, 0.076, stones[2], 0.205)
	_course(0.669, span * 0.48, 0.042, stones[1])
	for i: int in 4:
		var angle := i * PI / 2
		var at := Vector3(0, 0.38, span * 0.352).rotated(Vector3.UP, angle)
		s.tilted_box(root, at, Vector3(0.145, 0.145, 0.05), BRONZE, Vector3(0, angle, PI / 4))
		s.tilted_box(root, at * Vector3(1.09, 1, 1.09), Vector3(0.076, 0.076, 0.044), COPPER, Vector3(0, angle, 0))
	s.box(root, Vector3(0, 0.69, 0), Vector3(0.265, 0.045, 0.265), BRONZE)
	if not look.get("pole", true):
		s.box(root, Vector3(0, 0.714, 0), Vector3(0.145, 0.012, 0.145), "29282b")
		return
	s.box(root, Vector3(0, POLE_TOP - 2.5, 0), Vector3(0.12, 5.0, 0.12), "853a2b")
	# Islands of wood showing through the cinnabar lacquer.
	for i: int in 6:
		var y := 1.38 + i * 0.69 + wear.randf_range(-0.14, 0.14)
		var side := 1 if i % 2 else -1
		var size := Vector3(0.068, wear.randf_range(0.23, 0.54), 0.074)
		s.box(root, Vector3(0.032 * side, y, 0.029), size, "694133" if i % 3 else "b35a36")
	s.box(root, Vector3(0, 0.942, 0), Vector3(0.186, 0.49, 0.186), VERDIGRIS)
	for y: float in [0.78, 1.18, POLE_TOP - 0.55, POLE_TOP - 0.14]:
		var gauge := 0.225 if y < 2.0 else 0.166
		s.box(root, Vector3.UP * y, Vector3(gauge, 0.107, gauge), BRONZE)
		s.box(root, Vector3.UP * (y + 0.033), Vector3(gauge + 0.009, 0.033, gauge + 0.009), COPPER)
		s.box(root, Vector3(0, y, 0), Vector3(gauge + 0.036, 0.05, 0.06), BRASS)
	s.box(root, Vector3.UP * POLE_TOP, Vector3(0.168, 0.14, 0.168), VERDIGRIS)
	s.box(root, Vector3.UP * (POLE_TOP + 0.082), Vector3(0.195, 0.04, 0.195), COPPER)
	s.box(root, Vector3.UP * (POLE_TOP + 0.131), Vector3(0.1, 0.058, 0.1), BRASS)
	var phase := wear.randf_range(0, TAU)
	if look.has("cloth"):
		_banner(air, phase)
	elif look.has("rag"):
		_tatter(air, phase)


## Only a knotted scrap remains. The torn ends trail independently
## behind the knot, with the dye bleached out at the long end.
func _tatter(air: VoxelAmbience, phase: float) -> void:
	var dye := String(look["rag"])
	var knot := Vector3.UP * (POLE_TOP - 0.43)
	s.box(root, knot, Vector3(0.174, 0.14, 0.176), dye)
	s.tilted_box(root, knot + Vector3.RIGHT * 0.071, Vector3(0.149, 0.144, 0.125), s.color(dye).lightened(0.16).to_html(false), Vector3(0, 0, 0.57))
	var rag := Node3D.new()
	rag.position = knot + Vector3.RIGHT * 0.074
	root.add_child(rag)
	s.compact[rag] = true
	if air != null:
		air.flutter(rag, phase)
	for row: int in 3:
		var length := wear.randf_range(0.66, 0.86) * float([1, 0.51, 0.78][row])
		var reach := length / 8
		var parent := rag
		for i: int in 8:
			var t := (i + 0.5) / 8.0
			var fade := t * sin(t * 6.4 + phase + row * 0.41)
			var at := Vector3(t * length, 0.064 - row * 0.11 - t * t * length * 0.44, 0.048 * fade)
			if i == 4 and row != 1 and air != null:
				parent = Node3D.new()
				parent.position = at - Vector3(reach * 0.5, -reach * 0.22, 0)
				rag.add_child(parent)
				s.compact[parent] = true
				air.sway(parent, phase - 0.82 - row * 0.53, 0.21)
			if parent != rag:
				at -= parent.position
			var piece := Vector3(reach + 0.012, 0.143 - 0.045 * t, 0.053)
			var shade := s.color(dye).lightened(0.2 * t + 0.095 * fade)
			s.tilted_box(parent, at, piece, shade.to_html(false), Vector3(0, 0, -0.75 * t))


## The suspension arm swivels with the flag, so that its fastening never
## pulls apart. Keep the central field flat for the name on both faces.
func _banner(air: VoxelAmbience, phase: float) -> void:
	var dye := String(look["cloth"])
	var trim := String(look.get("trim", "2f2a24"))
	var flag := Node3D.new()
	flag.position = Vector3.UP * (POLE_TOP - 0.14)
	root.add_child(flag)
	s.compact[flag] = true
	if air != null:
		air.flutter(flag, phase)
	s.box(flag, Vector3(0.48, 0, 0), Vector3(1.01, 0.066, 0.066), "6a4633")
	s.box(flag, Vector3(0.974, 0, 0), Vector3(0.091, 0.101, 0.101), BRASS)
	s.box(flag, Vector3(0.535, -0.928, 0), Vector3(0.817, 1.704, 0.046), dye)
	for i: int in 3:
		s.box(flag, Vector3(0.216 + i * 0.322, -0.048, 0), Vector3(0.082, 0.187, 0.087), dye)
	for side: int in [-1, 1]:
		var x := 0.535 + side * 0.424
		s.box(flag, Vector3(x, -0.91, 0), Vector3(0.068, 1.685, 0.061), trim)
		s.box(flag, Vector3(x - side * 0.057, -0.91, 0), Vector3(0.033, 1.685, 0.052), COPPER)
		s.box(flag, Vector3(0.535, -0.91 + side * 0.766, 0), Vector3(0.879, 0.09, 0.067), trim)
	for i: int in 7:
		var drop := 0.212 - (3 - absi(i - 3)) * 0.045
		var at := Vector3(0.536 + (i - 3) * 0.126, -1.73 - drop * 0.5, 0)
		s.box(flag, at, Vector3(0.126, drop, 0.054), dye if i % 2 else trim)
	if not look.has("text"):
		return
	var text := VoxelLettering.words(look)
	var vertical := text.length() == 2
	var line := text[0] + "\n" + text[1] if vertical else text.replace(" ", "\n")
	var face := Vector2(0.665, 1.35) if vertical else Vector2(1.35, 0.665)
	var title := _inscription(line, face, "f6e7bf")
	var back := title.duplicate() as GeometryInstance3D
	for side: int in [-1, 1]:
		var letters := title if side > 0 else back
		var turn := Basis(Vector3.UP, 0.0 if side > 0 else PI)
		if not vertical:
			turn *= Basis(Vector3.BACK, -PI / 2)
		letters.transform = Transform3D(turn, Vector3(0.535, -0.91, side * 0.032)) * letters.transform
		flag.add_child(letters)


## Mesh lettering shares the same local cutaway as the stone or fabric
## in front of an actor. Fit translated names by the actual ink bounds.
func _inscription(text: String, face: Vector2, dye: String) -> GeometryInstance3D:
	if not VoxelLettering.solid(text):
		var flat := Label3D.new()
		flat.text = text
		flat.font_size = 56
		flat.pixel_size = face.y / flat.font_size
		flat.outline_size = 0
		flat.modulate = Color(dye.get_slice(":", 0))
		VoxelLettering.lay(flat, face)
		return flat
	var mesh := TextMesh.new()
	mesh.font = ThemeDB.get_project_theme().get_font(&"font", &"Label3D")
	mesh.text = text
	mesh.font_size = 56
	mesh.depth = 0.0
	var bounds := mesh.get_aabb()
	var scale := minf(face.x / maxf(0.01, bounds.size.x), face.y / maxf(0.01, bounds.size.y))
	var letters := MeshInstance3D.new()
	letters.mesh = mesh
	letters.material_override = s.material(dye)
	letters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	letters.scale = Vector3.ONE * scale
	letters.position = -bounds.get_center() * scale
	return letters
