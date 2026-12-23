extends RefCounted

## DECISIONS「存档只为要紧的事拒收」: a world the player can play is one that can be saved. Save and
## Continue share one check (OldPineWorldRestoreComposition); what it does not know refuses every
## save of the journey, and each new way of dying, ageing or leaving things about was once such a
## refusal. So this asks by the data, not by the case: everyone no room placed called and killed,
## every food that leaves something eaten to it, the player dead, older and renamed; after each the
## world is taken, written, read back and stood up again. Everyone the maps hold: always_saves_everyone_test.

const Values := preload("res://core/persistence/game_save_value_types.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const SaveCheck := preload("res://tests/support/save_check.gd")

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var session: WorldSessionController = await SaveCheck.new_session(tree)
	await _test_nobodys_rooms(tree, session)
	await _test_eaten_to_what_is_left(tree, session)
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
