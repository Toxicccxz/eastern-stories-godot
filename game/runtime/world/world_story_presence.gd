class_name WorldStoryPresence
extends RefCounted

## Native (主线 A, 剧情总纲 §8 第 3 步; DECISIONS「剧情演出」): who and what the story puts on
## a map now. A spawn with `present` / `until` (NpcSpawnDefinition, ItemSpawnDefinition) is on
## the stage while its `present` holds and its `until` does not; both are journal `when`s
## read against the player's state (a quest ledger key, a mark, a milestone). The stage is
## judged only when the player comes onto the map (a handoff, the first map, a Continue),
## never in front of them: an NPC on the stage and absent appears on its marker, one off the
## stage and standing leaves for good (as an act's `leave`: not made anew); a `phase` condition (关北 C:
## the 工地's night watch) is read the same way, by the clock as the player comes on; an item on the
## stage and never made lies down on its marker, one off the stage and still lying untouched
## on its marker is gone (one the player took and dropped is theirs, wherever it lies). What the player took, killed or was given stays as it is.
## Native (第八章 B; DECISIONS「舞台道具」): a thing of the map's picture may carry `present` / `until` too — a
## layout furnishing's look, a voxel config's prop (the farmhouse's charred roof, the burnt boats) — and
## is on or off the stage by the same rule (`look_on_stage()`; the scene's Furnishing nodes keep it as
## `staged_off`, the view shows and hides theirs). And as the day's phase turns on the player's own map
## (`phase_turn`), the spawns whose conditions read the phase are judged again where they stand (the
## 鬼卒 come up out of the lake as night falls), the things of the picture too; every other spawn waits
## for the player's next coming onto the map, as before.


## The player comes onto the map (a handoff, the first map, a Continue): whom the story still
## waits for and had lost is back, then the stage is judged.
static func arrive(session: WorldSessionController, map: WorldMapController) -> void:
	_bring_back(session, map)
	stage(session, map)


## Native (DECISIONS「死了却还有戏的人」): one a story step hangs on (StoryKeeps: only ever knocked
## down) who is dead all the same — in a save from before the step kept them, or killed while it did
## not — is made anew as the player comes onto the map, as a room reset would: the story never waits
## on someone who is no more. Only on their stage; not one made once or gone for good, nor one an act
## calls out (WorldMapNpcs.summon() makes those anew itself).
static func _bring_back(session: WorldSessionController, map: WorldMapController) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime() as WorldPlayerRuntimeState
	if player == null or player.state == null or map == null or not map.is_map_initialized():
		return
	var catalog: ContentCatalog = GameContent.catalog()
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			continue
		var spawn: NpcSpawnDefinition = catalog.spawn(npc.spawn_id)
		if spawn == null or spawn.map_id != map.map_id() or spawn.summoned or spawn.drawn:
			continue
		if not StoryKeeps.keeps(player.state, npc.definition(), catalog.story_quests()):
			continue
		if spawn.staged and not on_stage(spawn.present, spawn.until, player, session.player_held_item_ids(), session.player_worn_item_ids(), session.day_phase_id()):
			continue
		map.npcs.make_anew(spawn, npc)


