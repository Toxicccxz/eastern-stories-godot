extends RefCounted

## 飞牌盖印 (DECISIONS「战斗观感 C」; 「节拍填格」 before it): a move pressed sends its plaque from
## its button into the strip and stamps it onto its slot. The feel's duration (left out = 0); the
## effect's phases (the plaque lifts, flies in an arc gathering speed, strikes its slot from large,
## the strike fades) and its end; `landed` once as it strikes; no time = nothing shown; clear()
## stops it; the strip holding a pressed move's slots and staying as it was while the effect
## plays. Rules, numbers and the fight's draws are untouched.

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_feel_key()
	_phases()
	await _fill(tree)
	await _hold(tree)
	_translated_hints(tree)
	await _flow_deck(tree)
	return {"assertions": assertions, "failures": failures}


func _translated_hints(tree: SceneTree) -> void:
	var chips := BattleBeatChips.new()
	tree.root.add_child(chips)
	chips.present(CombatRoundBeats.new(&"p", 2), GameContent.catalog().pacing().beat_rules(), 0.0)
	var language := LocalizationService.new()
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		for compact: bool in [true, false]:
			chips.set_compact(compact)
			chips.set_earnable(false)
			var before := chips.slot_rect(1)
			var width := chips.custom_minimum_size.x
			for key: StringName in CombatSchoolSkeleton.EARN_HINTS:
				var hint := String(TranslationServer.translate(CombatSchoolSkeleton.EARN_HINTS[key]))
				chips.set_earnable(true, hint)
				if locale != "zh_CN":
					check(" ".join(chips._hint_lines) == hint, "word boundary: " + hint)
				for line: String in chips._hint_lines:
					var ink := chips._font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
					check(ink + 8 <= chips._hint_width, "dashed slot fits " + line)
				check(chips.slot_rect(1) == before and chips.custom_minimum_size.x == width + chips._gap() + chips._hint_width, "only the hint grows: " + hint)
			chips.set_earnable(false)
			check(chips.custom_minimum_size.x == width and chips.slot_rect(1) == before, "the two beats remain when the hint leaves")
	language.release()
	chips.free()


## pacing.json: 0.95 s (owner, 2026-12-04: the high throw) — the plaque is thrown up over the
## panel, turns over three times and comes down onto its slot; still under a second.
func _feel_key() -> void:
	check(is_equal_approx(TestFeel.production.beat_fill_seconds, 0.95), "pacing.json: %s s" % TestFeel.production.beat_fill_seconds)
	check(FeelDefinition.new().beat_fill_seconds == 0.0, "left out: 0")
	check(TestFeel.production.beat_fill_seconds <= 1.0, "under a second")


## The plaque lifts off its button (larger, a little higher), flies over the slot gathering speed
## and is the slot's own box as it strikes; it leans on the way and is upright at both ends; the
## slot is struck in from large and the strike fades by FLASH.
func _phases() -> void:
	var button := Rect2(300, 600, 150, 60)
	var slot := Rect2(120, 400, 96, 44)
	check(BattleBeatFill.plaque_at(button, slot, 0.0) == button, "it starts as the button")
	var lifted: Rect2 = BattleBeatFill.plaque_at(button, slot, BattleBeatFill.LIFT)
	check(lifted.encloses(Rect2(button.position - Vector2(0, BattleBeatFill.LIFT_PX), button.size)) and lifted.size.x > button.size.x, "lifted: higher and larger: %s" % lifted)
	check(BattleBeatFill.flight(BattleBeatFill.LIFT) == 0.0 and is_equal_approx(BattleBeatFill.flight(BattleBeatFill.TRAVEL), 1.0), "the flight runs from the lift to the strike")
	var half: float = (BattleBeatFill.LIFT + BattleBeatFill.TRAVEL) * 0.5
	check(BattleBeatFill.flight(half) < 0.5, "gathering speed: under half way at half time (%s)" % BattleBeatFill.flight(half))
	var mid: Rect2 = BattleBeatFill.plaque_at(button, slot, half + 0.1)
	check(mid.get_center().y < button.get_center().y and mid.size.x < lifted.size.x and mid.size.x > slot.size.x, "on its way: above the button, between the two sizes: %s" % mid)
	var top: float = INF
	for n: int in 21:
		top = minf(top, BattleBeatFill.plaque_at(button, slot, lerpf(BattleBeatFill.LIFT, BattleBeatFill.TRAVEL, float(n) / 20.0)).get_center().y)
	check(top < slot.get_center().y, "the arc rises over the slot before it comes down onto it: %s" % top)
	var end: Rect2 = BattleBeatFill.plaque_at(button, slot, BattleBeatFill.TRAVEL)
	check(end.position.is_equal_approx(slot.position) and end.size.is_equal_approx(slot.size), "it strikes as the slot's own box: %s" % end)
	check(BattleBeatFill.tilt_at(button, slot, 0.0) == 0.0 and absf(BattleBeatFill.tilt_at(button, slot, BattleBeatFill.TRAVEL)) < 0.001 and BattleBeatFill.tilt_at(button, slot, half + 0.1) < 0.0, "upright at both ends, leaning towards the slot on the way")
	check(BattleBeatFill.FLIPS % 2 == 1 and not BattleBeatFill.turned_over(BattleBeatFill.LIFT) and BattleBeatFill.turned_over(BattleBeatFill.TRAVEL) and is_equal_approx(BattleBeatFill.turn_at(BattleBeatFill.LIFT), 1.0) and is_equal_approx(BattleBeatFill.turn_at(BattleBeatFill.TRAVEL), 1.0), "it turns over an odd number of times: its wood face up as it leaves, flat on its seal face as it lands")
	check(BattleBeatFill.stamp_scale(BattleBeatFill.TRAVEL) == BattleBeatFill.STAMP_FROM and BattleBeatFill.stamp_scale(BattleBeatFill.TRAVEL + BattleBeatFill.STAMP_SHARE) == 1.0 and BattleBeatFill.stamp_scale(1.0) == 1.0, "struck in from large, its own size a moment later")
	check(BattleBeatFill.strike(BattleBeatFill.TRAVEL) == 1.0 and BattleBeatFill.strike(BattleBeatFill.FLASH) == 0.0 and BattleBeatFill.strike(0.75) > 0.0 and BattleBeatFill.strike(0.75) < 1.0, "the strike fades by FLASH")


