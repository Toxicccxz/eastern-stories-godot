extends RefCounted

## One who is knocked down in the middle of something (DECISIONS「等的时候倒下」「倒下的人醒来再读」), with the
## game's own feel and day length:
## - By the lake on the day of the last battle, poisoned and with nothing left to drink, the player falls
##   before night does: the night has not been waited for (neither 下了决战 nor 能灭它, none of what it
##   brings, no 鬼卒). They come to once, not again and again, read how far it got, and wait again: this
##   time the night is theirs.
## - Caught in the 御花园 at night, poisoned: they come to outside the 午门 in the morning, not among the
##   guards.
## - 晚月庄's changing room: a man kicked out senseless reads 阮欣郁's three lines once he is up, each once
##   in 消息.
## - Acts of the suite's own: what comes after a wait is not theirs who fell in it; begun again in the very
##   hour it waits for, it goes straight on. A few words are read the same way when what they cost knocks
##   the player down; one whom it kills has them in 消息 only.

const MapPlaces := preload("res://tests/support/map_places.gd")
const FinaleA := preload("res://tests/runtime/story_finale_a_test.gd")
const Watch := preload("res://tests/runtime/imperial_watch_test.gd")
const Quarters := preload("res://tests/runtime/latemoon_quarters_test.gd")
const GAVE_WAY: String = "还没等到时候，你先支撑不住，倒了下去。"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	for scene: Callable in [_lakeside, _garden, _changing_room]:
		TestDay.use()
		TestFeel.restore()
		await scene.call(tree)
	TestFeel.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _lakeside(tree: SceneTree) -> void:
	var suite := FinaleA.new()
	var session: WorldSessionController = await suite._session(tree)
	suite._ledger(session, "self", "expose", false, [])
	var lake: WorldMapController = await suite._to_lake(tree, session)
	await suite._beats(tree, session, 8)
	TestFeel.use()
	var hud: SharedGameplayUI = session.shared_ui()
	var state: CharacterState = session.player_runtime().state
	var saves: Array[int] = [0]
	session.keep_save_requested.connect(func() -> void: saves[0] += 1)
	session.day_clock().set_day_seconds(43200) # TEST-ONLY: noon
	_weaken(state)
	var from: int = hud.log_lines().size()
	await _wait_for_night(tree, suite, lake, hud)
	_check(_life(session) == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and saves[0] == 1, "poisoned, the player falls before night does (%d)" % _life(session))
	_check(not state.marks.has("下了决战") and not state.marks.has("能灭它"), "the night is not theirs: neither 下了决战 nor 能灭它")
	var said: Array[String] = hud.log_lines().slice(from)
	_check(not _said(said, "黑冰从湖心裂开") and not _said(said, "没人守") and not _said(said, "划到湖心"), "nor what it brings: %s" % [said])
	_check(suite._first(session, FinaleA.LAKESIDE, &"native.npc.hell_runner_finale") == null, "nor the 鬼卒")
	var cadence: PlayerRecoveryCadence = session.player_recovery_cadence()
	_check(cadence.accumulated_seconds < cadence.pulse_seconds, "nothing of the wait is left over for when they wake: %.0f s" % cadence.accumulated_seconds)
	var falls: Array[int] = await _come_to(tree, session, 120)
	_check(_life(session) == CharacterRuntimeLifeStatus.Value.ACTIVE and falls[0] == 0, "up again, and they stay up (%d falls)" % falls[0])
	_read(hud, ["你在岸边坐下", GAVE_WAY], from, "how far it got")
	# Once more, the poison gone.
	_strengthen(state)
	await _wait_for_night(tree, suite, lake, hud)
	_check(session.day_phase_id() == &"midnight" and state.marks.get("下了决战", 0) == 1 and saves[0] == 2, "waited again: night, and it is theirs (%s, %s)" % [session.day_phase_id(), state.marks.get("下了决战", 0)])
	_check(suite._first(session, FinaleA.LAKESIDE, &"native.npc.hell_runner_finale") != null, "the 鬼卒 up out of the ice, nobody there to keep the shore")
	_check(_said(TestFeel.read_pages(hud.dialogue_box), "黑冰从湖心裂开"), "told as it happens")
	session.free()
	await tree.process_frame


