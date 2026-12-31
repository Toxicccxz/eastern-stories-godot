class_name GameSaveJsonCodec
extends RefCounted

const Values := preload("res://core/persistence/game_save_value_types.gd")
const Endpoint := preload("res://core/inventory/containment_endpoint.gd")
## What a character's `pace` held while the game had two paces (DECISIONS「取消经典模式」);
## no save is written with it now.
const RETIRED_MODERN_PACE: String = "modern"
const RETIRED_CLASSIC_PACE: String = "classic"

var _current_public_only: bool = false
var _error: GameSaveResult


static func encode(snapshot: GameSaveSnapshot) -> GameSaveResult:
	var validation: GameSaveResult = GameSaveSnapshotValidator.validate(snapshot)
	if not validation.succeeded(): return validation
	var codec := GameSaveJsonCodec.new()
	var root: Dictionary[String, Variant] = codec._encode_root(snapshot)
	return GameSaveResult.encoded_success(JSON.stringify(root, "\t", false))


static func decode(text: String, current_public_only: bool = false) -> GameSaveResult:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return GameSaveResult.failure(GameSaveResult.Outcome.MALFORMED_JSON, "root", parser.get_error_message())
	var codec := GameSaveJsonCodec.new()
	codec._current_public_only = current_public_only
	var snapshot: GameSaveSnapshot = codec._decode_root(parser.data)
	if codec._error != null: return codec._error
	return GameSaveSnapshotValidator.validate(snapshot)


func _encode_root(snapshot: GameSaveSnapshot) -> Dictionary[String, Variant]:
	var npcs: Array[Variant] = []
	for npc: Values.NpcSpawnStateSnapshot in snapshot.npc_spawn_states: npcs.append(_encode_npc(npc))
	var corpses: Array[Variant] = []
	for corpse: Values.CorpseSnapshot in snapshot.corpses: corpses.append(_encode_corpse(corpse))
	var root: Dictionary[String, Variant] = {
		"metadata": {
			"format_id": snapshot.metadata.format_id,
			"schema_version": snapshot.metadata.schema_version,
			"saved_at_utc": snapshot.metadata.saved_at_utc,
			"build_commit": snapshot.metadata.build_commit.value if snapshot.metadata.build_commit.has_value else null,
			"storage_profile": String(snapshot.metadata.storage_profile),
			"slot_id": String(snapshot.metadata.slot_id),
		},
		"session_kind": String(snapshot.session_kind),
		"item_id_allocator": {"scope": String(snapshot.item_id_allocator.scope), "next_dynamic_sequence": _i(snapshot.item_id_allocator.next_dynamic_sequence)},
		"player": _encode_player(snapshot.player),
		"npc_spawn_states": npcs,
		"corpses": corpses,
		"items": _encode_items(snapshot.items),
		"rng": {
			"combat": _encode_rng(snapshot.combat_rng),
			"npc_initialization": _encode_rng(snapshot.npc_initialization_rng),
			"world_interaction": _encode_rng(snapshot.world_interaction_rng),
		},
	}
	root["world_content_revision"] = WorldContentRevision.serialized(snapshot.world_content_revision)
	# Only dropped items are written, so saves without any keep their shape.
	var floor_items: Array[Variant] = []
	for record: Values.FloorItemSnapshot in snapshot.floor_items:
		floor_items.append({"item_instance_id": String(record.item_instance_id), "world_location": _encode_location(record.world_location), "map_position": {"x": record.map_position.x, "y": record.map_position.y}})
	if not floor_items.is_empty():
		root["floor_items"] = floor_items
	# The notes the note mazes show: written only when one was drawn.
	if not snapshot.maze_notes.is_empty():
		var notes: Dictionary[String, Variant] = {}
		for landmark_id: StringName in snapshot.maze_notes:
			notes[String(landmark_id)] = _i(snapshot.maze_notes[landmark_id])
		root["maze_notes"] = notes
	# What each map is owed of world time: written only when one is.
	if not snapshot.away_ms.is_empty():
		var owed: Dictionary[String, Variant] = {}
		for map_id: StringName in snapshot.away_ms:
			owed[String(map_id)] = _i(snapshot.away_ms[map_id])
		root["away_ms"] = owed
	# The time of day (DECISIONS「昼夜」) and the cloud (DECISIONS「天气」), always written.
	root["day_seconds"] = _i(snapshot.day_seconds)
	root["sky_level"] = _i(snapshot.sky_level)
	root["sky_minutes_left"] = _i(snapshot.sky_minutes_left)
	# What the slot list shows (GameSaveSlotSummary): written only when there is one.
	if snapshot.played_seconds > 0:
		root["played_seconds"] = _i(snapshot.played_seconds)
	if not snapshot.objective.is_empty():
		root["objective"] = snapshot.objective
	return root


func _encode_character(value: Values.CharacterStateSnapshot) -> Dictionary[String, Variant]:
	var raw: Array[Variant] = []
	for record: Values.SkillValueSnapshot in value.skills.raw_levels: raw.append({"skill_id": String(record.skill_id), "value": _i(record.value)})
	var learned: Array[Variant] = []
	for record: Values.SkillValueSnapshot in value.skills.learned_progress: learned.append({"skill_id": String(record.skill_id), "value": _i(record.value)})
	var mappings: Array[Variant] = []
	for record: Values.SkillMappingSnapshot in value.skills.mappings: mappings.append({"use_id": String(record.use_id), "skill_id": String(record.skill_id)})
	var conditions: Array[Variant] = []
	for condition: Values.ConditionSnapshot in value.conditions:
		if condition.payload_kind == Values.ConditionSnapshot.KIND_DURATION:
			conditions.append({"condition_id": String(condition.condition_id), "payload_kind": "duration", "remaining": _i(condition.remaining)})
		else:
			conditions.append({"condition_id": String(condition.condition_id), "payload_kind": "poison", "damage": _i(condition.damage), "remaining": _i(condition.remaining), "legacy_message": condition.legacy_message})
	var result: Dictionary[String, Variant] = {
		"gender": String(value.gender),
		"attributes": {
			"strength": _i(value.attributes.strength), "courage": _i(value.attributes.courage),
			"intelligence": _i(value.attributes.intelligence), "spirituality": _i(value.attributes.spirituality),
			"composure": _i(value.attributes.composure), "personality": _i(value.attributes.personality),
			"constitution": _i(value.attributes.constitution), "karma": _i(value.attributes.karma),
			"force_factor": _i(value.attributes.force_factor), "bellicosity": _i(value.attributes.bellicosity),
		},
		"resources": {"gin": _encode_track(value.gin), "kee": _encode_track(value.kee), "sen": _encode_track(value.sen)},
		"internal_resources": {
			"force": _i(value.internal_resources.force), "max_force": _i(value.internal_resources.max_force),
			"mana": _i(value.internal_resources.mana), "max_mana": _i(value.internal_resources.max_mana),
			"atman": _i(value.internal_resources.atman), "max_atman": _i(value.internal_resources.max_atman),
			"food": _i(value.internal_resources.food), "water": _i(value.internal_resources.water),
		},
		"progression": _encode_progression(value.progression),
		"skills": {"has_skills_mapping": value.skills.has_skills_mapping, "has_learned_mapping": value.skills.has_learned_mapping, "raw_levels": raw, "learned_progress": learned, "mappings": mappings},
		"conditions": conditions,
		"family": {"family_id": String(value.family.family_id), "generation": _i(value.family.generation)},
		"apprenticeship": {"master_teacher_id": String(value.apprenticeship.master_teacher_id), "legacy_master_name": value.apprenticeship.legacy_master_name, "betrayer_count": _i(value.apprenticeship.betrayer_count)},
		"affiliation": {
			"schema_version": 1, "class_id": String(value.affiliation.class_id),
			"has_family_rank": value.affiliation.has_family_rank,
			"family_title": value.affiliation.family_title,
			"family_privileges": _i(value.affiliation.family_privileges),
			"entry_time_status": ["ABSENT", "UNKNOWN", "RECORDED"][value.affiliation.entry_time_status],
			"entry_time_utc": _i(value.affiliation.entry_time_utc),
		},
	}
	# marks/<name>: written only when there are some.
	if not value.marks.is_empty():
		var marks: Dictionary[String, Variant] = {}
		for key: String in value.marks:
			marks[key] = _i(value.marks[key])
		result["marks"] = marks
	# vendetta/<mark>: written only when there are some.
	if not value.vendetta.is_empty():
		var vendetta: Dictionary[String, Variant] = {}
		for key: String in value.vendetta:
			vendetta[key] = _i(value.vendetta[key])
		result["vendetta"] = vendetta
	# create()'s drawn apply/<key>: written only when there are some.
	if not value.applies.is_empty():
		var applies: Dictionary[String, Variant] = {}
		for key: String in value.applies:
			applies[key] = _i(value.applies[key])
		result["applies"] = applies
	# The NPCs met, in order: written only when there are some.
	if not value.seen_npcs.is_empty():
		var seen: Dictionary[String, Variant] = {}
		for key: String in value.seen_npcs:
			seen[key] = _i(value.seen_npcs[key])
		result["seen_npcs"] = seen
	# The 任务 page's entries, the items carried (百科), the 历练 ledger and the quests, in
	# order: written only when there are some.
	for field: String in ["journal", "known_items", "known_moves", "insights", "visited_maps", "milestones", "quests", "asked_topics", "roads"]:
		var counts: Dictionary[String, int] = value.journal if field == "journal" else value.known_items if field == "known_items" else value.known_moves if field == "known_moves" else value.insights if field == "insights" else value.visited_maps if field == "visited_maps" else value.milestones if field == "milestones" else value.quests if field == "quests" else value.roads if field == "roads" else value.asked_topics
		if not counts.is_empty():
			var written: Dictionary[String, Variant] = {}
			for key: String in counts:
				written[key] = _i(counts[key])
			result[field] = written
	if not value.waypoint_map.is_empty():
		result["waypoint"] = {"map": String(value.waypoint_map), "zone": String(value.waypoint_zone)}
	# set("<name>", n) a room keeps (taolin_steps): written only when there are some.
	if not value.counters.is_empty():
		var counters: Dictionary[String, Variant] = {}
		for key: String in value.counters:
			counters[key] = _i(value.counters[key])
		result["counters"] = counters
	# The deeds (DeedLog), in the order they happened: written only when there are some.
	if not value.deeds.is_empty():
		var deeds: Array[Variant] = []
		for deed: DeedLog.Deed in value.deeds:
			var seen: Array[Variant] = []
			for npc_id: StringName in deed.seen_by:
				seen.append(String(npc_id))
			var written: Dictionary[String, Variant] = {"did": deed.did}
			if not deed.where.is_empty():
				written["where"] = String(deed.where)
			if not seen.is_empty():
				written["seen_by"] = seen
			deeds.append(written)
		result["deeds"] = deeds
	# damage.c ghost: written only for a ghost.
	if value.ghost:
		result["ghost"] = true
	# 朱鸿雪's task, quest_factor and tfinished: written only when one is set.
	if not value.quest.is_default():
		result["quest"] = _encode_quest(value.quest)
	# The 雪亭驿 board (A2): written only once something was posted.
	if not value.bounty.is_default():
		result["bounty"] = _encode_bounty(value.bounty)
	# CharacterTimedApplies: written only when one runs.
	if not value.timed_applies.is_empty():
		var timed: Array[Variant] = []
		for entry: CharacterTimedApplies.Entry in value.timed_applies:
			var applies: Dictionary[String, Variant] = {}
			for key: StringName in entry.applies:
				applies[String(key)] = _i(entry.applies[key])
			timed.append({"effect_id": String(entry.effect_id), "applies": applies, "remaining_ms": _i(entry.remaining_ms)})
		result["timed_applies"] = timed
	return result


