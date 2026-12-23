extends RefCounted

## DECISIONS「存档只为要紧的事拒收」: a world the player can play is one that can be saved. Save and
## Continue share one check (OldPineWorldRestoreComposition); what it does not know refuses every
## save of the journey, and each new way of dying, ageing or leaving things about was once such a
## refusal. So this asks by the data, not by the case: everyone no room placed called and killed,
## every food that leaves something eaten to it, a bag with something in it leaving the player's hands,
## everyone the story calls over from another map come and gone, the player dead, older and renamed;
## after each the world is taken, written, read back and stood up again. Everyone the maps hold:
## always_saves_everyone_test.

const Values := preload("res://core/persistence/game_save_value_types.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const SaveCheck := preload("res://tests/support/save_check.gd")
const SILVER: StringName = &"es2:obj/money/silver"
## 紫罗鸳鸯荷包: a bag worth nothing, so drop.c destructs it.
const BAG: StringName = &"es2:d/choyin/npc/obj/silk_bag"
## 杀手令牌: a token that holds things; 京师守城兵 takes it and does away with it.
const TOKEN: StringName = &"es2:d/latemoon/room/npc/obj/token"
const GUARD: StringName = &"city.npc.guard"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = await SaveCheck.new_session(tree)
	_test_dead_with_no_fight_on(session)
	await _test_nobodys_rooms(tree, session)
	_test_a_bag_with_something_in_it(session)
	await _test_eaten_to_what_is_left(tree, session)
	await _test_called_from_another_map(tree, session)
	await _test_nobodys_things(tree, session) # Last: he sets on the player before long.
	session.free()
	await tree.process_frame
	await _test_player_after_a_death(tree)
	_test_what_still_refuses()
	return {"assertions": _count, "failures": _failures.duplicate()}


## Everyone no room placed, by whatever brings them: a spell's, a 修炼's, a raised corpse, every
## outlaw of the board. Each comes beside the player and dies there; the bodies are saved, and what
## they carried is still theirs after a Continue.
func _test_nobodys_rooms(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var me: StringName = session.player_runtime().character_id
	var brought: Array[StringName] = []
	var armed: Array[StringName] = []
	for definition: NpcDefinition in _definitions():
		var npc: NpcRuntimeState = null
		if definition.summoning() != null:
			npc = map.npcs.find_resident_npc(map.npcs.summon_beside(me, definition.definition_id))
		elif definition.conjuring() != null:
			npc = map.npcs.conjure_beside_player(definition.definition_id)
		elif definition.raising() != null:
			npc = map.npcs.raise_at(me, definition.definition_id, "流氓", map.location_for_zone(session.player_runtime().world_location().zone_id), map.runtime_player_body().global_position)
		elif definition.native_role() == NpcDefinition.ROLE_BOUNTY_TARGET:
			npc = map.npcs.bring_outlaw(definition.definition_id)
		else:
			continue
		if npc == null:
			_check(false, "%s did not come" % definition.definition_id)
			continue
		brought.append(definition.definition_id)
		var victim_id: StringName = npc.character_id
		var weapon: EquippedWeaponRef = npc.character_state.equipment.primary_weapon()
		SaveCheck.wound(session, npc)
		map.combat_lifecycle.fall_below_zero()
		if weapon != null and SaveCheck.corpse_of(session, victim_id) != null:
			armed.append(victim_id)
	map.npcs.dismiss_summoned() # TEST-ONLY: the fight they came into is over; one still standing leaves.
	_check(brought.size() >= 12 and not map.lifecycle_is_pending(), "each came and died: %s" % [brought])
	_check(armed.any(func(id: StringName) -> bool: return String(id).contains("native.npc.outlaw")), "an outlaw lies there with his weapon on him: %s" % [armed])
	_check_saves(session, "everyone no room placed, dead")
	var again: WorldSessionController = await _come_back(tree, session, "everyone no room placed, dead")
	if again == null:
		return
	for victim_id: StringName in armed:
		var corpse: CorpseState = SaveCheck.corpse_of(again, victim_id)
		var on_it: int = 0 if corpse == null else again.inventory_state().direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse.corpse_item_instance_id)).size()
		_check(on_it > 0, "%s lies there after Continue, their weapon on them (%d things)" % [victim_id, on_it])
	again.free()
	await tree.process_frame


