extends Node3D

## A brood for a flooded plot. "at" to "roost" is a strip of open water
## on one level. The two sides of a rounded circuit let the hen
## lead her ducklings back without swimming through them on the turn.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PLUMAGE := ["ad6435", "5b3526", "fff2cc", "ffd05b"]
const LAG := 0.18
const LOOK := 0.32
var air: VoxelAmbience
var start: Vector3
var roost: Vector3
var birds: Array[Duck] = []
var swimming := false
var away := false
var duration: float
var _began := -30.0
var _reach: float
var _span: float
var _radius: float
var _leg: float
var _phase: float


static func draw(s: Shapes, root: Node3D, sky: VoxelAmbience, water: VoxelWater, data: Dictionary, w: float) -> void:
	var to: Array = data.get("roost", [])
	if sky == null or water == null or to.size() != 2:
		return
	var at := Vector2(root.position.x, root.position.z) * VoxelMapGeometry.UNIT
	var dest := Vector2(to[0], to[1])
	var near := Vector2i((at / 16.0).floor()) * 16 + Vector2i(8, 8)
	var far := Vector2i((dest / 16.0).floor()) * 16 + Vector2i(8, 8)
	if not water.levels.has(near) or not water.levels.has(far) or water.levels[near] != water.levels[far]:
		return
	var origin := VoxelMapGeometry.point(at, water.levels[near])
	var end := VoxelMapGeometry.point(dest, water.levels[far])
	var course := end - origin
	var size := clampf(w, 0.7, 1.3)
	if course.length() < 3.0 * size:
		return
	var family := new()
	family.name = "DuckFamily"
	family.air = sky
	family.start = origin
	family.roost = end
	family.away = sky.night >= 0.66
	family.position.y = origin.y - root.position.y
	family.rotation.y = atan2(course.x, course.z) - root.rotation.y
	family._reach = float(data.get("reach", 5.0))
	family._span = course.length()
	family._radius = 0.65 * size
	family._leg = family._span + (PI - 2.0) * family._radius
	family._phase = fposmod(end.x + end.z * 1.39, TAU)
	root.add_child(family)
	var count := clampi(int(data.get("count", 3)), 1, 4)
	var colors: Array = data.get("colors", PLUMAGE)
	if colors.size() < PLUMAGE.size():
		colors = PLUMAGE
	for i: int in count + 1:
		var duck := Duck.new()
		family.add_child(duck)
		family.birds.append(duck)
		duck.build(s, colors, i, size)
	family.duration = LOOK + family._leg / 3.0 + LAG * count
	family._pose(sky.clock)


func _process(_delta: float) -> void:
	if not is_instance_valid(air):
		return
	var now := air.clock
	if swimming and now >= _began + duration:
		swimming = false
		away = not away
	var dark := air.night >= 0.66
	if air.camera != null and not air._seen(start.lerp(roost, 0.5), _span * 0.5 + 1.7):
		if dark:
			away = true
			swimming = false
		return
	if not swimming:
		var walker := air.observer / VoxelMapGeometry.UNIT
		var near := walker.distance_to(Vector2(start.x, start.z))
		var far := walker.distance_to(Vector2(roost.x, roost.z))
		var rest := now - _began - duration
		# Allow for the width of the bank. Someone who stops to watch
		# will not keep sending the family from side to side.
		var leave := near < _reach and far > _reach + 0.6
		var back := near > _reach + 0.6 and (far < _reach or rest > 13.0 + 2.0 * sin(_began))
		if (dark and not away) or (not dark and rest > 1.6 and (back if away else leave)):
			swimming = true
			_began = now
	_pose(now)


func _pose(now: float) -> void:
	var transit := duration - LOOK - LAG * (birds.size() - 1)
	for i: int in birds.size():
		var bird := birds[i]
		var age := now - _began - i * LAG if swimming else -1.0
		var t := clampf((age - LOOK) / transit, 0.0, 1.0)
		var speed := sin(PI * t)
		var alert := smoothstep(0.0, LOOK, age) * (1.0 - smoothstep(0.0, 0.5, t))
		var beat := now * (1.2 + 0.06 * i) + _phase + i * 2.74
		var travel := _leg * (smoothstep(0.0, 1.0, t) + (1.0 if away else 0.0))
		if i > 0:
			travel -= _radius * (1.73 + 1.10 * (i - 1))
		travel += 0.11 * _radius * sin(beat * 0.59)
		# Two quarter-circles bookend the straight run. On the way
		# home use the same geometry reflected through the centre.
		var d := fposmod(travel, 2.0 * _leg)
		var returning := d >= _leg
		if returning:
			d -= _leg
		var turn := _radius * PI * 0.5
		var straight := clampf(d - turn, 0.0, _span - 2.0 * _radius)
		var heading := (straight + turn - d) / _radius
		var x := _radius * cos(heading)
		var z := straight + _radius * (1.0 - sin(heading))
		if returning:
			x = -x
			z = _span - z
			heading += PI
		# The ducklings fan out in the quiet water.
		var fan := (0.24 if i % 2 == 0 else -0.24) if i > 0 else 0.0
		bird.position = Vector3(x + _radius * (fan * (1.0 - speed) + 0.088 * sin(beat)), 0.0, z)
		var nap := smoothstep(0.54, 0.82, air.night) * (1.0 - smoothstep(0.0, 0.12, speed))
		bird.rotation.y = heading + 0.43 * sin(beat * 0.43) * (1.0 - speed) * (1.0 - nap)
		bird.pose(beat, speed, alert, nap, air.wind_blow)


