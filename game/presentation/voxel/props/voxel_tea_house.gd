extends RefCounted

## Table settings and tea grading use the space of the original stools and
## baskets. These people do not take a place in the game's NPC roster.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const Ware = preload("res://presentation/voxel/props/voxel_tableware.gd")

var s: Shapes
var root: Node3D
var air: VoxelAmbience

func _init(shapes: Shapes, table: Node3D, ambience: VoxelAmbience) -> void:
	s = shapes
	root = table
	air = ambience


func serve(look: Dictionary, span: Vector2) -> void:
	var props: Dictionary = look["tea_service"]
	var seats: Array = props.get("seats", [])
	var spots: Array = look.get("stools", [])
	var first: Guest
	var rng := Shapes.spot_rng(root.position, 56)
	for i: int in mini(seats.size(), spots.size()):
		var guest := Guest.new()
		guest.name = "TeaGuest%d" % i
		guest.configure(seats[i])
		guest.air = air
		guest.stays_late = bool(props.get("late", false))
		guest.centre = root.position + Vector3.UP
		guest.delay = rng.randf_range(0.1, 4.8)
		guest.position = Vector3(spots[i][0] * span.x, 0, spots[i][1] * span.y)
		guest.rotation.y = atan2(-guest.position.x, -guest.position.z)
		if i == 0:
			first = guest
		else:
			guest.companion = first
		root.add_child(guest)
	var tray := Vector3(0, 0.97, -0.276)
	s.box(root, tray, Vector3(1.06, 0.046, 0.47), "46211d")
	for side: int in [-1, 1]:
		s.box(root, tray + Vector3(0, 0.027, side * 0.226), Vector3(1.1, 0.048, 0.04), "bb8141")
	for j: int in 2:
		var p := tray + Vector3(0.215 + 0.18 * j, 0.024, j * 0.088 - 0.045)
		s.box(root, p + Vector3.UP * 0.043, Vector3(0.125, 0.086, 0.125), "a4c3ae:gloss")
		s.box(root, p + Vector3.UP * 0.093, Vector3(0.152, 0.038, 0.152), "f0dfbd")
		s.box(root, p + Vector3.UP * 0.114, Vector3(0.118, 0.01, 0.118), "b86517:gloss")
	if not seats.is_empty():
		Ware.steam(root, tray + Vector3(-0.17, 0.38, 0), 0.25, 0.54)
	var at := Vector3(0.042, 0.96, 0.29)
	match String(props.get("setting", "cakes")):
		"verse":
			s.box(root, at, Vector3(0.81, 0.024, 0.44), "e6d4a3")
			for side: int in [-1, 1]:
				s.box(root, at + Vector3(0.4 * side, 0.03, 0), Vector3(0.063, 0.069, 0.52), "cca56e")
			for i: int in 7:
				var z := rng.randf_range(0.11, 0.31)
				s.box(root, at + Vector3(0.31 - i * 0.076, 0.015, z * 0.5 - 0.16), Vector3(0.02, 0.007, z), "483530")
			s.box(root, at + Vector3(-0.25, 0.017, 0.102), Vector3(0.064, 0.009, 0.073), "ac2b21")
			s.tilted_box(root, at + Vector3(-0.24, 0.047, -0.045), Vector3(0.027, 0.03, 0.59), "6d3b1e", Vector3(0, 0.15, 0))
		"peel":
			for i: int in 3:
				var fruit := at + Vector3(0.27 * (i - 1), 0.08, 0.086 * (i % 2))
				s.box(root, fruit, Vector3(0.185, 0.16, 0.19), "ec9835")
				s.tilted_box(root, fruit + Vector3(0.028, 0.078, 0), Vector3(0.132, 0.032, 0.05), "698138", Vector3(0, i * 1.87, 0.31))
		_:
			s.box(root, at, Vector3(0.64, 0.04, 0.43), "708273")
			s.box(root, at + Vector3.UP * 0.026, Vector3(0.58, 0.022, 0.39), "eae0b9")
			for i: int in 5:
				var cake := at + Vector3(0.17 * (i % 3 - 1), 0.089, 0.09 if i > 2 else -0.09)
				s.box(root, cake, Vector3(0.145, 0.1, 0.145), "eaa553" if i % 2 else "eace78")
				s.box(root, cake + Vector3.UP * 0.053, Vector3(0.062, 0.012, 0.062), "bb5834")


## A nearby sip prompts the other customer to look up from the table. The
## second cup rests on the table side of the sleeve during the reply.
class Guest extends Town.Traveller:
	var companion: Guest
	var listening := 0.0

	func _work() -> void:
		super._work()
		if companion != null:
			var cue := companion.visible and companion.arms[0].rotation.x < -1.8
			listening = move_toward(listening, 1.0 if cue else 0.0, 0.083)
			arms[0].rotation.x = lerpf(arms[0].rotation.x, -1.16, listening)
			arms[1].rotation.x -= listening * (0.69 + 0.22 * sin(clock * 6.7))
			torso.rotation.y *= 1.0 - listening
			torso.rotation.x += listening * (0.09 + 0.04 * sin(clock * 5.1))
			if listening > 0.0:
				bowl.basis = arms[0].basis.inverse()
		torso.position.y += 0.14