func _encode_progression(value: Values.ProgressionSnapshot) -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {"combat_experience": _i(value.combat_experience), "potential": _i(value.potential), "potential_spent": _i(value.potential_spent)}
	# score and kills (MKS): written only when they are not 0.
	if value.score != 0:
		result["score"] = _i(value.score)
	if value.kills != 0:
		result["kills"] = _i(value.kills)
	# The one-time berserk warning: written only once it was given.
	if value.berserk_warned:
		result["berserk_warned"] = true
	# The 落后补偿 hundredths left over (A2): written only when there are some.
	if value.gain_carry != 0:
		result["gain_carry"] = _i(value.gain_carry)
	return result


func _encode_quest(value: CharacterQuestState) -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {"factor": _i(value.factor), "finished": _i(value.finished)}
	if value.has_task():
		var task: QuestDefinition = value.current
		result["task"] = {
			"target": task.target, "type": task.type, "time": _i(task.time_seconds),
			"exp_bonus": _i(task.exp_bonus), "pot_bonus": _i(task.pot_bonus), "score": _i(task.score),
			"remaining_ms": _i(value.remaining_ms),
		}
	return result


func _encode_bounty(value: BountyState) -> Dictionary[String, Variant]:
	var tiers: Array = []
	var places: Array = []
	var refill: Array = []
	for slot: int in value.tiers.size():
		tiers.append(_i(value.tiers[slot]))
		places.append(_i(value.places[slot]))
		refill.append(_i(value.refill_ms[slot]))
	return {"tiers": tiers, "places": places, "refill_ms": refill, "active": _i(value.active), "serial": _i(value.serial)}


func _encode_track(value: Values.ResourceTrackSnapshot) -> Dictionary[String, Variant]:
	return {"current": _i(value.current), "effective": _i(value.effective), "maximum": _i(value.maximum)}


func _encode_player(value: Values.PlayerRuntimeSnapshot) -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {"character_id": String(value.character_id), "character": _encode_character(value.character), "life_status": String(value.life_status), "exists_in_world": value.exists_in_world, "combat_available": value.combat_available, "world_location": _encode_location(value.world_location), "map_position": {"x": value.map_position.x, "y": value.map_position.y}}
	result["identity"] = {"display_name": value.identity.display_name, "title": value.identity.title, "age": _i(value.identity.age), "race_id": String(value.identity.race_id)}
	result["body_facts"] = {"body_weight": _i(value.body_facts.body_weight), "maximum_encumbrance": _i(value.body_facts.maximum_encumbrance)}
	# The player's set_temp() flags (owner), only when there are some, in name order.
	if not value.temps.is_empty():
		var names: Array[String] = []
		names.assign(value.temps.keys())
		names.sort()
		var temps: Dictionary[String, Variant] = {}
		for name: String in names:
			temps[name] = _i(value.temps[name])
		result["temps"] = temps
	_encode_busy(result, value.busy_value, value.busy_interrupt)
	return result


func _encode_npc(value: Values.NpcSpawnStateSnapshot) -> Dictionary[String, Variant]:
	var loadout: Array[Variant] = []
	for item_id: StringName in value.live_loadout_item_ids: loadout.append(String(item_id))
	var record: Dictionary[String, Variant] = {"spawn_id": String(value.spawn_id), "spawn_point_id": String(value.spawn_point_id), "npc_definition_id": String(value.npc_definition_id), "character_id": String(value.character_id), "exists_in_world": value.exists_in_world, "life_status": String(value.life_status), "combat_available": value.combat_available, "character": _encode_character(value.character), "age": _i(value.age), "body_weight": _i(value.body_weight), "maximum_encumbrance": _i(value.maximum_encumbrance), "world_location": _encode_location(value.world_location), "map_position": {"x": value.map_position.x, "y": value.map_position.y}, "live_loadout_item_ids": loadout}
	# Only a pending revive is written, so saves without one keep their shape.
	if value.revive_in_ms > 0:
		record["revive_in_ms"] = _i(value.revive_in_ms)
	# The NPC's memory (owner, 乔阴 B), only when it has some: flags in name order.
	if value.has_memory():
		var memory: Dictionary[String, Variant] = {}
		if not value.flags.is_empty():
			var names: Array[String] = []
			for flag: StringName in value.flags:
				names.append(String(flag))
			names.sort()
			var flags: Dictionary[String, Variant] = {}
			for name: String in names:
				flags[name] = value.flags[StringName(name)]
			memory["flags"] = flags
		if value.combat_chat_chance >= 0:
			memory["combat_chat_chance"] = _i(value.combat_chat_chance)
		if value.chat_chance >= 0:
			memory["chat_chance"] = _i(value.chat_chance)
		if value.pills_left >= 0:
			memory["pills_left"] = _i(value.pills_left)
		if value.times_caught > 0:
			memory["times_caught"] = _i(value.times_caught)
		if value.chant_stage >= 0:
			memory["chant"] = {"stage": _i(value.chant_stage), "left_ms": _i(value.chant_left_ms)}
		record["memory"] = memory
	_encode_busy(record, value.busy_value, value.busy_interrupt)
	return record


## A character's busy (ActionBusyState), only while it stands, so a free one keeps its shape.
func _encode_busy(into: Dictionary[String, Variant], busy_value: int, busy_interrupt: int) -> void:
	if busy_value != 0 or busy_interrupt != 0:
		into["busy"] = {"value": _i(busy_value), "interrupt": _i(busy_interrupt)}


func _encode_corpse(value: Values.CorpseSnapshot) -> Dictionary[String, Variant]:
	var worn: Array[Variant] = []
	for record: Values.CorpseWornItemSnapshot in value.worn_items: worn.append({"armor_type": String(record.armor_type), "item_instance_id": String(record.item_instance_id)})
	var corpse: Dictionary[String, Variant] = {"corpse_item_instance_id": String(value.corpse_item_instance_id), "victim_character_id": String(value.victim_character_id), "victim_display_name": value.victim_display_name, "victim_gender": String(value.victim_gender), "victim_age": _i(value.victim_age), "decay_stage": _i(value.decay_stage), "maximum_contents_encumbrance": _i(value.maximum_contents_encumbrance), "worn_items": worn, "world_location": _encode_location(value.world_location), "map_position": {"x": value.map_position.x, "y": value.map_position.y}}
	# Its age (obj/corpse.c decay()): written once it has one.
	if value.age_ms > 0:
		corpse["age_ms"] = _i(value.age_ms)
	return corpse


