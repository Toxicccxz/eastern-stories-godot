extends "res://tests/runtime/training_settle_test.gd"

## 练功 四 (DECISIONS「入门的一问」; FamilyQuestion): 柳淳风's question to a newcomer and what
## comes of it — asked with the lesson that first gives 基本剑法, answered by the 武馆弟子 after a
## spar (by the spar's own record of his blows that missed), echoed the first time 封山剑法 wins
## a beat, and 「问着了？」 on the next meeting — each once, in whatever order the player goes
## about it, and nothing to one who never heard the line before it.
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const OldPine := preload("res://tests/support/oldpine_test_map.gd")
const FAMILY: StringName = &"family.fonxan"
const OTHER_FAMILY: StringName = &"family.zhenyuan"
const MASTER: StringName = &"common.npc.swordsman.master"
const TRAINER: StringName = &"snow.npc.fist_trainer"
const TRAINEE: StringName = &"snow.school2.trainee.1.character"
const ASK: String = "去院里找你师兄过一手。顺便替我问他，拳头打空，什么时候最难收回去？"
const ECHO: String = "胳膊伸直了，人还在往前走"
const BACK: String = "问着了？"
const BACK_MARK: String = "柳淳风问过问着了"

var _question: FamilyQuestion


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_question = GameContent.catalog().family(FAMILY).question
	_test_data()
	_test_orders()
	_test_fight_record()
	_test_narrated()
	TestDay.use()
	TestSettle.use()
	await _enter_school(tree)
	_test_asked()
	await _test_answered(tree)
	await _test_echoed(tree)
	await _test_back(tree)
	await _leave(tree)
	TestSettle.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	_check(_question != null and catalog.questions() == ([_question] as Array[FamilyQuestion]), "封山剑派 has the one question there is")
	_check(_question.asker_id == MASTER and _question.skill_id == &"sword" and _question.ask == ASK, "柳淳风 asks it with 基本剑法")
	_check(_question.answerer_id == &"snow.npc.trainee" and _question.echo_skill_id == &"fonxansword" and _question.echo == ECHO, "the 武馆弟子 answers; it comes back with 封山剑法")
	_check(_question.answer_missed.contains(ECHO) and _question.answer.contains(ECHO), "both answers say the line that comes back")
	_check(catalog.npc(MASTER).talk().has_greeting() and catalog.npc(MASTER).talk().greeting_by_rule(), "柳淳风's word on the next meeting is his greeting's rule")


## Told in whatever order the player goes about it, each line once, none before the one it
## follows from. An order's letters:
## L a 基本剑法 lesson from 柳淳风 (the first takes it from 0); O the same from another teacher;
## U a first lesson in another skill from 柳淳风; P 基本剑法 known already (an old save);
## S a spar with the 武馆弟子 in which a blow of his missed, s one in which none did, x a spar
## with someone else; E a beat won by 封山剑法, e one won by another school; G meeting 柳淳风;
## Q leaving the family, K joining another, J joining 封山.
## What is told: 问 the question, 空 / 答 the two answers, 响 the echo, 着 「问着了？」.
func _test_orders() -> void:
	var orders: Dictionary[String, String] = {
		"LSEG": "问空响着",
		"LsEG": "问答响着",
		# Sparred before becoming a disciple: that spar is answered with nothing.
		"QsxJLSEG": "问空响着",
		"QSEGJLs": "问答",
		# 基本剑法 known already (an old save, another teacher's lessons): never asked, nothing follows.
		"PLSEG": "",
		"OLSEG": "",
		"SEG": "",
		# Lost and came again, lessons again: each line once.
		"LLSsSEEGG": "问空响着",
		"LsSs": "问答",
		# Another skill first, someone else sparred, another school's beat: none of them is it.
		"ULS": "问空",
		"LxE": "问",
		"LSeGE": "问空响",
		# The beat won before the answer was heard is not its echo; nor the meeting before the echo.
		"LESE": "问空响",
		"LSGEGG": "问空响着",
		# Left the family: no fellow disciple answers, 柳淳风 does not ask after it; back, they do.
		"LQSJS": "问空",
		"LKS": "问",
		"LSQEGJG": "问空响着",
		"LSEKG": "问空响",
	}
	for order: String in orders:
		var told: String = _play(order)
		_check(told == orders[order], "%s tells %s: %s" % [order, orders[order] if not orders[order].is_empty() else "nothing", told if not told.is_empty() else "nothing"])


