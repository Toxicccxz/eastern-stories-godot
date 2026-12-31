extends RefCounted

## DECISIONS「楼梯口先松键」 (全项目复查 2026-12): a staircase sets the player down facing the stairs
## back; the keys still held walked straight into them, and from there back again, twice a second
## (sixteen maps in eight seconds). Now the keys are let go first: held for eight seconds the map
## changes once; lifted and pressed again, the walk goes on and the way back is the player's own
## step. A door's way back lies behind them: nothing is held there.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## Each staircase whose two ends set the player down facing the other: one way and the way back.
const STAIRS: Array[Array] = [
	[&"city.inn.up", &"city.guestroom.down"], [&"city.jiulou.up", &"city.jiulou_2.down"],
	[&"choyin.hotel1.up", &"choyin.hotel2.down"], [&"choyin.hotel2.up", &"choyin.hotel3.down"],
	[&"cloud.duchang.up", &"cloud.duchang2.down"], [&"cloud.jiyuan.up", &"cloud.jiyuan2.down"], [&"cloud.tearoom.up", &"cloud.tearoom2.down"],
	[&"niling.alchemy.down", &"niling.corridor.up"],
	[&"waterfog.eaststair.up", &"waterfog.east_2f.down"], [&"waterfog.weststair.up", &"waterfog.west_2f.down"],
]
## Ways that set one down near the way back and half facing it (番坊's hut on the cliff, both ends; the
## 晚月庄's two ways upstairs): walking straight on misses it, one key of the diagonal walks into it. The
## keys are let go there too.
const HALF_FACING: Array[Array] = [
	[&"fanfang.cliff_path.up", &"fanfang.cliff_hut_room.down"], [&"fanfang.cliff_hut_room.down", &"fanfang.cliff_path.up"],
	[&"latemoon.room.lroad3.northup", &"latemoon.upstar.upstar1.northdown"], [&"latemoon.room.wroad2.southup", &"latemoon.upstar.upstar2.southdown"],
]
## Ordinary ways (a door, a town's gate, a road between regions): one way and the way back.
const DOORS: Array[Array] = [
	[&"choyin.hotel1.west", &"choyin.s_street2.east"], [&"choyin.e_gate.east", &"choyin.solidpath1.west"], [&"snow.eroad3.east", &"temple.sroad.west"],
]
const EIGHT_SECONDS: int = 480

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody wanders into the way
	await MapPlaces.until_built(tree, session)
	# TEST-ONLY: the 酒楼 lets up one who tipped its 店小二; the 逆灵宫's jailers are gone from under the
	# 丹房's stairs (they would fight whoever comes down).
	for mark: String in ["酒楼", "见过唤首", "余孽有了去处"]:
		session.player_runtime().state.marks[mark] = 1
	for pair: Array in STAIRS:
		await _stairs(tree, session, pair[0], pair[1])
		await _stairs(tree, session, pair[1], pair[0])
	for pair: Array in HALF_FACING:
		await _half_facing(tree, session, pair[0], pair[1])
	# One key of the two the view's diagonal takes: 45° off the stairs, sliding along the wall into them.
	await _one_key(tree, session, &"choyin.hotel1.up", &"choyin.hotel2.down")
	for pair: Array in DOORS:
		await _door(tree, session, pair[0], pair[1])
	# The feel as shipped: the view fades out and in round the change, the keys held all through.
	TestFeel.use_shipped()
	Input.action_press(&"run")
	await _stairs(tree, session, &"city.inn.up", &"city.guestroom.down")
	Input.action_release(&"run")
	await _stairs(tree, session, &"choyin.hotel2.down", &"choyin.hotel1.up")
	TestFeel.restore()
	_let_go()
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## Up (or down) `taken` with the keys held for eight seconds: one change of map, the keys held
## back; lifted, they are taken again, and pressed once more the way back is walked.
func _stairs(tree: SceneTree, session: WorldSessionController, taken: StringName, back: StringName) -> void:
	var portal: PortalDefinition = GameContent.catalog().portal(taken)
	var heading: Vector2 = await _before(tree, session, taken, back)
	if not _check(portal != null and heading != Vector2.ZERO, "%s: standing before it" % taken):
		return
	_press(session, heading)
	var changes: int = await _held(tree, session, EIGHT_SECONDS)
	var body: WorldCharacterBody2D = _body(session)
	_check(changes == 1 and session.active_map_id() == portal.destination_map_id, "%s: held for eight seconds, the map changes once: %d, on %s" % [taken, changes, session.active_map_id()])
	_check(body != null and body.movement_input_quarantined() and body.velocity == Vector2.ZERO, "%s: the keys are held back, the player stands" % taken)
	var map: WorldMapController = session.active_map() as WorldMapController
	_check(map.way_back_ahead(portal.source_map_id, heading, WorldResidentMapCoordinator.WAY_BACK_REACH_PX, WorldResidentMapCoordinator.WAY_BACK_COS), "%s: the way back lies ahead" % taken)
	_check(not map.way_back_ahead(portal.source_map_id, -heading, WorldResidentMapCoordinator.WAY_BACK_REACH_PX, WorldResidentMapCoordinator.WAY_BACK_COS) and not map.way_back_ahead(portal.source_map_id, heading.orthogonal(), WorldResidentMapCoordinator.WAY_BACK_REACH_PX, WorldResidentMapCoordinator.WAY_BACK_COS), "%s: not behind, not to the side" % taken)
	_check(not map.way_back_ahead(portal.source_map_id, heading, 16.0, WorldResidentMapCoordinator.WAY_BACK_COS) and not map.way_back_ahead(&"snow.outdoor", heading, WorldResidentMapCoordinator.WAY_BACK_REACH_PX, WorldResidentMapCoordinator.WAY_BACK_COS), "%s: not out of reach, and only the way back" % taken)
	_let_go()
	await _frames(tree, 4)
	_check(not body.movement_input_quarantined(), "%s: the keys lifted, they are taken again" % taken)
	_press(session, heading)
	changes = await _held(tree, session, 90)
	_check(changes == 1 and session.active_map_id() == portal.source_map_id, "%s: pressed again, the way back is walked: %d, on %s" % [taken, changes, session.active_map_id()])
	_let_go()
	await _frames(tree, 4)