func _encode_location(value: Values.WorldLocationSnapshot) -> Dictionary[String, Variant]:
	return {"region_id": String(value.region_id), "map_id": String(value.map_id), "zone_id": String(value.zone_id), "combat_location_id": String(value.combat_location_id)}


func _encode_rng(value: RandomStreamSnapshot) -> Dictionary[String, Variant]:
	return {"adapter_id": String(value.adapter_id), "seed": _i(value.seed), "state": _i(value.state)}


func _encode_items(value: NativeItemStateSnapshot) -> Dictionary[String, Variant]:
	var records: Array[Variant] = []
	for record: NativeItemRecord in value.item_records:
		var parent: Variant = null
		if record.direct_parent != null:
			parent = {"kind": _endpoint_kind(record.direct_parent.kind), "endpoint_id": String(record.direct_parent.endpoint_id)}
		records.append({"item_instance_id": String(record.item_instance_id), "item_definition_id": String(record.item_definition_id), "own_weight": _i(record.own_weight), "direct_parent": parent})
	var stacks: Array[Variant] = []
	for record: NativeCombinedStackRecord in value.combined_stack_records: stacks.append({"item_instance_id": String(record.item_instance_id), "amount": _i(record.amount)})
	var equipment: Array[Variant] = []
	for record: NativeCharacterEquipmentRecord in value.character_equipment_records:
		equipment.append({"character_id": String(record.character_id), "primary_item_instance_id": null if record.primary_item_instance_id.is_empty() else String(record.primary_item_instance_id), "secondary_item_instance_id": null if record.secondary_item_instance_id.is_empty() else String(record.secondary_item_instance_id)})
	var armor: Array[Variant] = []
	for record: NativeCharacterArmorRecord in value.character_armor_records:
		var slots: Array[Variant] = []
		for slot: NativeArmorSlotRecord in record.slots: slots.append({"armor_type": String(slot.armor_type), "item_instance_id": String(slot.item_instance_id)})
		armor.append({"character_id": String(record.character_id), "slots": slots})
	var foods: Array[Variant] = []
	for record: NativeFoodConsumableRecord in value.food_consumable_records:
		foods.append({"item_instance_id": String(record.item_instance_id), "remaining_portions": _i(record.remaining_portions), "current_value": _i(record.current_value)})
	var liquids: Array[Variant] = []
	for record: NativeLiquidConsumableRecord in value.liquid_consumable_records:
		var liquid: Dictionary[String, Variant] = {"item_instance_id": String(record.item_instance_id), "content": "RED_WINE" if record.content == LiquidState.Content.RED_WINE else "CLEAR_WATER", "remaining": _i(record.remaining)}
		# A powder poured in (liquid/drink_func, slumber_effect): written only when there is one.
		if not record.drink_func.is_empty():
			liquid["drink_func"] = String(record.drink_func)
		if record.slumber_effect != 0:
			liquid["slumber_effect"] = _i(record.slumber_effect)
		liquids.append(liquid)
	return {"schema_version": NativeItemStateSnapshot.CURRENT_SCHEMA_VERSION, "records": records, "combined_stacks": stacks, "equipment": equipment, "armor": armor, "food_consumables": foods, "liquid_consumables": liquids}


## Every part is made here for the snapshot alone: the snapshots take them as they are (`adopt`).
func _decode_root(value: Variant) -> GameSaveSnapshot:
	if typeof(value) != TYPE_DICTIONARY:
		_fail(GameSaveResult.Outcome.INVALID_ROOT, "root", "expected object")
		return null
	var root: Dictionary = value
	if not root.has("metadata"):
		_fail(GameSaveResult.Outcome.MISSING_FIELD, "metadata")
		return null
	var metadata_object: Dictionary = _obj(root["metadata"], "metadata", ["format_id", "schema_version", "saved_at_utc", "build_commit", "storage_profile", "slot_id"])
	if _error: return null
	var format_id: String = _string(metadata_object["format_id"], "metadata.format_id")
	var schema: int = _small_int(metadata_object["schema_version"], "metadata.schema_version")
	var build_commit_value: Variant = metadata_object["build_commit"]
	if build_commit_value != null and typeof(build_commit_value) != TYPE_STRING: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, "metadata.build_commit")
	if _error: return null
	if format_id != GameSaveSnapshot.FORMAT_ID: _fail(GameSaveResult.Outcome.INVALID_FORMAT_ID, "metadata.format_id")
	if schema != GameSaveSnapshot.CURRENT_SCHEMA_VERSION: _fail(GameSaveResult.Outcome.UNSUPPORTED_GAME_SCHEMA, "metadata.schema_version")
	if _error: return null
	var root_keys: Array[String] = ["metadata", "session_kind", "item_id_allocator", "player", "npc_spawn_states", "corpses", "items", "rng", "world_content_revision", "day_seconds", "sky_level", "sky_minutes_left"]
	if root.has("floor_items"):
		root_keys.append("floor_items")
	if root.has("maze_notes"):
		root_keys.append("maze_notes")
	if root.has("away_ms"):
		root_keys.append("away_ms")
	for optional: String in ["played_seconds", "objective"]:
		if root.has(optional):
			root_keys.append(optional)
	var revision: WorldContentRevision.Value = WorldContentRevision.Value.LEGACY_OLDPINE_V1
	root = _obj(value, "root", root_keys)
	if _error: return null
	var revision_text: String = _string(root["world_content_revision"], "world_content_revision")
	var parsed_revision: int = WorldContentRevision.parsed(revision_text)
	if parsed_revision < 0:
		_fail(GameSaveResult.Outcome.UNKNOWN_WORLD_REVISION, "world_content_revision")
	else:
		revision = parsed_revision as WorldContentRevision.Value
	if _error == null and _current_public_only:
		var support: GameSaveResult = WorldContentRevision.public_support(revision)
		if not support.succeeded(): _error = support
	if _error: return null
	var build_commit: Values.OptionalText = Values.OptionalText.none() if build_commit_value == null else Values.OptionalText.some(build_commit_value)
	var metadata := Values.GameSaveMetadata.new(format_id, schema, _string(metadata_object["saved_at_utc"], "metadata.saved_at_utc"), build_commit, StringName(_string(metadata_object["storage_profile"], "metadata.storage_profile")), StringName(_string(metadata_object["slot_id"], "metadata.slot_id")))
	var allocator_object: Dictionary = _obj(root["item_id_allocator"], "item_id_allocator", ["scope", "next_dynamic_sequence"])
	if _error: return null
	var allocator := Values.ItemIdAllocatorSnapshot.new(StringName(_string(allocator_object["scope"], "item_id_allocator.scope")), _int64(allocator_object["next_dynamic_sequence"], "item_id_allocator.next_dynamic_sequence"))
	var npc_values: Array = _array(root["npc_spawn_states"], "npc_spawn_states")
	var npcs: Array[Values.NpcSpawnStateSnapshot] = []
	for index: int in range(npc_values.size()): npcs.append(_decode_npc(npc_values[index], "npc_spawn_states[%d]" % index))
	var corpse_values: Array = _array(root["corpses"], "corpses")
	var corpses: Array[Values.CorpseSnapshot] = []
	for index: int in range(corpse_values.size()): corpses.append(_decode_corpse(corpse_values[index], "corpses[%d]" % index))
	var floor_items: Array[Values.FloorItemSnapshot] = []
	if root.has("floor_items"):
		var floor_values: Array = _array(root["floor_items"], "floor_items")
		if floor_values.is_empty(): _fail(GameSaveResult.Outcome.INVALID_SNAPSHOT, "floor_items", "written only when there are some")
		for index: int in range(floor_values.size()):
			var path: String = "floor_items[%d]" % index
			var record: Dictionary = _obj(floor_values[index], path, ["item_instance_id", "world_location", "map_position"])
			if _error: return null
			floor_items.append(Values.FloorItemSnapshot.new(StringName(_string(record["item_instance_id"], path + ".item_instance_id")), _decode_location(record["world_location"], path + ".world_location"), _decode_position(record["map_position"], path + ".map_position")))
	var maze_notes: Dictionary[StringName, int] = {}
	if root.has("maze_notes"):
		var indices: Dictionary[String, int] = _decode_values(root["maze_notes"], "maze_notes")
		for key: String in indices:
			maze_notes[StringName(key)] = indices[key]
			if indices[key] < 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, "maze_notes." + key, "expected an index")
	var away_ms: Dictionary[StringName, int] = {}
	if root.has("away_ms"):
		var owed: Dictionary[String, int] = _decode_counts(root["away_ms"], "away_ms")
		for key: String in owed:
			away_ms[StringName(key)] = owed[key]
	var day_seconds: int = _int64(root["day_seconds"], "day_seconds")
	if _error == null and not DayClock.is_valid_day_seconds(day_seconds): _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, "day_seconds", "expected seconds of a day")
	var sky_level: int = _int64(root["sky_level"], "sky_level")
	if _error == null and not SkyState.is_valid_level(sky_level): _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, "sky_level", "expected a cloud level")
	var sky_minutes_left: int = _int64(root["sky_minutes_left"], "sky_minutes_left")
	if _error == null and not SkyState.is_valid_minutes_left(sky_minutes_left): _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, "sky_minutes_left", "expected minutes to the next change")
	var played_seconds: int = _int64(root["played_seconds"], "played_seconds") if root.has("played_seconds") else 0
	if _error == null and played_seconds < 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, "played_seconds", "expected seconds")
	var objective: String = _string(root["objective"], "objective") if root.has("objective") else ""
	var rng_object: Dictionary = _obj(root["rng"], "rng", ["combat", "npc_initialization", "world_interaction"])
	if _error: return null
	return GameSaveSnapshot.new(metadata, StringName(_string(root["session_kind"], "session_kind")), allocator, _decode_player(root["player"], "player"), npcs, corpses, _decode_items(root["items"], "items"), _decode_rng(rng_object["combat"], "rng.combat"), _decode_rng(rng_object["npc_initialization"], "rng.npc_initialization"), _decode_rng(rng_object["world_interaction"], "rng.world_interaction"), revision, true).with_floor_items(floor_items).with_maze_notes(maze_notes).with_away_ms(away_ms).with_day_seconds(day_seconds).with_sky(sky_level, sky_minutes_left).with_summary(played_seconds, objective)