## `happenings`: a street table's happening began, moved on or ended as the player walked (DECISIONS
## 「城里的事」): judge only spawns that mention a happening, together with the props.
static func stage(session: WorldSessionController, map: WorldMapController, phase_turn: bool = false, happenings: bool = false) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime() as WorldPlayerRuntimeState
	if player == null or player.state == null or map == null or not map.is_map_initialized():
		return
	var catalog: ContentCatalog = GameContent.catalog()
	var held: Dictionary[StringName, bool] = session.player_held_item_ids()
	var worn: Dictionary[StringName, bool] = session.player_worn_item_ids()
	var phase_id: StringName = session.day_phase_id()
	for spawn: NpcSpawnDefinition in catalog.spawns_for_map(map.map_id()):
		if not spawn.staged or (phase_turn and not (_comes_round(spawn.present) or _comes_round(spawn.until))):
			continue
		if happenings and not (_names_happening(spawn.present) or _names_happening(spawn.until)):
			continue
		var on: bool = on_stage(spawn.present, spawn.until, player, held, worn, phase_id)
		for point_id: StringName in spawn.spawn_point_ids():
			var npc: NpcRuntimeState = map.npcs.npc_at_point(point_id)
			if npc == null or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD or npc.has_flag(NpcDefinition.FLAG_GONE):
				continue
			if on and not npc.exists_in_map:
				map.npcs.appear(npc, spawn)
			elif not on and npc.exists_in_map:
				# A stage the day brings round again (a `phase` in its conditions, 关北 C: the 工地's
				# officers in their tents by night) only withdraws its people; any other is left for good.
				# An ES2 resident away for a while (修补 Z) steps aside the same way.
				if _comes_round(spawn.present) or _comes_round(spawn.until) or spawn.away_for_a_while:
					map.npcs.withdraw(npc)
				else:
					map.npcs.leave_for_good(npc)
	for spawn: ItemSpawnDefinition in catalog.item_spawns_for_map(map.map_id()):
		if not spawn.staged or (phase_turn and not (_comes_round(spawn.present) or _comes_round(spawn.until))):
			continue
		if happenings and not (_names_happening(spawn.present) or _names_happening(spawn.until)):
			continue
		var on: bool = on_stage(spawn.present, spawn.until, player, held, worn, phase_id)
		for point_id: StringName in spawn.spawn_point_ids():
			var item_id: StringName = map.floor_items.spawn_item_id(point_id)
			var made: bool = map.inventory_state().is_registered(item_id)
			if on and not made:
				if not map.floor_items.place_floor_item(spawn, point_id):
					push_error("the story could not lay %s on %s" % [spawn.item_definition_id, point_id])
			# Only the untouched one on its marker goes; one the player took and dropped is theirs
			# (saved where they dropped it: the Save/Continue policy).
			elif not on and made and map.floor_items.item_views.has(item_id) and not map.floor_items.dropped_item_ids().has(item_id):
				map.floor_items.destroy_floor_item(item_id)
	stage_props(session, map)


## The things of the map's picture that carry `present` / `until` (DECISIONS「舞台道具」): each Furnishing
## node of the scene keeps whether it is off the stage (`staged_off`), and the voxel view, once built,
## shows and hides its staged props (restage()).
static func stage_props(session: WorldSessionController, map: WorldMapController) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime() as WorldPlayerRuntimeState
	if player == null or player.state == null or map == null:
		return
	var held: Dictionary[StringName, bool] = session.player_held_item_ids()
	var worn: Dictionary[StringName, bool] = session.player_worn_item_ids()
	var phase_id: StringName = session.day_phase_id()
	var furnishings: Node = map.get_node_or_null("Furnishings")
	if furnishings != null:
		for node: Node in furnishings.get_children():
			var look: Dictionary = node.get_meta("look", {})
			if is_staged_look(look):
				node.set_meta("staged_off", not look_on_stage(look, player, held, worn, phase_id))
	var view: Node = map.get_node_or_null("MapView")
	if view != null and view.has_method("restage"):
		view.call("restage")


## Whether a look (a furnishing's, a voxel prop's) is on the stage only sometimes.
static func is_staged_look(look: Dictionary) -> bool:
	return look.has("present") or look.has("until")


## Whether a staged look is on the stage for this player now (its `present` holding, its `until` not).
static func look_on_stage(look: Dictionary, player: WorldPlayerRuntimeState, held: Dictionary[StringName, bool], worn: Dictionary[StringName, bool] = {}, phase_id: StringName = &"") -> bool:
	var location: WorldLocationState = player.world_location()
	return on_stage(_look_when(look, "present"), _look_when(look, "until"), player, held, worn,
		phase_id, location.zone_id if location != null else &"")


