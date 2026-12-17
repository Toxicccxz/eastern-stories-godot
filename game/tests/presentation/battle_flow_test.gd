extends RefCounted

## The live panel drives a real encounter. Opening a log, changing the preferred
## tactics, and switching control modes must never themselves order an attack.
var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var turns: bool = BattlePace.manual_turns
	var pace: int = BattlePace.speed
	var opening: int = BattlePace.opening
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 23, "count": 5}],
		"allies": [{"family": "family.fonxan_north", "level": 22, "count": 2}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		await _exercise(tree, ui)
	await lab.close()
	_check(BattlePace.speed == pace, "the temporary speed ended with this fight")
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.speed = pace
	return {"assertions": _assertions, "failures": _failures}


func _exercise(tree: SceneTree, ui: BattlePresentationController) -> void:
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var panel: BattleActionPanel = ui.action_panel
	var bar: BattleFlowBar = ui.flow_bar
	_check(ui.awaits_move() and bar.visible and panel.flow_button.visible, "the opening waits for input")
	_check(bar._picks.size() == 8 and bar._ids[0] == ui.current_projection().player_id, "the real eight-fighter order, player first")
	var initial: StringName = ui.current_projection().focused_target_id
	for i: int in bar._picks.size():
		if not bar._picks[i].disabled and bar._ids[i] != initial:
			bar._picks[i].pressed.emit()
			break
	ui.refresh_projection()
	_check(ui.current_projection().focused_target_id != initial, "an enemy portrait changes the target")
	var stance: int = ui.current_projection().stance
	var left: int = ui.current_projection().player_beats.remaining
	bar._strategies[CombatStance.Value.EVADE].pressed.emit()
	ui._speed_button.pressed.emit()
	_check(ui._flow.strategy == CombatStance.Value.EVADE and ui.current_projection().stance == stance and ui.current_projection().player_beats.remaining == left, "tactics are free and independent of stance")
	panel.flow_button.pressed.emit()
	_check(ui._flow.running and BattlePace.manual_turns, "the scheduler still requires a legal player order")
	ui.log_button.pressed.emit()
	for frame: int in 6:
		await tree.process_frame
	_check(ui.log_panel.visible and ui.current_projection().waiting and ui.current_projection().player_beats.remaining == left, "the log holds play")
	ui.log_panel.close_log()
	if panel.exert_menu.is_visible_in_tree():
		var popup: PopupMenu = panel.exert_menu.get_popup()
		popup.popup()
		ui._follow_flow()
		_check(ui._flow.waiting and not ui.awaits_move(), "an open exertion menu holds an automatic order")
		popup.hide()
	for frame: int in 90:
		await tree.process_frame
		if not ui._flow.waiting:
			break
	_check(not ui._flow.waiting and ui._flow.running, "a normal order was accepted")
	panel.flow_button.pressed.emit()
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	_check(ui.awaits_move() and not ui._flow.running and not ui._flow.takeover, "takeover at the next legal beat")
	ui._mode_button.pressed.emit()
	_check(ui._flow.manual and not ui._flow.running, "manual mode remains stopped")
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	ui._unhandled_input(key)
	_check(not ui._flow.waiting and not ui._flow.running, "a numbered command orders exactly one move")
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move():
			break
	_check(ui.awaits_move() and not ui._flow.running and ui._flow.manual, "step mode asks again")


func _check(ok: bool, message: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(message)