func _decode_character(value: Variant, path: String) -> Values.CharacterStateSnapshot:
	# Root2 historically had no affiliation block. Both shapes are strict;
	# an explicitly present malformed/new-version block never falls back to legacy.
	var fields: Array[String] = ["gender", "attributes", "resources", "internal_resources", "progression", "skills", "conditions", "family", "apprenticeship"]
	if value is Dictionary and value.has("affiliation"):
		fields.append("affiliation")
	if value is Dictionary and value.has("marks"):
		fields.append("marks")
	if value is Dictionary and value.has("timed_applies"):
		fields.append("timed_applies")
	for optional: String in ["quest", "vendetta", "applies", "seen_npcs", "journal", "known_items", "known_moves", "insights", "visited_maps", "waypoint", "milestones", "quests", "deeds", "bounty", "counters", "ghost", "pace", "asked_topics", "roads"]:
		if value is Dictionary and value.has(optional):
			fields.append(optional)
	var object: Dictionary = _obj(value, path, fields)
	if _error: return null
	var a: Dictionary = _obj(object["attributes"], path + ".attributes", ["strength", "courage", "intelligence", "spirituality", "composure", "personality", "constitution", "karma", "force_factor", "bellicosity"])
	var attributes := Values.BaseAttributesSnapshot.new(_int64(a.get("strength"), path + ".attributes.strength"), _int64(a.get("courage"), path + ".attributes.courage"), _int64(a.get("intelligence"), path + ".attributes.intelligence"), _int64(a.get("spirituality"), path + ".attributes.spirituality"), _int64(a.get("composure"), path + ".attributes.composure"), _int64(a.get("personality"), path + ".attributes.personality"), _int64(a.get("constitution"), path + ".attributes.constitution"), _int64(a.get("karma"), path + ".attributes.karma"), _int64(a.get("force_factor"), path + ".attributes.force_factor"), _int64(a.get("bellicosity"), path + ".attributes.bellicosity"))
	var resources: Dictionary = _obj(object["resources"], path + ".resources", ["gin", "kee", "sen"])
	var internal: Dictionary = _obj(object["internal_resources"], path + ".internal_resources", ["force", "max_force", "mana", "max_mana", "atman", "max_atman", "food", "water"])
	var internal_resources := Values.InternalResourcesSnapshot.new(_int64(internal.get("force"), path + ".internal_resources.force"), _int64(internal.get("max_force"), path + ".internal_resources.max_force"), _int64(internal.get("mana"), path + ".internal_resources.mana"), _int64(internal.get("max_mana"), path + ".internal_resources.max_mana"), _int64(internal.get("atman"), path + ".internal_resources.atman"), _int64(internal.get("max_atman"), path + ".internal_resources.max_atman"), _int64(internal.get("food"), path + ".internal_resources.food"), _int64(internal.get("water"), path + ".internal_resources.water"))
	var progression_fields: Array[String] = ["combat_experience", "potential", "potential_spent"]
	for optional: String in ["score", "kills", "berserk_warned", "gain_carry"]:
		if object["progression"] is Dictionary and (object["progression"] as Dictionary).has(optional):
			progression_fields.append(optional)
	var progression_object: Dictionary = _obj(object["progression"], path + ".progression", progression_fields)
	var progression := Values.ProgressionSnapshot.new(_int64(progression_object.get("combat_experience"), path + ".progression.combat_experience"), _int64(progression_object.get("potential"), path + ".progression.potential"), _int64(progression_object.get("potential_spent"), path + ".progression.potential_spent"))
	if progression_object.has("score"):
		progression.score = _int64(progression_object.get("score"), path + ".progression.score")
		# Written only when it is not 0, as marks only when there are some.
		if not _error and progression.score == 0:
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".progression.score", "0 is never written")
	if progression_object.has("kills"):
		progression.kills = _int64(progression_object.get("kills"), path + ".progression.kills")
		if not _error and progression.kills <= 0:
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".progression.kills", "expected a count above 0")
	if progression_object.has("berserk_warned"):
		progression.berserk_warned = _bool(progression_object.get("berserk_warned"), path + ".progression.berserk_warned")
		if not _error and not progression.berserk_warned:
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".progression.berserk_warned", "false is never written")
	if progression_object.has("gain_carry"):
		progression.gain_carry = _int64(progression_object.get("gain_carry"), path + ".progression.gain_carry")
		if not _error and (progression.gain_carry < 1 or progression.gain_carry > 99):
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".progression.gain_carry", "expected 1-99")
	var skills_object: Dictionary = _obj(object["skills"], path + ".skills", ["has_skills_mapping", "has_learned_mapping", "raw_levels", "learned_progress", "mappings"])
	var raw: Array[Values.SkillValueSnapshot] = _decode_skill_values(skills_object.get("raw_levels"), path + ".skills.raw_levels")
	var learned: Array[Values.SkillValueSnapshot] = _decode_skill_values(skills_object.get("learned_progress"), path + ".skills.learned_progress")
	var mapping_values: Array = _array(skills_object.get("mappings"), path + ".skills.mappings")
	var mappings: Array[Values.SkillMappingSnapshot] = []
	for index: int in range(mapping_values.size()):
		var mapping: Dictionary = _obj(mapping_values[index], path + ".skills.mappings[%d]" % index, ["use_id", "skill_id"])
		mappings.append(Values.SkillMappingSnapshot.new(StringName(_string(mapping.get("use_id"), path + ".skills.mappings[%d].use_id" % index)), StringName(_string(mapping.get("skill_id"), path + ".skills.mappings[%d].skill_id" % index))))
	var skills := Values.SkillStateSnapshot.new(_bool(skills_object.get("has_skills_mapping"), path + ".skills.has_skills_mapping"), _bool(skills_object.get("has_learned_mapping"), path + ".skills.has_learned_mapping"), raw, learned, mappings, true)
	var condition_values: Array = _array(object["conditions"], path + ".conditions")
	var conditions: Array[Values.ConditionSnapshot] = []
	for index: int in range(condition_values.size()): conditions.append(_decode_condition(condition_values[index], path + ".conditions[%d]" % index))
	var family_object: Dictionary = _obj(object["family"], path + ".family", ["family_id", "generation"])
	var family := Values.FamilySnapshot.new(StringName(_string(family_object.get("family_id"), path + ".family.family_id")), _int64(family_object.get("generation"), path + ".family.generation"))
	var apprentice_object: Dictionary = _obj(object["apprenticeship"], path + ".apprenticeship", ["master_teacher_id", "legacy_master_name", "betrayer_count"])
	var apprenticeship := Values.ApprenticeshipSnapshot.new(StringName(_string(apprentice_object.get("master_teacher_id"), path + ".apprenticeship.master_teacher_id")), _string(apprentice_object.get("legacy_master_name"), path + ".apprenticeship.legacy_master_name"), _int64(apprentice_object.get("betrayer_count"), path + ".apprenticeship.betrayer_count"))
	if _error: return null
	var affiliation: CharacterAffiliationState = CharacterAffiliationState.legacy(not family.family_id.is_empty() or not apprenticeship.master_teacher_id.is_empty())
	if object.has("affiliation"):
		affiliation = _decode_affiliation(object["affiliation"], path + ".affiliation")
	var marks: Dictionary[String, int] = {}
	if object.has("marks"):
		if typeof(object["marks"]) != TYPE_DICTIONARY or (object["marks"] as Dictionary).is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".marks", "expected a non-empty object")
		else:
			for key: Variant in object["marks"]:
				if typeof(key) != TYPE_STRING or (key as String).is_empty():
					_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".marks", "expected names")
				else:
					marks[key] = _int64(object["marks"][key], path + ".marks." + String(key))
	var timed: Array[CharacterTimedApplies.Entry] = []
	if object.has("timed_applies"):
		timed = _decode_timed_applies(object["timed_applies"], path + ".timed_applies")
	var vendetta: Dictionary[String, int] = {}
	if object.has("vendetta"):
		vendetta = _decode_counts(object["vendetta"], path + ".vendetta")
	var applies: Dictionary[String, int] = {}
	if object.has("applies"):
		applies = _decode_values(object["applies"], path + ".applies")
	var seen: Dictionary[String, int] = {}
	if object.has("seen_npcs"):
		seen = _decode_counts(object["seen_npcs"], path + ".seen_npcs")
	var journal: Dictionary[String, int] = {}
	if object.has("journal"):
		journal = _decode_counts(object["journal"], path + ".journal")
	var known_items: Dictionary[String, int] = {}
	if object.has("known_items"):
		known_items = _decode_counts(object["known_items"], path + ".known_items")
	var known_moves: Dictionary[String, int] = {}
	if object.has("known_moves"):
		known_moves = _decode_counts(object["known_moves"], path + ".known_moves")
	var insights: Dictionary[String, int] = {}
	if object.has("insights"):
		insights = _decode_counts(object["insights"], path + ".insights")
	var asked_topics: Dictionary[String, int] = {}
	if object.has("asked_topics"):
		asked_topics = _decode_counts(object["asked_topics"], path + ".asked_topics")
	var roads: Dictionary[String, int] = {}
	if object.has("roads"):
		roads = _decode_counts(object["roads"], path + ".roads")
	var visited_maps: Dictionary[String, int] = {}
	if object.has("visited_maps"):
		visited_maps = _decode_counts(object["visited_maps"], path + ".visited_maps")
	var waypoint_map: StringName = &""
	var waypoint_zone: StringName = &""
	if object.has("waypoint"):
		var waypoint: Dictionary = _obj(object["waypoint"], path + ".waypoint", ["map", "zone"])
		waypoint_map = StringName(_string(waypoint.get("map"), path + ".waypoint.map"))
		waypoint_zone = StringName(_string(waypoint.get("zone"), path + ".waypoint.zone"))
		if not _error and waypoint_map.is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".waypoint.map", "expected a map")
	var milestones: Dictionary[String, int] = {}
	if object.has("milestones"):
		milestones = _decode_counts(object["milestones"], path + ".milestones")
	var quests: Dictionary[String, int] = {}
	if object.has("quests"):
		quests = _decode_counts(object["quests"], path + ".quests")
	var deeds: Array[DeedLog.Deed] = []
	if object.has("deeds"):
		deeds = _decode_deeds(object["deeds"], path + ".deeds")
	# A save from before the 经典 pace was taken out (DECISIONS「取消经典模式」) carries `pace`:
	# "modern" was this game and reads on; "classic" was a world on other rules and is refused.
	if object.has("pace"):
		var pace: String = _string(object["pace"], path + ".pace")
		if pace == RETIRED_CLASSIC_PACE:
			_fail(GameSaveResult.Outcome.INCOMPATIBLE_DEVELOPMENT_CONTRACT, path + ".pace", "the classic pace is no longer in the game")
			return null
		if pace != RETIRED_MODERN_PACE:
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".pace", "expected modern")
			return null
	var counters: Dictionary[String, int] = {}
	if object.has("counters"):
		counters = _decode_values(object["counters"], path + ".counters")
		if not QinggongRules.valid(counters):
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".counters", "invalid qinggong stamina")
	var ghost: bool = false
	if object.has("ghost"):
		if typeof(object["ghost"]) != TYPE_BOOL or not object["ghost"]:
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".ghost", "expected true")
		else:
			ghost = true
	var quest := CharacterQuestState.new()
	if object.has("quest"):
		quest = _decode_quest(object["quest"], path + ".quest")
	var bounty := BountyState.new()
	if object.has("bounty"):
		bounty = _decode_bounty(object["bounty"], path + ".bounty")
	if _error: return null
	return Values.CharacterStateSnapshot.new(StringName(_string(object["gender"], path + ".gender")), attributes, _decode_track(resources.get("gin"), path + ".resources.gin"), _decode_track(resources.get("kee"), path + ".resources.kee"), _decode_track(resources.get("sen"), path + ".resources.sen"), internal_resources, progression, skills, conditions, family, apprenticeship, affiliation, true).with_marks(marks).with_timed_applies(timed).with_quest(quest).with_vendetta(vendetta).with_applies(applies).with_seen_npcs(seen).with_journal(journal, known_items).with_known_moves(known_moves, insights).with_atlas(visited_maps, waypoint_map, waypoint_zone).with_counters(counters).with_ghost(ghost).with_milestones(milestones).with_bounty(bounty).with_quests(quests).with_deeds(deeds).with_asked(asked_topics).with_roads(roads)


