extends RefCounted

## A bronze sun mirror (stone_forest3.c). Only its face lights itself. The
## light falling down the road belongs to the clearing's lighting profile.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var s: Shapes
var root: Node3D
var bronze: String
var gold: String
var dark: String
var patina: String


func _init(shapes: Shapes, holder: Node3D, look: Dictionary) -> void:
	s = shapes
	root = holder
	var tones: Array = look.get("colors", ["945b2c", "e6ae54", "4a2a1c"])
	bronze = tones[0]
	gold = tones[1]
	dark = tones[2]
	patina = look["patina"]


## All three dimensions come from the furnishing, including the space
## to tip the mirror up a little under the sky.
func build(w: float, d: float, height: float, air: VoxelAmbience) -> void:
	var saved := s.frame
	var unit := Vector3(w / 45.0, height / 40.0, d / 10.0)
	s.frame = saved * Transform3D(Basis.from_scale(unit), Vector3.ZERO)
	_plinth()
	var tilt := -atan(0.34 * d / height)
	var axis := Basis(Vector3.RIGHT, tilt).scaled_local(unit)
	s.frame = saved * Transform3D(axis, Vector3.UP * unit.y * 22.5)
	var glass := Reflection.new()
	glass.name = "SunMirror"
	glass.transform = s.frame
	_disc(glass)
	glass.finish(air, root.transform)
	root.add_child(glass)
	s.frame = saved


## Worn yellow sandstone with a rebate, bitten corners and broken
## courses. Two cloud scrolls rise from the shoes to hold the axle.
func _plinth() -> void:
	var rng := Shapes.spot_rng(root.position, 331)
	s.box(root, Vector3(0, 1.1, 0), Vector3(36, 2.2, 8.4), "705040")
	s.box(root, Vector3(0, 3.0, 0), Vector3(33, 1.6, 7.3), "48362c")
	s.box(root, Vector3(0, 4.1, 0), Vector3(35, 1.0, 7.8), "987356")
	for i: int in range(-4, 5):
		var chip := 1.0 if absi(i) == 4 else 0.0
		var stone := Shapes.tinted("bc915f", rng, 0.13)
		s.box(root, Vector3(i * 4, 1.4, -chip * 0.36), Vector3(3.95, 1.9, 9.0 - chip), stone)
		s.box(root, Vector3(i * 3.6, 3, 3.7), Vector3(3.39, 0.83, 0.6), "896143")
		s.box(root, Vector3(i * 4, 4.6, 0), Vector3(3.95, 0.82, 8.8 - chip), Shapes.tinted("e2bd83", rng))
		var moss := Vector3(i * 4 + rng.randf_range(-1, 1), 0.54, 4.54)
		s.box(root, moss, Vector3(2.1, 1.09, 0.72), "83713e" if i % 3 else "505339")
	s.box(root, Vector3(0, 5.65, 0), Vector3(14, 1.4, 5.7), dark)
	for side: int in [-1, 1]:
		var foot := Vector3(side * 14, 5.7, 0)
		s.box(root, foot, Vector3(7.7, 1.5, 6.4), bronze)
		s.box(root, foot + Vector3.UP * 1.2, Vector3(6.2, 0.9, 5.7), gold)
		for j: int in 5:
			var block := foot + Vector3(side * (1 + j), 3 + 3 * j, 0)
			s.box(root, block, Vector3(4.3, 3.35, 4.1), dark)
			s.box(root, block + Vector3.BACK * 2.2, Vector3(3.45, 3.25, 0.65), patina)
			s.box(root, block + Vector3(side, 0, 2.6), Vector3(0.9, 3.1, 0.6), bronze)
		var ear := Vector3(side * 19, 22.5, 0)
		s.box(root, ear, Vector3(6, 3, 4.8), bronze)
		s.box(root, ear, Vector3(4.1, 5.5, 5.2), dark)
		s.box(root, ear + Vector3.BACK * 2.7, Vector3(3.5, 3.5, 1.0), patina)
		s.box(root, ear + Vector3.BACK * 3.5, Vector3(2.4, 2.4, 0.86), gold)
		s.box(root, ear + Vector3.BACK * 4.0, Vector3(1.37, 1.37, 0.8), "a33119")
		s.box(root, ear + Vector3(side, 3, 0), Vector3(4, 1.8, 3.2), bronze)
		s.box(root, ear + Vector3(side * 2, 4.6, 0), Vector3(2, 1.5, 2.8), gold)


## The rim and the silvered face share the same grid. High points are
## rubbed bright, with green bronze left in the groove between two ribs.
func _disc(glass: Reflection) -> void:
	for y: int in range(-17, 18):
		var edge := floori(sqrt(17.5 * 17.5 - y * y))
		s.box(root, Vector3(0, y, -0.75), Vector3(edge * 2 + 1, 1, 1.9), dark)
		for x: int in range(-edge, edge + 1):
			var p := Vector2(x, y)
			var r := p.length()
			if r < 13.75:
				glass.cells.append(p)
				continue
			var wear := sin(p.angle() * 14.0 + 0.7)
			var tone := patina if wear < 0.5 else bronze
			var relief := 1.18
			if r > 16.6:
				tone = bronze if wear < 0.36 else gold
				relief = 1.55
			elif r < 14.72:
				tone = gold if wear > -0.87 else bronze
				relief = 1.82
			s.box(root, Vector3(x, y, relief * 0.5), Vector3(1, 1, relief), tone)
	for i: int in 12:
		var a := TAU * i / 12.0
		var stud := Vector3(roundf(cos(a) * 16), roundf(sin(a) * 16), 1.83)
		var span := 2.75 if i % 3 == 0 else 1.48
		s.box(root, stud, Vector3(span, span, 1.05), bronze)
		s.box(root, stud + Vector3.BACK * 0.86, Vector3(span * 0.67, span * 0.67, 0.82), gold)
		if i % 3 == 0:
			# Two small cloud tails around each of four cinnabar bosses.
			var radial := Vector3(roundf(cos(a)), roundf(sin(a)), 0)
			var tangent := radial.cross(Vector3.BACK)
			for side: int in [-1, 1]:
				var curl := stud + tangent * side * 2.12
				s.box(root, curl, Vector3.ONE * 1.57, patina)
				s.box(root, curl + Vector3.BACK * 0.89, Vector3.ONE * 0.85, gold)
				s.box(root, curl + tangent * side - radial, Vector3.ONE * 1.21, bronze)
			s.box(root, stud + Vector3.BACK * 1.36, Vector3(1.1, 1.1, 0.34), "b74220")