## One of them dead of a wound or a poison with no fight on: no fight's end forgets them, and they
## stood in the way of every save from then on.
func _test_dead_with_no_fight_on(session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var bug: NpcRuntimeState = map.npcs.conjure_beside_player(&"common.npc.mind_bug")
	bug.set_flag(NpcDefinition.FLAG_HUNTS_PLAYER, false) # TEST-ONLY: it starts none
	_check_saves(session, "a 心魔 there")
	_check(SaveCheck.wound(session, bug), "wounded to death")
	map.combat_lifecycle.fall_below_zero()
	_check(bug.life_status == CharacterRuntimeLifeStatus.Value.DEAD and map.npcs.find_resident_npc(bug.character_id) != null and not session.combat_encounter_coordinator().has_active_encounter(), "dead with no fight on, and still known to the map")
	_check_saves(session, "a 心魔 dead with no fight on")


## Whoever the story calls over from a room on another map (潘军禅 has 颜违 come down into the 正厅, the
## 瓜地's 摘西瓜 the 瓜农 out of his hut) stands there until their own room's reset, or leaves for good from
## there: the journey is saved all the while. 颜违's coming used to stop every save until that reset, and
## his leaving from there, 盟主, for ever.
func _test_called_from_another_map(tree: SceneTree, session: WorldSessionController) -> void:
	var from_place: WorldLocationState = session.player_runtime().world_location()
	var routes: Array[Array] = _calls_across_maps()
	_check(routes.size() >= 5 and routes.any(func(route: Array) -> bool: return route[0] == &"waterfog.npc.elder7" and route[2] == &"waterfog.guildhall"), "who is called from another map: %s" % [routes])
	var called: Array[NpcRuntimeState] = []
	for route: Array in routes:
		var here: WorldMapController = _into(session, route[2])
		var home: WorldMapController = session.caught_up_map_of_zone(route[1])
		var comer: NpcRuntimeState = null if home == null else home.npcs.first_npc_in_zone(route[0], route[1], true)
		# As an act's `comes` does it (WorldMapActs).
		if here == null or comer == null or not session.bring_npc_onto(comer, home, here, route[2]) or not here.npcs.bring_beside_player(comer):
			_check(false, "%s did not come from %s to %s" % route)
			continue
		called.append(comer)
	_check_saves(session, "all of them away from home")
	var again: WorldSessionController = await _come_back(tree, session, "all of them away from home")
	if again != null:
		for npc: NpcRuntimeState in called:
			var there: NpcRuntimeState = again.resident_npc(npc.character_id)
			_check(there != null and there.exists_in_map and there.world_location().zone_id == npc.world_location().zone_id, "%s stands where the save had them" % npc.character_id)
		again.free()
		await tree.process_frame
	for npc: NpcRuntimeState in called:
		session.world_map_of(npc.world_location().map_id).npcs.leave_for_good(npc)
	_check_saves(session, "all of them gone for good from there")
	session.handoff_to(from_place.map_id, from_place.zone_id, from_place.combat_location_id, GameContent.catalog().map(from_place.map_id).entry_spawn_id)


## [who, the room they are called from, the room the act plays in] of every act in the data that calls
## someone over from another map: a person's own act plays where they live, or in its `npc_in`.
func _calls_across_maps() -> Array[Array]:
	var catalog: ContentCatalog = GameContent.catalog()
	var found: Array[Array] = []
	for spawn: NpcSpawnDefinition in catalog.spawns():
		var hooks: NpcHooks = catalog.npc(spawn.npc_definition_id).hooks()
		for call: NpcHooks.Call in ([] as Array[NpcHooks.Call]) if hooks == null else hooks.calls:
			_note_calls(call.act.steps, spawn.zone_id if call.act.npc_in.is_empty() else call.act.npc_in, found)
	for map: MapDefinition in catalog.maps():
		for service: ServiceDefinition in catalog.services_for_map(map.map_id):
			for act: ScriptedAct in ([] as Array[ScriptedAct]) if service.act == null else service.act.acts:
				_note_calls(act.steps, service.zone_id, found)
	return found


func _note_calls(steps: Array[ScriptedAct.Step], here: StringName, found: Array[Array]) -> void:
	for step: ScriptedAct.Step in steps:
		var route: Array = [step.npc_id, step.zone_id, here]
		if step.kind == ScriptedAct.Kind.COMES and MapPlaces.map_of(step.zone_id) != MapPlaces.map_of(here) and not found.has(route):
			found.append(route)
		for option: ScriptedAct.Option in step.options:
			_note_calls(option.steps, here, found)


## TEST-ONLY: the player in `zone_id`, wherever it lies.
func _into(session: WorldSessionController, zone_id: StringName) -> WorldMapController:
	var map_id: StringName = MapPlaces.map_of(zone_id)
	var map: WorldMapController = session.active_map() as WorldMapController
	if map.map_id() != map_id:
		var entry: StringName = GameContent.catalog().map(map_id).entry_spawn_id
		for portal: PortalDefinition in GameContent.catalog().portals():
			if portal.destination_map_id == map_id and portal.destination_spawn_point_id == entry:
				map = MapPlaces.enter(session, portal.destination_zone_id, entry)
				break
	return map if map.map_id() == map_id and map.place_player(zone_id, MapPlaces.zone_spot(map, zone_id)) else null


## An outlaw standing there as the journey is saved: he comes out again another day, so neither he nor
## what he carries is in the save. Saves from before 2026-12-23 kept his things, hanging on nobody: such
## a one comes back without them.
func _test_nobodys_things(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var outlaw: NpcRuntimeState = map.npcs.bring_outlaw(&"native.npc.outlaw.6")
	if outlaw == null:
		_check(false, "the outlaw did not come")
		return
	var his: Array[StringName] = session.inventory_state().direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, outlaw.character_id))
	_check(not his.is_empty(), "he comes armed: %s" % [his])
	_check_saves(session, "an outlaw standing there")
	var taken: OldPineWorldCaptureResult = OldPineWorldSaveCapture.new().capture(session, SaveCheck.PROFILE, SaveCheck.TAKEN_AT)
	var kept: Array = taken.snapshot.items.item_records.filter(func(record: NativeItemRecord) -> bool: return his.has(record.item_instance_id))
	_check(kept.is_empty(), "nothing of his in the save: %s" % [kept.map(func(record: NativeItemRecord) -> StringName: return record.item_definition_id)])
	# TEST-ONLY: the save as it was written before, his first thing in it still.
	var written: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(taken.snapshot).text)
	var thing: ItemInstance = session.item_instance_index().resolve(his[0])
	var records: Array = (written["items"] as Dictionary)["records"]
	var like: Dictionary = (records[0] as Dictionary).duplicate(true)
	like.merge({"item_instance_id": String(his[0]), "item_definition_id": String(thing.item_definition_id), "own_weight": str(session.inventory_state().own_weight(his[0])), "direct_parent": {"kind": "character", "endpoint_id": String(outlaw.character_id)}}, true)
	records.append(like)
	var read: GameSaveResult = GameSaveJsonCodec.decode(JSON.stringify(written))
	if not read.succeeded():
		_check(false, "the older save reads: %s %s" % [read.path, read.detail])
		return
	var checked: OldPineWorldRestoreResult = OldPineWorldRestoreComposition.prepare(read.snapshot)
	var stands: bool = checked.outcome == OldPineWorldRestoreResult.Outcome.SUCCESS
	_check(stands and checked.preparation.notes.any(func(note: String) -> bool: return note.contains(String(his[0]))), "an older save with his %s in it is taken, saying what was left out: %s" % [thing.item_definition_id, checked.preparation.notes if stands else [checked.path, checked.detail]])
	var built: OldPineWorldRestoreResult = OldPineWorldRestoreService.build_candidate(read.snapshot, tree.root)
	_check(built.succeeded() and built.candidate.activate_restore_candidate() and built.candidate.item_instance_index().resolve(his[0]) == null, "and stands up without it: %s %s" % [built.path, built.detail])
	if built.candidate != null:
		built.candidate.set_process(false)
		await tree.process_frame
		_check_saves(built.candidate, "saved again from there")
		built.candidate.free()
		await tree.process_frame