## An order played on a state of its own, by the rules alone (FamilyQuestion and 柳淳风's greeting).
func _play(order: String) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var state := CharacterState.new()
	state.family.family_id = FAMILY
	var levels: Dictionary[StringName, int] = {}
	var told: String = ""
	for event: String in order:
		match event:
			"L", "O", "U":
				var skill_id: StringName = &"dodge" if event == "U" else _question.skill_id
				var before: int = levels.get(skill_id, 0)
				levels[skill_id] = before + 3
				if _question.asks(state, TRAINER if event == "O" else MASTER, skill_id, before, before + 3):
					state.marks[_question.asked_mark] = 1
					told += "问"
			"P":
				levels[_question.skill_id] = 5
			"S", "s", "x":
				if _question.answers(state, TRAINER if event == "x" else _question.answerer_id):
					state.marks[_question.answered_mark] = 1
					told += "空" if _question.answer_for(event == "S") == _question.answer_missed else "答"
			"E", "e":
				if _question.echoes(state, &"liuh-ken" if event == "e" else _question.echo_skill_id):
					state.marks[_question.echoed_mark] = 1
					told += "响"
			"G":
				var facts := ScriptedAct.Facts.new()
				facts.marks = state.marks
				facts.holds = func(entry: JournalEntryDefinition) -> bool: return JournalLog.holds(entry, state, {}, {})
				var act: ScriptedAct = catalog.npc(MASTER).talk().choose_greeting(state.gender, state.affiliation.class_id, Callable(), facts)
				if act != null:
					for step: ScriptedAct.Step in act.steps:
						if step.kind == ScriptedAct.Kind.MARK:
							state.marks[step.flag] = 1
						elif step.line != null and step.line.text == BACK:
							told += "着"
			"Q":
				state.family.family_id = &""
			"K":
				state.family.family_id = OTHER_FAMILY
			"J":
				state.family.family_id = FAMILY
	return told