## Through `taken` with the keys held: one change of map, the keys held back; lifted and pressed again,
## the walk goes on.
func _half_facing(tree: SceneTree, session: WorldSessionController, taken: StringName, back: StringName) -> void:
	var portal: PortalDefinition = GameContent.catalog().portal(taken)
	var heading: Vector2 = await _before(tree, session, taken, back)
	if not _check(portal != null and heading != Vector2.ZERO, "%s: standing before it" % taken):
		return
	_press(session, heading)
	var changes: int = await _held(tree, session, EIGHT_SECONDS)
	var body: WorldCharacterBody2D = _body(session)
	_check(changes == 1 and session.active_map_id() == portal.destination_map_id, "%s: held for eight seconds, the map changes once: %d, on %s" % [taken, changes, session.active_map_id()])
	_check(body != null and body.movement_input_quarantined() and body.velocity == Vector2.ZERO, "%s: the keys are held back, the player stands" % taken)
	var landed: Vector2 = body.global_position
	_let_go()
	await _frames(tree, 4)
	_press(session, heading)
	await _held(tree, session, 30)
	_check(not body.movement_input_quarantined() and (session.active_map_id() != portal.destination_map_id or body.global_position.distance_to(landed) > 20.0), "%s: lifted and pressed again, the walk goes on" % taken)
	_let_go()
	await _frames(tree, 4)


## One key of the diagonal: 45° off the stairs. Whichever side reaches them, the map changes once.
func _one_key(tree: SceneTree, session: WorldSessionController, taken: StringName, back: StringName) -> void:
	var portal: PortalDefinition = GameContent.catalog().portal(taken)
	var reached: int = 0
	for turn: float in [-PI / 4.0, PI / 4.0]:
		var heading: Vector2 = await _before(tree, session, taken, back)
		if not _check(heading != Vector2.ZERO, "%s: standing before it" % taken):
			return
		_press(session, heading.rotated(turn))
		var changes: int = await _held(tree, session, EIGHT_SECONDS)
		_let_go()
		await _frames(tree, 4)
		if changes == 0:
			continue
		reached += 1
		_check(changes == 1 and session.active_map_id() == portal.destination_map_id, "%s, 45° off: the map changes once: %d" % [taken, changes])
	_check(reached > 0, "%s: a walk 45° off reaches the stairs along the wall" % taken)