## DECISIONS「袋里的东西不跟着没」: a bag with something in it that would be done away with (worth nothing
## and dropped; given to someone who destroys it; taken by the story) used to leave that something in
## a bag that was not there, and no save after it.
func _test_a_bag_with_something_in_it(session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var bag: StringName = map.give_new_item_to_player(BAG)
	_check(map.drop_destroys(bag), "an empty 荷包 is worth nothing: dropped, it is gone")
	var silver: StringName = map.give_new_item_to_player(SILVER)
	var had: int = _silver(session, _hands(session))
	_check(map.put_in_carried_container(silver, 0, bag).outcome == ItemHandlingResult.Outcome.DONE and _silver(session, _in(bag)) == had, "silver in it: %d" % had)
	_check(not map.drop_destroys(bag), "it is worth what it holds: the 背包 does not ask")
	var dropped: ItemHandlingResult = map.drop_item(bag)
	_check(dropped.outcome == ItemHandlingResult.Outcome.DONE and not dropped.destroyed and map.floor_items.floor_item_ids().has(bag) and _silver(session, _in(bag)) == had, "dropped it lies there with the silver in it: %s" % [dropped.lines])
	_check_saves(session, "a 荷包 with silver in it dropped")
	_check(map.floor_items.select_floor_item(bag) and map.floor_items.take_selected_floor_item() == FloorItemPickup.Outcome.TAKEN and _silver(session, _in(bag)) == had, "taken up again with what is in it")

	# Given to 京师守城兵, who does away with a 令牌 (TEST-ONLY: he is not on this map).
	var guard: NpcRuntimeState = null
	for npc: NpcRuntimeState in session.world_npcs():
		if NpcDefinition.unnamed_id(npc.definition().definition_id) == GUARD:
			guard = npc
			break
	if guard == null:
		_check(false, "京师守城兵 is not there")
		return
	var token: StringName = map.give_new_item_to_player(TOKEN)
	silver = map.give_new_item_to_player(SILVER)
	had = _silver(session, _hands(session))
	_check(map.put_in_carried_container(silver, 0, token).outcome == ItemHandlingResult.Outcome.DONE and _silver(session, _hands(session)) == 0, "silver in the 令牌")
	var given: ItemHandlingResult = ItemHandlingService.give(session.player_runtime(), guard, true, token, 0, map.floor_items.item_authorities(), ScriptedWorldInteractionRandomSource.new([0]))
	_check(given.outcome == ItemHandlingResult.Outcome.DONE and session.item_instance_index().resolve(token) == null and given.lines.has("你先把杀手令牌里的东西取了出来。"), "the 令牌 given and gone, and told what was done first: %s" % [given.lines])
	_check(_silver(session, _hands(session)) == had, "the silver is in the hands: %d of %d" % [_silver(session, _hands(session)), had])
	_check_saves(session, "a 令牌 with silver in it given")

	# Taken by the story (an act's `take`, an answer's `takes`).
	token = map.give_new_item_to_player(TOKEN)
	_check(map.put_in_carried_container(_stack(session, SILVER), 0, token).outcome == ItemHandlingResult.Outcome.DONE, "silver in another")
	var before: int = session.shared_ui().log_lines().size()
	map.acts.take_from_player(TOKEN)
	_check(session.item_instance_index().resolve(token) == null and _silver(session, _hands(session)) == had, "taken by the story: gone, and the silver in the hands")
	_check(session.shared_ui().log_lines().slice(before) == ["你先把杀手令牌里的东西取了出来。"], "and the player is told: %s" % [session.shared_ui().log_lines().slice(before)])
	map.give_new_item_to_player(TOKEN)
	before = session.shared_ui().log_lines().size()
	map.acts.take_from_player(TOKEN)
	_check(session.shared_ui().log_lines().size() == before, "an empty one taken: nothing to tell")
	_check_saves(session, "a 令牌 with silver in it taken")


func _in(container: StringName) -> ContainmentEndpoint:
	return ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, container)