## A non-empty list of deeds (DeedLog), each {did, where?, seen_by?}.
func _decode_deeds(value: Variant, path: String) -> Array[DeedLog.Deed]:
	var result: Array[DeedLog.Deed] = []
	var entries: Array = _array(value, path)
	if not _error and entries.is_empty():
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected a non-empty list")
	for index: int in range(entries.size()):
		var at: String = "%s[%d]" % [path, index]
		var fields: Array[String] = ["did"]
		for optional: String in ["where", "seen_by"]:
			if entries[index] is Dictionary and (entries[index] as Dictionary).has(optional):
				fields.append(optional)
		var object: Dictionary = _obj(entries[index], at, fields)
		if _error:
			return result
		var did: String = _string(object.get("did"), at + ".did")
		if not _error and did.is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, at + ".did", "must not be empty")
		var where: StringName = &""
		if object.has("where"):
			where = StringName(_string(object["where"], at + ".where"))
			if not _error and where.is_empty():
				_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, at + ".where", "never written empty")
		var seen_by: Array[StringName] = []
		if object.has("seen_by"):
			var names: Array = _array(object["seen_by"], at + ".seen_by")
			if not _error and names.is_empty():
				_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, at + ".seen_by", "never written empty")
			for name_index: int in range(names.size()):
				seen_by.append(StringName(_string(names[name_index], "%s.seen_by[%d]" % [at, name_index])))
		if _error:
			return result
		result.append(DeedLog.Deed.new(did, where, seen_by))
	return result


## A non-empty {name: integer} object (create()'s drawn apply/<key>, a room's counters).
func _decode_values(value: Variant, path: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if typeof(value) != TYPE_DICTIONARY or (value as Dictionary).is_empty():
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected a non-empty object")
		return result
	for key: Variant in value:
		if typeof(key) != TYPE_STRING or (key as String).is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected names")
			return result
		result[key] = _int64(value[key], path + "." + String(key))
	return result


## A non-empty {name: count above 0} object (vendetta/<mark>, the order NPCs were met in).
func _decode_counts(value: Variant, path: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if typeof(value) != TYPE_DICTIONARY or (value as Dictionary).is_empty():
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected a non-empty object")
		return result
	for key: Variant in value:
		if typeof(key) != TYPE_STRING or (key as String).is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected names")
			return result
		result[key] = _int64(value[key], path + "." + String(key))
		if not _error and result[key] <= 0:
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + "." + String(key), "expected a count above 0")
	return result


## {tiers, places, refill_ms, active, serial} (A2's board); never the default (then it is
## not written).
func _decode_bounty(value: Variant, path: String) -> BountyState:
	var bounty := BountyState.new()
	var object: Dictionary = _obj(value, path, ["tiers", "places", "refill_ms", "active", "serial"])
	if _error: return bounty
	for field: String in ["tiers", "places", "refill_ms"]:
		var values: Array = _array(object[field], path + "." + field)
		var into: Array[int] = bounty.tiers if field == "tiers" else bounty.places if field == "places" else bounty.refill_ms
		for index: int in values.size():
			into.append(_int64(values[index], "%s.%s[%d]" % [path, field, index]))
	bounty.active = _int64(object["active"], path + ".active")
	bounty.serial = _int64(object["serial"], path + ".serial")
	if not _error and (not bounty.is_valid() or bounty.is_default()):
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "an inconsistent board, or the default (never written)")
	return bounty


