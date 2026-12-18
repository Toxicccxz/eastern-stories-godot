extends Node3D

## A pair of diurnal ground squirrels foraging on the open side (+X) of
## a trail marker. The holes, scattered seed and feeding sites turn with it.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const DENS := [Vector3(1.03, 0.03, -0.18), Vector3(0.49, 0.03, 1.11)]
const FEED := [Vector3(3.86, 0.026, -0.43), Vector3(2.78, 0.026, 1.83)]
var air: VoxelAmbience
var squirrels: Array[Squirrel] = []
var _alarmed := false
var _offstage := true


static func draw(s: Shapes, marker: Node3D, sky: VoxelAmbience, count: int) -> void:
	if sky == null or count <= 0:
		return
	var colony := new()
	colony.name = "GroundSquirrels"
	colony.air = sky
	marker.add_child(colony)
	var scatter := Shapes.spot_rng(marker.position)
	for i: int in mini(count, DENS.size()):
		var animal := Squirrel.new()
		colony.squirrels.append(animal)
		colony.add_child(animal)
		animal.den = DENS[i]
		animal.feeding = FEED[i]
		animal.yaw = 1.36 if i == 0 else -0.36
		animal.build(s, i)
		animal.settle(sky.night >= 0.6)
		animal.pose(sky.clock, animal.hidden, Vector3.INF)
		# Dark openings, with broken blocks of drier soil kicked out behind.
		s.box(marker, animal.den, Vector3(0.36, 0.034, 0.25), "40271d")
		s.box(marker, animal.den + Vector3.UP * 0.007, Vector3(0.23, 0.03, 0.35), "281919")
		for j: int in 11:
			var a := -0.47 + j * 0.42
			var clod := animal.den + Vector3(-sin(a), 0, cos(a)) * scatter.randf_range(0.23, 0.32)
			var h := scatter.randf_range(0.09, 0.22) * (0.72 + 0.3 * sin(a))
			s.tilted_box(marker, clod, Vector3(0.14, h, 0.14), ["a86132", "c78d4a", "815037"][j % 3], Vector3(0, -a, 0))
		var food := animal.feeding + Vector3.BACK.rotated(Vector3.UP, animal.yaw) * 0.34
		for j: int in 6:
			var offset := Vector3(scatter.randf_range(-0.18, 0.18), 0.012, scatter.randf_range(-0.14, 0.14))
			s.box(marker, food + offset, Vector3(0.055, 0.048, 0.094), "f6cb71" if j % 2 else "bf7433")


func _process(_delta: float) -> void:
	if not is_instance_valid(air) or not is_visible_in_tree():
		return
	if air.camera != null and air._watching and not air._seen(air.to_local(global_position), 5.2):
		_offstage = true
		return
	var walker := Vector3.INF
	if air.observer.is_finite():
		walker = to_local(air.to_global(VoxelMapGeometry.point(air.observer)))
	var distance := INF
	var first := 0
	for animal: Squirrel in squirrels:
		var near := minf(walker.distance_to(animal.feeding), walker.distance_to(animal.den))
		if near < distance:
			distance = near
			first = animal.get_index()
	# A wider all-clear radius keeps a walker on the verge from repeatedly
	# drawing them back out. The closer animal gives the first warning.
	var alarm := air.night >= 0.6 or distance < (4.18 if _alarmed else 3.45)
	for animal: Squirrel in squirrels:
		if _offstage:
			animal.settle(alarm)
		elif alarm != _alarmed:
			var i := animal.get_index()
			var delay := (0.12 if i == first else 0.35) if alarm else 3.1 + 1.53 * i
			animal.depart = air.clock + delay + 0.16 * delay * sin(air.clock + i)
		animal.pose(air.clock, alarm, walker)
	_alarmed = alarm
	_offstage = false