## A glimpse of ridges beyond the glass in one unshaded batch. The travelling
## streak is a change of colour alone, driven by footsteps, never a loop.
class Reflection extends MultiMeshInstance3D:
	var air: VoxelAmbience
	var cells := PackedVector2Array()
	var daylight := PackedColorArray()
	var moonlight := PackedColorArray()
	var centre: Vector3
	var across: Vector2
	var last := Vector3.INF

	func finish(sky: VoxelAmbience, pose: Transform3D) -> void:
		air = sky
		centre = pose * position
		across = Vector2(pose.basis.x.x, pose.basis.x.z)
		var batch := MultiMesh.new()
		batch.mesh = BoxMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.instance_count = cells.size()
		for i: int in cells.size():
			var p := cells[i]
			batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, p.y, 0.62)))
			_sky(p)
		var silver := StandardMaterial3D.new()
		silver.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		silver.vertex_color_use_as_albedo = true
		material_override = silver
		multimesh = batch
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shine(0.0, 0.0, sky.night if sky != null else 0.0)

	func _sky(p: Vector2) -> void:
		var altitude := clampf(p.y / 14.0, 0.0, 1.0)
		var day := Color("ffeba1").lerp(Color("5ba3ad"), altitude)
		var night := Color("9bd4de").lerp(Color("202d5b"), altitude)
		var sun := p.distance_to(Vector2(-2, 4))
		if sun <= 3.2:
			day = Color(1.6, 1.43, 1.19)
			night = Color("e1fcff")
		elif sun <= 4.5:
			day = Color("ffca65")
			night = Color("5698c5")
		elif sun <= 5.2 or (p.y == 3 and p.x < -3) or (p.y == 6 and p.x > 2):
			day = Color("ffefcb")
			night = Color("83bfd0")
		var bank := absf(p.x + 1.5 * sin(p.y * 1.3))
		if p.y < absf(p.x) * 0.66 - 2.0 + 1.6 * sin(p.x * 1.15):
			day = Color("7cafa4")
			night = Color("416b8a")
		if p.y < bank * 0.88 - 7.0 and bank > 1.6 - p.y * 0.12:
			day = Color("336369") if p.y < bank - 11.0 else Color("4d8880")
			night = Color("192c48") if p.y < bank - 11.0 else Color("285069")
		# Broken flecks of the sky between the ridges and two opposing
		# arcs on the polished lip help the image read as a reflection.
		if p.y < -2 and bank < 1.46 - p.y * 0.1 and int(p.y) % 3 != 0:
			day = Color("f7e6a4") if bank < 1.2 else Color("a8cbc0")
			night = Color("81bada") if bank < 1.2 else Color("5087a4")
		if p.length() > 12.65 and absf(p.x + p.y) > 17.2:
			day = Color("fceeca")
			night = Color("86b6d2")
		var edge := 1.0 - 0.37 * smoothstep(10.0, 14.0, p.length())
		daylight.append(day.srgb_to_linear() * edge)
		moonlight.append(night.srgb_to_linear() * edge)

	func _process(_delta: float) -> void:
		if not is_instance_valid(air) or not is_visible_in_tree() or (air._watching and not air._seen(centre, 2.4)):
			return
		var offset := Vector2.ZERO
		var approach := 0.0
		if air.observer.is_finite():
			offset = air.observer / VoxelMapGeometry.UNIT - Vector2(centre.x, centre.z)
			approach = 1.0 - smoothstep(1.75, 7.8, offset.length())
		_shine(approach, offset.dot(across) * approach, air.night)

	func _shine(approach: float, lateral: float, night: float) -> void:
		var state := Vector3(approach, lateral, night).snapped(Vector3(0.01, 0.055, 0.01))
		if state == last:
			return
		# In steady light only touch the old and new positions of the glint.
		var steady := state.z == last.z
		var stripe := lerpf(-11.0, 1.3, state.x) - state.y * 2.4
		var old := lerpf(-11.0, 1.3, last.x) - last.y * 2.4 if steady else stripe
		var glare := Color(2.1, 1.77, 1.24).lerp(Color(0.62, 1.26, 1.52), state.z)
		for i: int in cells.size():
			var p := cells[i]
			var u := p.x - p.y * 0.48
			if steady and absf(u - stripe) > 4.6 and absf(u - old) > 4.6:
				continue
			var d := u - stripe
			var light := 1.0 - smoothstep(0.25, 2.1, absf(d))
			light += 0.3 * (1.0 - smoothstep(0.0, 1.25, absf(d + 3.3)))
			var tint := daylight[i].lerp(moonlight[i], state.z)
			multimesh.set_instance_color(i, tint.lerp(glare, state.x * light * 0.78))
		last = state