## {factor, finished, task?: {target, type, time, exp_bonus, pot_bonus, score, remaining_ms}};
## never all default (then it is not written).
func _decode_quest(value: Variant, path: String) -> CharacterQuestState:
	var quest := CharacterQuestState.new()
	var fields: Array[String] = ["factor", "finished"]
	if value is Dictionary and (value as Dictionary).has("task"):
		fields.append("task")
	var object: Dictionary = _obj(value, path, fields)
	if _error: return quest
	quest.factor = _int64(object["factor"], path + ".factor")
	quest.finished = _int64(object["finished"], path + ".finished")
	if object.has("task"):
		var task: Dictionary = _obj(object["task"], path + ".task", ["target", "type", "time", "exp_bonus", "pot_bonus", "score", "remaining_ms"])
		if _error: return quest
		quest.current = QuestDefinition.new(
			_string(task["target"], path + ".task.target"), _string(task["type"], path + ".task.type"),
			_int64(task["time"], path + ".task.time"), _int64(task["exp_bonus"], path + ".task.exp_bonus"),
			_int64(task["pot_bonus"], path + ".task.pot_bonus"), _int64(task["score"], path + ".task.score"),
		)
		quest.remaining_ms = _int64(task["remaining_ms"], path + ".task.remaining_ms")
	if not _error and (quest.is_default() or not quest.is_valid()):
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "not a task 朱鸿雪 gives, or all default")
	return quest


## A non-empty list of {effect_id, applies {key: int}, remaining_ms > 0}, IDs unique.
func _decode_timed_applies(value: Variant, path: String) -> Array[CharacterTimedApplies.Entry]:
	var entries: Array[CharacterTimedApplies.Entry] = []
	var values: Array = _array(value, path)
	if _error: return entries
	if values.is_empty():
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected a non-empty list")
		return entries
	var seen: Array[StringName] = []
	for index: int in range(values.size()):
		var here: String = path + "[%d]" % index
		var object: Dictionary = _obj(values[index], here, ["effect_id", "applies", "remaining_ms"])
		if _error: return entries
		var effect_id := StringName(_string(object["effect_id"], here + ".effect_id"))
		var applies: Dictionary[StringName, int] = {}
		if typeof(object["applies"]) != TYPE_DICTIONARY or (object["applies"] as Dictionary).is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, here + ".applies", "expected a non-empty object")
			return entries
		for key: Variant in object["applies"]:
			if typeof(key) != TYPE_STRING or (key as String).is_empty():
				_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, here + ".applies", "expected names")
				return entries
			applies[StringName(key)] = _int64(object["applies"][key], here + ".applies." + String(key))
		var entry := CharacterTimedApplies.Entry.new(effect_id, applies, _int64(object["remaining_ms"], here + ".remaining_ms"))
		if _error: return entries
		if not entry.is_valid() or seen.has(effect_id):
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, here, "expected a named entry with time left, once")
			return entries
		seen.append(effect_id)
		entries.append(entry)
	return entries


func _decode_affiliation(value: Variant, path: String) -> CharacterAffiliationState:
	var object: Dictionary = _obj(value, path, ["schema_version", "class_id", "has_family_rank", "family_title", "family_privileges", "entry_time_status", "entry_time_utc"])
	if _error: return null
	if _small_int(object["schema_version"], path + ".schema_version") != 1:
		_fail(GameSaveResult.Outcome.INVALID_SNAPSHOT, path + ".schema_version", "unsupported affiliation version")
		return null
	var result := CharacterAffiliationState.new()
	result.class_id = StringName(_string(object["class_id"], path + ".class_id"))
	result.has_family_rank = _bool(object["has_family_rank"], path + ".has_family_rank")
	result.family_title = _string(object["family_title"], path + ".family_title")
	result.family_privileges = _int64(object["family_privileges"], path + ".family_privileges")
	var status: String = _string(object["entry_time_status"], path + ".entry_time_status")
	match status:
		"ABSENT": result.entry_time_status = CharacterAffiliationState.EntryTime.ABSENT
		"UNKNOWN": result.entry_time_status = CharacterAffiliationState.EntryTime.UNKNOWN
		"RECORDED": result.entry_time_status = CharacterAffiliationState.EntryTime.RECORDED
		_: _fail(GameSaveResult.Outcome.INVALID_SNAPSHOT, path + ".entry_time_status")
	result.entry_time_utc = _int64(object["entry_time_utc"], path + ".entry_time_utc")
	return result


func _decode_track(value: Variant, path: String) -> Values.ResourceTrackSnapshot:
	var object: Dictionary = _obj(value, path, ["current", "effective", "maximum"])
	return Values.ResourceTrackSnapshot.new(_int64(object.get("current"), path + ".current"), _int64(object.get("effective"), path + ".effective"), _int64(object.get("maximum"), path + ".maximum"))


func _decode_skill_values(value: Variant, path: String) -> Array[Values.SkillValueSnapshot]:
	var values: Array = _array(value, path)
	var result: Array[Values.SkillValueSnapshot] = []
	for index: int in range(values.size()):
		var object: Dictionary = _obj(values[index], path + "[%d]" % index, ["skill_id", "value"])
		result.append(Values.SkillValueSnapshot.new(StringName(_string(object.get("skill_id"), path + "[%d].skill_id" % index)), _int64(object.get("value"), path + "[%d].value" % index)))
	return result


func _decode_condition(value: Variant, path: String) -> Values.ConditionSnapshot:
	if typeof(value) != TYPE_DICTIONARY:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path)
		return null
	var raw: Dictionary = value
	if not raw.has("payload_kind"):
		_fail(GameSaveResult.Outcome.MISSING_FIELD, path + ".payload_kind")
		return null
	var kind: String = _string(raw["payload_kind"], path + ".payload_kind")
	var object: Dictionary
	if kind == "duration":
		object = _obj(value, path, ["condition_id", "payload_kind", "remaining"])
		return Values.ConditionSnapshot.duration(StringName(_string(object.get("condition_id"), path + ".condition_id")), _int64(object.get("remaining"), path + ".remaining"))
	if kind == "poison":
		object = _obj(value, path, ["condition_id", "payload_kind", "damage", "remaining", "legacy_message"])
		return Values.ConditionSnapshot.poison(StringName(_string(object.get("condition_id"), path + ".condition_id")), _int64(object.get("damage"), path + ".damage"), _int64(object.get("remaining"), path + ".remaining"), _string(object.get("legacy_message"), path + ".legacy_message"))
	_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".payload_kind", "unsupported condition payload")
	return null


func _decode_player(value: Variant, path: String) -> Values.PlayerRuntimeSnapshot:
	var fields: Array[String] = ["character_id", "character", "life_status", "exists_in_world", "combat_available", "world_location", "map_position", "identity", "body_facts"]
	if value is Dictionary and value.has("temps"):
		fields.append("temps")
	if value is Dictionary and value.has("busy"):
		fields.append("busy")
	var object: Dictionary = _obj(value, path, fields)
	if _error: return null
	var i: Dictionary = _obj(object["identity"], path + ".identity", ["display_name", "title", "age", "race_id"])
	var b: Dictionary = _obj(object["body_facts"], path + ".body_facts", ["body_weight", "maximum_encumbrance"])
	if _error: return null
	var identity := Values.PlayerIdentitySnapshot.new(_string(i["display_name"], path + ".identity.display_name"), _string(i["title"], path + ".identity.title"), _int64(i["age"], path + ".identity.age"), StringName(_string(i["race_id"], path + ".identity.race_id")))
	var body := Values.PlayerBodySnapshot.new(_int64(b["body_weight"], path + ".body_facts.body_weight"), _int64(b["maximum_encumbrance"], path + ".body_facts.maximum_encumbrance"))
	var player := Values.PlayerRuntimeSnapshot.new(StringName(_string(object["character_id"], path + ".character_id")), _decode_character(object["character"], path + ".character"), StringName(_string(object["life_status"], path + ".life_status")), _bool(object["exists_in_world"], path + ".exists_in_world"), _bool(object["combat_available"], path + ".combat_available"), _decode_location(object["world_location"], path + ".world_location"), _decode_position(object["map_position"], path + ".map_position"), identity, body, true)
	if object.has("temps"):
		if typeof(object["temps"]) != TYPE_DICTIONARY or (object["temps"] as Dictionary).is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".temps", "expected a non-empty object (none are not written)")
			return player
		for name: Variant in (object["temps"] as Dictionary).keys():
			if typeof(name) != TYPE_STRING or (name as String).is_empty():
				_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".temps", "expected flag names")
				return player
			player.temps[name] = _int64(object["temps"][name], path + ".temps." + name)
	if object.has("busy"):
		var busy: Array[int] = _decode_busy(object["busy"], path + ".busy")
		player.busy_value = busy[0]
		player.busy_interrupt = busy[1]
	return player