func _stack(session: WorldSessionController, definition_id: StringName, at: ContainmentEndpoint = null) -> StringName:
	for id: StringName in session.inventory_state().direct_children(_hands(session) if at == null else at):
		if session.item_instance_index().resolve(id).item_definition_id == definition_id:
			return id
	return &""


func _silver(session: WorldSessionController, at: ContainmentEndpoint) -> int:
	var id: StringName = _stack(session, SILVER, at)
	return 0 if id.is_empty() else session.stack_collection().stack_state(id).amount


## Every food someone carries that leaves something (厨子's 烤山猪肉): stolen off them alive and eaten,
## then one looted off their body. The bone is still what they were made with.
func _test_eaten_to_what_is_left(tree: SceneTree, session: WorldSessionController) -> void:
	var tried: Array[StringName] = []
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			var kind: StringName = NpcDefinition.unnamed_id(npc.definition().definition_id)
			var food: StringName = _leaving_food(session, ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, npc.character_id))
			if food.is_empty() or tried.has(kind) or not npc.exists_in_map:
				continue
			tried.append(kind)
			_check(map.thefts._take(npc, food) and _eat_up(session, food), "%s: the food stolen and eaten up" % kind) # TEST-ONLY: steal.c's 得手
			_check_saves(session, "%s: their food stolen and eaten, they are alive" % kind)
			session.advance_room_resets(1801.0)
			_check_saves(session, "%s: the same after the room's reset" % kind)
			var broken: StringName = food
			_check(session.item_instance_index().transmute(broken, ItemContentDefinition.broken_id(session.item_instance_index().resolve(broken).item_definition_id)) if _breaks(session, broken) else true, "%s: what it leaves, broken" % kind) # TEST-ONLY
			_check_saves(session, "%s: what it left broken too" % kind)
			map.drop_item(food)
			for left: NpcRuntimeState in map.npc_runtimes():
				if NpcDefinition.unnamed_id(left.definition().definition_id) == kind:
					SaveCheck.wound(session, left)
			map.combat_lifecycle.fall_below_zero()
			session.advance_room_resets(1801.0) # A new one, with a food of their own.
			for fresh: NpcRuntimeState in map.npc_runtimes():
				if NpcDefinition.unnamed_id(fresh.definition().definition_id) != kind or not SaveCheck.wound(session, fresh):
					continue
				map.combat_lifecycle.fall_below_zero()
				var corpse: CorpseState = SaveCheck.corpse_of(session, fresh.character_id)
				var looted: StringName = &"" if corpse == null else _leaving_food(session, ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse.corpse_item_instance_id))
				var taken: CorpseContentTransferResult = null if looted.is_empty() else CorpseContentTransferService.transfer_out(corpse, session.inventory_state(), looted, InventoryTransferDestination.new(_hands(session), true, true, session.player_runtime().maximum_encumbrance))
				_check(taken != null and taken.succeeded and _eat_up(session, looted), "%s: the food looted off their body and eaten up" % kind)
				_check_saves(session, "%s: their food looted and eaten, they are dead" % kind)
				map.drop_item(looted)
				break
	_check(tried.has(&"chuenyu.npc.cook"), "whoever carries a food that leaves something: %s" % [tried])
	await _check_comes_back(tree, session, "eaten to what is left")


