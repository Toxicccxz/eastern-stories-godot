extends RefCounted

## A game on an existing table. Only idle neighbours take a turn. The dice
## have their own visual stream and leave no state on a body or in a save.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Tableware = preload("res://presentation/voxel/props/voxel_tableware.gd")
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const PIPS := [0b000010000, 0b100000001, 0b100010001, 0b101000101, 0b101010101, 0b101101101]
const THROW_REACH := 2.7
const HALF := 0.084
const REST := 0.045 + HALF

var centre: Vector3
var dice: Array[Node3D] = []
var throws := 0
var _mat: Node3D
var _rng := RandomNumberGenerator.new()
var _wait := 1.1
var _elapsed := -1.0
var _thrower: Person
var _draw: Vector3
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []


func _init(s: Shapes, table: Node3D, top: float, size: Vector2, air: VoxelAmbience) -> void:
	centre = table.position
	_rng.seed = hash(centre)
	_mat = Node3D.new()
	_mat.position.y = top
	_mat.scale = Vector3.ONE * minf(size.x, size.y) / 2.0
	table.add_child(_mat)
	if s.merged.has(table):
		s.merge(_mat, s.merged[table])
	# Green felt with a fraying edge, counters of bamboo and copper.
	s.box(_mat, Vector3(0, 0.014, 0.12), Vector3(1.4, 0.028, 1.13), "56261c")
	s.box(_mat, Vector3(0, 0.036, 0.12), Vector3(1.32, 0.018, 1.05), "2b5143")
	for i: int in 10:
		s.box(_mat, Vector3(-0.57 + 0.125 * i, 0.033, 0.658), Vector3(0.06, 0.012, 0.025), "d6a665")
	for i: int in 6:
		var counter := Vector3(-0.81, 0.017 + 0.029 * (i % 3), 0.09 + floorf(i / 3.0) * 0.21)
		s.shard(_mat, counter, Vector3(0.17, 0.032, 0.17), "d7903b" if i % 2 else "8d5428", 0)
		s.tilted_box(_mat, Vector3(0.78 + i * 0.018, 0.014 + i * 0.019, 0.28),
			Vector3(0.065, 0.024, 0.5), "d3ab70" if i % 2 else "ab6c37", Vector3(0, 0.58 - i * 0.16, 0))
	# A lacquered shaker, then the same tea service used at the inn.
	for band: int in 5:
		var rim := band == 0 or band == 3
		var width := 0.29 if rim else 0.25
		s.shard(_mat, Vector3(0.792, 0.036 + band * 0.066, -0.23),
			Vector3(width, 0.077, width), "bf833b" if rim else "621917", 0)
	var tea := Tableware.new(s, _mat, air)
	tea.root.position.z = -0.704
	tea.setting(0.0, 1.12, 0.49, "tea_tray")
	for i: int in 3:
		var die := Node3D.new()
		_mat.add_child(die)
		dice.append(die)
		_carve(s, die)
		die.transform = _rest(i)


## Opposite faces sum to seven. Red ones and fours, even while tumbling.
func _carve(s: Shapes, die: Node3D) -> void:
	s.box(die, Vector3.ZERO, Vector3.ONE * 2.0 * HALF, "fff1cb")
	for side: int in 6:
		var normal: Vector3 = [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN][side]
		var across := Vector3.RIGHT if normal.x == 0 else Vector3.BACK
		var down := normal.cross(across)
		for dot: int in 9:
			if (PIPS[side] & (1 << dot)) == 0:
				continue
			var p := normal * HALF + (across * (dot % 3 - 1) + down * (floori(dot / 3.0) - 1)) * 0.046
			var width := 0.058 if side == 0 else 0.032
			s.box(die, p, Vector3.ONE * width - normal.abs() * (width - 0.009), "ca2d18" if side in [0, 3] else "2d1b1e")


