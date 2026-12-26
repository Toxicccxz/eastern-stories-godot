extends RefCounted

## 战斗界面重做 包 4 (群战): the picture interface in a fight of more than two (BattleHudCrowd).
## A fight of two shows none of it; with more, each of the other side wears a thin bar of 气 over
## their head (gold corners round the one the right plate shows, their place in the round's
## order, the small seal of what they do next), those beside the player are small faces under
## the player's plate; a click on one makes them the target, a blow drops their bar, one who
## joins arrives, one dead wears nothing. Then one real fight against three: who the right
## plate shows (one held for 了结 / 放过 before the target), the keys that step through them,
## and a click on another fallen one bringing their choice. No rule is touched.

const QUICK: StringName = CombatMoveTags.QUICK
const HEAVY: StringName = CombatMoveTags.HEAVY
const BANDIT: String = "oldpine.npc.bandit"

var _assertions: int = 0
var _failures: Array[String] = []
var _heads: Dictionary[StringName, Vector2] = {}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var turns: bool = BattlePace.manual_turns
	var opening: int = BattlePace.opening
	var knockout: int = BattlePace.after_knockout
	await _marks(tree)
	await _stopped_for_another(tree)
	await _fight_of_four(tree)
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.after_knockout = knockout
	return {"assertions": _assertions, "failures": _failures}