class Duck extends Node3D:
	var body := Node3D.new()
	var neck := Node3D.new()
	var feet := Node3D.new()
	var wake := Node3D.new()

	func build(s: Shapes, palette: Array, index: int, size: float) -> void:
		var hen := index == 0
		var breast := String(palette[2] if hen else palette[3])
		var back := String(palette[0] if hen or index == 2 else palette[3])
		var dark := String(palette[1])
		var buff := Color(back).lightened(0.34).to_html(false)
		scale = Vector3.ONE * size * (1.0 if hen else 0.65 - index * 0.024)
		add_child(body)
		body.add_child(neck)
		body.add_child(feet)
		add_child(wake)
		wake.set_meta("no_shadow", true)
		s.box(body, Vector3(0, 0.10, 0), Vector3(0.39, 0.24, 0.56), breast)
		s.box(body, Vector3(0, 0.13, 0.25), Vector3(0.30, 0.19, 0.20), breast)
		s.box(body, Vector3(0, 0.19, -0.08), Vector3(0.35, 0.15, 0.44), back)
		s.box(body, Vector3(0, 0.15, -0.28), Vector3(0.31, 0.15, 0.20), dark if hen else back)
		s.tilted_box(body, Vector3(0, 0.22, -0.37), Vector3(0.23, 0.075, 0.19), breast, Vector3(0.4, 0, 0))
		if hen:
			s.tilted_box(body, Vector3(0, 0.248, -0.39), Vector3(0.095, 0.047, 0.21), dark, Vector3(0.53, 0, 0))
		# White shoulder bar, little crown and a dark stripe through each eye.
		neck.position = Vector3(0, 0.16, 0.135)
		s.box(neck, Vector3(0, 0.08, 0.048), Vector3(0.175, 0.225, 0.17), breast)
		var head := Vector3(0, 0.19, 0.096)
		s.box(neck, head, Vector3(0.25, 0.225, 0.246), breast)
		s.box(neck, head + Vector3(0, 0.10, -0.022), Vector3(0.228, 0.10, 0.22), dark if hen else back)
		s.box(neck, head + Vector3(0, -0.028, 0.171), Vector3(0.157, 0.066, 0.156), "f79027")
		s.box(neck, head + Vector3(0, -0.053, 0.207), Vector3(0.133, 0.039, 0.114), "c9571f")
		for side: float in [-1.0, 1.0]:
			s.box(neck, head + Vector3(0.123 * side, 0.02, -0.041), Vector3(0.021, 0.047, 0.165), dark)
			s.box(neck, head + Vector3(0.128 * side, 0.03, 0.062), Vector3(0.039, 0.065, 0.067), "201c21")
			s.box(body, Vector3(0.18 * side, 0.16, -0.058), Vector3(0.113, 0.178, 0.39), back)
			s.box(body, Vector3(0.157 * side, 0.246, 0.02), Vector3(0.091, 0.051, 0.158), buff)
			if hen:
				s.box(body, Vector3(0.19 * side, 0.207, -0.21), Vector3(0.114, 0.123, 0.146), "245c60")
				s.box(body, Vector3(0.17 * side, 0.237, -0.112), Vector3(0.145, 0.071, 0.056), breast)
			s.box(feet, Vector3(0.205 * side, 0.013, -0.16), Vector3(0.112, 0.028, 0.122), "d97022")
			for k: int in 4:
				var pale := "dbf4e6" if k < 2 else "99cbc9"
				s.box(wake, Vector3((0.244 + 0.079 * k) * side, 0.022, -0.20 - k * 0.17),
					Vector3(0.083, 0.016, 0.12), pale)

	func pose(beat: float, speed: float, alert: float, nap: float, wind: float) -> void:
		var rest := (1.0 - speed) * (1.0 - alert) * (1.0 - nap)
		var dip := rest * smoothstep(0.82, 0.99, sin(beat * 0.79))
		var preen := rest * smoothstep(0.72, 0.96, cos(beat * 0.41)) * (1.0 - dip)
		var tuck := maxf(nap, preen)
		var kick := sin(beat * 8.5)
		body.position.y = (0.009 + 0.008 * wind) * sin(beat * 2.3)
		body.rotation.x = 0.18 * dip - speed * (0.08 + 0.025 * kick)
		feet.rotation = Vector3(0, 0.31 * speed * kick, 0.14 * speed * kick)
		neck.position.y = 0.16 + 0.096 * alert - 0.043 * tuck
		neck.rotation.x = 0.14 + dip * 0.85 - 0.44 * alert + tuck * (0.36 + 0.12 * preen * kick)
		neck.rotation.y = 0.46 * sin(beat * 1.71) * rest + 2.36 * tuck - 0.33 * alert
		wake.visible = speed > 0.08
		if wake.visible:
			wake.scale = Vector3(0.83 + speed * 0.34, 1.0, 0.42 + speed * 0.96 + 0.083 * kick)
