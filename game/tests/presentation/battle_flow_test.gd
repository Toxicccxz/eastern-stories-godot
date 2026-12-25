extends RefCounted

## The fight's interface drives a real encounter. Opening a log, changing the preferred
## tactics, and switching control modes must never themselves order an attack.
const Deck := preload("res://tests/support/battle_deck.gd")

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
	await _bide(tree)
	await _settles(tree)
	await _rests_from_the_press(tree)
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.speed = pace
	return {"assertions": _assertions, "failures": _failures}


func _exercise(tree: SceneTree, ui: BattlePresentationController) -> void:
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var hud: BattleHud = ui.hud
	var deck: BattleHudDeck = hud.deck
	_check(ui.awaits_move() and deck.flow_button != null and deck.flow_button.visible and not deck.flow_button.disabled, "the opening waits for input, 「战」 to be pressed")
	await _fits(tree, ui)
	_check(hud.crowd.crowded() and hud.crowd.bars().size() == 5 and hud.crowd.faces().size() == 2, "the real eight-fighter fight: five bars over heads, two faces under the player's plate (%d, %d)" % [hud.crowd.bars().size(), hud.crowd.faces().size()])
	_check(deck.holds_button == null and deck.strategy_button != null and not ui.current_projection().hold_offered, "no 蓄势 for a school that holds nothing; the preference stands by 「战」")
	var initial: StringName = ui.current_projection().focused_target_id
	for id: StringName in hud.crowd.bars():
		if id != initial:
			hud.crowd.mark_of(id).hit.clicked.emit()
			break
	ui.refresh_projection()
	_check(ui.current_projection().focused_target_id != initial and hud.theirs.who.participant_id == ui.current_projection().focused_target_id, "a click on another's bar changes the target, and the plate with it")
	var stance: int = ui.current_projection().stance
	var left: int = ui.current_projection().player_beats.remaining
	# The preference steps under its one medal: 稳守 (where it starts) → 应变.
	deck.strategy_button.pressed.emit()
	deck.speed_button.pressed.emit()
	ui.refresh_projection()
	_check(ui._flow.strategy == CombatStance.Value.EVADE and ui.current_projection().stance == stance and ui.current_projection().player_beats.remaining == left, "tactics are free and independent of stance (%d)" % ui._flow.strategy)
	deck.flow_button.pressed.emit()
	_check(ui._flow.running and BattlePace.manual_turns, "the scheduler still requires a legal player order")
	deck.log_button.pressed.emit()
	for frame: int in 6:
		await tree.process_frame
	_check(ui.log_panel.visible and ui.current_projection().waiting and ui.current_projection().player_beats.remaining == left, "the log holds play")
	ui.log_panel.close_log()
	if deck.exert_button != null and deck.exert_button.visible:
		deck.exert_button.pressed.emit()
		ui._follow_flow()
		_check(deck.menu_open() and ui._flow.waiting and not ui.awaits_move(), "the open 运功 fan holds an automatic order")
		deck.close_menus()
	for frame: int in 90:
		await tree.process_frame
		if not ui._flow.waiting:
			break
	_check(not ui._flow.waiting and ui._flow.running, "a normal order was accepted")
	deck.flow_button.pressed.emit()
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	_check(ui.awaits_move() and not ui._flow.running and not ui._flow.takeover, "takeover at the next legal beat")
	deck.mode_button.pressed.emit()
	ui.refresh_projection()
	_check(ui._flow.manual and not ui._flow.running, "manual mode remains stopped")
	_check(deck.strategy_button == null and deck.mode_button != null and deck.slot_of(BattleHudDeck.MODE_ID).lit, "step mode: no preference to set (nothing is picked for the player), its own medal lit")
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


## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): a 鬼笠 disciple's bar carries 蓄势 (on from the
## start; a press costs nothing). 开战: 连战 holds the blade first, and when the held hand comes it
## stops under 蓄满 with the hand there to play; 继续 plays that round. In step mode there is no 蓄势.
func _bide(tree: SceneTree) -> void:
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.ghost_hat_ronin", "level": 40},
		"foes": [{"family": "family.celestial", "level": 30, "count": 1}],
		"seed": 5, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec)
	if started:
		lab.session.player_runtime().state.marks["学了待潮"] = 1
		started = lab.start_live()
	_check(started, lab.error)
	if not started:
		await lab.close()
		return
	var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var deck: BattleHudDeck = ui.hud.deck
	var chip: Button = deck.holds_button
	var ready: String = ui.tr("{art}可用").format({"art": ui.tr("「待潮」")})
	_check(deck._slip.visible and deck._slip.tooltip_text.contains(ready), "连战 names the available move before the first beat: %s" % deck._slip.tooltip_text)
	_check(ui.awaits_move() and ui.current_projection().hold_offered and deck.hold_button != null and deck.hold_button.visible, "a 鬼笠 disciple's opening: 按刀 is offered")
	_check(chip != null and chip.is_visible_in_tree() and deck.slot_of(BattleHudDeck.HOLDS_ID).lit and ui._flow.holds and chip.tooltip_text.begins_with(ui.tr("蓄势", "连战")) and chip.tooltip_text.contains(ui.tr("仅影响自动选招，切换不耗拍。")), "蓄势 stands by 「战」, lit, and its hint names it and says it costs nothing")
	if chip == null:
		await lab.close()
		return
	await _hint_whole(tree, ui)
	var left: int = ui.current_projection().player_beats.remaining
	chip.pressed.emit()
	ui.refresh_projection()
	_check(not ui._flow.holds and not deck.slot_of(BattleHudDeck.HOLDS_ID).lit and ui.current_projection().player_beats.remaining == left and not ui._flow.started, "a press turns it off: no beat spent, the fight not begun")
	chip.pressed.emit()
	ui.refresh_projection()
	_check(ui._flow.holds and deck.slot_of(BattleHudDeck.HOLDS_ID).lit, "and on again")
	# 开战: its first order is 按刀, never a perform.
	var coordinator: CombatEncounterCoordinator = lab.session.combat_encounter_coordinator()
	var force: int = lab.session.player_runtime().state.recovery.inner_force.current
	deck.flow_button.pressed.emit()
	for frame: int in 240:
		await tree.process_frame
		if not coordinator.read().hold_reason().is_empty():
			break
	_check(coordinator.read().hold_reason() == "已按刀" and coordinator.active_scheduler().player_tactics().events().is_empty(), "开战: 连战 holds the blade first, no perform (%s)" % coordinator.read().hold_reason())
	# Any other stop on the way (a foe's special, a heavy move) is passed with 继续.
	for frame: int in 3600:
		await tree.process_frame
		if not ui.current_projection().active or ui._flow.reason == &"full":
			break
		if not ui._flow.running and ui.awaits_move():
			deck.flow_button.pressed.emit()
	_check(ui.current_projection().active and ui._flow.reason == &"full" and not ui._flow.running, "the held hand came: 连战 stopped (reason %s)" % ui._flow.reason)
	for frame: int in 240:
		if ui.awaits_move():
			break
		await tree.process_frame
	var p: BattlePresentationProjection = ui.current_projection()
	_check(ui.awaits_move() and p.player_beats.earned.size() == 1 and p.player_beats.remaining == 3, "it waits with the hand there: three beats to play (%d)" % p.player_beats.remaining)
	_check(deck._slip.visible and deck._slip.tooltip_text.begins_with("%s\n%s" % [ui.tr("蓄满"), ui.tr("按着的那一拍到了，这一回合怎么出由你定。")]) and ui.hud.mine.mark_won, "the stop's slip says why, the won beat marked on the plate: %s" % deck._slip.tooltip_text)
	_check(lab.session.player_runtime().state.recovery.inner_force.current >= force, "holding spent no inner force")
	var usable: bool = false
	for move: CombatActionDefinition in p.moves:
		usable = usable or (not p.locked_moves.has(move.action_id) and not p.unaffordable_moves.has(move.action_id))
	_check(usable and p.hold_reason.is_empty() and not deck.hold_button.disabled, "what it stopped for can be given: a move is lit, and 按刀 too")
	# 继续: that round is played with moves, no second hold in it.
	var round: int = p.round_number
	deck.flow_button.pressed.emit()
	var first: StringName = &""
	for frame: int in 600:
		await tree.process_frame
		var now: BattlePresentationProjection = ui.current_projection()
		if not now.active or now.round_number != round:
			break
		if now.player_beats != null and not now.player_beats.spent.is_empty():
			first = now.player_beats.spent[0]
			break
	_check(not first.is_empty() and first != CombatBeatRules.COST_HOLD, "继续: the first beat of the round the hand came to is a move, not a hold (%s)" % first)
	deck.flow_button.pressed.emit()
	for frame: int in 600:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	deck.mode_button.pressed.emit()
	ui.refresh_projection()
	_check(ui._flow.manual and deck.holds_button == null, "step mode: no 蓄势 (nothing is picked for the player)")
	deck.mode_button.pressed.emit()
	ui.refresh_projection()
	await lab.close()


