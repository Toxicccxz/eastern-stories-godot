extends Node3D

## A mounted group rides up the exit trail, parts around the people at its mouth,
## then reins in at the real spawn points. Only the models leave those points.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")

var focus := Vector3.INF
var size: float = 0.0
var _rides: Dictionary[WorldMapStaging.Run, Ride] = {}


class Ride:
	var person: Person
	var horse: Node3D
	var moving := Node3D.new()
	var legs: Array[Town.PonyLeg] = []
	var dust: CPUParticles3D
	var lean: float

	func _init(rider: Person, mount: Node3D) -> void:
		person = rider
		horse = mount
		lean = rider.torso.rotation.x
		moving.name = "Gallop"
		moving.transform = horse.transform
		for i: int in 4:
			legs.append(Town.PonyLeg.new())
		var look: Dictionary = rider.look.mount if rider.look.get("mount") is Dictionary else {}
		Town.new().build_mount(moving, look, legs)
		person.add_child(moving)
		horse.hide()
		if GraphicsQuality.stage_lights():
			dust = CPUParticles3D.new()
			dust.position = Vector3(0.0, 0.11, -0.61)
			dust.local_coords = false
			dust.amount = 32
			dust.lifetime = 0.37
			dust.direction = Vector3.UP
			dust.spread = 67.0
			dust.initial_velocity_min = 1.1
			dust.initial_velocity_max = 2.9
			dust.gravity = Vector3.DOWN * 8.0
			dust.scale_amount_min = 0.4
			dust.scale_amount_max = 1.0
			var mesh := BoxMesh.new()
			mesh.size = Vector3.ONE * 0.1
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("d4a467")
			mesh.material = mat
			dust.mesh = mesh
			moving.add_child(dust)

	func stride(phase: float, speed: float, check: float, paused: bool) -> float:
		# The leading hoof follows its partner. A foreleg folds under the chest,
		# a hind leg gathers forward. Take the weight back as the reins tighten.
		moving.rotation.x = -0.055 * cos(phase) * speed - 0.11 * check
		var lowest := INF
		for i: int in legs.size():
			var leg: Town.PonyLeg = legs[i]
			var beat := phase + (0.0 if i < 2 else PI) + (0.81 if i % 2 else 0.0)
			var bend := maxf(0.0, cos(beat)) * (1.1 if i < 2 else -0.94)
			leg.hip.rotation.x = (-0.62 * sin(beat) - 0.53 * bend) * speed
			leg.knee.rotation.x = bend * speed
			# Both bones are the same length. Plant the lowest hoof except for
			# the moment of suspension when all four legs gather under the body.
			var hoof := moving.transform * leg.hip.transform * leg.knee.transform * leg.knee.position
			lowest = minf(lowest, hoof.y)
		person.torso.rotation.x = lean + (0.21 + 0.065 * sin(phase)) * speed - 0.19 * check
		if dust != null:
			dust.speed_scale = 0.0 if paused else 1.0
			dust.emitting = speed > 0.22
		return person.scale.y * (maxf(0.0, -sin(phase) - 0.55) * 0.25 * speed - lowest)

	func clear() -> void:
		if is_instance_valid(horse):
			horse.show()
		if is_instance_valid(person) and not person.fighting and person.limp == 0.0:
			person.torso.rotation.x = lean
		if is_instance_valid(moving):
			moving.hide()
			moving.queue_free()


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	for run: WorldMapStaging.Run in _rides.keys():
		if not live or not stage.takes().has(run) or run.progress() >= 1.0 or not is_instance_valid(_rides[run].person):
			_rides[run].clear()
			_rides.erase(run)
	if not live:
		return
	var forward := Vector3.ZERO
	for run: WorldMapStaging.Run in stage.takes():
		if run.act != &"charge" or not run.spot.is_finite():
			continue
		var centre := VoxelMapGeometry.point(run.spot)
		if forward.is_zero_approx():
			forward = _approach(view, run.spot)
			# Hold the swords and the near wing until the last pair has
			# reached the mouth of the trail. Then reveal the whole ring.
			var open := smoothstep(0.34, 0.64, run.progress())
			var high := 1.8 if view.camera.basis.y.dot(forward) > 0.0 else 1.43
			focus = centre + Vector3.UP * lerpf(0.9, high, open) - forward * (0.55 * sin(open * PI))
			size = 5.75 + smoothstep(0.04, 0.30, run.progress()) + 6.05 * open
		if run.progress() < 1.0:
			_ride(view, stage, run, centre, forward)