func _decode_npc(value: Variant, path: String) -> Values.NpcSpawnStateSnapshot:
	var fields: Array[String] = ["spawn_id", "spawn_point_id", "npc_definition_id", "character_id", "exists_in_world", "life_status", "combat_available", "character", "age", "body_weight", "maximum_encumbrance", "world_location", "map_position", "live_loadout_item_ids"]
	if value is Dictionary and value.has("revive_in_ms"):
		fields.append("revive_in_ms")
	if value is Dictionary and value.has("memory"):
		fields.append("memory")
	if value is Dictionary and value.has("busy"):
		fields.append("busy")
	var object: Dictionary = _obj(value, path, fields)
	if _error: return null
	var ids: Array[StringName] = _decode_id_array(object["live_loadout_item_ids"], path + ".live_loadout_item_ids")
	var revive_in_ms: int = _int64(object["revive_in_ms"], path + ".revive_in_ms") if object.has("revive_in_ms") else 0
	if revive_in_ms < 0 or (object.has("revive_in_ms") and revive_in_ms == 0): _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".revive_in_ms", "expected a positive count")
	var decoded := Values.NpcSpawnStateSnapshot.new(StringName(_string(object["spawn_id"], path + ".spawn_id")), StringName(_string(object["spawn_point_id"], path + ".spawn_point_id")), StringName(_string(object["npc_definition_id"], path + ".npc_definition_id")), StringName(_string(object["character_id"], path + ".character_id")), _bool(object["exists_in_world"], path + ".exists_in_world"), StringName(_string(object["life_status"], path + ".life_status")), _bool(object["combat_available"], path + ".combat_available"), _decode_character(object["character"], path + ".character"), _int64(object["age"], path + ".age"), _int64(object["body_weight"], path + ".body_weight"), _int64(object["maximum_encumbrance"], path + ".maximum_encumbrance"), _decode_location(object["world_location"], path + ".world_location"), _decode_position(object["map_position"], path + ".map_position"), ids, revive_in_ms, true)
	if object.has("memory"):
		_decode_memory(object["memory"], path + ".memory", decoded)
	if object.has("busy"):
		var busy: Array[int] = _decode_busy(object["busy"], path + ".busy")
		decoded.busy_value = busy[0]
		decoded.busy_interrupt = busy[1]
	return decoded


## {value, interrupt}: a busy that stands (a free one is not written).
func _decode_busy(value: Variant, path: String) -> Array[int]:
	var object: Dictionary = _obj(value, path, ["value", "interrupt"])
	if _error: return [0, 0]
	var busy: Array[int] = [_int64(object["value"], path + ".value"), _int64(object["interrupt"], path + ".interrupt")]
	if busy[0] == 0 and busy[1] == 0:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "a free busy is not written")
	return busy


## An NPC's memory: {flags?: {name: bool}, combat_chat_chance?, chat_chance?, pills_left?, times_caught?,
## chant?: {stage, left_ms}}, never empty.
func _decode_memory(value: Variant, path: String, into: Values.NpcSpawnStateSnapshot) -> void:
	var keys: Array[String] = []
	if value is Dictionary:
		for key: String in ["flags", "combat_chat_chance", "chat_chance", "pills_left", "times_caught", "chant"]:
			if value.has(key):
				keys.append(key)
	var object: Dictionary = _obj(value, path, keys)
	if _error: return
	if keys.is_empty():
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "an empty memory is not written")
		return
	if object.has("flags"):
		if typeof(object["flags"]) != TYPE_DICTIONARY or (object["flags"] as Dictionary).is_empty():
			_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".flags", "expected a non-empty object")
			return
		for name: Variant in (object["flags"] as Dictionary).keys():
			if typeof(name) != TYPE_STRING or (name as String).is_empty():
				_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".flags", "expected flag names")
				return
			into.flags[StringName(name)] = _bool(object["flags"][name], path + ".flags." + name)
	if object.has("combat_chat_chance"):
		into.combat_chat_chance = _int64(object["combat_chat_chance"], path + ".combat_chat_chance")
		if into.combat_chat_chance < 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".combat_chat_chance", "expected a chance")
	if object.has("chat_chance"):
		into.chat_chance = _int64(object["chat_chance"], path + ".chat_chance")
		if into.chat_chance < 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".chat_chance", "expected a chance")
	if object.has("pills_left"):
		into.pills_left = _int64(object["pills_left"], path + ".pills_left")
		if into.pills_left < 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".pills_left", "expected a count")
	if object.has("times_caught"):
		into.times_caught = _int64(object["times_caught"], path + ".times_caught")
		if into.times_caught <= 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".times_caught", "expected a positive count")
	if object.has("chant"):
		var chant: Dictionary = _obj(object["chant"], path + ".chant", ["stage", "left_ms"])
		if _error: return
		into.chant_stage = _int64(chant["stage"], path + ".chant.stage")
		into.chant_left_ms = _int64(chant["left_ms"], path + ".chant.left_ms")
		if into.chant_stage < 0 or into.chant_left_ms < 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".chant", "expected a stage and the time left")


func _decode_corpse(value: Variant, path: String) -> Values.CorpseSnapshot:
	var fields: Array[String] = ["corpse_item_instance_id", "victim_character_id", "victim_display_name", "victim_gender", "victim_age", "decay_stage", "maximum_contents_encumbrance", "worn_items", "world_location", "map_position"]
	if value is Dictionary and value.has("age_ms"):
		fields.append("age_ms")
	var object: Dictionary = _obj(value, path, fields)
	if _error: return null
	var worn_values: Array = _array(object["worn_items"], path + ".worn_items")
	var worn: Array[Values.CorpseWornItemSnapshot] = []
	for index: int in range(worn_values.size()):
		var record: Dictionary = _obj(worn_values[index], path + ".worn_items[%d]" % index, ["armor_type", "item_instance_id"])
		worn.append(Values.CorpseWornItemSnapshot.new(StringName(_string(record.get("armor_type"), path + ".worn_items[%d].armor_type" % index)), StringName(_string(record.get("item_instance_id"), path + ".worn_items[%d].item_instance_id" % index))))
	var corpse := Values.CorpseSnapshot.new(StringName(_string(object["corpse_item_instance_id"], path + ".corpse_item_instance_id")), StringName(_string(object["victim_character_id"], path + ".victim_character_id")), _string(object["victim_display_name"], path + ".victim_display_name"), StringName(_string(object["victim_gender"], path + ".victim_gender")), _int64(object["victim_age"], path + ".victim_age"), _int64(object["decay_stage"], path + ".decay_stage"), _int64(object["maximum_contents_encumbrance"], path + ".maximum_contents_encumbrance"), worn, _decode_location(object["world_location"], path + ".world_location"), _decode_position(object["map_position"], path + ".map_position"))
	if object.has("age_ms"):
		corpse.age_ms = _int64(object["age_ms"], path + ".age_ms")
		if corpse.age_ms <= 0: _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path + ".age_ms", "written only above 0")
	return corpse


func _decode_location(value: Variant, path: String) -> Values.WorldLocationSnapshot:
	var object: Dictionary = _obj(value, path, ["region_id", "map_id", "zone_id", "combat_location_id"])
	return Values.WorldLocationSnapshot.new(StringName(_string(object.get("region_id"), path + ".region_id")), StringName(_string(object.get("map_id"), path + ".map_id")), StringName(_string(object.get("zone_id"), path + ".zone_id")), StringName(_string(object.get("combat_location_id"), path + ".combat_location_id")))


func _decode_position(value: Variant, path: String) -> Values.MapPositionSnapshot:
	var object: Dictionary = _obj(value, path, ["x", "y"])
	return Values.MapPositionSnapshot.new(_finite(object.get("x"), path + ".x"), _finite(object.get("y"), path + ".y"))


func _decode_rng(value: Variant, path: String) -> RandomStreamSnapshot:
	var object: Dictionary = _obj(value, path, ["adapter_id", "seed", "state"])
	var result := RandomStreamSnapshot.new(StringName(_string(object.get("adapter_id"), path + ".adapter_id")), _int64(object.get("seed"), path + ".seed"), _int64(object.get("state"), path + ".state"))
	if not result.is_supported(): _fail(GameSaveResult.Outcome.INVALID_RANDOM_STREAM, path + ".adapter_id")
	return result