## DECISIONS「画面停下，钮才变「继续」」: 连战 stops in the fight's time while the picture still tells
## the round. Till it rests the big button is 接管 — a press then sends nothing on — and 继续 after.
func _settles(tree: SceneTree) -> void:
	TestFeel.use()
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 26, "count": 3}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		var war := func() -> Button: return ui.hud.deck.flow_button
		for frame: int in 600:
			if ui.awaits_move():
				break
			await tree.process_frame
		_check(ui.awaits_move() and war.call().tooltip_text == war.call().tr("开战"), "the opening over, the button is 开战: %s" % war.call().tooltip_text)
		war.call().pressed.emit()
		var early: Array[String] = []
		var over_picture: int = 0
		var pressed_at: StringName = &""
		var kept: bool = true
		var stops: int = 0
		for frame: int in 3600:
			await tree.process_frame
			if not ui.current_projection().active or stops == 3:
				break
			if ui._flow.running:
				kept = kept and pressed_at.is_empty()
				continue
			if ui._telling():
				over_picture += 1
				if war.call().tooltip_text != war.call().tr("接管"):
					early.append("%s: %s" % [ui._flow.reason, war.call().tooltip_text])
				elif pressed_at.is_empty() and not war.call().disabled:
					# 接管 over the picture: stopped already, stopped it stays.
					pressed_at = ui._flow.reason
					war.call().pressed.emit()
					_check(not ui._flow.running and war.call().disabled and war.call().tooltip_text == war.call().tr("接管") and ui._flow.reason == pressed_at, "接管 over the picture sends nothing on, and rests (%s)" % pressed_at)
			elif ui.awaits_move() and war.call().tooltip_text == war.call().tr("继续"):
				_check(not war.call().disabled, "the picture at rest: 继续 can be pressed")
				stops += 1
				pressed_at = &""
				war.call().pressed.emit()
				_check(ui._flow.running and war.call().tooltip_text == war.call().tr("接管"), "继续 goes on")
		_check(over_picture > 30 and early.is_empty(), "接管 as long as the picture tells the round (%d frames): %s" % [over_picture, early.slice(0, 3)])
		_check(stops == 3 and kept, "three stops, each waiting at 继续 till pressed: %d" % stops)
	await lab.close()
	TestFeel.restore()


## 接管 pressed while 连战 is on its way: the button rests from the press on, and is 继续 a moment after the
## picture is still. A fight that ends under 连战 leaves none of it to the next, which opens on 开战.
func _rests_from_the_press(tree: SceneTree) -> void:
	TestFeel.use()
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 26, "count": 3}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		var war := func() -> Button: return ui.hud.deck.flow_button
		await _until(tree, 600, func() -> bool: return ui.awaits_move())
		war.call().pressed.emit()
		await _until(tree, 120, func() -> bool: return ui._flow.running and not ui._flow.waiting)
		_check(ui._flow.running and war.call().tooltip_text == war.call().tr("接管") and not war.call().disabled, "连战 on its way: %s" % war.call().tooltip_text)
		war.call().pressed.emit()
		_check(war.call().disabled and war.call().tooltip_text == war.call().tr("接管"), "接管 pressed: the button rests at once")
		var lit: Array[String] = []
		var still: float = 0.0
		for frame: int in 1800:
			await tree.process_frame
			if war.call().tooltip_text == war.call().tr("继续") or not ui.current_projection().active:
				break
			if not war.call().disabled or war.call().tooltip_text != war.call().tr("接管"):
				lit.append("frame %d: %s" % [frame, war.call().tooltip_text])
			still = 0.0 if ui._flow.running or ui._telling() else still + tree.root.get_process_delta_time()
		_check(lit.is_empty() and war.call().tooltip_text == war.call().tr("继续") and not war.call().disabled, "it rests till it is 继续: %s, %s" % [war.call().tooltip_text, lit.slice(0, 3)])
		_check(still >= BattlePresentationController.SETTLE_SECONDS - 0.05 and still <= BattlePresentationController.SETTLE_SECONDS + 0.1, "a moment after the picture is still: %.2f s" % still)
		war.call().pressed.emit()
		await _until(tree, 120, func() -> bool: return ui._flow.running and not ui._flow.waiting)
		_check(ui._flow.running, "on its way again")
		war.call().pressed.emit()
		_check(lab.session.combat_encounter_coordinator().stop_where_it_stands(), "TEST-ONLY: the fight stopped there")
		await _until(tree, 600, func() -> bool: return not ui.current_projection().active)
		_check(await lab.setup(spec) and lab.start_live(), "another fight: %s" % lab.error)
		await _until(tree, 600, func() -> bool: return ui.awaits_move())
		_check(ui.awaits_move() and war.call().tooltip_text == war.call().tr("开战") and not war.call().disabled, "it opens on 开战, to be pressed: %s" % war.call().tooltip_text)
	await lab.close()
	TestFeel.restore()