func _marks(tree: SceneTree) -> void:
	var hud := BattleHud.new()
	hud.deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(hud)
	await tree.process_frame
	var crowd: BattleHudCrowd = hud.crowd
	crowd.head_of = func(id: StringName) -> Variant: return _heads.get(id)
	crowd.feet_of = func(id: StringName) -> Variant: return (_heads[id] + Vector2(0, 150)) if _heads.has(id) else null
	var asked: Array[StringName] = []
	hud.target_requested.connect(func(id: StringName) -> void: asked.append(id))
	var flow := CombatBattleFlow.new()
	# Two: the plates tell it all.
	_heads = {&"n1": Vector2(800, 300)}
	hud.present(_melee([&"n1"], []), flow)
	hud._process(0.016)
	_check(not crowd.crowded() and crowd.bars().is_empty() and crowd.faces().is_empty() and crowd.mark_of(&"n1") == null and crowd.get_child_count() == 0, "a fight of two: no bar over a head, no small face, nothing to click")
	# Three against two.
	_heads = {&"n1": Vector2(700, 300), &"n2": Vector2(860, 280), &"n3": Vector2(1010, 310), &"a1": Vector2(300, 330)}
	var p: BattlePresentationProjection = _melee([&"n1", &"n2", &"n3"], [&"a1"])
	hud.present(p, flow)
	hud._process(0.016)
	var bars: Dictionary = crowd.bars()
	_check(crowd.crowded() and bars.keys() == [&"n1", &"n2", &"n3"] and crowd.faces().keys() == [&"a1"], "more than two: a bar over each of the other side, a small face for the one beside the player: %s %s" % [bars.keys(), crowd.faces().keys()])
	_check(hud.foe_id() == &"n1" and bars[&"n1"][1] and not bars[&"n2"][1] and not bars[&"n3"][1], "the gold corners are round the one the right plate shows")
	var bar: Rect2 = bars[&"n2"][0]
	_check(is_equal_approx(bar.get_center().x, 860.0) and absf(bar.get_center().y - 280.0) < 40.0 and bar.size.x < 100.0 and bar.size.y < 12.0, "a thin stroke over their head: %s" % bar)
	_check(crowd.mark_of(&"n1").order == 2 and crowd.mark_of(&"n3").order == 5 and crowd.mark_of(&"a1").order == 3 and crowd._player_order == 1, "each with their place in the round's order of blows")
	var face: Rect2 = crowd.faces()[&"a1"]
	_check(face.position.x < 80.0 and face.position.y > 150.0 and face.end.y < 240.0, "the small face stands under the player's plate: %s" % face)
	# What pointing at one says: the card's words.
	var said: String = crowd.mark_of(&"n2").hit.tooltip_text
	_check(said.begins_with("2 山贼  气 80 / 100\n选为目标：2 山贼\n") and said.contains("起手：重") and said.contains("破绽："), "pointing at another of them: the name, what a click does, what they do next, their 气: " + said.replace("\n", " | "))
	_check(not crowd.mark_of(&"n1").hit.tooltip_text.contains("选为目标") and not crowd.mark_of(&"a1").hit.tooltip_text.contains("选为目标"), "the one shown already and one of the player's side offer no click")
	_check(crowd.mark_of(&"n2").hit.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND and crowd.mark_of(&"a1").hit.mouse_default_cursor_shape == Control.CURSOR_ARROW, "the pointer says which can be clicked")
	# A click.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	crowd.mark_of(&"n2").hit._gui_input(click)
	crowd.mark_of(&"a1").hit._gui_input(click)
	_check(asked == ([&"n2"] as Array[StringName]), "a click on one of the other side asks for them as the target; on one's own side, nothing: %s" % [asked])
	# The controller's word on who the plate shows.
	hud.foe_wanted = &"n3"
	hud.present(p, flow)
	hud._process(0.016)
	_check(hud.foe_id() == &"n3" and crowd.bars()[&"n3"][1] and not crowd.bars()[&"n1"][1] and crowd.now - crowd._locked_at < 0.1, "the plate turned to another: the corners go with it, drawn in afresh")
	hud.foe_wanted = &""
	hud.present(p, flow)
	# Two standing one behind the other: the bars keep clear.
	_heads[&"n2"] = _heads[&"n1"] + Vector2(10, -4)
	hud._process(0.016)
	bars = crowd.bars()
	_check(not (bars[&"n1"][0] as Rect2).intersects(bars[&"n2"][0]), "one standing behind another: its bar is raised clear: %s %s" % [bars[&"n1"][0], bars[&"n2"][0]])
	_check(crowd.mark_of(&"n2").lifted > 5.0 and is_zero_approx(crowd.mark_of(&"n1").lifted), "and a thread ties it to its head: %s" % crowd.mark_of(&"n2").lifted)
	_check(crowd.seal_box().has_area() and crowd.seal_box().end.y <= (bars[&"n1"][0] as Rect2).position.y + 4.0 and not (bars[&"n2"][0] as Rect2).intersects(crowd.seal_box()), "raised clear of the large seal standing on the bar of the one aimed at, too: %s %s" % [crowd.seal_box(), bars[&"n2"][0]])
	# Where two of them overlap, the pointer takes the nearer (a real click, through the window).
	_check(crowd.mark_of(&"n1").hit.get_index() > crowd.mark_of(&"n2").hit.get_index() and crowd.mark_of(&"n1").hit.get_global_rect().intersects(crowd.mark_of(&"n2").hit.get_global_rect()), "the nearer of two that overlap lies over the farther")
	hud.foe_wanted = &"n3"
	hud.present(p, flow)
	hud._process(0.016)
	asked.clear()
	var over_both: Vector2 = crowd.mark_of(&"n1").hit.get_global_rect().intersection(crowd.mark_of(&"n2").hit.get_global_rect()).get_center()
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = over_both
		press.global_position = over_both
		tree.root.push_input(press, true)
	_check(asked == ([&"n1"] as Array[StringName]), "a click where both stand asks for the nearer: %s at %s" % [asked, over_both])
	hud.foe_wanted = &""
	hud.present(p, flow)
	hud._process(0.016)
	_heads[&"n2"] = Vector2(860, 280)
	# A blow on one of them: its bar falls when the blow lands on the screen.
	p.participant(&"n2")._vitality = BattleResourceProjection.new(40, 100, 100) # TEST-ONLY: the next snapshot's 气
	hud.present(p, flow)
	hud._process(0.016)
	_check(is_equal_approx(crowd.mark_of(&"n2").shown, 80.0), "a wound waits for its blow to land on the screen")
	hud.on_contact(BattleNarrationLine.new("你一剑刺中山贼", 40).with_blow(&"p", &"n2", "", CombatAttackResult.Outcome.HIT, 0))
	_check(is_equal_approx(crowd.mark_of(&"n2").shown, 40.0) and is_equal_approx(crowd.mark_of(&"n2").struck_at, crowd.now) and crowd.mark_of(&"n2").lagged > 40.0, "the blow lands: the bar falls, what it took white for a moment")
	# One who joins a fight under way arrives; those there from the first were there.
	_heads[&"n4"] = Vector2(1100, 290)
	var joined: BattlePresentationProjection = _melee([&"n1", &"n2", &"n3", &"n4"], [&"a1"])
	hud.present(joined, flow)
	hud._process(0.016)
	_check(crowd.bars().has(&"n4") and crowd.mark_of(&"n4").came_at > 0.0 and crowd.mark_of(&"n1").came_at < 0.0, "one who joins arrives: %s %s" % [crowd.mark_of(&"n4").came_at, crowd.mark_of(&"n1").came_at])
	# One held for the choice wears 倒 where the bar was; one dead, nothing.
	var held: BattlePresentationProjection = _melee([&"n1", &"n2", &"n3"], [&"a1"], {&"n2": BattleKnockoutProjection.new(30)})
	held.participant(&"n3")._life_status = CombatSliceLifeStatus.Value.DEAD # TEST-ONLY: a snapshot of one dead
	hud.present(held, flow)
	hud._process(0.016)
	_check(crowd.bars().has(&"n2") and not crowd.bars().has(&"n3") and not crowd.mark_of(&"n3").hit.visible and not crowd.bars().has(&"n4"), "one held still has their mark, one dead none, one gone from the fight is forgotten: %s" % [crowd.bars().keys()])
	_check(crowd.mark_of(&"n2").hit.tooltip_text.contains("约 30 秒后醒来") and crowd.mark_of(&"n2").hit.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "the one held says when they come to, and takes a click (their choice comes to the plate)")
	# The keys that step the target, under the other's plate.
	hud.target_hints.set_hints([[[&"battle_target_previous", &"battle_target_next"], "换目标"]])
	hud.layout()
	var hints: Rect2 = hud.target_hints.get_global_rect()
	_check(hud.target_hints.is_visible_in_tree() and hints.position.x > hud.size.x * 0.5 and hints.position.y > 150.0 * hud.k and hints.end.x <= hud.size.x - 20.0 * hud.k, "the stepping keys' hint stands under the other's plate, inside the screen: %s" % hints)
	# The fight over: each bar as it left them (the last blow comes after the last look).
	crowd.show_final(&"n1", CharacterResourceState.new(12, 100, 100), 0)
	crowd.show_final(&"n2", CharacterResourceState.new(0, 100, 100), 2)
	for frame: int in 80:
		hud._process(0.05)
	_check(is_equal_approx(crowd.mark_of(&"n1").shown, 12.0) and crowd.bars().has(&"n1") and not crowd.bars().has(&"n2"), "the fight over: the bar falls to what the last blow left, one killed by it wears none: %s %s" % [crowd.mark_of(&"n1").shown, crowd.bars().keys()])
	# Another fight with the same people: nothing of the last one is kept.
	# (One who starts it with less 气 than the last one left on their bar is not shown struck.)
	var next: BattlePresentationProjection = _melee([&"n1", &"n2", &"n3"], [], {}, &"e2")
	next.participant(&"n1")._vitality = BattleResourceProjection.new(5, 100, 100) # TEST-ONLY: hurt between the two fights
	hud.present(next, flow)
	hud._process(0.016)
	_check(crowd.mark_of(&"a1") == null and crowd.mark_of(&"n1").ended < 0 and is_equal_approx(crowd.mark_of(&"n1").shown, 5.0) and is_equal_approx(crowd.mark_of(&"n1").lagged, 5.0) and crowd.bars().has(&"n2") and crowd.mark_of(&"n1").came_at < 0.0, "a new fight: the last one's people are forgotten (their 气 as it is now, no blow shown, nobody arriving): %s %s" % [crowd.mark_of(&"n1").shown, crowd.mark_of(&"n1").lagged])
	# One who joins a fight of two: the one there from the first does not arrive again.
	var two: BattlePresentationProjection = _melee([&"n1"], [], {}, &"e3")
	hud.present(two, flow)
	hud._process(0.016)
	hud.present(_melee([&"n1", &"n2"], [], {}, &"e3"), flow)
	hud._process(0.016)
	_check(crowd.crowded() and crowd.mark_of(&"n1").came_at < 0.0 and crowd.mark_of(&"n2").came_at > 0.0, "a third joins a fight of two: only they arrive")
	hud.free()


