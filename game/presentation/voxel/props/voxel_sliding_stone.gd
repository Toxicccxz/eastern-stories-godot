extends Node3D

## A boulder closing a cleft. Only the stone moves. The flanks, the worn
## sill and the chips stay on the furnishing's original footprint.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var service_id: StringName
var _travel: float
var _amount := 0.0
var _open := false
var _flags: Dictionary[String, int] = {}


## slide_for names the room command offered once the way is open. Recheck
## on a change of room flags, without deriving another rule from the player.
## A map coming back into view takes its current pose immediately.
func advance(map: WorldMapController, delta: float) -> void:
	var gap := map.service(service_id) as ActService
	if gap == null or map.session == null:
		return
	var flags := map.session.room_states().flags(gap.definition.zone_id)
	if delta == 0.0 or flags != _flags:
		_flags = flags
		_open = gap.offers_player()
	var goal := 1.0 if _open else 0.0
	if goal == _amount:
		return
	_amount = goal if delta == 0.0 else move_toward(_amount, goal, delta / (0.82 if _open else 0.13))
	position.x = -_travel * smoothstep(0.0, 1.0, _amount)


func build(s: Shapes, parent: Node3D, look: Dictionary, rock: Array, w: float, d: float, h: float) -> void:
	name = "SlidingStone"
	service_id = StringName(look["slide_for"])
	_travel = w * 0.27
	parent.add_child(self)
	s.compact[self] = true
	var rng := Shapes.spot_rng(parent.position)
	var stone: Array[Color] = []
	for hex: String in rock:
		stone.append(s.color(hex))
	var moss := s.color(String(look.get("lichen_color", "77824a"))) if look.get("lichen", true) else Color.TRANSPARENT
	var light := s.color(String(look.get("seam_color", "6bbaef")))
	_cleft(s, parent, Vector3(w, h, d), light)
	# An uneven cap of crumbling rock behind the cleft. The shoulders
	# recede at different rates on the two sides of the opening.
	_face(s, parent, rng, stone, moss, Vector3(0, 0, -0.37*d), Vector3(0.86*w, 0.88*h, 0.31*d))
	_face(s, parent, rng, stone, moss, Vector3(-0.36*w, 0, -0.26*d), Vector3(0.30*w, 0.71*h, 0.43*d))
	_face(s, parent, rng, stone, moss, Vector3(0.405*w, 0, -0.11*d), Vector3(0.21*w, 0.79*h, 0.75*d))
	_face(s, self, rng, stone, moss, Vector3(0.012*w, 0, 0.14*d), Vector3(0.70*w, h, 0.73*d))
	for i: int in int(look.get("chips", 3)):
		var size := minf(w, d) * rng.randf_range(0.055, 0.164)
		var x := w * rng.randf_range(0.31, 0.47) * (-1 if i%2 == 0 else 1)
		var at := Vector3(x, size*0.25, d*rng.randf_range(0.23, 0.50))
		s.shard(parent, at, Vector3(1.1, 0.62, 0.92)*size, rock[i%rock.size()], i%2, rng.randf()*TAU)