## The player killed with something on them, back to life, a year older, then under a 法名: their old
## body lies where it fell as it was, and every step of the way is saved and read back. With
## pacing.json's death and ages (the runner turns both off).
func _test_player_after_a_death(tree: SceneTree) -> void:
	TestDeath.use()
	TestAging.use()
	var session: WorldSessionController = await SaveCheck.new_session(tree)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.progression.combat_experience = 3990
	(session.active_map() as WorldMapController).give_new_item_to_player(&"es2:obj/money/silver")
	_check_saves(session, "alive")
	player.state.vitality.effective = -1 # TEST-ONLY: a mortal wound
	(session.active_map() as WorldMapController).player_fall_below_zero()
	await tree.physics_frame
	session.continue_after_death()
	await tree.physics_frame
	session.request_reincarnation()
	for frame: int in 12:
		session._process(0.1)
		await tree.physics_frame
	var corpse: CorpseState = SaveCheck.corpse_of(session, player.character_id)
	_check(not player.state.ghost and player.facts.age == 14 and corpse != null and corpse.victim_age == 14, "dead once, alive again, the old body where it fell")
	if corpse == null:
		session.free()
		return
	_check_saves(session, "back to life")
	player.state.progression.combat_experience = 4000
	session.grow_player_up()
	_check(player.facts.age == 15 and corpse.victim_age == 14, "a year older than their body")
	_check_saves(session, "a year older")
	player.take_name("空雪")
	_check(corpse.victim_display_name != player.facts.display_name, "under another name than their body's")
	_check_saves(session, "剃度")
	var again: WorldSessionController = await _come_back(tree, session, "older and renamed")
	if again != null:
		var lying: CorpseState = SaveCheck.corpse_of(again, player.character_id)
		_check(lying != null and lying.victim_age == 14 and lying.victim_display_name == corpse.victim_display_name and again.player_runtime().facts.age == 15 and again.player_runtime().facts.display_name == "空雪", "Continue: the body as it was, the player as they are")
		again.free()
	session.free()
	await tree.process_frame
	TestAging.restore()
	TestDeath.restore()