## No time: nothing shown. A fill plays, says `finished` once at its end and is gone; clear() stops
## one under way without a word.
func _fill(tree: SceneTree) -> void:
	var fill := BattleBeatFill.new()
	tree.root.add_child(fill)
	var done: Array[int] = []
	fill.finished.connect(func() -> void: done.append(1))
	check(not fill.play(Rect2(0, 100, 150, 60), Rect2(0, 0, 96, 44), Color.RED, "重", 0.0) and not fill.playing(), "the feel off: no fill")
	check(fill.play(Rect2(0, 100, 150, 60), Rect2(0, 0, 202, 44), Color.RED, "重", 0.4) and fill.playing() and fill.is_processing(), "a fill plays")
	var struck: Array[int] = []
	fill.landed.connect(func() -> void: struck.append(1))
	fill.advance(0.2)
	check(fill.playing() and is_equal_approx(fill.progress(), 0.5) and done.is_empty() and struck.is_empty(), "half way: still flying")
	fill.advance(0.08)
	check(fill.playing() and struck == [1], "it strikes its slot: landed once")
	fill.advance(0.2)
	check(not fill.playing() and done == [1] and struck == [1] and not fill.is_processing(), "done, finished once, landed once, nothing ticking")
	fill.play(Rect2(0, 100, 150, 60), Rect2(0, 0, 96, 44), Color.BLUE, "快", 0.4)
	fill.clear()
	check(not fill.playing() and done == [1], "cleared: gone, no word")
	fill.queue_free()
	await tree.process_frame