## The parsed conditions of looks, by their JSON: a look is read once however many times it is judged.
static var _look_whens: Dictionary[String, JournalEntryDefinition] = {}


static func _look_when(look: Dictionary, key: String) -> JournalEntryDefinition:
	if not look.has(key):
		return null
	var text: String = JSON.stringify(look[key])
	if _look_whens.has(text):
		return _look_whens[text]
	var errors: Array[String] = []
	var definition := JournalEntryDefinition.new()
	JournalEntryDefinition.read_when(ContentRecordReader.new({key: look[key]}, "stage prop look", errors), definition, key)
	# A look is read after the catalog was built: a `cond` in it is linked here (DECISIONS「具名条件」).
	JournalEntryDefinition.link_named(GameContent.catalog().conditions(), errors)
	if not errors.is_empty():
		push_error("a stage prop's %s: %s" % [key, errors])
	_look_whens[text] = definition
	return definition


## Whether a condition reads the day's phase anywhere (a stage that comes round again).
static func _comes_round(condition: JournalEntryDefinition) -> bool:
	if condition == null:
		return false
	if condition.when == JournalEntryDefinition.When.PHASE:
		return true
	return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _comes_round(part))


## Test the authored 2D positions, including the follow-up cast only when a scene advances.
## Protect the entire change together, so a prop never arrives before its owner.
static func near_cast(map: WorldMapController, table: RoadHappeningTable, each: RoadHappeningTable.Happening, advancing: bool) -> bool:
	var key: String = RoadHappeningTable.key_of(table.map_id, each.happening_id)
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns_for_map(table.map_id):
		if not advancing and spawn.zone_id != each.at:
			continue
		if not (_names_happening(spawn.present, key) or _names_happening(spawn.until, key)):
			continue
		for point: StringName in spawn.spawn_point_ids():
			var marker: Node2D = map.resolve_spawn_marker(point)
			if marker != null and map.player_body.global_position.distance_to(marker.global_position) <= table.clearance:
				return true
	return false


## Whether a condition asks about a road happening anywhere.
static func _names_happening(condition: JournalEntryDefinition, key: String = "") -> bool:
	if condition == null:
		return false
	if condition.when == JournalEntryDefinition.When.HAPPENING:
		return key.is_empty() or condition.key == key
	return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _names_happening(part, key))


## Whether a spawn with these conditions is on the stage for this player.
static func on_stage(present: JournalEntryDefinition, until: JournalEntryDefinition, player: WorldPlayerRuntimeState, held: Dictionary[StringName, bool], worn: Dictionary[StringName, bool] = {}, phase_id: StringName = &"", zone_id: StringName = &"") -> bool:
	if present != null and not JournalLog.holds(present, player.state, player.temp_marks, held, zone_id, worn, phase_id):
		return false
	return until == null or not JournalLog.holds(until, player.state, player.temp_marks, held, zone_id, worn, phase_id)


## Whether `spawn` has its people where it places them for the session's player now: not counted on
## where a room calls or draws them, else while the story's stage, if it is on one, is up.
static func places(session: WorldSessionController, spawn: NpcSpawnDefinition) -> bool:
	if spawn.summoned or spawn.drawn:
		return false
	return not spawn.staged or on_stage(spawn.present, spawn.until, session.player_runtime() as WorldPlayerRuntimeState, session.player_held_item_ids(), session.player_worn_item_ids(), session.day_phase_id())


## Those of `npc_ids` nobody finds anywhere now (萧辟尘 once he stayed in the ice, 骆云舟 while he is in
## the capital): the 武学 page sends the player to none of them.
static func away(session: WorldSessionController, npc_ids: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = npc_ids.duplicate()
	for spawn: NpcSpawnDefinition in GameContent.catalog().spawns():
		if out.has(spawn.npc_definition_id) and places(session, spawn):
			out.erase(spawn.npc_definition_id)
	return out