## The other side of the line: a body that is not its victim's is refused, and the failure names the
## fact and both values.
func _test_what_still_refuses() -> void:
	var player := Values.PlayerRuntimeSnapshot.new()
	var corpse := Values.CorpseSnapshot.new(&"c", &"player", "凌雪", CharacterState.GENDER_FEMALE, 14, CorpseState.Stage.FRESH, 100000)
	player.identity = Values.PlayerIdentitySnapshot.new("空雪", "普通百姓", 15, &"human")
	player.body_facts = Values.PlayerBodySnapshot.new(50000, 100000)
	player.character.gender = CharacterState.GENDER_FEMALE
	_check(OldPineWorldRestoreComposition._victim_fault(corpse, 50000, player, player).is_empty(), "the player's own body, younger and under the old name")
	corpse.victim_age = 16
	_check(OldPineWorldRestoreComposition._victim_fault(corpse, 50000, player, player) == "victim's age 16, the player is 15 now", "older than the player is: said with both ages")
	corpse.victim_age = 14
	_check(OldPineWorldRestoreComposition._victim_fault(corpse, 49999, player, player) == "weighs 49999, its victim 50000", "another's weight")
	corpse.victim_gender = CharacterState.GENDER_MALE
	_check(not OldPineWorldRestoreComposition._victim_fault(corpse, 50000, player, player).is_empty(), "another's gender")


func _definitions() -> Array[NpcDefinition]:
	var found: Array[NpcDefinition] = []
	for definition: NpcDefinition in GameContent.catalog().npcs():
		if definition.definition_id == NpcDefinition.unnamed_id(definition.definition_id):
			found.append(definition)
	return found


func _hands(session: WorldSessionController) -> ContainmentEndpoint:
	return ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)


## The first food in `endpoint` that leaves something once eaten.
func _leaving_food(session: WorldSessionController, endpoint: ContainmentEndpoint) -> StringName:
	for id: StringName in session.inventory_state().direct_children(endpoint):
		var item: ItemInstance = session.item_instance_index().resolve(id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		if content != null and content.food_definition() != null and not content.leftover_id().is_empty():
			return id
	return &""


## Eaten a bite at a time, the stomach emptied before each (TEST-ONLY), until only what it leaves is there.
func _eat_up(session: WorldSessionController, food: StringName) -> bool:
	for bite: int in 40:
		if session.food_collection().state(food) == null:
			break
		session.player_runtime().state.recovery.food = 0
		HeldFoodUseService.eat(session.player_runtime(), Finance.session_context(session), session.food_collection(), GameContent.catalog().native_item_projections(), food, true)
	var left: ItemInstance = session.item_instance_index().resolve(food)
	return left != null and String(left.item_definition_id).ends_with(ItemContentDefinition.LEFTOVER_SUFFIX)


func _breaks(session: WorldSessionController, item_id: StringName) -> bool:
	var item: ItemInstance = session.item_instance_index().resolve(item_id)
	return item != null and GameContent.catalog().item(ItemContentDefinition.broken_id(item.item_definition_id)) != null


func _check_saves(session: WorldSessionController, label: String) -> void:
	var refusal: String = SaveCheck.refusal(session)
	_check(refusal.is_empty(), "%s: a save is taken (%s)" % [label, refusal])


func _come_back(tree: SceneTree, session: WorldSessionController, label: String) -> WorldSessionController:
	var why: Array[String] = []
	var again: WorldSessionController = await SaveCheck.come_back(tree, session, why)
	_check(again != null, "%s: Continue stands the world up %s" % [label, why])
	return again


func _check_comes_back(tree: SceneTree, session: WorldSessionController, label: String) -> void:
	var bodies: int = SaveCheck.bodies(session)
	var again: WorldSessionController = await _come_back(tree, session, label)
	if again == null:
		return
	_check(SaveCheck.bodies(again) == bodies, "%s: the same %d bodies after Continue (%d)" % [label, bodies, SaveCheck.bodies(again)])
	again.free()
	await tree.process_frame


func _check(condition: bool, label: String) -> void:
	_count += 1
	if not condition:
		_failures.append(label)
