extends Node3D

## A pair shares an ellipse of clear water, but not its speed, beat or alarm
## distance. The wake stays behind on the surface as the fish turns away.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const COATS := [
	["fff3d6", "fb5320", "e7caa2"], ["ea4218", "fff2d6", "ffba79"],
	["ffb827", "f67b18", "fff2c5"], ["fff0cf", "333548", "ef6738"],
]
var centre: Vector3
var reach: float
var startle: float
var tail := Node3D.new()
var ripple := MeshInstance3D.new()
var _foam := StandardMaterial3D.new()
var _radii: Vector2
var _phase: float
var _rate: float
var _offset: Vector2
var _last_step := Vector2.INF
var _escape: Vector2
var _fled := -10.0
var _ready_to_flee := true


func _init(shapes: Shapes, water: Node3D, ring: Mesh, pool: Vector3, radii: Vector2, alarm: float, phase: float) -> void:
	centre = pool
	_radii = radii
	reach = maxf(radii.x, radii.y) + 0.8
	_phase = phase
	var rng := Shapes.spot_rng(pool, roundi(phase * 100.0))
	startle = alarm * rng.randf_range(0.82, 1.12)
	_rate = rng.randf_range(0.46, 0.77) / maxf(1.0, reach - 0.8)
	_offset = _cruise(0.0)
	position = centre + Vector3(_offset.x, -0.19, _offset.y)
	rotation.y = atan2(-sin(phase)*radii.x, cos(phase)*radii.y)
	scale = Vector3.ONE * rng.randf_range(0.76, 1.02) * clampf(radii.length(), 0.69, 1.0)
	water.add_child(self)
	_draw(shapes, COATS[rng.randi_range(0, COATS.size()-1)])
	ripple.mesh = ring
	_foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_foam.cull_mode = BaseMaterial3D.CULL_DISABLED
	_foam.render_priority = 2
	ripple.material_override = _foam
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.visible = false
	water.add_child(ripple)


## The broad shoulders narrow to a hinged tail. Unpaired patches over the
## back distinguish fish even at the high walking camera.
func _draw(s: Shapes, coat: Array) -> void:
	var body: String = coat[0]
	var patch: String = coat[1]
	var fin: String = coat[2]
	set_meta("no_shadow", true)
	s.box(self, Vector3(0,0,0.084), Vector3(0.282,0.21,0.426), body)
	s.box(self, Vector3(0,-0.006,0.337), Vector3(0.204,0.153,0.116), body)
	s.box(self, Vector3(0,-0.024,0.402), Vector3(0.13,0.076,0.05), fin)
	s.box(self, Vector3(0,0.106,0.22), Vector3(0.19,0.046,0.135), patch)
	s.box(self, Vector3(0.054,0.061,0.107), Vector3(0.187,0.109,0.105), patch)
	s.box(self, Vector3(-0.073,0.046,-0.045), Vector3(0.15,0.134,0.143), patch)
	s.box(self, Vector3(0,0.134,-0.012), Vector3(0.03,0.072,0.21), fin)
	s.box(self, Vector3(0,-0.001,-0.163), Vector3(0.195,0.151,0.107), body)
	for side: float in [-1.0, 1.0]:
		s.box(self, Vector3(side*0.104,0.052,0.328), Vector3(0.034,0.058,0.05), "241e2a")
		s.tilted_box(self, Vector3(side*0.183,-0.037,0.101), Vector3(0.148,0.022,0.092), fin, Vector3(0,side*0.61,side*0.31))
	tail.position.z = -0.198
	tail.set_meta("no_shadow", true)
	add_child(tail)
	s.box(tail, Vector3(0,0,-0.072), Vector3(0.104,0.112,0.168), patch)
	for side: float in [-1.0, 1.0]:
		s.tilted_box(tail, Vector3(side*0.043,0,-0.206), Vector3(0.08,0.072,0.185), fin, Vector3(0,-side*0.47,0))


func _cruise(clock: float) -> Vector2:
	var angle := _phase + _rate*clock + 0.16*sin(clock*0.51 + _phase)
	return Vector2.from_angle(angle) * _radii * (0.74 + 0.17*sin(clock*0.8 + _phase))


func advance(clock: float, delta: float, walker: Vector2, night: float) -> void:
	var away := Vector2(position.x, position.z) - walker
	var step := walker - _last_step if walker.is_finite() and _last_step.is_finite() else Vector2.ZERO
	if away.length() > startle + 0.7 and clock - _fled > 1.24:
		_ready_to_flee = true
	elif _ready_to_flee and away.length() < startle and step.length() < 1.4 and step.dot(away) > 0.001:
		_ready_to_flee = false
		_fled = clock
		# Maximise distance along the escape direction even in a narrow pool.
		# A slight bias to either side still clears the cruise radius (0.91).
		var outward := (away * _radii).normalized()
		_escape = outward.rotated(sin(_phase)*0.4) * _radii
		ripple.position = Vector3(position.x, centre.y+0.012, position.z)
	_last_step = walker
	var age := clock - _fled
	var burst := 1.0 - smoothstep(0.22, 1.24, age)
	# Both goals lie in the clear ellipse. Following the chord between
	# them can't carry a tail onto dry land, even on a dropped frame.
	var target := _cruise(clock).lerp(_escape, burst)
	var next := _offset.lerp(target, 1.0 - exp(-delta*(3.2 + 2.1*burst)))
	var heading := next - _offset
	if heading.length_squared() > 0.00000001:
		rotation.y = lerp_angle(rotation.y, atan2(heading.x,heading.y), 1.0-exp(-delta*13.0))
	_offset = next
	position = centre + Vector3(next.x, -0.19 + 0.02*sin(clock*1.5+_phase) - 0.025*burst, next.y)
	var beat := clock*(6.5+_rate*2.0) + _phase + minf(age/0.6,1.0)*TAU
	tail.rotation.y = sin(beat) * (0.42+0.48*burst)
	ripple.visible = age < 1.0
	if ripple.visible:
		ripple.scale = Vector3.ONE * (0.17 + 0.56*age)
		_foam.albedo_color = Color(0.78,0.98,0.92,(0.68-0.32*night)*(1.0-smoothstep(0.1,1.0,age)))


## Two broken arcs of foam, shared by the pond's wakes.
static func ring_mesh() -> Mesh:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band: int in 2:
		for i: int in 24:
			if (i+3*band)%8 in [2,3]:
				continue
			var a := TAU*i/24.0
			var b := TAU*(i+1)/24.0
			var u := Vector3(sin(a),0,cos(a))
			var v := Vector3(sin(b),0,cos(b))
			var r := 1.0-0.32*band
			for corner: Vector3 in [u*r,v*r,v*(r-0.066),u*r,v*(r-0.066),u*(r-0.066)]:
				strip.add_vertex(corner)
	return strip.commit()