## The fight keeps a true count of the blows that missed and tells the echo once, after the
## beat's own line, to the one it was set for and for the school it was set for.
func _test_fight_record() -> void:
	var beats: Beats = Beats.new()
	var f: Beats.Fixtures.SchedulerFixture = beats._fixture(Beats._modern())
	Beats._learn(f.bindings[0], Beats.FONXAN)
	beats._npc_beats[Beats.ENEMY] = 2
	f.scheduler.set_echo(Beats.PLAYER, Beats.FONXAN, ECHO)
	beats._advance(f, 1.0)
	_check(f.scheduler.missed_count(Beats.ENEMY, Beats.PLAYER) == 0 and not f.scheduler.echo_told(), "nothing missed, nothing told before a blow")
	f.scheduler.choose_attack(beats._move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = beats._round(f)
	_check(f.scheduler.missed_count(Beats.ENEMY, Beats.PLAYER) == 2 and f.scheduler.missed_count(Beats.PLAYER, Beats.THIRD) == 0, "the enemy's two moves that missed are counted, at whom they were struck: %d" % f.scheduler.missed_count(Beats.ENEMY, Beats.PLAYER))
	var lines: Array[VisionLine] = _notes_of(round)
	var earned_at: int = -1
	var echoes: Array[int] = []
	for index: int in lines.size():
		if lines[index].template.begins_with("$N抢得一拍"):
			earned_at = index
		if lines[index].cue == VisionLine.CUE_ECHO:
			echoes.append(index)
	_check(echoes.size() == 1 and earned_at >= 0 and echoes[0] == earned_at + 1 and lines[echoes[0]].template == ECHO and lines[echoes[0]].actor_id == Beats.PLAYER, "the echo is told once, right after the beat's own line: %s" % [echoes])
	_check(f.scheduler.echo_told(), "and the fight says it was")
	f.scheduler.choose_attack(beats._move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var again: CombatSchedulerAdvanceResult = beats._round(f)
	_check(beats._notes(again, "抢得一拍（隙）") == 1 and not _notes_of(again).any(func(line: VisionLine) -> bool: return line.cue == VisionLine.CUE_ECHO), "the next beat won tells no echo")
	# Set for another school than the one that wins the beat: not told.
	var other: Beats.Fixtures.SchedulerFixture = beats._fixture(Beats._modern())
	Beats._learn(other.bindings[0], Beats.FONXAN)
	beats._npc_beats[Beats.ENEMY] = 2
	other.scheduler.set_echo(Beats.PLAYER, Beats.LIUH, ECHO)
	beats._advance(other, 1.0)
	other.scheduler.choose_attack(beats._move_with(other, CombatMoveTags.QUICK).action_id, other.bindings)
	var unheard: CombatSchedulerAdvanceResult = beats._round(other)
	_check(beats._notes(unheard, "抢得一拍（隙）") == 1 and not other.scheduler.echo_told(), "an echo set for another school is not this beat's")
	# None set: a fight as ever.
	var plain: Beats.Fixtures.SchedulerFixture = beats._fixture(Beats._modern())
	Beats._learn(plain.bindings[0], Beats.FONXAN)
	beats._advance(plain, 1.0)
	plain.scheduler.choose_attack(beats._move_with(plain, CombatMoveTags.QUICK).action_id, plain.bindings)
	_check(not _notes_of(beats._round(plain)).any(func(line: VisionLine) -> bool: return line.cue == VisionLine.CUE_ECHO) and not plain.scheduler.echo_told(), "no echo set, none told")
	BattlePace.manual_turns = false
	# The spar's summary carries the record; one it has no count for did not miss.
	var summary := CombatSparSummary.new()
	summary.missed[&"a"] = 2
	summary.missed[&"b"] = 0
	_check(summary.opponent_missed(&"a") and not summary.opponent_missed(&"b") and not summary.opponent_missed(&"c"), "the summary says who missed")


## The echo is nobody's speech: read as it is, with its cue for the screen.
func _test_narrated() -> void:
	var heard := VisionLine.new(ECHO, &"me")
	heard.cue = VisionLine.CUE_ECHO
	var cast := BattlePresentationProjection.new()
	var told: Array[BattleNarrationLine] = BattleNarrator.seen([heard], cast)
	_check(told.size() == 1 and told[0].cue == BattleNarrationLine.CUE_ECHO and told[0].text == ECHO and told[0].actor_id == &"me", "the echo is read as written, cued: %s" % [told[0].text if not told.is_empty() else ""])


## The lesson that first gives 基本剑法 ends with the question, however it was taken; never again.
func _test_asked() -> void:
	_check(_state.family.family_id == FAMILY, "the fixture is 柳淳风's disciple")
	# One lesson by itself.
	_ready_for(&"sword", 0, 40)
	_school.request_learn(&"sword")
	_check(_state.skills.raw_level(&"sword") > 0 and _school.last_lines.back() == "柳淳风说道：" + ASK and _asked(), "a first lesson taken by itself ends with the question: %s" % [_school.last_lines])
	_school.request_learn(&"sword")
	_check(not _school.last_lines.any(func(line: String) -> bool: return line.contains(ASK)), "the next lesson does not")
	# A run of lessons (快结算): told last, once.
	_forget()
	_ready_for(&"sword", 0, 40)
	var run: PlayerTrainingRun = _run(4, 40)
	var texts: Array[String] = ColoredLine.texts(run.lines)
	_check(texts.back() == "柳淳风说道：" + ASK and texts.count(texts.back()) == 1 and _asked(), "a run that first gives it ends with the question: %s" % [texts])
	_check(_log().contains(ASK), "and the log keeps it")
	var more: PlayerTrainingRun = _run(6, 40)
	_check(not ColoredLine.texts(more.lines).any(func(line: String) -> bool: return line.contains(ASK)), "a later run does not")
	# One who knew it already is not asked (an old save).
	_forget()
	_ready_for(&"sword", 3, 40)
	_check(not ColoredLine.texts(_run(5, 40).lines).any(func(line: String) -> bool: return line.contains(ASK)) and not _asked(), "基本剑法 known already: never asked")
	# Along a road of the 修炼帖: the question is the master's one word on that run.
	_forget()
	for skill_id: StringName in _school.teachable_skills():
		_state.skills.set_raw_level(skill_id, 0)
		_state.skills.set_learned_progress(skill_id, 0)
	_ready_for(&"sword", 0, 200)
	var road: TrainingPlan = null
	for plan: TrainingPlan in _school.training_plans():
		if plan.member(&"sword") != null and plan.moves(plan.member(&"sword")):
			road = plan
			break
	if _check(road != null, "a road that raises 基本剑法 is offered"):
		var walked := PlayerPlanRun.new(_session, _school, road, road.first_target(3), 200)
		while walked.step():
			if walked.resting():
				walked.cancel()
		walked.finish()
		var said: Array[String] = ColoredLine.texts(walked.lines).filter(func(line: String) -> bool: return line.begins_with("柳淳风说道："))
		_check(_state.skills.raw_level(&"sword") > 0 and said == (["柳淳风说道：" + ASK] as Array[String]) and ColoredLine.texts(walked.lines).back() == said[0] and _asked(), "a road's run says the question, last, and no other word: %s" % [said])
	# Another's lesson in another skill asks nothing.
	_forget()
	_ready_for(&"dodge", 0, 40)
	_school.request_learn(&"dodge")
	_check(not _asked() and not _school.word_due(), "a first lesson in another skill asks nothing")


## A spar with the 武馆弟子 after the question: he answers on the spot by the spar's own record,
## whoever won, once.
func _test_answered(tree: SceneTree) -> void:
	_forget()
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.school2", &"snow.school2.trainee.6")
	await tree.physics_frame
	await tree.physics_frame
	# Not asked yet: a spar is a spar.
	var before: CombatSparSummary = _spar(map)
	_check(before != null and before.missed.has(TRAINEE) and not _answered(), "a spar before the question is answered with nothing; its blows that missed are counted all the same")
	_state.marks[_question.asked_mark] = 1 # TEST-ONLY: as _test_asked() left it
	var seen: Dictionary[bool, bool] = {}
	for bout: int in 40:
		_hud.message_log.clear()
		var summary: CombatSparSummary = _spar(map)
		if not _check(summary != null and _answered(), "the first spar after it is answered, whoever won"):
			break
		var missed: bool = summary.opponent_missed(TRAINEE)
		var line: String = "武馆弟子说道：" + (_question.answer_missed if missed else _question.answer)
		var added: String = _log()
		_check_once(added.contains(line) and not added.contains(_question.answer if missed else _question.answer_missed), "by the spar's own record (%s): %s" % ["a blow of his missed" if missed else "none missed", added])
		seen[missed] = true
		_hud.message_log.clear()
		_spar(map)
		_check_once(not _log().contains("师父又问这个"), "the next spar is answered with nothing more")
		if seen.size() == 2:
			break
		_state.marks.erase(_question.answered_mark) # TEST-ONLY: to hear the other answer too
	_check(seen.size() == 2, "both answers were heard, each by its record: %s" % [seen.keys()])
	# Of another family now: no fellow disciple's answer.
	_state.marks.erase(_question.answered_mark)
	_state.family.family_id = OTHER_FAMILY # TEST-ONLY
	_spar(map)
	_check(not _answered(), "one who left the family is not answered")
	_state.family.family_id = FAMILY


## After the answer, the first beat 封山剑法 wins in a fight tells the echo, once in a life.
func _test_echoed(tree: SceneTree) -> void:
	_state.marks[_question.asked_mark] = 1 # TEST-ONLY, as the two tests before left them
	_state.marks[_question.answered_mark] = 1
	_state.marks.erase(_question.echoed_mark)
	var map: WorldMapController = _session.active_map() as WorldMapController
	# TEST-ONLY: a 封山 swordsman nobody here can touch, who hits nobody (so the fight lasts).
	for skill_id: StringName in [&"dodge", &"parry"]:
		_state.skills.set_raw_level(skill_id, 300)
	_state.skills.set_raw_level(&"sword", 1)
	_state.skills.set_raw_level(&"fonxansword", 1)
	_state.skills.set_raw_level(&"force", 30)
	_state.skills.set_raw_level(&"fonxanforce", 30)
	_state.skills.map_skill(&"force", &"fonxanforce")
	var blade: StringName = map.floor_items.give_new_item_to_player(&"es2:obj/longsword")
	_check(OldPine.wield(map, blade).succeeded, "a sword in the hand")
	# Bare-handed, the school is not 封山剑法's: a beat (none here) would not be its echo.
	_state.skills.map_skill(&"sword", &"fonxansword")
	await tree.physics_frame
	var told: int = 0
	for bout: int in 30:
		var events: Array[CombatSchedulerEvent] = []
		_spar(map, events)
		for event: CombatSchedulerEvent in events:
			if event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null:
				for line: VisionLine in event.chat.lines():
					if line.cue == VisionLine.CUE_ECHO and line.template == ECHO:
						told += 1
		if told > 0:
			break
	_check(told == 1 and _state.marks.get(_question.echoed_mark, 0) == 1, "the first beat 封山剑法 won tells the echo and keeps its mark: %d" % told)
	var after: int = 0
	var earned: int = 0
	for bout: int in 30:
		if earned > 0:
			break
		var events: Array[CombatSchedulerEvent] = []
		_spar(map, events)
		for event: CombatSchedulerEvent in events:
			if event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null:
				for line: VisionLine in event.chat.lines():
					after += 1 if line.cue == VisionLine.CUE_ECHO else 0
					earned += 1 if line.template.begins_with("$N抢得一拍") else 0
	_check(after == 0 and earned > 0, "beats won afterwards (%d) tell none" % earned)
	OldPine.unwield(map, blade)


## Back by 柳淳风 after the echo: 「问着了？」, once.
func _test_back(tree: SceneTree) -> void:
	_state.marks.erase(BACK_MARK)
	_state.marks.erase(_question.echoed_mark)
	_check(not await _meets_master(tree), "before the echo he asks nothing")
	_state.marks[_question.echoed_mark] = 1 # TEST-ONLY, as _test_echoed() left it
	_state.family.family_id = OTHER_FAMILY # TEST-ONLY
	_check(not await _meets_master(tree), "nor of one who left the family")
	_state.family.family_id = FAMILY
	_check(await _meets_master(tree) and _state.marks.get(BACK_MARK, 0) == 1, "after it, back by him: 问着了？")
	_check(not await _meets_master(tree), "and not a second time")


## Walks into 柳淳风's hall and stands by him a while: whether he said 「问着了？」.
func _meets_master(tree: SceneTree) -> bool:
	# Out to the court and in again: a greeting answers an arrival.
	_session.set_process(true)
	MapPlaces.enter(_session, &"snow.school2", &"snow.school2.trainee.6")
	for frame: int in 4:
		await tree.physics_frame
		await tree.process_frame
	_hud.message_log.clear()
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(&"snow.schoolhall.master.1")
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, &"snow.schoolhall", marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			break
	for frame: int in 180:
		await tree.physics_frame
		await tree.process_frame
	_session.set_process(false)
	return _log().contains("柳淳风说道：" + BACK)


## A spar with the 武馆弟子 fought to its end: its summary (and its fight's events).
func _spar(map: WorldMapController, events: Array[CombatSchedulerEvent] = []) -> CombatSparSummary:
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	# TEST-ONLY: both on their feet.
	for state: CharacterState in [_state, map.find_resident_npc(TRAINEE).character_state]:
		for resource: CharacterResourceState in [state.essence, state.vitality, state.spirit]:
			resource.effective = resource.maximum
			resource.current = resource.maximum
	map.select_npc(TRAINEE)
	map.spar_selected()
	if not coordinator.has_active_encounter():
		_check_once(false, "the trainee accepts the spar")
		return null
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 400:
		events.append_array(coordinator.advance_scheduler(1.0).events())
		rounds += 1
	var receipt: CombatEncounterCompletionResult = coordinator.last_completion()
	_check_once(not coordinator.has_active_encounter() and receipt != null and receipt.terminal_result.kind == CombatEncounterResultKind.Value.SPAR_CONCLUDED, "the spar ends")
	_hud.life_overlay.go_on()
	return coordinator.spar_summary(receipt.encounter_id)


func _log() -> String:
	return "\n".join(_hud.message_log.log_lines())


func _notes_of(result: CombatSchedulerAdvanceResult) -> Array[VisionLine]:
	var lines: Array[VisionLine] = []
	for event: CombatSchedulerEvent in result.events():
		if event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null:
			lines.append_array(event.chat.lines())
	return lines


func _asked() -> bool:
	return _state.marks.get(_question.asked_mark, 0) == 1


func _answered() -> bool:
	return _state.marks.get(_question.answered_mark, 0) == 1


## TEST-ONLY: as one who never heard any of it.
func _forget() -> void:
	for mark: String in [_question.asked_mark, _question.answered_mark, _question.echoed_mark, BACK_MARK]:
		_state.marks.erase(mark)


func _check_once(ok: bool, label: String) -> void:
	if not ok and not _failures.has("school question: " + label):
		_failures.append("school question: " + label)


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("school question: " + label)
	return ok