## A board with a half-finished game. Grid lines cross at different heights
## and every stone rests on an intersection.
func board(width: float, depth: float, level: float) -> void:
	var centre := Vector3(0, level + 0.038, -depth * 0.15)
	var span := minf(width * 0.68, depth * 0.63)
	var step := span / 14.0
	s.box(root, centre, Vector3(span, 0.085, span), "ce914d")
	s.box(root, centre + Vector3.UP * 0.045, Vector3(span - 0.032, 0.018, span - 0.032), "edc477")
	for i: int in range(-6, 7):
		s.box(root, centre + Vector3(step * i, 0.056, 0), Vector3(0.011, 0.005, step * 12), "674126")
		s.box(root, centre + Vector3(0, 0.057, step * i), Vector3(step * 12, 0.005, 0.011), "674126")
	for side: int in [-1, 1]:
		var tone := "222531:gloss" if side < 0 else "f0e8cc:gloss"
		var cup := centre + Vector3(span * 0.605 * side, 0.028, -0.32 * side)
		s.box(root, cup, Vector3(0.238, 0.142, 0.241), "672a1a")
		s.box(root, cup + Vector3.UP * 0.073, Vector3(0.196, 0.015, 0.202), tone)
		var stones := [26, 28, 42, 54, 57, 67, 68, 84, 90, 101, 113, 123, 133, 136, 137] if side < 0 else [27, 39, 43, 51, 55, 56, 71, 81, 87, 100, 110, 111, 120, 135, 149]
		for k: int in stones:
			var p := centre + Vector3((k % 13 - 6) * step, 0.079, (floori(k / 13.0) - 6) * step)
			s.box(root, p, Vector3(step * 0.79, 0.041, step * 0.79), tone)


func leaf_baskets(w: float, d: float, look: Dictionary) -> void:
	var count := maxi(1, int(look.get("count", 1)))
	var leaves: Array = look.get("leaves", ["48643b", "638346", "8eab52"])
	var busy := look.has("sorting")
	var radius := minf(w / count, d) * (0.37 if busy else 0.45)
	for i: int in count:
		var basket := Vector3((i + 0.5) * w / count - w * 0.5, 0, 0.28 if busy else 0.0)
		_hamper(basket, radius, leaves, i)
	if busy:
		var grader := Grader.new()
		grader.name = "LeafSorter"
		grader.configure(look["sorting"])
		grader.air = air
		grader.centre = root.position + Vector3.UP
		grader.position = Vector3(0, 0, -d * 0.285)
		root.add_child(grader)


func _hamper(p: Vector3, radius: float, leaves: Array, order: int) -> void:
	var rng := Shapes.spot_rng(root.position + p, 258)
	var high := radius * 1.21
	var rush := ["b57e3e", "ca924a", "95612f", "d6a353"]
	for tier: int in 7:
		var extent := radius * (0.86 + 0.02 * tier)
		for side: int in 8:
			var a := side * TAU / 8
			var c := p + Vector3(sin(a) * extent, (tier + 0.5) * high / 7, cos(a) * extent)
			s.tilted_box(root, c, Vector3(extent * 0.836, high / 7, 0.04), rush[(side + tier + order) % 4], Vector3(0, a, 0))
	for i: int in 15:
		var a := rng.randf_range(0, TAU)
		var v := Vector3(sin(a), 0, cos(a))
		var offset := v * rng.randf_range(0.0, radius * 0.88)
		var tip := p + offset + Vector3.UP * (high + 0.13 - offset.length() * 0.14)
		s.tilted_box(root, tip, Vector3(0.09, 0.095, 0.22), leaves[i % leaves.size()], Vector3(0.31, a, 0))
	for i: int in range(-4, 5):
		var row := p + Vector3(0, high - 0.028, i * radius * 0.2)
		var width: float = 2 * radius * sqrt(0.91 - pow(i * 0.2, 2))
		s.box(root, row, Vector3(width, 0.118, 0.205 * radius), leaves[rng.randi_range(0, leaves.size() - 1)])


class Grader extends Town.Bystander:
	var tray := Node3D.new()
	var flakes: Array[Node3D] = []

	func _prop() -> void:
		add_child(tray)
		_held(tray, Vector3.ZERO, Vector3(0.86, 0.036, 0.54), "a36931")
		for side: int in [-1, 1]:
			_held(tray, Vector3(side * 0.43, 0.047, 0), Vector3(0.041, 0.103, 0.62), "d49546")
			_held(tray, Vector3(0, 0.047, side * 0.286), Vector3(0.86, 0.103, 0.04), "d3a359")
		_held(tray, Vector3.UP * 0.035, Vector3(0.72, 0.044, 0.43), "556725")
		for i: int in 16:
			var sprig := Node3D.new()
			tray.add_child(sprig)
			_held(sprig, Vector3.ZERO, Vector3(0.07, 0.051, 0.121), ["98b446", "688738", "bfbe56"][i % 3])
			flakes.append(sprig)

	func _work() -> void:
		var speed := clock * 2.15 + 0.53 * sin(clock * 1.64)
		var pulse := fposmod(speed, 8.0)
		var shaking := pulse < 3.0
		var t := fposmod(pulse, 1.0) if shaking else 0.0
		var roll := sin(t * TAU)
		var sweep := sin(clock * 1.39)
		torso.rotation.y = sweep * 0.22
		torso.rotation.x = 0.13 - 0.094 * roll
		torso.position = Vector3.UP * (0.08 + _breath())
		for i: int in 2:
			arms[i].rotation.x = -1.27 - 0.39 * roll
		tray.position = to_local(hand(0).lerp(hand(1), 0.5)) + Vector3(0, 0, 0.16)
		tray.rotation = Vector3(0.15 * roll, torso.rotation.y, -0.08 * sweep)
		for i: int in flakes.size():
			var fly := clampf((t - 0.18 - i % 3 * 0.05) / 0.68, 0, 1)
			var rise := fly * (1.0 - fly) * (0.38 + i % 5 * 0.15)
			var sprig := flakes[i]
			sprig.position = Vector3((i % 4 - 1.5) * 0.175 + roll * 0.08, 0.082 + rise, (floorf(i / 4.0) - 1.5) * 0.104)
			sprig.rotation.y = i * 2.29 + rise * 6
