extends RefCounted

## 云梦大泽: follow both of the waders the map actually placed on the shallows.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Egret := preload("res://presentation/voxel/props/voxel_egret.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Snake := preload("res://presentation/voxel/actors/voxel_snake.gd")
var assertions := 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var session := Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	var map := MapPlaces.enter(session, &"choyin.solidpath1", &"choyin.solidpath1.gate_arrival")
	_check(map != null and map.map_id() == &"choyin.east", "out through the east gate")
	if map != null:
		await _frames(tree, 5)
		var view := map.get_node("MapView") as WorldVoxelView
		var birds := view.geometry.find_children("Egret", "Node3D", true, false)
		_check(birds.size() == 2, "two egrets, each with a fishing spot and a refuge on the water")
		_check_figures(view)
		var saved := GameSaveJsonCodec.encode(Work.capture(session)).text
		for bird: Egret in birds:
			_check_wader(map, bird)
		_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "wading and flight leave the save and RNG untouched")
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


func _check_figures(view: WorldVoxelView) -> void:
	var phases: Dictionary = {}
	var herbalist: Person
	for actor: Node3D in view.actors.values():
		var figure := actor.get_child(0)
		if figure is Snake and figure.rear and not figure.scutes.is_empty():
			phases[figure.clock] = true
		if figure is Person and figure._cutting != null:
			herbalist = figure
	_check(phases.size() > 1, "the crested serpents watch at different phases")
	_check(herbalist != null, "the old man carries a sprig")
	if herbalist == null:
		return
	herbalist._process(0.0)
	_check(herbalist._cutting.visible, "the cutting is in hand while gathering")
	herbalist.fighting = true
	herbalist._process(0.0)
	_check(not herbalist._cutting.visible, "the cutting clears the guard")
	herbalist.fighting = false
	herbalist.limp = 1.0
	herbalist._process(0.0)
	_check(not herbalist._cutting.visible, "the cutting clears the fallen pose")
	herbalist.limp = 0.0


func _check_wader(map: WorldMapController, bird: Egret) -> void:
	var home := bird.first
	var refuge := bird.last
	var at := Vector2(home.x, home.z) * VoxelMapGeometry.UNIT
	var beside := MapPlaces.spot(map, &"choyin.cloudpool", at, 48.0)
	var jointed := bird._stride > 0.0 and bird._feet.size() == 2 and bird._wrists.size() == 2
	_check(jointed, "articulated wader at %s" % at)
	_check(beside.is_finite(), "a walker can approach the shallows at %s" % at)
	if not jointed or not beside.is_finite():
		return
	var air := bird.air
	var camera := air.camera
	var night := air.night
	var observer := air.observer
	var clock := air.clock
	air.camera = null
	air.observer = Vector2.INF
	air.night = 0.0
	# Sample relative to the bird's own strike. One foot stays planted
	# as the other lifts, even though the whole body advances.
	_at(bird, bird._cast - 2.2)
	var planted := bird._feet[1].global_position
	_at(bird, bird._cast - 1.86)
	_check(bird._feet[0].position.y > bird._feet[1].position.y + 0.05, "left step before fishing")
	_check(planted.distance_to(bird._feet[1].global_position) < 0.001, "the supporting foot stays still")
	_at(bird, bird._cast - 1.1)
	_check(bird._feet[1].position.y > bird._feet[0].position.y + 0.05, "right step follows")
	_at(bird, bird._cast)
	_check(bird._spray.visible and bird._ring.visible, "the bill breaks the water")
	air.observer = beside
	air.night = 1.0
	_at(bird, air.clock + 6.0)
	_check(not bird.flying and not bird._fish.visible and not bird._spray.visible, "roosts through a night approach")
	air.night = 0.0
	_at(bird, air.clock)
	_check(bird.flying, "daylight approach flushes the wader")
	_at(bird, bird.takeoff + bird.duration * 0.4)
	_check(bird._bird.position.y > home.y + 1.0 and not bird._wrists[0].rotation.is_zero_approx(), "primary feathers open in flight")
	_at(bird, bird.takeoff + bird.duration + 0.1)
	_check(not bird.flying and bird.first == refuge and bird._spray.visible, "lands with a splash at the refuge")
	_at(bird, air.clock + 20.0)
	_check(not bird.flying and bird.first == refuge, "a lingering walker keeps it on the far side")
	air.observer = Vector2.INF
	_at(bird, air.clock)
	_check(bird.flying, "returns when the bank is clear")
	_at(bird, bird.takeoff + bird.duration + 0.1)
	_check(not bird.flying and bird.first == home, "back on the original fishing ground")
	air.camera = camera
	air.night = night
	air.observer = observer
	air.clock = clock


func _at(bird: Egret, time: float) -> void:
	bird.air.clock = time
	bird._process(0.0)


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
