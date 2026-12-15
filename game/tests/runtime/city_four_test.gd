extends "res://tests/runtime/city_doors_test.gd"

## 京师·四地. Use real passages, the shared board and service prompts. The spar ladder
## has both isolated credit checks and a full run of nine real friendly fights.
const COURT: StringName = &"city.huguo"
const BOARD: StringName = &"city.jiaowu.contest"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree)
	await _temple(tree, session)
	await _prison(tree, session)
	session.free()
	await tree.process_frame
	session = await _session(tree)
	await _contest(tree, session)
	session.free()
	await tree.process_frame
	session = await _session(tree)
	await _bouts(tree, session)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _temple(tree: SceneTree, session: WorldSessionController) -> void:
	var map := await _enter(tree, session, &"city.street15", &"city.street15.huguo_return")
	_check(await MapPlaces.take_passage(tree, map, &"city.street15.north"), "山门")
	map = session.active_map()
	_check(map.map_id() == &"city.huguo_hall", "through the gate")
	if map.map_id() != &"city.huguo_hall":
		return
	var state: CharacterState = session.player_runtime().state
	var ui := session.shared_ui()
	var cash: int = _value(session)
	await _use(tree, map, &"city.huguo.offer", COURT)
	_check(cash == _value(session), "上香 takes no money")
	_check(await MapPlaces.drive_to_zone(tree, map, &"city.dadian"), "walk from the yard up to 大殿")
	var catalog := GameContent.catalog()
	var holds: Callable = session.quest_condition_test()
	var slips := catalog.available_readings("lots", state, holds)
	_check(slips.size() == 24, "24 fresh sticks: %d" % slips.size())
	state.journal["city.garden/visited"] = 1
	_check(catalog.available_readings("lots", state, holds).size() == slips.size() - 1, "no hint for an already visited garden")
	state.journal.erase("city.garden/visited")
	var stick: StringName = &"city.dadian.stick"
	if cash < 10:
		await _use(tree, map, stick, &"city.dadian", false)
		_check(await _choose(tree, ui, "求一支"), "ask without enough money")
		_close_box(ui)
		_check(_value(session) == cash and catalog.available_readings("lots", state, holds).size() == slips.size(), "no free reading")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.COIN, 300, &"000-lots")
	var before := _value(session)
	await _use(tree, map, stick, &"city.dadian", false)
	_check(await _choose(tree, ui, "放回去"), "decline a stick")
	_close_box(ui)
	_check(_value(session) == before, "no fee for declining")
	await _use(tree, map, stick, &"city.dadian", false)
	_check(await _choose(tree, ui, "求一支"), "draw a stick")
	_close_box(ui)
	await _round_trip(tree, session, "a paid stick")
	var left := catalog.available_readings("lots", state, holds)
	_check(_value(session) == before - 10 and left.size() == slips.size() - 1, "pay once and take one out")
	_check(await MapPlaces.take_passage(tree, map, &"city.huguo.east"), "side gate out")
	map = session.active_map()
	_check(session.player_runtime().world_location().zone_id == &"city.street16", "on 大栅栏")
	_check(await MapPlaces.take_passage(tree, map, &"city.street16.west"), "side gate in")
	map = session.active_map()
	_check(catalog.available_readings("lots", state, holds) == left, "going outside does not refill it")
	for slip: ReadingDefinition in left:
		slip.read(state)
	await _use(tree, map, stick, &"city.dadian", false)
	_check(await _choose(tree, ui, "求一支"), "ask when empty")
	_close_box(ui)
	_check(_value(session) == before - 10, "no fee for an empty cylinder")
	_check(await MapPlaces.take_passage(tree, map, &"city.huguo.south"), "main gate out")