func _decode_items(value: Variant, path: String) -> NativeItemStateSnapshot:
	if typeof(value) != TYPE_DICTIONARY:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected object")
		return null
	var raw: Dictionary = value
	if not raw.has("schema_version"):
		_fail(GameSaveResult.Outcome.MISSING_FIELD, path + ".schema_version")
		return null
	var schema: int = _small_int(raw["schema_version"], path + ".schema_version")
	if _error: return null
	if schema not in [1, 2, NativeItemStateSnapshot.CURRENT_SCHEMA_VERSION]:
		_fail(GameSaveResult.Outcome.UNSUPPORTED_ITEM_SCHEMA, path + ".schema_version")
		return null
	var keys: Array[String] = ["schema_version", "records", "combined_stacks", "equipment", "armor"]
	if schema >= 2:
		keys.append("food_consumables")
	if schema == 3:
		keys.append("liquid_consumables")
	var object: Dictionary = _obj(value, path, keys)
	if _error: return null
	var records: Array[NativeItemRecord] = []
	var record_values: Array = _array(object["records"], path + ".records")
	for index: int in range(record_values.size()):
		var record_path: String = path + ".records[%d]" % index
		var record: Dictionary = _obj(record_values[index], record_path, ["item_instance_id", "item_definition_id", "own_weight", "direct_parent"])
		var parent: ContainmentEndpoint = null
		if record.get("direct_parent") != null:
			var parent_object: Dictionary = _obj(record["direct_parent"], record_path + ".direct_parent", ["kind", "endpoint_id"])
			parent = Endpoint.new(_endpoint_kind_value(_string(parent_object.get("kind"), record_path + ".direct_parent.kind"), record_path + ".direct_parent.kind"), StringName(_string(parent_object.get("endpoint_id"), record_path + ".direct_parent.endpoint_id")))
		records.append(NativeItemRecord.new(StringName(_string(record.get("item_instance_id"), record_path + ".item_instance_id")), StringName(_string(record.get("item_definition_id"), record_path + ".item_definition_id")), _int64(record.get("own_weight"), record_path + ".own_weight"), parent))
	var stacks: Array[NativeCombinedStackRecord] = []
	var stack_values: Array = _array(object["combined_stacks"], path + ".combined_stacks")
	for index: int in range(stack_values.size()):
		var record_path: String = path + ".combined_stacks[%d]" % index
		var record: Dictionary = _obj(stack_values[index], record_path, ["item_instance_id", "amount"])
		stacks.append(NativeCombinedStackRecord.new(StringName(_string(record.get("item_instance_id"), record_path + ".item_instance_id")), _int64(record.get("amount"), record_path + ".amount")))
	var equipment: Array[NativeCharacterEquipmentRecord] = []
	var equipment_values: Array = _array(object["equipment"], path + ".equipment")
	for index: int in range(equipment_values.size()):
		var record_path: String = path + ".equipment[%d]" % index
		var record: Dictionary = _obj(equipment_values[index], record_path, ["character_id", "primary_item_instance_id", "secondary_item_instance_id"])
		equipment.append(NativeCharacterEquipmentRecord.new(StringName(_string(record.get("character_id"), record_path + ".character_id")), _nullable_id(record.get("primary_item_instance_id"), record_path + ".primary_item_instance_id"), _nullable_id(record.get("secondary_item_instance_id"), record_path + ".secondary_item_instance_id")))
	var armor: Array[NativeCharacterArmorRecord] = []
	var armor_values: Array = _array(object["armor"], path + ".armor")
	for index: int in range(armor_values.size()):
		var record_path: String = path + ".armor[%d]" % index
		var record: Dictionary = _obj(armor_values[index], record_path, ["character_id", "slots"])
		var slot_values: Array = _array(record.get("slots"), record_path + ".slots")
		var slots: Array[NativeArmorSlotRecord] = []
		for slot_index: int in range(slot_values.size()):
			var slot_path: String = record_path + ".slots[%d]" % slot_index
			var slot: Dictionary = _obj(slot_values[slot_index], slot_path, ["armor_type", "item_instance_id"])
			slots.append(NativeArmorSlotRecord.new(StringName(_string(slot.get("armor_type"), slot_path + ".armor_type")), StringName(_string(slot.get("item_instance_id"), slot_path + ".item_instance_id"))))
		armor.append(NativeCharacterArmorRecord.new(StringName(_string(record.get("character_id"), record_path + ".character_id")), slots))
	var foods: Array[NativeFoodConsumableRecord] = []
	if schema >= 2:
		var food_values: Array = _array(object["food_consumables"], path + ".food_consumables")
		for index: int in range(food_values.size()):
			var record_path: String = path + ".food_consumables[%d]" % index
			var record: Dictionary = _obj(food_values[index], record_path, ["item_instance_id", "remaining_portions", "current_value"])
			foods.append(NativeFoodConsumableRecord.new(StringName(_string(record.get("item_instance_id"), record_path + ".item_instance_id")), _int64(record.get("remaining_portions"), record_path + ".remaining_portions"), _int64(record.get("current_value"), record_path + ".current_value")))
	var liquids: Array[NativeLiquidConsumableRecord] = []
	if schema == 3:
		var liquid_values: Array = _array(object["liquid_consumables"], path + ".liquid_consumables")
		for index: int in range(liquid_values.size()):
			var record_path: String = path + ".liquid_consumables[%d]" % index
			var liquid_keys: Array[String] = ["item_instance_id", "content", "remaining"]
			for optional: String in ["drink_func", "slumber_effect"]:
				if liquid_values[index] is Dictionary and (liquid_values[index] as Dictionary).has(optional):
					liquid_keys.append(optional)
			var record: Dictionary = _obj(liquid_values[index], record_path, liquid_keys)
			liquids.append(NativeLiquidConsumableRecord.new(
				StringName(_string(record.get("item_instance_id"), record_path + ".item_instance_id")),
				_liquid_content_value(_string(record.get("content"), record_path + ".content"), record_path + ".content"),
				_int64(record.get("remaining"), record_path + ".remaining"),
				StringName(_string(record.get("drink_func"), record_path + ".drink_func")) if record.has("drink_func") else &"",
				_int64(record.get("slumber_effect"), record_path + ".slumber_effect") if record.has("slumber_effect") else 0,
			))
	# v1: no food/liquid; v2: no liquid. Definition validation rejects a live
	# consumable missing its record. Never synthesize/refill on legacy decode.
	return NativeItemStateSnapshot.new(NativeItemStateSnapshot.CURRENT_SCHEMA_VERSION, records, stacks, equipment, armor, foods, liquids, true)


func _liquid_content_value(value: String, path: String) -> LiquidState.Content:
	match value:
		"RED_WINE": return LiquidState.Content.RED_WINE
		"CLEAR_WATER": return LiquidState.Content.CLEAR_WATER
	_fail(GameSaveResult.Outcome.INVALID_SNAPSHOT, path, "unknown liquid content")
	return LiquidState.Content.RED_WINE


func _obj(value: Variant, path: String, expected_keys: Array[String]) -> Dictionary:
	if _error: return {}
	if typeof(value) != TYPE_DICTIONARY:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected object")
		return {}
	var object: Dictionary = value
	for key: String in expected_keys:
		if not object.has(key):
			_fail(GameSaveResult.Outcome.MISSING_FIELD, path + "." + key)
			return {}
	for key: Variant in object.keys():
		if typeof(key) != TYPE_STRING or not expected_keys.has(key):
			_fail(GameSaveResult.Outcome.INVALID_ROOT, path + "." + str(key), "unknown field")
			return {}
	return object


func _array(value: Variant, path: String) -> Array:
	if _error: return []
	if typeof(value) != TYPE_ARRAY:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected array")
		return []
	return value


func _string(value: Variant, path: String) -> String:
	if _error: return ""
	if typeof(value) != TYPE_STRING:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected string")
		return ""
	return value


func _bool(value: Variant, path: String) -> bool:
	if _error: return false
	if typeof(value) != TYPE_BOOL:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected boolean")
		return false
	return value


func _small_int(value: Variant, path: String) -> int:
	if _error: return 0
	if typeof(value) == TYPE_INT:
		return value
	if typeof(value) == TYPE_FLOAT and is_finite(value) and floor(value) == value and value >= -2147483648.0 and value <= 2147483647.0:
		return int(value)
	else:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected integer")
		return 0


func _int64(value: Variant, path: String) -> int:
	if _error: return 0
	var result: GameSaveResult = DecimalInt64Codec.decode(value, path)
	if not result.succeeded():
		_error = result
		return 0
	return DecimalInt64Codec.integer_value(result)


func _finite(value: Variant, path: String) -> float:
	if _error: return 0.0
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "expected number")
		return 0.0
	var number: float = float(value)
	if not is_finite(number):
		_fail(GameSaveResult.Outcome.INVALID_FINITE_NUMBER, path)
		return 0.0
	return number


func _decode_id_array(value: Variant, path: String) -> Array[StringName]:
	var values: Array = _array(value, path)
	var result: Array[StringName] = []
	for index: int in range(values.size()): result.append(StringName(_string(values[index], path + "[%d]" % index)))
	return result


func _nullable_id(value: Variant, path: String) -> StringName:
	if value == null: return &""
	var decoded: String = _string(value, path)
	if decoded.is_empty(): _fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "optional ID must be null or nonempty")
	return StringName(decoded)


func _endpoint_kind(kind: int) -> String:
	match kind:
		Endpoint.Kind.CHARACTER: return "character"
		Endpoint.Kind.ITEM: return "item"
		Endpoint.Kind.WORLD: return "world"
	return "invalid"


func _endpoint_kind_value(value: String, path: String) -> int:
	match value:
		"character": return Endpoint.Kind.CHARACTER
		"item": return Endpoint.Kind.ITEM
		"world": return Endpoint.Kind.WORLD
	_fail(GameSaveResult.Outcome.INVALID_FIELD_TYPE, path, "unknown endpoint kind")
	return Endpoint.Kind.INVALID


func _fail(outcome: int, path: String, detail: String = "") -> void:
	if _error == null: _error = GameSaveResult.failure(outcome, path, detail)


static func _i(value: int) -> String:
	return DecimalInt64Codec.encode(value)
