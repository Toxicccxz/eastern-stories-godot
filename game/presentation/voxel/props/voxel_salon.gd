extends Node3D

## A pair of onlookers and the inn's dice, all inside the table's blocked box.
## The figures belong to the furnishing. They neither join the NPC roster nor
## take part in the player's bets.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Dice = preload("res://presentation/voxel/props/voxel_dice.gd")

var game: Dice
var _guests: Dictionary[StringName, Node3D] = {}
var _air: VoxelAmbience
var _delay: float
var _since := 3.0


func build(s: Shapes, table: Node3D, w: float, d: float, air: VoxelAmbience, look: Dictionary) -> void:
	name = "DiceParty"
	_air = air
	var rng := Shapes.spot_rng(table.position, 274)
	_delay = rng.randf_range(0.0, 3.4)
	var length := w * 0.83
	var depth := d * 0.55
	# Pull in the playing surface to leave elbow room on both long sides.
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var foot := Vector3(side * (length * 0.5 - 0.21), 0.4, end * (depth * 0.5 - 0.2))
			s.box(table, foot, Vector3(0.17, 0.8, 0.17), "481f1a")
			s.box(table, foot - Vector3.UP * 0.31, Vector3(0.19, 0.08, 0.19), "a96931")
		s.box(table, Vector3(0, 0.67, side * (depth * 0.5 - 0.14)), Vector3(length - 0.27, 0.22, 0.12), "702b1a")
	s.box(table, Vector3.UP * 0.836, Vector3(length, 0.136, depth), "64371e")
	s.box(table, Vector3.UP * 0.914, Vector3(length - 0.09, 0.02, depth - 0.08), String(look.get("felt", "25423e")))
	for side: float in [-1.0, 1.0]:
		s.box(table, Vector3(side * length * 0.36, 0.93, 0), Vector3(length * 0.169, 0.012, depth * 0.67), String(look.get("marks", "853929")))
		var label := Label3D.new()
		label.text = tr("大" if side < 0.0 else "小")
		label.position = Vector3(side * length * 0.36, 0.944, 0)
		label.rotation.x = -PI / 2.0
		label.pixel_size = 0.006
		label.font_size = 48
		label.outline_size = 0
		label.modulate = Color("f8ce81")
		VoxelLettering.lay(label, Vector2(length * 0.16, depth * 0.62))
		table.add_child(label)
	for i: int in int(look.get("stools", 3)):
		var seat := Vector3((1.0 if i % 2 else -1.0) * (w * 0.5 - 0.49), 0, (-1.0 if i < 2 else 1.0) * (d * 0.5 - 0.44))
		s.box(table, seat + Vector3.UP * 0.44, Vector3(0.48, 0.092, 0.44), "935632")
		s.box(table, seat + Vector3.UP * 0.2, Vector3(0.31, 0.4, 0.29), "522918")
	game = Dice.new(s, table, 0.925, Vector2(length, depth), air)
	# Dice.advance expects people in the same coordinates as the table.
	table.add_child(self)
	transform = table.transform.affine_inverse()
	var looks: Array = look["guests"]
	for i: int in mini(looks.size(), 2):
		var body := Node3D.new()
		add_child(body)
		body.position = table.transform * Vector3(rng.randf_range(-0.22, 0.22), 0, (2 * i - 1) * d * 0.36)
		var guest := Guest.new()
		guest.configure(looks[i])
		guest.rotation.y = atan2(table.position.x - body.position.x, table.position.z - body.position.z)
		guest.phase = rng.randf_range(0.0, 5.0)
		body.add_child(guest)
		_guests[StringName(str(i))] = body


func _process(delta: float) -> void:
	if _air == null or not is_visible_in_tree() or (_air.camera != null and not _air._seen(game.centre, 2.4)):
		return
	var before := game.throws
	if _delay > 0.0:
		_delay -= delta
	else:
		game.advance(delta, _guests, &"", true)
	_since = 0.0 if before != game.throws else _since + delta
	for body: Node3D in _guests.values():
		(body.get_child(0) as Guest).watch(_air.clock, _since)


## The thrower's hand follows the actual release. The other guest leans
## forward as the dice bounce, then raises an arm when they settle.
class Guest extends "res://presentation/voxel/actors/voxel_person.gd":
	var phase: float
	var throwing := false

	func _ready() -> void:
		super._ready()
		set_detail(true)
		set_process(false)
		watch(0.0, 3.0)

	func watch(now: float, since: float) -> void:
		clock = now + phase
		_blink()
		if since == 0.0:
			throwing = gesture == "count"
		var reach := smoothstep(0.0, 0.25, since) - smoothstep(0.32, 0.75, since)
		var lean := smoothstep(0.28, 0.77, since) - smoothstep(1.05, 1.36, since)
		var cheer := smoothstep(1.02, 1.29, since) - smoothstep(1.5, 2.12, since)
		var bend := 0.1 + (0.29 * reach if throwing else 0.25 * lean - 0.22 * cheer)
		# Match the stepped breath of a standing actor so idle patrons leave shadows cached.
		_turn(torso, Vector3(bend, snappedf(0.12 * sin(clock * 1.56), 0.035), 0.0))
		var hip := Vector3.UP * 0.59
		var pose_offset := hip - torso.basis * hip + Vector3.UP * _breath()
		if not torso.position.is_equal_approx(pose_offset):
			torso.position = pose_offset
		_turn(arms[0], Vector3(-1.39 - bend - (0.36 * reach if throwing else 0.0), 0.12, 0.08))
		_turn(arms[1], Vector3(-1.31 - bend - (0.0 if throwing else 1.28 * cheer), -0.13, -0.15))
