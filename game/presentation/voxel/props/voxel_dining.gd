extends RefCounted

## Table, stool and instrument keep their own footprints. A diner eats from
## the bowl in the left hand, independently of the nearby serving dishes.
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Tableware = preload("res://presentation/voxel/props/voxel_tableware.gd")


static func meal(s: Shapes, table: Node3D, air: VoxelAmbience, span: Vector2, look: Dictionary) -> void:
	var top := 0.965 if look.has("cloth") else 0.943
	var dish := String(look["meal"])
	if dish != "fish":
		Tableware.new(s, table, air).setting(top, span.x * 0.93, span.y * 0.9, dish)
		return
	fish(s, table, top)


## A whole steamed fish on a stepped celadon platter, with scored skin,
## a ginger garnish, and two small cups of yellow wine.
static func fish(s: Shapes, table: Node3D, top: float) -> void:
	var at := Vector3.UP * top
	for i: int in range(-3, 4):
		var row := at + Vector3(0, 0.04, i * 0.105)
		var width := 1.22 - 0.046 * i * i
		s.box(table, row, Vector3(width, 0.08, 0.105), "62918a")
		s.box(table, row + Vector3.UP * 0.077, Vector3(width - 0.05, 0.074, 0.105), "e6eed9")
		if absi(i) < 3:
			s.box(table, row + Vector3.UP * 0.118, Vector3(width - 0.15, 0.014, 0.104), "994221:gloss")
	for i: int in range(-3, 4):
		var back := at + Vector3(i * 0.104, 0.213, 0)
		var girth := 0.33 - 0.019 * i * i
		s.box(table, back, Vector3(0.104, 0.1, girth), "f6d695")
		s.box(table, back + Vector3.UP * 0.064, Vector3(0.087, 0.056, girth * 0.89), "925035" if i % 2 else "b56a37")
		if absi(i) < 3:
			s.tilted_box(table, back + Vector3.UP * 0.108, Vector3(0.042, 0.031, 0.235), "789933" if i % 2 else "f4c355", Vector3(0, 0.52, 0))
	s.box(table, at + Vector3(-0.305, 0.296, 0.022), Vector3(0.051, 0.023, 0.052), "322826")
	for side: int in [-1, 1]:
		s.tilted_box(table, at + Vector3(0.406, 0.202, side * 0.073), Vector3(0.155, 0.065, 0.109), "d7833b", Vector3(0, -side * 0.65, 0))
		var cup := at + Vector3(side * 0.34, 0.065, side * 0.539)
		s.box(table, cup, Vector3(0.156, 0.13, 0.156), "dee7ce")
		s.box(table, cup + Vector3.UP * 0.069, Vector3(0.127, 0.012, 0.127), "d88529:gloss")
	Tableware.steam(table, at + Vector3.UP * 0.31, 0.73, 0.99)


static func sit(stool: Node3D, air: VoxelAmbience, look: Dictionary, seat: Vector3 = Vector3.ZERO, course: String = "") -> void:
	var diner: Town.Bystander = WineGuest.new() if course == "red_wine" else Diner.new()
	diner.name = "WineGuest" if diner is WineGuest else "Diner"
	diner.configure(look)
	diner.air = air
	diner.position = seat
	diner.centre = stool.transform * seat + Vector3.UP
	diner.delay = Shapes.spot_rng(stool.position, 142).randf_range(0.0, 6.0)
	diner.stays_late = bool(look.get("late", false))
	diner.rotation.y = float(look.get("facing", 0)) * PI * 0.5 if seat.is_zero_approx() else atan2(-seat.x, -seat.z)
	stool.add_child(diner)


class WineGuest extends Town.Traveller:
	func _work() -> void:
		super._work()
		# A dining stool sits higher than the roadside bench.
		torso.position.y += 0.16