## 连战 stops for one the player does not aim at (three against them): the stop's mark stands at that
## one's bar, not over the one on the plate, and a press on the slip by 「战」 asks for them.
func _stopped_for_another(tree: SceneTree) -> void:
	var hud := BattleHud.new()
	hud.deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(hud)
	await tree.process_frame
	hud.crowd.head_of = func(id: StringName) -> Variant: return _heads.get(id)
	hud.crowd.feet_of = func(id: StringName) -> Variant: return (_heads[id] + Vector2(0, 150)) if _heads.has(id) else null
	_heads = {&"n1": Vector2(700, 300), &"n2": Vector2(860, 280), &"n3": Vector2(1010, 310)}
	var asked: Array[StringName] = []
	hud.target_requested.connect(func(id: StringName) -> void: asked.append(id))
	var p: BattlePresentationProjection = _melee([&"n1", &"n2", &"n3"], [])
	var flow := CombatBattleFlow.new()
	flow.available = true
	flow.waiting = true
	# [reason, who, called at their bar, an alarm, the plate foe's mark, can be pressed]
	for row: Array in [
		[&"special", &"n3", &"n3", true, &"", true], [&"heavy", &"n2", &"n2", true, &"", true], [&"exposed", &"n3", &"n3", false, &"", true],
		[&"heavy", &"n1", &"", false, &"danger", false], [&"exposed", &"n1", &"", false, &"exposed", false], [&"low", &"n3", &"", false, &"", false],
	]:
		flow.reason = row[0]
		flow.actor_id = row[1]
		hud.present(p, flow)
		hud._process(0.016)
		var slip: BattleHudDeck.Hit = hud.deck._slip
		_check(hud.crowd.called == row[2] and hud.crowd.called_alarm == row[3] and hud.under.mark == row[4], "%s of %s: the mark stands on the one it is about: '%s' %s, the plate's '%s'" % [row[0], row[1], hud.crowd.called, hud.crowd.called_alarm, hud.under.mark])
		_check(slip.visible and slip.disabled != row[5] and slip.tooltip_text.contains("选为目标") == row[5], "%s of %s: the slip %s: %s" % [row[0], row[1], "makes them the target" if row[5] else "only says why", slip.tooltip_text.replace("\n", " | ")])
	flow.reason = &"special"
	flow.actor_id = &"n3"
	hud.present(p, flow)
	hud.deck._slip.pressed.emit()
	_check(asked == ([&"n3"] as Array[StringName]), "pressed: the one it stopped for is asked for: %s" % [asked])
	# While the blows are told nothing calls; one who cannot be aimed at is not offered.
	hud.set_way(1.0)
	hud.present(p, flow)
	_check(hud.crowd.called.is_empty(), "while the blows are told no mark calls")
	hud.set_way(0.0)
	p.participant(&"n3")._targetable = false
	hud.present(p, flow)
	_check(hud.deck._slip.visible and hud.deck._slip.disabled, "one who cannot be struck: the slip only says why")
	hud.free()


