extends RefCounted

## 青石官道: the grain cart and the tea seller as built by the real map.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Flock := preload("res://presentation/voxel/props/voxel_grain_sparrows.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Tea := preload("res://presentation/voxel/actors/voxel_tea_service.gd")
const ROAD := &"snow.sroad3"
var assertions := 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var session := Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	var map := MapPlaces.enter(session, ROAD, &"snow.sroad3.town_entry")
	_check(map != null, "onto the 青石官道 from 雪亭镇")
	if map != null:
		# The view adds only one actor each frame.
		await _frames(tree, map.npc_runtimes().size() + 4)
		var view := map.get_node("MapView") as WorldVoxelView
		var points := view.glints.points
		for id: StringName in [&"snow.sroad5.ink", &"snow.sroad5.landmark.pillars"]:
			_check(points.has(id) and points[id].position.y > 2.7, "the pavilion glint clears the walker: %s" % id)
		var saved := GameSaveJsonCodec.encode(Work.capture(session)).text
		_check_cart(map, view)
		_check_cart_dust(map, view)
		var seller := MapPlaces.npc_at(session, &"snow.sroad3.tea_seller.1")
		_check(seller != null and view.actors.has(seller.character_id), "the tea seller is on the road")
		if seller != null and view.actors.has(seller.character_id):
			_check_tea(view.actors[seller.character_id].get_child(0) as Person)
		_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "the birds and the offer leave the save and RNG untouched")
	session.free()
	await _frames(tree, 2)
	return {"assertions": assertions, "failures": failures}


func _check_cart_dust(map: WorldMapController, view: WorldVoxelView) -> void:
	var material := view.geometry.wet.material
	var area: Vector4 = material.get_shader_parameter("finish_contact_rect")
	var field := (material.get_shader_parameter("finish_contact_map") as Texture2D).get_image()
	var carts := 0
	for piece: Node2D in map.get_node("Furnishings").get_children():
		var look: Dictionary = piece.get_meta("look", {})
		if look.get("kind", "") != "cart":
			continue
		carts += 1
		var uv := (piece.global_position / VoxelMapGeometry.UNIT - Vector2(area.x, area.y)) * Vector2(area.z, area.w)
		var sample := field.get_pixelv(Vector2i(uv * Vector2(field.get_size())))
		if look.has("present"):
			_check(sample.b < 0.01 and sample.r < 0.01, "a visiting cart leaves no permanent shadow or dust")
		else:
			_check(sample.b > 0.9 and sample.r > 0.9, "dust stays by the parked cart")
	_check(carts == 2, "checked the parked and visiting carts")


func _check_cart(map: WorldMapController, view: WorldVoxelView) -> void:
	var flock := view.geometry.find_child("GrainSparrows", true, false) as Flock
	_check(flock != null and flock.birds.size() == 3, "three sparrows at the parked cart")
	if flock == null or flock.birds.size() != 3:
		return
	var air := flock.air
	# Follow the cart's rotation and find a place a walker can actually stand.
	var spill := air.to_local(flock.to_global(flock.birds[0].spot))
	var beside := MapPlaces.spot(map, ROAD, Vector2(spill.x, spill.z) * VoxelMapGeometry.UNIT, 64.0)
	_check(beside.is_finite() and not MapRoute.path(map, map.player_body.global_position, beside).is_empty(), "a clear route to the spilled grain")
	var camera := air.camera
	var night := air.night
	var observer := air.observer
	var clock := air.clock
	air.camera = null
	air.night = 0.0
	air.observer = Vector2.INF
	_advance(flock, 0.0)
	_advance(flock, 12.0)
	_check(_settled(flock, false) == 3, "feeding in daylight")
	air.observer = beside
	_advance(flock, 0.0)
	_advance(flock, 0.21)
	_check(_settled(flock, false) == 2 and flock.birds[0].flying, "the closest bird takes off first")
	_advance(flock, 2.0)
	_check(_settled(flock, true) == 3, "all three land on their sacks")
	_advance(flock, 12.0)
	_check(_settled(flock, true) == 3, "a stationary walker does not flush them again")
	air.observer = Vector2.INF
	_advance(flock, 0.0)
	_advance(flock, 4.85)
	_check(_settled(flock, false) >= 1 and _settled(flock, true) >= 1, "they return one by one")
	_advance(flock, 5.0)
	_check(_settled(flock, false) == 3, "back at the grain")
	air.night = 1.0
	_advance(flock, 0.0)
	_advance(flock, 12.0)
	_check(_settled(flock, true) == 3, "roosting above the road at night")
	air.camera = camera
	air.night = night
	air.observer = observer
	air.clock = clock


func _advance(flock: Flock, seconds: float) -> void:
	flock.air.clock += seconds
	flock._process(0.0)


func _settled(flock: Flock, perched: bool) -> int:
	var count := 0
	for bird: Flock.Sparrow in flock.birds:
		if not bird.flying and bird.position.is_equal_approx(bird.sack if perched else bird.spot):
			count += 1
	return count


func _check_tea(person: Person) -> void:
	_check(person != null and person._tea != null and person._towel != null, "the keeper has a kettle and a wiping hand")
	if person == null or person._tea == null or person._towel == null:
		return
	var tea := person._tea
	person.set_detail(true)
	person.walking = false
	person.working = true
	person._process(0.5)
	_check(person._towel.visible and not tea.bowl.visible, "wiping between visitors")
	person.working = false
	person._process(1.1)
	_check(tea.bowl.visible and tea.stream.visible and not person._towel.visible, "the wiping hand takes a bowl for the pour")
	var spout := tea.kettle.to_global(Tea.SPOUT)
	var surface := tea._tea.global_position
	_check(spout.y > surface.y and tea.stream.to_global(Vector3.BACK * 0.5).distance_to(spout) < 0.001
		and tea.stream.to_global(Vector3.FORWARD * 0.5).distance_to(surface) < 0.001, "tea falls from the spout into the bowl")
	var held := person.arms[1].rotation.x
	person._process(1.3)
	_check(not tea.stream.visible and tea._tea.visible and person.arms[1].rotation.x < held, "the keeper reaches out with the full bowl")
	var offered := person.arms[1].transform
	person._process(1.2)
	person._process(1.1)
	_check(not tea.stream.visible and tea.bowl.visible and person.arms[1].transform.is_equal_approx(offered), "no second pour while a visitor stays")
	person.working = true
	person._process(0.5)
	_check(person._towel.visible and not tea.bowl.visible, "the keeper goes back to work")
	person.working = false
	person._process(1.1)
	_check(tea.stream.visible, "another visitor gets a fresh pour")


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