## Through an ordinary way with the keys held: its way back lies behind, the walk goes on.
func _door(tree: SceneTree, session: WorldSessionController, taken: StringName, back: StringName) -> void:
	var portal: PortalDefinition = GameContent.catalog().portal(taken)
	var heading: Vector2 = await _before(tree, session, taken, back)
	if not _check(portal != null and heading != Vector2.ZERO, "%s: standing before it" % taken):
		return
	_press(session, heading)
	var changed: bool = false
	for _frame: int in 240:
		await tree.physics_frame
		if session.active_map_id() == portal.destination_map_id:
			changed = true
			break
	_check(changed, "%s: walked through" % taken)
	var body: WorldCharacterBody2D = _body(session)
	var landed: Vector2 = body.global_position
	await MapPlaces.until_built(tree, session)
	for _frame: int in 12:
		await tree.physics_frame
	_check(not body.movement_input_quarantined() and (session.active_map_id() != portal.destination_map_id or body.global_position.distance_to(landed) > 20.0), "%s: the walk goes on, nothing held: %s px" % [taken, body.global_position.distance_to(landed)])
	_let_go()
	await _frames(tree, 4)


## The player stands where `back` sets one down (before `taken`): the way from there to `taken`.
func _before(tree: SceneTree, session: WorldSessionController, taken: StringName, back: StringName) -> Vector2:
	_let_go()
	var from: PortalDefinition = GameContent.catalog().portal(back)
	var map: WorldMapController = null if from == null else MapPlaces.enter(session, from.destination_zone_id, from.destination_spawn_point_id)
	if map == null:
		return Vector2.ZERO
	# Its world starts going up a frame later, and turns the keys (_press()) once it stands.
	await _frames(tree, 2)
	await MapPlaces.until_built(tree, session)
	await _frames(tree, 6)
	var passage: WorldPassageArea2D = MapPlaces.passage(map, taken)
	var body: WorldCharacterBody2D = _body(session)
	if passage == null or body == null or body.movement_input_quarantined():
		return Vector2.ZERO
	# Its middle: the 水烟阁's landings stand level with the stairs' edge, where a walk straight along it
	# only brushes them.
	return (passage.global_rect().get_center() - body.global_position).normalized()


## The move actions that walk by `heading` on the map, through the view's turn of them.
func _press(session: WorldSessionController, heading: Vector2) -> void:
	var keys: Vector2 = _body(session).movement_basis.affine_inverse().basis_xform(heading)
	var most: float = maxf(absf(keys.x), absf(keys.y))
	# As a stick is pushed: each action as strong as its share, so the walk goes exactly by `heading`.
	if absf(keys.x) > most * 0.05:
		Input.action_press(&"move_right" if keys.x > 0.0 else &"move_left", absf(keys.x) / most)
	if absf(keys.y) > most * 0.05:
		Input.action_press(&"move_down" if keys.y > 0.0 else &"move_up", absf(keys.y) / most)


func _let_go() -> void:
	for key: StringName in KEYS:
		Input.action_release(key)


## Physics frames with the keys as they are: how often the player's map changed. Those a new map's
## world takes to go up do not count: nobody walks then, and the loading screen stays by the clock
## (map_loading_min_ms), which is hundreds of a suite's frames on a machine slow enough to show it.
func _held(tree: SceneTree, session: WorldSessionController, frames: int) -> int:
	var last: StringName = session.active_map_id()
	var changes: int = 0
	for _frame: int in frames:
		await tree.physics_frame
		if session.active_map_id() != last:
			last = session.active_map_id()
			changes += 1
		await MapPlaces.until_built(tree, session)
	return changes


func _body(session: WorldSessionController) -> WorldCharacterBody2D:
	var map: WorldMapController = session.active_map() as WorldMapController
	return null if map == null else map.runtime_player_body()


func _frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.physics_frame


func _check(condition: bool, label: String) -> bool:
	_count += 1
	if not condition:
		_failures.append(label)
	return condition