## One real fight, the player against three, in the picture interface.
func _fight_of_four(tree: SceneTree) -> void:
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	var lab := BattleLabFight.new(tree)
	await lab.make_session()
	var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
	var spec: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "count": 3}], "seed": 4, "place": "latemoon.bamboo"}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, "the fight opens: " + lab.error)
	if not started:
		await lab.close()
		return
	for frame: int in 240:
		if ui.awaits_move():
			break
		await tree.process_frame
	var hud: BattleHud = ui.hud
	_check(ui.awaits_move() and hud != null and hud.visible, "the fight waits for a move, in the picture interface")
	if hud == null:
		await lab.close()
		return
	var coordinator: CombatEncounterCoordinator = lab.session.combat_encounter_coordinator()
	var crowd: BattleHudCrowd = hud.crowd
	var ids: Array[StringName] = []
	for npc: NpcRuntimeState in lab.foes:
		ids.append(npc.character_id)
	var p: BattlePresentationProjection = ui.current_projection()
	_check(crowd.crowded() and p.participants().size() == 4 and hud.foe_id() == p.focused_target_id and ids.has(hud.foe_id()), "four in it: the right plate shows the one aimed at: %s" % hud.foe_id())
	_check(not hud.target_hints.shown_hints().is_empty() or InputDevices.shared().is_touch(), "the keys that step the target are told: %s" % [hud.target_hints.shown_hints()])
	var aimed: BattleHudCrowd.Mark = crowd.mark_of(hud.foe_id())
	_check(aimed != null and aimed.seen and hud.under.head_shown and hud.under.head.distance_to(aimed.at + Vector2(0.0, crowd.seal_drop() * hud.k)) < 2.0 * hud.k, "the large seal of the one aimed at stands on their bar: %s %s" % [hud.under.head, Vector2.ZERO if aimed == null else aimed.at])
	# A click on another of them: the target, and the plate with it.
	var other: StringName = ids[(ids.find(hud.foe_id()) + 1) % ids.size()]
	crowd.mark_of(other).hit.clicked.emit()
	for frame: int in 3:
		await tree.process_frame
	p = ui.current_projection()
	_check(p.current_target_id == other and hud.foe_id() == other, "clicked: they are the target, and on the plate: %s" % p.current_target_id)
	# The keys step on from there.
	ui.step_target(1)
	for frame: int in 3:
		await tree.process_frame
	p = ui.current_projection()
	_check(p.current_target_id != other and hud.foe_id() == p.current_target_id, "the next-target key: another of them, on the plate: %s" % p.current_target_id)
	# 连战 stopped for another than the one aimed at: by the keys over the slip, up to the fight's word
	# and back, a question in between, then the press: that one is the target, and on the plate.
	var deck: BattleHudDeck = hud.deck
	var called: StringName = ids[(ids.find(hud.foe_id()) + 1) % ids.size()]
	ui._flow.reason = &"special" # TEST-ONLY: as if this one had just announced a 绝招
	ui._flow.actor_id = called
	for frame: int in 3:
		await tree.process_frame
	_check(crowd.called == called and not deck._slip.disabled, "stopped for %s: called at their bar, the slip can be pressed" % called)
	deck.flow_button.grab_focus()
	await _step(tree, &"ui_left")
	var at_slip: Control = tree.root.gui_get_focus_owner()
	await _step(tree, &"ui_up")
	var over: Control = tree.root.gui_get_focus_owner()
	await _step(tree, &"ui_down")
	_check(at_slip == deck._slip and over == hud.emblem_spot and tree.root.gui_get_focus_owner() == deck._slip, "left from 「战」 to the slip, up to the fight's word, down to the slip again: %s > %s > %s" % [at_slip, over, tree.root.gui_get_focus_owner()])
	deck.choose_action(CombatFleeTacticalPolicy.ACTION_ID)
	for frame: int in 3:
		await tree.process_frame
	var strayed: Array[String] = []
	for side: StringName in [&"ui_down", &"ui_right", &"ui_up", &"ui_left"]:
		await _step(tree, side)
		var held_by: Control = tree.root.gui_get_focus_owner()
		if held_by == null or not deck.prompt.is_ancestor_of(held_by):
			strayed.append("%s→%s" % [side, held_by])
	_check(deck.is_asking() and strayed.is_empty(), "a question stands: the keys stay on its answers: %s" % [strayed])
	deck.prompt.cancel_button.pressed.emit()
	for frame: int in 3:
		await tree.process_frame
	deck._slip.grab_focus()
	await _step(tree, &"ui_accept")
	for frame: int in 3:
		await tree.process_frame
	p = ui.current_projection()
	_check(p.current_target_id == called and hud.foe_id() == called and crowd.called.is_empty() and deck._slip.disabled, "the slip pressed: the one it stopped for is the target, and on the plate: %s" % p.current_target_id)
	_check(tree.root.gui_get_focus_owner() == deck.first_move_button(), "and the keys are at the first move: %s" % tree.root.gui_get_focus_owner())
	# Two of them fall and are held: the plate goes to the first held; the other's mark, clicked,
	# brings their choice.
	var target: StringName = p.current_target_id
	var fallen: Array[StringName] = []
	for npc: NpcRuntimeState in lab.foes:
		if npc.character_id != target and fallen.size() < 2:
			npc.character_state.vitality.current = -1 # TEST-ONLY: knocked out (char.c heart_beat() at the next look)
			fallen.append(npc.character_id)
	coordinator.advance_scheduler(0.0)
	for frame: int in 4:
		await tree.process_frame
	p = ui.current_projection()
	var held: Array[StringName] = coordinator.held_victims()
	_check(held.size() == 2 and hud.asks_downed() and held.has(hud.foe_id()) and hud._downed_id == hud.foe_id(), "two fall and are held: the plate shows one of them with their choice, not the target still standing: %s of %s" % [hud.foe_id(), held])
	var first: StringName = hud.foe_id()
	# (One still stands: the tiles are up, and 放过 is between them and the fight's word.)
	for frame: int in 60:
		if deck.first_move_button().is_visible_in_tree():
			break
		await tree.process_frame
	deck.first_move_button().grab_focus()
	await _step(tree, &"ui_up")
	var choice: Control = tree.root.gui_get_focus_owner()
	await _step(tree, &"ui_up")
	_check(choice == hud.spare_button and tree.root.gui_get_focus_owner() == hud.emblem_spot, "up from the moves to 放过, and on to the fight's word: %s > %s" % [choice, tree.root.gui_get_focus_owner()])
	# One fallen lies away from where they stood: their mark is over the middle of them.
	for frame: int in 90:
		await tree.process_frame
	var stood: Variant = hud._over_feet(first, float(BattleHudPaint.look().get("head_rise", 2.15)))
	var lies: Variant = hud._head_of(first)
	_check(stood != null and lies != null and crowd.mark_of(first).seen and (lies as Vector2).distance_to(stood) > 30.0 * hud.k and crowd.mark_of(first).head.is_equal_approx(lies), "one fallen: the mark is over the body lying, not where the head was: %s %s" % [stood, lies])
	_check(crowd.mark_of(first).hit.get_rect().has_point(hud._feet_of(first)) and crowd.mark_of(first).hit.get_rect().has_point(lies), "and the pointer takes them from their feet to past the mark")
	var second: StringName = held[1] if held[0] == first else held[0]
	crowd.mark_of(second).hit.clicked.emit()
	for frame: int in 3:
		await tree.process_frame
	_check(hud.foe_id() == second and hud.asks_downed() and hud._downed_id == second and ui.current_projection().current_target_id == target, "a click on the other fallen one: their choice comes to the plate; the fight's target stays: %s" % hud.foe_id())
	crowd.mark_of(target).hit.clicked.emit()
	for frame: int in 3:
		await tree.process_frame
	_check(hud.foe_id() == target and not hud.asks_downed(), "a click on the one still standing: the plate is theirs again, no choice shown")
	ui.step_target(1)
	for frame: int in 3:
		await tree.process_frame
	_check(held.has(hud.foe_id()) and hud.asks_downed(), "the stepping key reaches the fallen too: %s" % hud.foe_id())
	hud.spare_button.pressed.emit()
	coordinator.advance_scheduler(0.0)
	for frame: int in 4:
		await tree.process_frame
	_check(coordinator.held_victims().size() == 1 and coordinator.has_active_encounter(), "放过 one: the other still waits, the fight goes on")
	# The fight's end gives every bar what the last blow left (the battle's own settling).
	var standing: NpcRuntimeState = null
	for npc: NpcRuntimeState in lab.foes:
		standing = npc if npc.character_id == target else standing
	standing.character_state.vitality.current = 7 # TEST-ONLY: what a last blow would leave
	ui._settle_final_cards()
	_check(crowd.mark_of(target).ended == 0 and is_equal_approx(crowd.mark_of(target).final_hp, 7.0), "the fight settled: the bar of one still standing is given their last 气: %s" % crowd.mark_of(target).final_hp)
	_check(CombatEncounterCoordinator.take_aborted_total() == 0, "no fight aborted")
	await lab.close()