func _approach(view: WorldVoxelView, point: Vector2) -> Vector3:
	var nearest := INF
	var forward := Vector3.RIGHT
	for key: String in view.layout.get("exit_trails", {}):
		var portal := view.map.passage_position(StringName(key))
		if portal.is_finite() and portal != point and point.distance_squared_to(portal) < nearest:
			nearest = point.distance_squared_to(portal)
			forward = VoxelMapGeometry.point(point - portal).normalized()
	return forward


func _ride(view: WorldVoxelView, stage: WorldMapStaging, run: WorldMapStaging.Run, centre: Vector3, forward: Vector3) -> void:
	var actor: Node3D = view.actors.get(run.id)
	if not is_instance_valid(actor) or not actor.visible or actor.get_child_count() == 0:
		return
	var person := actor.get_child(0) as Person
	if person == null or person.saddle <= 0.0:
		return
	var horse := person.get_node_or_null("Horse") as Node3D
	if horse == null:
		return
	var end := VoxelMapGeometry.point(run.from, actor.position.y)
	var across := forward.cross(Vector3.UP)
	var side := across if (end - centre).dot(across) > 0.0 else -across
	# The furthest post on each wing must ride first or it would pass through
	# the horses already turning in. Ties go to the outside file.
	var rank := 0
	for other: WorldMapStaging.Run in stage.takes():
		if other.act != &"charge" or other == run:
			continue
		var offset := VoxelMapGeometry.point(other.from) - centre
		if offset.dot(side) <= 0.0:
			continue
		var ahead := (offset - (end - centre)).dot(forward)
		if ahead > 0.0 or (is_zero_approx(ahead) and offset.dot(side) > (end - centre).dot(side)):
			rank += 1
	var start := 0.10 + rank * 0.128 + (0.045 if side == across else 0.0)
	var t := (run.progress() - start) / (0.61 - 0.047 * rank)
	if t < -0.24:
		actor.hide()
		return
	if t >= 1.0:
		if _rides.has(run):
			_rides[run].clear()
			_rides.erase(run)
		return
	var a := centre - forward * 5.95 + side * 0.75
	var b := centre - forward * 3.05 + side * 0.75
	var c := centre - forward * 3.05 + side * (end - centre).dot(side)
	# Run in from out of frame, matching the speed at the start of the turn.
	var u := maxf(0.0, t + 0.5 * t * t * (1.0 - t * t))
	actor.position = a.bezier_interpolate(b, c, end, u) + 3.0 * (b - a) * minf(t, 0.0)
	if not _rides.has(run):
		_rides[run] = Ride.new(person, horse)
	var ride: Ride = _rides[run]
	var heading := a.bezier_derivative(b, c, end, u)
	var face := centre - end
	person.rotation.y = lerp_angle(atan2(heading.x, heading.z), atan2(face.x, face.z), smoothstep(0.72, 1.0, t))
	person.walking = false
	var phase := TAU * (run.elapsed - start * run.seconds) / 0.30 + run.index * 0.6
	var speed := 1.0 - smoothstep(0.73, 1.0, t)
	var check := sin(PI * smoothstep(0.69, 0.99, t))
	actor.position.y += ride.stride(phase, speed, check, stage.paused())


func _exit_tree() -> void:
	for ride: Ride in _rides.values():
		ride.clear()
	_rides.clear()