func _rest(i: int) -> Transform3D:
	var point := Vector3((i - 1) * 0.356 + _rng.randf_range(-0.04, 0.04), REST, _rng.randf_range(-0.18, 0.41))
	var roll := _rng.randi_range(0, 5)
	var axis := Vector3.RIGHT if roll < 4 else Vector3.BACK
	var face := Basis(axis, (roll if roll < 4 else (1 if roll == 4 else -1)) * PI / 2.0)
	return Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.55, 0.55)) * face, point)


func advance(delta: float, actors: Dictionary[StringName, Node3D], player: StringName, active: bool) -> void:
	if _elapsed < 0.0:
		_wait -= delta
		if _wait <= 0.0 and active and _mat.is_visible_in_tree():
			_wait = 0.42
			_invite(actors, player)
		return
	_elapsed += delta
	# Interrupt the gesture when called away. After release the dice still
	# finish their roll, even if a fight starts or the thrower leaves.
	if is_instance_valid(_thrower) and _thrower.gesture == "count":
		var actor := _thrower.get_parent_node_3d()
		if _elapsed >= 0.88 or not active or actor == null or not actor.visible \
				or _thrower.walking or not _thrower.at_ease or not _thrower.working:
			_thrower.gesture = ""
			_thrower = null
		else:
			var toward := centre - actor.position
			_thrower.rotation.y = lerp_angle(_thrower.rotation.y, atan2(toward.x, toward.z), smoothstep(0.0, 0.2, _elapsed))
	if _elapsed < 0.29 and not is_instance_valid(_thrower):
		for i: int in dice.size():
			dice[i].transform = _from[i]
		_elapsed = -1.0
		return
	_roll()
	if _elapsed > 1.12:
		_wait = _rng.randf_range(2.5, 6.9)
		_elapsed = -1.0


func _invite(actors: Dictionary[StringName, Node3D], player: StringName) -> void:
	var guests: Array[Person] = []
	for id: StringName in actors:
		var actor := actors[id]
		if id == player or not actor.visible or actor.get_child_count() == 0 or actor.position.distance_squared_to(centre) > THROW_REACH * THROW_REACH:
			continue
		var person := actor.get_child(0) as Person
		if person != null and person.working and person.can_peek() and person.stone.is_empty():
			guests.append(person)
	if guests.is_empty():
		return
	_thrower = guests[_rng.randi_range(0, guests.size() - 1)]
	_thrower.gesture = "count"
	_draw = _mat.get_parent_node_3d().basis.inverse() * (_thrower.get_parent_node_3d().position - centre)
	_draw = Vector3(_draw.x, 0, _draw.z).normalized()
	_from.clear()
	_to.clear()
	for i: int in dice.size():
		_from.append(dice[i].transform)
		_to.append(_rest(i))
	throws += 1
	_elapsed = 0.0


func _roll() -> void:
	for i: int in dice.size():
		var t := clampf((_elapsed - 0.29 - i * 0.048) / 0.72, 0.0, 1.0)
		var cup := Vector3((i - 1) * 0.245, REST, 0.13) + _draw * 0.27
		if t <= 0.0:
			dice[i].position = _from[i].origin.lerp(cup, smoothstep(0.1, 0.29, _elapsed))
			continue
		# A high arc and one short rebound. Finish squarely on a face.
		var hop := t / 0.69 if t < 0.69 else (t - 0.69) / 0.31
		var lift := 4.0 * hop * (1.0 - hop) * ((0.45 + i * 0.09) if t < 0.69 else 0.116)
		var turn := _from[i].basis.slerp(_to[i].basis, t)
		var spin := turn.rotated(Vector3.RIGHT if i % 2 else Vector3.BACK, TAU * (t - 1.0))
		# Rebound off the lowest corner rather than sinking into the felt.
		var corner := HALF * (absf(spin.x.y) + absf(spin.y.y) + absf(spin.z.y) - 1.0)
		dice[i].transform = Transform3D(spin, cup.lerp(_to[i].origin, t) + Vector3.UP * (lift + corner))