## One press of `action`, through the window as a key's or the pad's comes.
func _step(tree: SceneTree, action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		tree.root.push_input(event)
		await tree.process_frame


## A fight of `foes` against the player and `allies`: the player first in the order, then the
## foes and the allies turn about; the first foe aimed at. `knockouts`: id -> held for the choice.
func _melee(foes: Array[StringName], allies: Array[StringName], knockouts: Dictionary = {}, encounter: StringName = &"e") -> BattlePresentationProjection:
	var people: Array[BattleParticipantProjection] = [_one(&"p", "雪工", false)]
	var order: Array[StringName] = [&"p"]
	for index: int in foes.size():
		var foe: BattleParticipantProjection = _one(foes[index], "山贼", true, 80, 100, knockouts.get(foes[index]))
		foe.roster_number = index + 1
		var plan: Array[StringName] = [QUICK if index % 2 == 0 else HEAVY]
		foe.beat_plan_tags = plan
		foe.next_move_tag = plan[0]
		foe.beats = CombatRoundBeats.new(foes[index], 2)
		people.append(foe)
	for id: StringName in allies:
		people.append(_one(id, "天将", false))
	for index: int in maxi(foes.size(), allies.size()):
		if index < foes.size():
			order.append(foes[index])
		if index < allies.size():
			order.append(allies[index])
	var p := BattlePresentationProjection.new(encounter, CombatEncounterMode.Value.LETHAL, &"p", foes[0], people, [], null, CombatQueuedAction.Status.EMPTY, -1, -1)
	p.turns_offered = true
	p.manual = true
	p.waiting = true
	p.beat_rules = GameContent.catalog().pacing().beat_rules()
	p.player_beats = CombatRoundBeats.new(&"p", 2)
	p.beat_order = order
	return p


static func _one(id: StringName, name: String, hostile: bool, kee: int = 80, max_kee: int = 100, knockout: BattleKnockoutProjection = null) -> BattleParticipantProjection:
	return BattleParticipantProjection.new(
		id, name, &"side", hostile, &"", BattleResourceProjection.new(kee, max_kee, max_kee),
		BattleResourceProjection.new(50, 50, 50), BattleResourceProjection.new(50, 50, 50),
		BattleResourceProjection.new(40, 60, 60), BattleResourceProjection.new(0, 0, 0),
		BattleResourceProjection.new(0, 0, 0), 0, 0, 0, true, hostile,
		CharacterState.GENDER_FEMALE if not hostile else CharacterState.GENDER_MALE, &"", 0, knockout,
	)


func _check(ok: bool, label: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(label)
