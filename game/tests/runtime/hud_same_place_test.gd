extends RefCounted

## An action and a 查看 at one place (DECISIONS「同一处的动作和查看」; the owner, 2026-11-29:
## under 黄石隘口's 铁索 only 「E 查看」 showed, never 爬上去, and the player could not get
## back up): wherever the player stands by the chain and whichever way they face, E / A goes
## to 铁索 · 爬上去 and the interact key climbs; Tab steps to 查看, and once looked at (by
## Tab or a click) E goes back to the climb. Both ends of the chain. The pairs of a look-only
## landmark and an action at one place on every map are pinned by
## tools/tests/test_same_place_pairs.py.

const MapPlaces := preload("res://tests/support/map_places.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const FACINGS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]

var _count: int = 0
var _failures: Array[String] = []


func _check(value: bool, message: String) -> void:
	_count += 1
	if not value:
		_failures.append(message)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	await tree.process_frame
	session.set_process(false) # TEST-ONLY: nobody wanders while the player is placed
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY
	var hud: SharedGameplayUI = session.shared_ui()
	var pass_map: WorldMapController = MapPlaces.enter(session, &"canyon.canyon1", &"canyon.canyon1.chain_arrival")
	await tree.physics_frame
	await tree.physics_frame
	_check(pass_map != null and pass_map.map_id() == &"canyon.pass", "at the foot of the chain")
	if pass_map != null:
		await _end(tree, session, hud, pass_map, &"canyon.canyon1.chain", &"canyon.canyon1.landmark.chain", "铁索 · 爬上去", &"canyon.clifftop")
	var top: WorldMapController = session.active_map() as WorldMapController
	if top != null and top.map_id() == &"canyon.clifftop":
		await _end(tree, session, hud, top, &"canyon.road.chain", &"canyon.road.landmark.chain", "铁索 · 爬下去", &"canyon.pass")
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## One end of the chain: the prompt from every spot around it, Tab and a click to 查看 and
## back, then the interact key climbs to `to`.
func _end(tree: SceneTree, session: WorldSessionController, hud: SharedGameplayUI, map: WorldMapController,
		service_id: StringName, landmark_id: StringName, title: String, to: StringName) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.essence.current = player.state.essence.maximum # TEST-ONLY: the climb costs
	player.state.vitality.current = player.state.vitality.maximum
	player.state.spirit.current = player.state.spirit.maximum
	var service: WorldService = map.service(service_id)
	var area: Area2D = map.landmark_areas[landmark_id]
	var body: WorldCharacterBody2D = map.runtime_player_body()
	var zone: StringName = service.definition.zone_id
	# Spots in the service's reach all round the chain (under it, beside it, a step off),
	# each faced every way: the walk that once left 查看 on.
	var spots: Array[Vector2] = []
	for offset: Vector2 in [Vector2(0, 0), Vector2(0, 40), Vector2(0, 72), Vector2(-48, 24), Vector2(48, 24), Vector2(-64, 56), Vector2(64, 56), Vector2(0, -40)]:
		var at: Vector2 = MapPlaces.spot(map, zone, service.anchor() + offset, 24.0)
		if at.is_finite() and at.distance_to(service.anchor()) <= service.definition.reach - 4.0 and not spots.has(at):
			spots.append(at)
	_check(spots.size() >= 4, "%s: spots around the chain: %s" % [title, spots])
	var close_to_look: int = 0
	for at: Vector2 in spots:
		body.global_position = at
		await tree.physics_frame
		await tree.physics_frame
		if WorldMapSelection.distance_to_area(area, at) <= service.anchor().distance_to(at):
			close_to_look += 1
		for facing: Vector2 in FACINGS:
			body.facing = facing
			hud.refresh_exploration()
			hud.focus_marker._process(0.2)
			var thing: WorldNearbyThing = hud.nearby.target()
			_check(thing != null and thing.id == service_id and hud.focus_marker.prompt_text() == title,
				"%s at %s facing %s: E goes to the climb, not 查看: %s / %s" % [title, at, facing, null if thing == null else thing.id, hud.focus_marker.prompt_text()])
	# The look is nearer than the climb at those spots (the cause): the rule, not luck.
	_check(close_to_look > 0, "%s: the chain's area at least as near as its service at some spots" % title)
	body.global_position = spots[0]
	body.facing = Vector2.UP
	await tree.physics_frame
	await tree.physics_frame
	hud.refresh_exploration()
	# 查看 stays offered: Tab steps to it, E looks, and E goes back to the climb.
	_check(hud.nearby.cycle(1) and hud.nearby.target() != null and hud.nearby.target().id == landmark_id, "%s: Tab steps to 查看" % title)
	hud.focus_marker._process(0.2)
	_check(hud.focus_marker.prompt_text() == "查看", "%s: Tab's prompt is 查看: %s" % [title, hud.focus_marker.prompt_text()])
	_check(hud.interact() and hud.inspection_text.text.contains("铁索"), "%s: E looks at the chain: %s" % [title, hud.inspection_text.text.left(30)])
	hud.dismiss_current_panel()
	for facing: Vector2 in FACINGS:
		body.facing = facing
		hud.refresh_exploration()
		_check(hud.nearby.target() != null and hud.nearby.target().id == service_id, "%s: looked at, E goes back to the climb (facing %s)" % [title, facing])
	# A click on the chain looks at it too, and does not keep E on 查看.
	_check(hud.interact_with(landmark_id), "%s: a click on the chain" % title)
	hud.dismiss_current_panel()
	hud.refresh_exploration()
	_check(hud.nearby.target() != null and hud.nearby.target().id == service_id, "%s: after the click E goes to the climb" % title)
	# The interact key climbs.
	hud.focus_marker._process(0.2)
	_check(hud.focus_marker.prompt_text() == title, "%s: its prompt: %s" % [title, hud.focus_marker.prompt_text()])
	var key := InputEventAction.new()
	key.action = &"interact"
	key.pressed = true
	hud._unhandled_input(key)
	for _frame: int in 6:
		await tree.physics_frame
	_check(not hud.is_asking() and session.active_map_id() == to, "%s: the interact key climbs to %s: %s" % [title, to, session.active_map_id()])