class Diner extends Town.Bystander:
	var bowl := Node3D.new()
	var sticks := Node3D.new()
	var bite := Node3D.new()

	func _prop() -> void:
		arms[1].add_child(bowl)
		bowl.position = Vector3(-0.043, -0.406, 0.033)
		_held(bowl, Vector3.UP * 0.046, Vector3(0.163, 0.092, 0.163), "60867e")
		_held(bowl, Vector3.UP * 0.112, Vector3(0.239, 0.068, 0.239), "e4e9d2")
		_held(bowl, Vector3.UP * 0.15, Vector3(0.196, 0.02, 0.196), "c67331")
		torso.add_child(sticks)
		for side: int in [-1, 1]:
			_held(sticks, Vector3(0, side * 0.028, -0.11), Vector3(0.024, 0.022, 0.51), "edbb6a")
		torso.add_child(bite)
		_held(bite, Vector3.ZERO, Vector3(0.085, 0.072, 0.073), "ffc875")

	func _work() -> void:
		var t := fposmod(clock + 0.44 * sin(clock * 1.1), 5.6)
		var lift := smoothstep(0.72, 1.76, t) - smoothstep(2.15, 3.24, t)
		var pick := smoothstep(0.24, 0.7, t) - smoothstep(0.72, 1.05, t)
		for leg: Node3D in legs:
			leg.rotation.x = -1.02
		torso.position.y = -0.057 + _breath()
		var glance := smoothstep(3.2, 4.5, t) - smoothstep(4.8, 5.6, t)
		torso.rotation = Vector3(0.092 - lift * 0.085, 0.27 * sin(t * 3.2) * glance, 0)
		arms[1].rotation = Vector3(-1.38 - lift * 0.17, -0.39, 0)
		bowl.basis = arms[1].basis.inverse()
		arms[0].rotation = Vector3(-1.83 - 0.42 * lift - 0.07 * pick, 0.53 - 0.23 * lift, 0)
		var grip := arms[0].transform * Vector3(0, -0.399, 0.02)
		var rice := arms[1].transform * bowl.position + Vector3.UP * (0.212 - 0.05 * pick)
		var target := rice.lerp(Vector3(0, 1.39, 0.315), lift)
		# Slide the grip on the stick, keeping the tip at the food.
		var direction := grip.direction_to(target)
		sticks.transform = Transform3D(Basis(Quaternion(Vector3.FORWARD, direction)), target - direction * 0.365)
		bite.position = target
		bite.visible = t > 0.65 and t < 1.78


## A narrow, low table leaves space for the musician along the back edge.
static func strings(s: Shapes, root: Node3D, air: VoxelAmbience, w: float, d: float, look: Dictionary) -> void:
	var y := float(look.get("height", 0.7))
	var z := d * 0.13
	s.box(root, Vector3(0, y, z), Vector3(w, 0.13, d * 0.64), "613025")
	for side: int in [-1, 1]:
		for edge: int in [-1, 1]:
			s.box(root, Vector3(side * w * 0.41, y * 0.5, z + edge * d * 0.23), Vector3(0.143, y, 0.14), "482318")
		s.box(root, Vector3(0, y, z + side * d * 0.32), Vector3(w, 0.027, 0.024), "dc9956")
	var wood := String(look.get("zither", "2b2527"))
	var deck := Vector3(0, y + 0.126, 0)
	s.box(root, deck, Vector3(w * 0.87, 0.122, 0.421), wood)
	s.box(root, deck + Vector3.UP * 0.079, Vector3(w * 0.86, 0.037, 0.375), "763c26")
	for edge: int in [-1, 1]:
		s.box(root, deck + Vector3(w * 0.385 * edge, 0.11, 0), Vector3(0.062, 0.054, 0.367), "b78c4f")
	for i: int in 7:
		s.box(root, deck + Vector3(0, 0.139, 0.044 * (i - 3)), Vector3(w * 0.8, 0.008, 0.012), "ead8a2")
	var musician := Musician.new()
	musician.name = "StringPlayer"
	musician.configure(look["player"])
	musician.air = air
	musician.centre = root.position + Vector3.UP
	musician.position.z = -d * 0.325
	musician.stays_late = true
	root.add_child(musician)


class Musician extends Town.Bystander:
	func _work() -> void:
		for leg: Node3D in legs:
			leg.rotation.x = -1.02
		var phrase := fposmod(clock * 1.56 + 0.18 * sin(clock * 2.71), 9.0)
		var playing := smoothstep(0.0, 0.4, phrase) - smoothstep(6.5, 7.1, phrase)
		var pluck := (1.0 - smoothstep(0.0, 0.34, fposmod(phrase, 1.0))) * playing
		var slide := sin(phrase * 1.55) * playing
		torso.position.y = -0.038 + _breath()
		torso.rotation = Vector3(0.066 + 0.049 * playing, 0.097 * slide, 0)
		arms[0].rotation = Vector3(-1.45 + 0.166 * pluck, -0.11 + 0.17 * slide, 0)
		arms[1].rotation = Vector3(-1.38 - 0.04 * slide, 0.67 * slide, 0)