## The strip holds a pressed move's slots (a 重 two) from the press and stays as it was while the
## fill plays — the beat resolved the next frame, or a round closed with it, shows once released;
## the hold goes when the record has a beat there (priced as it ran), with a new round or after
## PENDING_SECONDS; a second press waits for the first.
func _hold(tree: SceneTree) -> void:
	var chips := BattleBeatChips.new()
	tree.root.add_child(chips)
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var beats := CombatRoundBeats.new(&"p", 2)
	chips.present(beats, rules, 0.0)
	check(chips.hold(CombatMoveTags.HEAVY, 2) == ([0, 2] as Array[int]) and chips.pending_count() == 2 and chips.frozen(), "a 重 pressed: two slots held from the first, the strip still")
	check(chips._shown_slots() == ([CombatMoveTags.HEAVY, CombatMoveTags.HEAVY] as Array[StringName]) and chips.slots() == ([&"", &""] as Array[StringName]), "drawn spent while the record still has them free")
	check(chips.hold(CombatMoveTags.QUICK, 1).is_empty(), "a second press waits for the first")
	# The 重 closed the round the next frame: the new round waits for the fill.
	var closed := CombatRoundBeats.new(&"p", 2)
	closed.spend(CombatMoveTags.HEAVY, 2)
	chips.present(CombatRoundBeats.new(&"p", 2), rules, 0.0, closed)
	check(chips.pending_count() == 2 and chips._shown_slots() == ([CombatMoveTags.HEAVY, CombatMoveTags.HEAVY] as Array[StringName]), "the next round waits while the fill plays")
	chips.release()
	check(not chips.frozen() and chips.pending_count() == 0 and chips.slots() == ([&"", &""] as Array[StringName]), "released: the new round, the hold gone")
	# The record has the beat as it ran: a 快 pressed that came to the record as it was.
	var next := CombatRoundBeats.new(&"p", 2)
	chips.hold(CombatMoveTags.QUICK, 1)
	next.spend(CombatMoveTags.QUICK, 1)
	chips.present(next, rules, 0.0, closed)
	chips.release()
	check(chips.pending_count() == 0 and chips.slots() == ([CombatMoveTags.QUICK, &""] as Array[StringName]), "the record has it: the hold goes, the record's slot")
	# A 重 pressed that ran as a wait (one slot): the hold goes all the same.
	var third := CombatRoundBeats.new(&"p", 2)
	chips.present(third, rules, 0.0, closed)
	chips.hold(CombatMoveTags.HEAVY, 2)
	third.spend(&"wait", 1)
	chips.present(third, rules, 0.0, closed)
	chips.release()
	check(chips.pending_count() == 0 and chips.slots() == ([&"wait", &""] as Array[StringName]), "a 重 the record has as one wait: the hold goes, nothing left drawn")
	# The record not there yet when the fill ends (the round's first beat waits on its clock): the
	# hold stays until it is, or a while passes.
	var fourth := CombatRoundBeats.new(&"p", 2)
	chips.present(fourth, rules, 0.0, closed)
	chips.hold(CombatMoveTags.QUICK, 1)
	chips.release()
	chips.present(fourth, rules, 0.0, closed)
	check(chips.pending_count() == 1 and not chips.frozen(), "released before the record: the slot stays held")
	chips._process(BattleBeatChips.PENDING_SECONDS + 0.1)
	check(chips.pending_count() == 0 and not chips.is_processing() and not chips.frozen(), "a hold the record never shows goes after %s s" % BattleBeatChips.PENDING_SECONDS)
	check(chips.slot_rect(1).position.x > chips.slot_rect(0).end.x and chips.slot_rect(0, 2).end.x == chips.slot_rect(1).end.x, "slot rects: one after another, a run of two as wide as both")
	chips.queue_free()
	await tree.process_frame


## Keyboard order is the order of the actual plaques. Two accepted inputs can be
## closer together than the first high arc, especially when playing at high speed.
func _flow_deck(tree: SceneTree) -> void:
	var panel := BattleActionPanel.new()
	tree.root.add_child(panel)
	var projection := BattlePresentationProjection.new(&"exchange")
	projection.turns_offered = true
	projection.manual = true
	projection.waiting = true
	projection.beat_rules = GameContent.catalog().pacing().beat_rules()
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.moves = [
		CombatActionDefinition.new(&"guard", 0, 0, &"刺伤", &"b", "", "", &"", CombatMoveTags.GUARD, "柳暗花明"),
		CombatActionDefinition.new(&"quick", 0, 0, &"刺伤", &"a", "", "", &"", CombatMoveTags.QUICK, "峰回路转"),
	]
	projection.locked_moves[&"guard"] = "够不着"
	var chosen: Array[StringName] = []
	panel.move_requested.connect(func(id: StringName) -> void: chosen.append(id))
	panel.present(projection)
	panel.set_flow("开战")
	check(panel.flow_button.visible and panel.flow_button.text == "开战" and not panel.flow_button.disabled, "the ready seal is available")
	check(not panel.press_number(0) and not panel.press_number(2) and not panel.press_number(3), "out-of-range keys and a locked move are ignored")
	check(panel.press_number(1) and chosen == [&"quick"], "the first key is the leftmost visible plaque, not source order")
	TestFeel.use()
	check(panel.fill_beat(&"quick"), "the first plaque takes its beat")
	panel.beat_fill.advance(0.1)
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	projection.locked_moves.clear()
	panel.present(projection)
	check(panel.press_number(2) and chosen == [&"quick", &"guard"] and panel.fill_beat(&"guard"), "the next accepted move also takes flight")
	check(panel.chips._shown_slots() == ([CombatMoveTags.QUICK, CombatMoveTags.GUARD] as Array[StringName]), "each carries the right move into the right beat")
	panel.beat_fill.advance(1.0)
	TestFeel.restore()
	projection.waiting = false
	panel.present(projection)
	panel.set_flow("接管", false)
	check(not panel.press_number(1) and panel.flow_button.disabled, "while takeover is pending no extra orders go through")
	panel.set_flow("")
	check(not panel.flow_button.visible, "no seal where the mode is unavailable")
	panel.free()
	await tree.process_frame


func check(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