func _until(tree: SceneTree, frames: int, done: Callable) -> void:
	for frame: int in frames:
		if bool(done.call()):
			return
		await tree.process_frame


## In every checked language, on a window of 960 × 540 and on a large one: the plates, the
## deck's foot and every medal shown stand inside the window (nothing is written on them to
## outgrow it), and each of 连战's medals says what it is when pointed at.
func _fits(tree: SceneTree, ui: BattlePresentationController) -> void:
	var language := LocalizationService.new()
	var size_before: Vector2i = tree.root.size
	var scale_before: float = tree.root.content_scale_factor
	var deck: BattleHudDeck = ui.hud.deck
	tree.root.size = Vector2i(1280, 720)
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		_check(language.active_code() == locale, locale + " loaded")
		# 1280 x 720 as it is, and at 界面缩放 4/3 (a canvas of 960 x 540).
		for scale: float in [1.0, 4.0 / 3.0]:
			tree.root.content_scale_factor = scale
			for i: int in 4:
				await tree.process_frame
			ui.refresh_projection()
			await tree.process_frame
			var window: Rect2 = ui.get_viewport_rect()
			_check(is_equal_approx(ui.hud.k, minf(1.0, window.size.y / 720.0)), "%s at %.2f: the whole interface drawn at %.2f on %s" % [locale, scale, ui.hud.k, window.size])
			var outside: String = Deck.outside(ui, window)
			_check(outside.is_empty(), "%s on %s: %s" % [locale, window.size, outside])
			for button: Button in [deck.flow_button, deck.mode_button, deck.strategy_button, deck.speed_button, deck.log_button]:
				_check(button != null and button.is_visible_in_tree() and not button.tooltip_text.strip_edges().is_empty(), "%s on %s: %s says what it is when pointed at" % [locale, window.size, "a medal" if button == null else String(button.name)])
			_check(deck.strategy_button.tooltip_text.begins_with(BattleWords.strategy_title()) and deck.strategy_button.tooltip_text.ends_with(BattleWords.free_note()), "%s: the preference's medal names it, the one held and that a change costs nothing: %s" % [locale, deck.strategy_button.tooltip_text])
	language.release()
	tree.root.size = size_before
	tree.root.content_scale_factor = scale_before
	ui.refresh_projection()
	for i: int in 4:
		await tree.process_frame


## 蓄势's hint whole in every checked language, in lines the small window takes.
func _hint_whole(tree: SceneTree, ui: BattlePresentationController) -> void:
	var language := LocalizationService.new()
	var chip: Button = ui.hud.deck.holds_button
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		ui.refresh_projection()
		await tree.process_frame
		var word: String = chip.tr("蓄势", "连战")
		var hint: String = word + chip.tr("各偏好分别记住开关，抢攻默认关。开启后只在首拍按刀，应变会优先克招、打断或趁虚而入。蓄满时停下，点继续优先出重招。") + chip.tr("仅影响自动选招，切换不耗拍。")
		_check(chip.tooltip_text.replace("\n", "").replace(" ", "") == hint.replace(" ", ""), locale + ": 蓄势's name and complete hint: " + chip.tooltip_text)
		var tip: Label = FocusTip.hover(chip.tooltip_text, chip)
		tree.root.add_child(tip)
		var extent: Vector2 = tip.get_combined_minimum_size() + chip.get_theme_stylebox("panel", &"TooltipPanel").get_minimum_size()
		_check(extent.x < 960.0 and extent.y < 540.0 * 0.6, "%s: the complete hint fits a small window (%s)" % [locale, extent])
		tip.free()
	language.release()
	ui.refresh_projection()
	await tree.process_frame


func _check(ok: bool, message: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(message)
