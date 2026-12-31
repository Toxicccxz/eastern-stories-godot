extends RefCounted

## One pavilion, several actions. Exercise the actual HUD, including the keys that would
## normally enter its menu, interact with the view or give a walking direction.
const Places := preload("res://tests/support/map_places.gd")
const ZONE := &"snow.sroad5"
var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var kind := InputDevices.shared().kind
	TestDay.use()
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("行客", CharacterState.GENDER_FEMALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	await _frames(tree, 4)
	var spot := ScenicSpot.at_zone(ZONE)
	var map := Places.enter(session, ZONE, spot.point)
	await _frames(tree, 8)
	_check(map != null and map.scenic_spot() == spot, "the pavilion can be approached")
	if map != null and map.scenic_spot() == spot:
		await _at_pavilion(tree, session.shared_ui(), map, spot)
	session.free()
	await tree.process_frame
	TestDay.restore()
	InputDevices.shared().set_kind(kind)
	return {"assertions": _count, "failures": _failures}


func _at_pavilion(tree: SceneTree, ui: SharedGameplayUI, map: WorldMapController, spot: ScenicSpot) -> void:
	ui.nearby.refresh()
	await _frames(tree, 9)
	_check(ui.nearby.find(spot.id) != null and ui.nearby.find(spot.point) != null, "the seat and original outlook coexist")
	_check(ui.focus_marker._cycle.is_visible_in_tree() and ui.focus_marker._cycle.text.contains("静坐"), "the prompt shows how to find a seat alongside 题字")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	_check(ui.nearby.target() != null and ui.nearby.target().id == &"snow.sroad5.ink", "the existing inscription keeps priority")
	_tap(tree, tab)
	_check(ui.nearby.target() != null and ui.nearby.target().id == &"snow.sroad5.landmark.pillars", "Tab still reaches 查看")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	_tap(tree, pad)
	_check(ui.nearby.target() != null and ui.nearby.target().id == spot.id, "Y reaches the seat")
	await _frames(tree, 9)
	_check(ui.focus_marker.prompt_text().contains("静坐") and ui.focus_marker.prompt_text().contains(spot.title), "the seat is offered by name: %s" % ui.focus_marker.prompt_text())
	_tap(tree, tab)
	_check(ui.nearby.target() != null and ui.nearby.target().id == spot.point, "the next Tab reaches 远望")
	var talk := InputEventKey.new()
	talk.keycode = KEY_E
	talk.physical_keycode = KEY_E
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	var direction := InputEventKey.new()
	direction.keycode = KEY_D
	direction.physical_keycode = KEY_D
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = tree.root.get_visible_rect().get_center()
	click.global_position = click.position
	var exits: Array[InputEvent] = [esc, back, talk, accept, direction, click]
	for i: int in exits.size():
		ui.nearby.refresh()
		ui.nearby.choose(spot.id)
		_tap(tree, talk if i % 2 == 0 else accept)
		await _frames(tree, 2)
		_check(map.scenic_rest == spot and ui.sitting_at_view(), "E or A sits with one press, case %d" % i)
		_check(not map.session.world_time_held() and not ui.interaction_open() and not ui.dialogue_box.is_open(), "a seat neither opens a page nor pauses time")
		_check(not ui._presentation_layout.bar.visible and not ui.speech_bubbles.visible and ui.scene_covered() and not ui.focus_marker.prompt_rect().has_area(), "a clear picture")
		if i == exits.size() - 1:
			map._advance_scenic_rest(GameContent.catalog().pacing().qinggong.sit_ms / 1000.0)
			_check(not ui.stamina_bar.visible, "no meter over the quiet view")
		_tap(tree, exits[i])
		await _frames(tree, 2)
		_check(map.scenic_rest == null and not ui.sitting_at_view() and ui._presentation_layout.bar.visible and ui.speech_bubbles.visible, "exit restores the HUD, case %d" % i)
		_check(not ui.menu.is_presented() and not ui.dialogue_box.is_open() and not ui.interaction_open(), "exit does not also activate another surface")
	_check(ui.stamina_bar.visible and ui.stamina_bar.size.x > WorldStaminaBar.WIDTH, "the golden extension shows on standing")
	await _frames(tree, 125)
	_check(not ui.stamina_bar.visible and map.player_body.stamina_reserve() > 0.0, "the hint fades without spending the reserve")
	ui.nearby.refresh()
	_check(ui.interact_with(spot.point) and ui.dialogue_box.is_open() and map.scenic_rest == null, "the old lookout still reads its page")
	ui.dialogue_box.close()


func _tap(tree: SceneTree, event: InputEvent) -> void:
	for down: bool in [true, false]:
		var edge := event.duplicate() as InputEvent
		edge.set(&"pressed", down)
		tree.root.push_input(edge, true)


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(ok: bool, note: String) -> void:
	_count += 1
	if not ok:
		_failures.append(note)