func _prison(tree: SceneTree, session: WorldSessionController) -> void:
	var map := await _enter(tree, session, &"city.street13", &"city.street13.jail_return")
	_check(await MapPlaces.take_passage(tree, map, &"city.street13.south"), "jail door")
	map = session.active_map()
	var board := map.service(&"city.jail.bounty") as BountyService
	if board == null:
		_check(false, "second board")
		return
	var ui := session.shared_ui()
	var state: CharacterState = session.player_runtime().state
	_check(map.place_player(&"city.jail", MapPlaces.service_spot(map, &"city.jail.bounty")), "at the jail board")
	await _settle(tree)
	board.interact()
	_check(board.in_reach() and board.take(0), "take a posting in 京师")
	ui.dismiss_current_panel()
	var posting := session.bounties().taken()
	_check(posting != null and state.marks.has(WorldBounties.MARK_TAKEN), "one posting")
	await _use(tree, map, &"city.jail.ledger", &"city.jail")
	_check(_said(_recent(ui), "摇了摇头"), "no rank")
	state.marks["捐了官"] = 1
	state.marks["留下了举子的盘缠"] = 1
	await _use(tree, map, &"city.jail.ledger", &"city.jail")
	_check(_said(_recent(ui), "仍归隘口收管"), "rank, but the fugitive is not here")
	await _use(tree, map, &"city.jail.bars", &"city.jail")
	_check(_said(_recent(ui), "同道啊"), "kept the purse")
	_check(await MapPlaces.take_passage(tree, map, &"city.jail.north"), "back to the street")
	map = session.active_map()
	_check(map.place_player(&"city.street12", Vector2(895, 3816)), "under the notice")
	_check(await MapPlaces.drive_to_zone(tree, map, &"city.field"), "walk onto the empty ground")
	map = await _enter(tree, session, &"snow.mstreet4", &"snow.mstreet4.postoffice_return")
	var snow := map.service(&"snow.mstreet4.bounty") as BountyService
	_check(map.place_player(&"snow.mstreet4", MapPlaces.service_spot(map, &"snow.mstreet4.bounty")), "at the other board")
	await _settle(tree)
	snow.interact()
	_check(session.bounties().taken() != null and not snow.take(1) and snow.give_up() and session.bounties().taken() == null, "one shared board")
	ui.dismiss_current_panel()


func _enter_bout(tree: SceneTree, session: WorldSessionController) -> void:
	var map := await _enter(tree, session, &"city.jiaowu", &"city.jiaowu.ge_sheng.1")
	await _use(tree, map, BOARD, &"city.jiaowu", false)
	_check(await _choose(tree, session.shared_ui(), "领帖"), "enter at the board")
	_close_box(session.shared_ui())


func _contest(tree: SceneTree, session: WorldSessionController) -> void:
	var catalog := GameContent.catalog()
	var ladder := catalog.ladder
	var state := session.player_runtime().state
	var cash: int = _value(session)
	var experience := state.progression.combat_experience
	_check(ladder.rungs.size() == 9, "nine bouts")
	var rank: int = 0
	for rung: SparLadder.Rung in ladder.rungs:
		var id: StringName = rung.opponents[0]
		if rank == 0:
			_check(not ladder.win(state, id, catalog), "no credit before entering")
		await _enter_bout(tree, session)
		_check(ladder.invited(state, id) and ladder.current(state) == rung, "next opponent: %s" % id)
		_check(not ladder.win(state, &"city.npc.guard", catalog), "different person")
		for person: StringName in rung.opponents:
			_check(ladder.invited(state, person), "current incarnation: %s" % person)
		var skill := catalog.skill(rung.skill)
		var moves: CombatActionSet = skill.action_set()
		if moves == null and skill.kind == SkillDefinition.Kind.BASIC:
			moves = catalog.combat_actions().race_action_set(NpcCharacterStateFactory.HUMAN_RACE_ID)
		_check(moves != null and not moves.is_empty(), "a school to study: " + rung.key)
		if moves == null or moves.is_empty():
			return
		var action: StringName = moves.actions()[0].action_id
		var seen: int = MoveRecognition.times_seen(state, action)
		_check(ladder.win(state, id, catalog) and not ladder.win(state, id, catalog), "one victory")
		_check(MoveRecognition.times_seen(state, action) == seen + 1 and not ladder.invited(state, id), "one observation")
		_check(ladder.current(state) == rung, "must return to the board")
		_check(CodexContent._schools_seen(state, catalog).any(func(page: CodexContent.Entry) -> bool: return page.key == rung.victory()), "one notebook page")
		rank += 1
	await _enter_bout(tree, session)
	_check(ladder.current(state) == null and _value(session) == cash and state.progression.combat_experience == experience, "nine wins, no cash or XP from the board")
	var ui := session.shared_ui()
	var here := session.active_map() as WorldMapController
	await _use(tree, here, BOARD, &"city.jiaowu", false)
	_check(await _choose(tree, ui, "挑一个") and await _choose(tree, ui, "挂上「九帖登顶"), "wear a title")
	_close_box(ui)
	_check(session.player_runtime().facts.title == "九帖登顶", "new title")