## Rock rises in stepped columns. Clip its crown on several planes before
## snapping to the grid. Broken beds and a narrow split cross the facets.
func _face(s: Shapes, into: Node3D, rng: RandomNumberGenerator, tones: Array[Color],
		moss: Color, base: Vector3, span: Vector3) -> void:
	var pitch := span.y / (23.0 if into == self else 15.0)
	var cols := maxi(6, roundi(span.x / pitch))
	var rows := maxi(5, roundi(span.z / pitch))
	var size := Vector3(span.x / cols, 0, span.z / rows)
	var gold := tones[0]
	var shade := tones[mini(2, tones.size()-1)].darkened(0.17)
	var pale := tones[tones.size()-1]
	var lean := rng.randf_range(-0.21, 0.21)
	for row: int in rows:
		var z := 2.0*(row+0.5)/rows-1.0
		for col: int in cols:
			var x := 2.0*(col+0.5)/cols-1.0
			var grain := rng.randf_range(-0.032, 0.032)
			var rim := maxf(absf(x), absf(z)) + grain
			if absf(x+0.13*z)*0.76 + absf(z-0.08*x)*0.61 > 1.05+grain:
				continue
			var y := minf(1.0+0.09*x-0.07*z, 1.29-0.54*x-0.19*z)
			y = minf(y, minf(1.39+0.75*x-0.24*z, 1.47-0.83*z+0.21*x))
			y = minf(y, minf(1.70+1.05*z-0.25*x, 2.12-1.72*rim))
			var cut := absf(x-lean+0.34*z+0.09*sin(z*4.7)) < 1.05/cols
			var shelf := x-0.47*z < -0.37
			y = y+grain-(0.11 if shelf else 0.0)-(0.13 if cut else 0.0)
			var top := maxf(2*pitch, snappedf(y*span.y, pitch))
			var belt := clampf(0.41+0.17*x+0.06*sin(6*z+2*x)+grain, 0.1, 0.7)
			var bed := minf(top-pitch, snappedf(belt*span.y, pitch))
			var at := base + Vector3(x*span.x*0.5, 0, z*span.z*0.5)
			var tint := gold.lerp(tones[rng.randi_range(0, tones.size()-1)], 0.21)
			var foot := shade.lerp(tint, 0.46+grain)
			var cap := tint.lerp(pale, clampf(y-0.61, 0.0, 0.38))
			if cut:
				cap = shade
			elif moss.a > 0.0 and ((shelf and z < 0.33+grain) or x+z > 1.21+grain):
				cap = moss.lerp(pale, rng.randf_range(0.0, 0.34))
			# The exposed beds flake off in short ledges. A patch of
			# moss marks the shoulder where an arm would press.
			if rim > 0.78:
				var ledge := shade.lerp(tint, clampf(0.43+grain*16.0, 0.0, 1.0))
				if into == self and moss.a > 0.0 and absf(x+0.29) < 0.19+grain and z > 0.60:
					ledge = moss.lerp(pale, 0.12+grain*3.0)
				var band := minf(bed*0.79, pitch*(1.68+0.94*sin(x*9.3+z*5.6)))
				var out := Vector3(signf(x)*size.x, 0, 0) if absf(x) > absf(z) else Vector3(0, 0, signf(z)*size.z)
				var lip := out*(0.26+grain*8.0)
				s.box(into, at+lip*0.5+Vector3.UP*(bed-band*0.5), size+lip.abs()+Vector3.UP*band, ledge.to_html(false))
				s.box(into, at+Vector3.UP*((bed-band)*0.5), size+Vector3.UP*(bed-band), foot.to_html(false))
			else:
				s.box(into, at+Vector3.UP*(bed*0.5), size+Vector3.UP*bed, foot.to_html(false))
			s.box(into, at+Vector3.UP*((top+bed)*0.5), size+Vector3.UP*(top-bed), cap.to_html(false))


## Reflected light catches the edges of the worn rocks inside the cleft.
func _cleft(s: Shapes, parent: Node3D, span: Vector3, light: Color) -> void:
	var deep := light.darkened(0.79).to_html(false)
	var blue := light.darkened(0.40).to_html(false) + ":glow"
	var gleam := light.to_html(false) + ":glow"
	for i: int in 14:
		var t := float(i)/14.0
		var at := Vector3(0.16+0.017*sin(11*t), 0.029+t*0.76, -0.17)*span
		var taper := smoothstep(0.60, 0.96, t)
		var width := (0.18+0.04*sin(9*t)-t*t*0.08)*(1.0-0.71*taper)
		s.box(parent, at, Vector3(width+0.10-0.08*taper, 0.055, 0.21-0.08*taper)*span, deep)
		s.box(parent, at+Vector3(0.02, 0, 0.102)*span, Vector3(width, 0.055, 0.056)*span, blue)
		s.box(parent, at+Vector3(0.03+0.024*cos(17*t), 0, 0.13)*span, Vector3(width*0.28, 0.055, 0.012)*span, gleam)
	for i: int in 11:
		var at := Vector3(0.18+0.048*sin(1.1*i), 0.011, i*0.054-0.12)*span
		s.shard(parent, at, Vector3(0.24, 0.035, 0.17)*span, deep, i%2, 0.26*sin(3*i))
		s.box(parent, at+Vector3(0, 0.018, 0)*span, Vector3(0.08+0.035*sin(i), 0.008, 0.044)*span, blue)
	# Narrow fragments escape from below the rock even while it is shut.
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var at := Vector3(side*(0.18+i*0.042), 0.026+0.008*sin(i*2.3), 0.48-i*0.039)*span
			s.box(self, at, Vector3(0.05, 0.012, 0.064)*span, gleam if i == 2 else blue)
	# A soft pool of scattered light in the air at the edge of the stone.
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(light, 0.45), Color(light, 0.0)])
	var haze := GradientTexture2D.new()
	haze.gradient = gradient
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(0.5, 0.5)
	haze.fill_to = Vector2(0.92, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = haze
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.50*span.x, 0.72*span.y)
	quad.material = mat
	for place: Vector3 in [Vector3(0.31, 0.22, 0.52), Vector3(-0.31, 0.17, 0.53), Vector3(0.16, 0.42, 0.04)]:
		var mist := MeshInstance3D.new()
		mist.mesh = quad
		mist.position = place*span
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mist)