## Acts of the suite's own, on the player where they stand.
func _own_acts(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var hud: SharedGameplayUI = session.shared_ui()
	var map := session.active_map() as WorldMapController
	var act: ScriptedAct = _act([{"mark": "坐下了"}, {"line": "你坐下来等。\n"}, {"until_phase": ["dawn"]}, {"line": "天亮了。\n"}, {"mark": "等到了"}])
	session.day_clock().set_day_seconds(43200) # TEST-ONLY: noon
	for poisoned: bool in [true, false]:
		if poisoned:
			_weaken(state)
		else:
			_strengthen(state)
		var from: int = hud.log_lines().size()
		map.acts.run(act, null, func(_n: int) -> int: return 0)
		if poisoned:
			_check(_life(session) == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and state.marks.has("坐下了") and not state.marks.has("等到了"), "what came before the wait stands, what comes after it does not")
			await _come_to(tree, session, 0)
			_read(hud, ["你坐下来等。", GAVE_WAY], from, "the suite's act")
		else:
			_check(session.day_phase_id() == &"dawn" and state.marks.has("等到了"), "begun again at dawn, there is nothing to wait for: straight on")
			_read(hud, ["你坐下来等。", "天亮了。"], from, "the suite's act again")
	# A few words, no more than a glance, and what they cost.
	act = _act([{"line": "你用力推了一把。\n"}, {"damage": {"kee": 60}}])
	var before: int = hud.log_lines().size()
	map.acts.run(act, null, func(_n: int) -> int: return 0)
	_check(not hud.dialogue_box.is_open(), "one who has the strength does not stop for a glance's worth of words")
	state.vitality = CharacterResourceState.new(50, 5000, 5000)
	before = hud.log_lines().size()
	map.acts.run(act, null, func(_n: int) -> int: return 0)
	_check(_life(session) == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "one who has not falls")
	await _come_to(tree, session, 0)
	_read(hud, ["你用力推了一把。"], before, "what knocked them down")
	# And one it kills.
	_strengthen(state)
	state.vitality = CharacterResourceState.new(50, 50, 5000)
	before = hud.log_lines().size()
	map.acts.run(_act([{"line": "石头砸了下来。\n"}, {"hurt": {"kee": {"base": 60, "random": 0}}}]), null, func(_n: int) -> int: return 0)
	_check(session.player_life_flow().phase == PlayerLifeFlow.Phase.DEATH_SEQUENCE and _said(hud.log_lines().slice(before), "石头砸了下来。"), "a blow that kills: the words are in 消息")
	session.set_process(true)
	for frame: int in 5:
		await tree.process_frame
	session.continue_after_death()
	for frame: int in 60:
		await tree.process_frame
	_check(state.ghost and not hud.dialogue_box.is_open(), "and are not read out to a ghost in 阴间 (%s)" % [TestFeel.read_pages(hud.dialogue_box)])


func _act(steps: Array) -> ScriptedAct:
	var refused: Array[String] = []
	var act: ScriptedAct = ScriptedAct.from_record(ContentRecordReader.new({"steps": steps}, "test", refused))
	_check(refused.is_empty(), "the act reads: %s" % [refused])
	return act


func _garden(tree: SceneTree) -> void:
	var suite := Watch.new()
	var session: WorldSessionController = await suite._session(tree)
	StoryFixtures.chapter8_done(session, false)
	session.record_journal()
	session.wait_until_phase([&"night"])
	var garden: WorldMapController = MapPlaces.enter(session, &"imperial.garden", &"imperial.garden.lanes_arrival") # TEST-ONLY
	await suite._settle(tree)
	var state: CharacterState = session.player_runtime().state
	var guard: NpcRuntimeState = suite._first(session, &"imperial.garden", Watch.GARDEN_GUARD)
	if not _check(guard != null, "the garden's guard is on his round"):
		session.free()
		return
	var body: WorldCharacterBody2D = garden.npcs.runtime_body_for_character(guard.character_id)
	garden.npc_life.npc_walker().cancel(guard.character_id)
	body.facing = Vector2.DOWN
	garden.runtime_player_body().global_position = body.global_position + Vector2(0, 80) # TEST-ONLY: in front of him
	await suite._settle(tree)
	_weaken(state)
	garden.watches.tick(2.0)
	await suite._settle(tree)
	_check(state.marks.get("被禁军拿过", 0) == 1 and _life(session) == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and session.day_phase_id() == &"dawn", "caught, and down before the morning (%d, %s)" % [_life(session), session.day_phase_id()])
	_check(session.player_runtime().world_location().zone_id == &"city.wumen" and session.active_map_id() == &"city.main", "outside the 午门, where the guards put them out: %s" % session.player_runtime().world_location().zone_id)
	await _come_to(tree, session, 0)
	_check(_life(session) == CharacterRuntimeLifeStatus.Value.ACTIVE and session.active_map().runtime_player_body().player_controlled, "and there they come to")
	session.free()
	await tree.process_frame


func _changing_room(tree: SceneTree) -> void:
	var suite := Quarters.new()
	var session: WorldSessionController = await suite._session(tree, CharacterState.GENDER_MALE)
	session.handoff_to(&"latemoon.manor", &"latemoon.room.flower1", &"latemoon.room.flower1", Quarters.KICKED_OUT)
	var map := session.active_map() as WorldMapController
	var hud: SharedGameplayUI = session.shared_ui()
	map.npc_life._advance_ambience(1.0)
	await MapPlaces.drive(tree, map, MapPlaces.door_spot(map, &"latemoon.room.flower1.door", &"latemoon.room.flower1"))
	map.open_door(&"latemoon.room.flower1.door")
	await MapPlaces.drive_to_zone(tree, map, &"latemoon.room.bathroom1")
	if _check(hud.is_asking(), "a man is asked first"):
		hud.confirm_prompt.confirm_button.pressed.emit()
	_check(session.player_runtime().world_location().zone_id == &"latemoon.room.bathroom1", "in the changing room: %s" % session.player_runtime().world_location().zone_id)
	await tree.physics_frame
	TestFeel.use()
	var state: CharacterState = session.player_runtime().state
	state.vitality = CharacterResourceState.new(50, 500, 500) # TEST-ONLY: her 100 kee knocks him out
	var from: int = hud.log_lines().size()
	var her: NpcRuntimeState = suite._npc(map, &"latemoon.npc.room.shinyu")
	map.place_player(&"latemoon.room.bathroom1", MapPlaces.spot(map, &"latemoon.room.bathroom1", map.runtime_body_for_character(her.character_id).global_position + Vector2(0, 50))) # TEST-ONLY: up to her
	session.set_process(true)
	for frame: int in 180:
		if _life(session) != CharacterRuntimeLifeStatus.Value.ACTIVE:
			break
		await tree.process_frame
	_check(_life(session) == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and session.player_runtime().world_location().zone_id == &"latemoon.room.flower1", "kicked out senseless (%d, %s): %s" % [_life(session), session.player_runtime().world_location().zone_id, hud.log_lines().slice(from)])
	await tree.process_frame
	_check(not hud.dialogue_box.is_open(), "nothing to read in the dark")
	await _come_to(tree, session, 0)
	_read(hud, ["喂! 兄台! 这不准男人进来!", "取出一把粉红色细粉", "往闯入者踢了出去"], from, "what 阮欣郁 said and did")
	await _own_acts(tree, session)
	session.free()
	await tree.process_frame


# --- the scene ---


## Nothing left to drink and a snake's poison: the player's sen gives out within some hours.
func _weaken(state: CharacterState) -> void:
	state.essence = CharacterResourceState.new(200, 200, 200)
	state.vitality = CharacterResourceState.new(200, 200, 200)
	state.spirit = CharacterResourceState.new(45, 200, 200)
	state.recovery.water = 0
	state.conditions.add_or_replace_duration(&"snake_poison", 30)


func _strengthen(state: CharacterState) -> void:
	state.essence = CharacterResourceState.new(5000, 5000, 5000)
	state.vitality = CharacterResourceState.new(5000, 5000, 5000)
	state.spirit = CharacterResourceState.new(5000, 5000, 5000)
	state.recovery.water = 400
	state.recovery.food = 400
	state.conditions.remove_condition(&"snake_poison")


func _wait_for_night(tree: SceneTree, suite: RefCounted, lake: WorldMapController, hud: SharedGameplayUI) -> void:
	lake.place_player(FinaleA.LAKESIDE, MapPlaces.service_spot(lake, &"village.lakeside.wait"))
	await suite._settle(tree)
	(lake.service(&"village.lakeside.wait") as ActService).interact()
	await suite._settle(tree)
	if _check(hud.is_asking() and hud.confirm_prompt.message.text.contains("等到天黑"), "等到天黑 asked first"):
		hud.confirm_prompt.confirm_button.pressed.emit()


## The game runs until the player is up again, and `frames` more; how often they fell again.
func _come_to(tree: SceneTree, session: WorldSessionController, frames: int) -> Array[int]:
	var falls: Array[int] = [0]
	session.set_process(true)
	for frame: int in 600:
		await tree.process_frame
		if _life(session) == CharacterRuntimeLifeStatus.Value.ACTIVE:
			break
	var was: int = _life(session)
	for frame: int in frames:
		await tree.process_frame
		if _life(session) != was and was == CharacterRuntimeLifeStatus.Value.ACTIVE:
			falls[0] += 1
		was = _life(session)
	session.set_process(false)
	await tree.process_frame
	await tree.process_frame
	return falls


## The player reads `expected` in the box, a page each, and 消息 has each of them once since `from`.
func _read(hud: SharedGameplayUI, expected: Array[String], from: int, label: String) -> void:
	var pages: Array[String] = TestFeel.read_pages(hud.dialogue_box)
	_check(pages.size() == expected.size() and range(pages.size()).all(func(index: int) -> bool: return pages[index].contains(expected[index])), "%s, read once they are up: %s" % [label, pages])
	var logged: Array[String] = hud.log_lines().slice(from)
	for text: String in expected:
		_check(logged.filter(func(line: String) -> bool: return line.contains(text)).size() == 1, "%s: once in 消息: %s" % [label, text])


func _life(session: WorldSessionController) -> CharacterRuntimeLifeStatus.Value:
	return session.player_runtime().life_status


func _said(lines: Array[String], part: String) -> bool:
	return lines.any(func(line: String) -> bool: return line.contains(part))


func _check(condition: bool, message: String) -> bool:
	_count += 1
	if not condition:
		_failures.append(message)
	return condition