class Squirrel extends Node3D:
	var feeding: Vector3
	var den: Vector3
	var yaw: float
	var hidden := false
	var running := false
	var depart := 0.0
	var _land := 0.0
	var torso := Node3D.new()
	var head := Node3D.new()
	var paws := Node3D.new()
	var tail := Node3D.new()

	func build(s: Shapes, i: int) -> void:
		add_child(torso)
		torso.add_child(head)
		head.rotation_order = EULER_ORDER_XYZ # Level the head before it turns.
		torso.add_child(paws)
		add_child(tail)
		for part: Node3D in [self, torso, head, paws, tail]:
			s.compact[part] = true
		scale = Vector3.ONE * (1.14 if i == 0 else 1.04)
		var fur := "c56028" if i == 0 else "e69b35"
		var shade := "783727" if i == 0 else "924525"
		var straw := "ffc878" if i == 0 else "ffe799"
		# Haunches and hind feet stay low while the chest rears up.
		s.box(self, Vector3(0, 0.157, -0.083), Vector3(0.265, 0.239, 0.294), fur)
		s.box(self, Vector3(0, 0.27, -0.085), Vector3(0.139, 0.09, 0.198), shade)
		s.box(torso, Vector3(0, 0.01, 0.101), Vector3(0.233, 0.226, 0.274), fur)
		s.box(torso, Vector3(0, -0.087, 0.127), Vector3(0.218, 0.108, 0.255), "fff2cc")
		s.box(torso, Vector3(0, 0.112, 0.097), Vector3(0.072, 0.049, 0.228), shade)
		s.box(head, Vector3.ZERO, Vector3(0.248, 0.205, 0.232), fur)
		s.box(head, Vector3(0, 0.101, -0.015), Vector3(0.162, 0.043, 0.197), fur)
		s.box(head, Vector3(0, -0.046, 0.073), Vector3(0.26, 0.094, 0.151), "fff0cd")
		s.box(head, Vector3(0, -0.008, 0.123), Vector3(0.117, 0.073, 0.08), straw)
		s.box(head, Vector3(0, 0.001, 0.166), Vector3(0.05, 0.038, 0.03), "3e1e1d")
		for side: float in [-1.0, 1.0]:
			s.box(self, Vector3(side * 0.099, 0.033, -0.044), Vector3(0.085, 0.064, 0.214), shade)
			s.box(self, Vector3(side * 0.105, 0.029, 0.069), Vector3(0.074, 0.059, 0.08), straw)
			s.box(self, Vector3(side * 0.087, 0.277, -0.103), Vector3(0.045, 0.045, 0.183), straw)
			s.box(torso, Vector3(side * 0.076, 0.112, 0.088), Vector3(0.048, 0.047, 0.193), straw)
			s.box(paws, Vector3(side * 0.094, -0.052, 0.017), Vector3(0.071, 0.144, 0.093), shade)
			s.box(paws, Vector3(side * 0.075, -0.109, 0.065), Vector3(0.072, 0.058, 0.079), straw)
			s.box(head, Vector3(side * 0.112, 0.103, -0.061), Vector3(0.093, 0.157, 0.08), shade)
			s.box(head, Vector3(side * 0.115, 0.128, -0.018), Vector3(0.061, 0.067, 0.019), "fba38d")
			s.box(head, Vector3(side * 0.113, 0.179, -0.054), Vector3(0.066, 0.035, 0.066), straw)
			s.box(head, Vector3(side * 0.109, 0.069, 0.056), Vector3(0.048, 0.032, 0.113), straw)
			s.box(head, Vector3(side * 0.107, 0.023, 0.084), Vector3(0.064, 0.064, 0.079), "200f15")
			s.box(head, Vector3(side * 0.132, 0.036, 0.114), Vector3(0.02, 0.021, 0.028), "fffbf0")
		tail.position = Vector3(0, 0.179, -0.196)
		s.box(tail, Vector3(0, 0, -0.094), Vector3(0.097, 0.103, 0.231), shade)
		s.box(tail, Vector3(0, 0.041, -0.232), Vector3(0.139, 0.135, 0.167), fur)
		s.box(tail, Vector3(0, 0.055, -0.32), Vector3(0.15, 0.145, 0.09), "482429")
		s.box(tail, Vector3(0, 0.085, -0.408), Vector3(0.139, 0.137, 0.114), "fffbe4")
		s.box(tail, Vector3(0, 0.119, -0.469), Vector3(0.079, 0.083, 0.061), "fffbe4")

	func settle(underground: bool) -> void:
		running = false
		hidden = underground
		visible = not hidden
		position = den if hidden else feeding

	func pose(now: float, alarm: bool, walker: Vector3) -> void:
		# Finish a jump before reacting to a change in the walker's direction.
		var duration := 0.95 + 0.09 * get_index()
		if not running and alarm != hidden and now >= depart:
			running = true
			visible = true
			_land = depart + duration
		if running and now >= _land:
			settle(not hidden)
			depart = maxf(depart, now + 0.07)
		if not visible:
			return
		var pulse := now * (2.24 + 0.21 * get_index()) + 2.93 * get_index()
		var look := 1.0 - smoothstep(3.72, 5.55, feeding.distance_to(walker))
		var upright := maxf(look, smoothstep(0.17, 0.93, sin(pulse * 0.62)))
		var nibble := (1.0 - upright) * pow(maxf(sin(pulse * 3.61), 0.0), 3)
		var glance := 0.58 * sin(pulse) * upright
		if look > 0.0:
			var toward := walker - feeding
			glance = lerpf(glance, clampf(angle_difference(yaw, atan2(toward.x, toward.z)), -1.05, 1.05), look)
		rotation = Vector3(0, yaw, 0)
		var pitch := 0.0
		var rise := 0.0
		if running:
			# Progress is zero at the feeding site and one below the dirt.
			var t := clampf(1.0 - (_land - now) / duration, 0.0, 1.0)
			var u := (1.0 - t) if hidden else t
			var span := smoothstep(0.11, 0.80, u)
			var step := fposmod(span * 3.0, 1.0)
			var arc := 4.0 * step * (1.0 - step)
			var turn := smoothstep(0.0, 0.15, u)
			var direction := -1.0 if hidden else 1.0
			var line := (den - feeding).normalized() * direction
			# Dive through the mouth nose first, with the tail following last.
			var dive := smoothstep(0.78, 1.0, u)
			var tilt := 1.22 * direction * smoothstep(0.72, 0.94, u)
			rotation = Vector3(tilt, lerp_angle(yaw, atan2(line.x, line.z), turn), 0)
			rise = arc * (0.25 + 0.13 * sin(span * PI))
			pitch = (step - 0.5) * arc * direction
			position = feeding.lerp(den, span) - line * 0.18 * sin(tilt) + Vector3.UP * (rise - 0.86 * dive)
			upright *= 1.0 - turn
			glance *= 1.0 - turn
			nibble = 0.0
		torso.position = Vector3(0, 0.184 + 0.008 * sin(pulse * 2.5), -0.02)
		torso.rotation.x = 0.13 + 0.12 * nibble - 1.29 * upright + pitch
		head.position = Vector3(0, 0.048, 0.241)
		head.rotation = Vector3(0.37 * nibble - torso.rotation.x + pitch, glance, 0.09 * sin(pulse * 1.54))
		paws.position = Vector3(0, -0.024, 0.136)
		paws.rotation.x = -0.42 - 0.72 * upright + 0.31 * nibble + rise
		tail.rotation = Vector3(0.24 + 0.27 * upright + 0.17 * sin(pulse) + 0.37 * pitch, 0.36 * sin(pulse * 1.36), 0)