func _bouts(tree: SceneTree, session: WorldSessionController) -> void:
	# Exercise the production selector, invitation consent and SPAR_CONCLUDED hook.
	var points: Array[StringName] = [
		&"snow.school2.trainee.1", &"cloud.biaoju.escort_runner.1", &"choyin.s_street1.piao_zhang.1",
		&"snow.school2.fist_trainer.1", &"snow.nyard.girl.1", &"cloud.biaoju.b_header.1",
		&"choyin.entrance.master.1", &"fanfang.hall.andun.1", &"fanfang.dojo.ronin_master.1",
	]
	var state := session.player_runtime().state
	var catalog := GameContent.catalog()
	var exam = preload("res://tests/runtime/story_chapter9_test.gd").new()
	exam._strong(state)
	var ladder := catalog.ladder
	var trainer := MapPlaces.npc_at(session, points[3])
	_check(not NpcSparConsent.decide(trainer, NpcSparConsent.Challenger.new()).accepted, "李火狮 still refuses an outsider")
	for i: int in points.size():
		var rung: SparLadder.Rung = ladder.rungs[i]
		var zone: StringName = StringName(String(points[i]).get_slice(".", 0) + "." + String(points[i]).get_slice(".", 1))
		await _enter_bout(tree, session)
		var map := await _enter(tree, session, zone, points[i])
		var npc := MapPlaces.npc_at(session, points[i])
		if i == 1:
			await _round_trip(tree, session, "a held invitation in the bureau")
		var on: bool = map != null and npc != null and npc.exists_in_map
		_check(on, "%s waiting in %s" % [rung.key, zone])
		if not on:
			return
		exam._heal(state)
		var at: Vector2 = map.runtime_body_for_character(npc.character_id).global_position
		_check(map.place_player(zone, MapPlaces.spot(map, zone, at + Vector2(0, 48), 75.0)), "next to " + rung.key)
		await _settle(tree)
		_check(map.select_npc(npc.character_id) and map.spar_consent(npc).accepted, "accept: " + rung.key)
		var other := npc.character_state
		for attempt: int in 5:
			var xp := state.progression.combat_experience
			var their_xp := other.progression.combat_experience
			var vigor := state.vitality.effective
			var theirs := other.vitality.effective
			_check(map.select_npc(npc.character_id) and map.selected_spar_risk() == WorldMapController.SparRisk.NONE, "a friendly invitation")
			var started: bool = map.spar_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED
			_check(started, "spar starts: " + rung.key)
			if not started:
				return
			exam._run(session)
			await _settle(tree)
			_check(state.progression.combat_experience == xp and other.progression.combat_experience == their_xp, "no experience on either side: " + rung.key)
			_check(state.vitality.effective == vigor and other.vitality.effective == theirs, "no lasting wounds: " + rung.key)
			if state.marks.has(rung.victory()):
				break
			_check(ladder.invited(state, npc.definition().definition_id), "may try again after losing")
			exam._heal(state)
			exam._heal(other)
		_check(state.marks.has(rung.victory()), "win on the actual map: " + rung.key)
		if not state.marks.has(rung.victory()):
			return
		if i == 1:
			await _round_trip(tree, session, "a won but unregistered bout")
			var restored := await _enter(tree, session, &"cloud.biaoju", points[i])
			_check(restored != null and npc.exists_in_map, "witness the win until the slip is delivered")
	await _enter_bout(tree, session)
	_check(ladder.current(state) == null, "nine real wins")
