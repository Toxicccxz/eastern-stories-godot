class_name GameSaveValueTypes
extends RefCounted

## Cohesive value records used by the game-save schema. These are persistence
## DTOs only: they do not capture or restore live gameplay authorities.

class OptionalText extends RefCounted:
	var has_value: bool
	var value: String

	func _init(p_has_value: bool = false, p_value: String = "") -> void:
		has_value = p_has_value
		value = p_value

	static func none() -> OptionalText:
		return OptionalText.new()

	static func some(p_value: String) -> OptionalText:
		return OptionalText.new(true, p_value)

	func duplicate_snapshot() -> OptionalText:
		return OptionalText.new(has_value, value)


class GameSaveMetadata extends RefCounted:
	var format_id: String
	var schema_version: int
	var saved_at_utc: String
	var build_commit: OptionalText
	var storage_profile: StringName
	var slot_id: StringName

	func _init(
		p_format_id: String = "",
		p_schema_version: int = 0,
		p_saved_at_utc: String = "",
		p_build_commit: OptionalText = null,
		p_storage_profile: StringName = &"",
		p_slot_id: StringName = &"",
	) -> void:
		format_id = p_format_id
		schema_version = p_schema_version
		saved_at_utc = p_saved_at_utc
		build_commit = OptionalText.none() if p_build_commit == null else p_build_commit.duplicate_snapshot()
		storage_profile = p_storage_profile
		slot_id = p_slot_id

	func duplicate_snapshot() -> GameSaveMetadata:
		return GameSaveMetadata.new(format_id, schema_version, saved_at_utc, build_commit, storage_profile, slot_id)


class ItemIdAllocatorSnapshot extends RefCounted:
	var scope: StringName
	var next_dynamic_sequence: int

	func _init(p_scope: StringName = &"", p_next_dynamic_sequence: int = 0) -> void:
		scope = p_scope
		next_dynamic_sequence = p_next_dynamic_sequence

	func duplicate_snapshot() -> ItemIdAllocatorSnapshot:
		return ItemIdAllocatorSnapshot.new(scope, next_dynamic_sequence)


class BaseAttributesSnapshot extends RefCounted:
	var strength: int
	var courage: int
	var intelligence: int
	var spirituality: int
	var composure: int
	var personality: int
	var constitution: int
	var karma: int
	var force_factor: int
	var bellicosity: int

	func _init(
		p_strength: int = 0, p_courage: int = 0, p_intelligence: int = 0,
		p_spirituality: int = 0, p_composure: int = 0, p_personality: int = 0,
		p_constitution: int = 0, p_karma: int = 0, p_force_factor: int = 0,
		p_bellicosity: int = 0,
	) -> void:
		strength = p_strength
		courage = p_courage
		intelligence = p_intelligence
		spirituality = p_spirituality
		composure = p_composure
		personality = p_personality
		constitution = p_constitution
		karma = p_karma
		force_factor = p_force_factor
		bellicosity = p_bellicosity

	func duplicate_snapshot() -> BaseAttributesSnapshot:
		return BaseAttributesSnapshot.new(strength, courage, intelligence, spirituality, composure, personality, constitution, karma, force_factor, bellicosity)


class ResourceTrackSnapshot extends RefCounted:
	var current: int
	var effective: int
	var maximum: int

	func _init(p_current: int = 0, p_effective: int = 0, p_maximum: int = 0) -> void:
		current = p_current
		effective = p_effective
		maximum = p_maximum

	func duplicate_snapshot() -> ResourceTrackSnapshot:
		return ResourceTrackSnapshot.new(current, effective, maximum)


class InternalResourcesSnapshot extends RefCounted:
	var force: int
	var max_force: int
	var mana: int
	var max_mana: int
	var atman: int
	var max_atman: int
	var food: int
	var water: int

	func _init(
		p_force: int = 0, p_max_force: int = 0, p_mana: int = 0,
		p_max_mana: int = 0, p_atman: int = 0, p_max_atman: int = 0,
		p_food: int = 0, p_water: int = 0,
	) -> void:
		force = p_force
		max_force = p_max_force
		mana = p_mana
		max_mana = p_max_mana
		atman = p_atman
		max_atman = p_max_atman
		food = p_food
		water = p_water

	func duplicate_snapshot() -> InternalResourcesSnapshot:
		return InternalResourcesSnapshot.new(force, max_force, mana, max_mana, atman, max_atman, food, water)


class ProgressionSnapshot extends RefCounted:
	var combat_experience: int
	var potential: int
	var potential_spent: int
	var score: int
	var kills: int
	var berserk_warned: bool
	## CharacterProgressionState.gain_carry (A2); 0 for most characters.
	var gain_carry: int

	func _init(p_combat_experience: int = 0, p_potential: int = 0, p_potential_spent: int = 0, p_score: int = 0, p_kills: int = 0, p_berserk_warned: bool = false, p_gain_carry: int = 0) -> void:
		combat_experience = p_combat_experience
		potential = p_potential
		potential_spent = p_potential_spent
		score = p_score
		kills = p_kills
		berserk_warned = p_berserk_warned
		gain_carry = p_gain_carry

	func duplicate_snapshot() -> ProgressionSnapshot:
		return ProgressionSnapshot.new(combat_experience, potential, potential_spent, score, kills, berserk_warned, gain_carry)


class SkillValueSnapshot extends RefCounted:
	var skill_id: StringName
	var value: int

	func _init(p_skill_id: StringName = &"", p_value: int = 0) -> void:
		skill_id = p_skill_id
		value = p_value

	func duplicate_snapshot() -> SkillValueSnapshot:
		return SkillValueSnapshot.new(skill_id, value)


class SkillMappingSnapshot extends RefCounted:
	var use_id: StringName
	var skill_id: StringName

	func _init(p_use_id: StringName = &"", p_skill_id: StringName = &"") -> void:
		use_id = p_use_id
		skill_id = p_skill_id

	func duplicate_snapshot() -> SkillMappingSnapshot:
		return SkillMappingSnapshot.new(use_id, skill_id)


class SkillStateSnapshot extends RefCounted:
	var has_skills_mapping: bool
	var has_learned_mapping: bool
	var _raw_levels: Array[SkillValueSnapshot] = []
	var _learned_progress: Array[SkillValueSnapshot] = []
	var _mappings: Array[SkillMappingSnapshot] = []
	var raw_levels: Array[SkillValueSnapshot]:
		get: return _copy_skill_values(_raw_levels)
	var learned_progress: Array[SkillValueSnapshot]:
		get: return _copy_skill_values(_learned_progress)
	var mappings: Array[SkillMappingSnapshot]:
		get:
			var result: Array[SkillMappingSnapshot] = []
			for record: SkillMappingSnapshot in _mappings:
				result.append(null if record == null else record.duplicate_snapshot())
			return result

	## `p_adopt`: see CharacterStateSnapshot.
	func _init(
		p_has_skills_mapping: bool = false, p_has_learned_mapping: bool = false,
		p_raw_levels: Array[SkillValueSnapshot] = [], p_learned_progress: Array[SkillValueSnapshot] = [],
		p_mappings: Array[SkillMappingSnapshot] = [], p_adopt: bool = false,
	) -> void:
		has_skills_mapping = p_has_skills_mapping
		has_learned_mapping = p_has_learned_mapping
		if p_adopt:
			_raw_levels = p_raw_levels
			_learned_progress = p_learned_progress
			_mappings = p_mappings
		else:
			_raw_levels = _copy_skill_values(p_raw_levels)
			_learned_progress = _copy_skill_values(p_learned_progress)
			for record: SkillMappingSnapshot in p_mappings:
				_mappings.append(null if record == null else record.duplicate_snapshot())
		_raw_levels.sort_custom(_skill_value_before)
		_learned_progress.sort_custom(_skill_value_before)
		_mappings.sort_custom(_skill_mapping_before)

	func duplicate_snapshot() -> SkillStateSnapshot:
		return SkillStateSnapshot.new(has_skills_mapping, has_learned_mapping, _raw_levels, _learned_progress, _mappings)

	static func _copy_skill_values(source: Array[SkillValueSnapshot]) -> Array[SkillValueSnapshot]:
		var result: Array[SkillValueSnapshot] = []
		for record: SkillValueSnapshot in source:
			result.append(null if record == null else record.duplicate_snapshot())
		return result

	static func _skill_value_before(left: SkillValueSnapshot, right: SkillValueSnapshot) -> bool:
		if left == null: return right != null
		if right == null: return false
		return String(left.skill_id) < String(right.skill_id)

	static func _skill_mapping_before(left: SkillMappingSnapshot, right: SkillMappingSnapshot) -> bool:
		if left == null: return right != null
		if right == null: return false
		return String(left.use_id) < String(right.use_id)


class ConditionSnapshot extends RefCounted:
	const KIND_DURATION: StringName = &"duration"
	const KIND_POISON: StringName = &"poison"
	var condition_id: StringName
	var payload_kind: StringName
	var remaining: int
	var damage: int
	var legacy_message: String

	func _init(
		p_condition_id: StringName = &"", p_payload_kind: StringName = &"",
		p_remaining: int = 0, p_damage: int = 0, p_legacy_message: String = "",
	) -> void:
		condition_id = p_condition_id
		payload_kind = p_payload_kind
		remaining = p_remaining
		damage = p_damage
		legacy_message = p_legacy_message

	static func duration(p_condition_id: StringName, p_remaining: int) -> ConditionSnapshot:
		return ConditionSnapshot.new(p_condition_id, KIND_DURATION, p_remaining)

	static func poison(p_condition_id: StringName, p_damage: int, p_remaining: int, p_message: String) -> ConditionSnapshot:
		return ConditionSnapshot.new(p_condition_id, KIND_POISON, p_remaining, p_damage, p_message)

	func duplicate_snapshot() -> ConditionSnapshot:
		return ConditionSnapshot.new(condition_id, payload_kind, remaining, damage, legacy_message)


class FamilySnapshot extends RefCounted:
	var family_id: StringName
	var generation: int

	func _init(p_family_id: StringName = &"", p_generation: int = 0) -> void:
		family_id = p_family_id
		generation = p_generation

	func duplicate_snapshot() -> FamilySnapshot:
		return FamilySnapshot.new(family_id, generation)


class ApprenticeshipSnapshot extends RefCounted:
	var master_teacher_id: StringName
	var legacy_master_name: String
	var betrayer_count: int

	func _init(p_master_teacher_id: StringName = &"", p_legacy_master_name: String = "", p_betrayer_count: int = 0) -> void:
		master_teacher_id = p_master_teacher_id
		legacy_master_name = p_legacy_master_name
		betrayer_count = p_betrayer_count

	func duplicate_snapshot() -> ApprenticeshipSnapshot:
		return ApprenticeshipSnapshot.new(master_teacher_id, legacy_master_name, betrayer_count)


class CharacterStateSnapshot extends RefCounted:
	var gender: StringName
	var attributes: BaseAttributesSnapshot
	var gin: ResourceTrackSnapshot
	var kee: ResourceTrackSnapshot
	var sen: ResourceTrackSnapshot
	var internal_resources: InternalResourcesSnapshot
	var progression: ProgressionSnapshot
	var skills: SkillStateSnapshot
	var _conditions: Array[ConditionSnapshot] = []
	var conditions: Array[ConditionSnapshot]:
		get:
			var result: Array[ConditionSnapshot] = []
			for record: ConditionSnapshot in _conditions:
				result.append(null if record == null else record.duplicate_snapshot())
			return result
	var family: FamilySnapshot
	var apprenticeship: ApprenticeshipSnapshot
	var affiliation: CharacterAffiliationState
	## LPC marks/<name> (CharacterState.marks); empty for most characters.
	var marks: Dictionary[String, int] = {}
	## CharacterState.timed_applies (powerup): empty for most characters.
	var timed_applies: Array[CharacterTimedApplies.Entry] = []
	## CharacterState.quest (朱鸿雪's task); default for most characters.
	var quest: CharacterQuestState = CharacterQuestState.new()
	## LPC vendetta/<mark> (CharacterState.vendetta); empty for most characters.
	var vendetta: Dictionary[String, int] = {}
	## CharacterState.applies (create()'s drawn set_temp apply/*); empty for most characters.
	var applies: Dictionary[String, int] = {}
	## CharacterState.seen_npcs (游识神通's list); empty for NPCs.
	var seen_npcs: Dictionary[String, int] = {}
	## CharacterState.journal and known_items (任务 page, 百科); empty for NPCs.
	var journal: Dictionary[String, int] = {}
	var known_items: Dictionary[String, int] = {}
	## CharacterState.known_moves (识招); empty for NPCs.
	var known_moves: Dictionary[String, int] = {}
	## CharacterState.insights (战斗拍数 D's 见识录 notes); empty for NPCs.
	var insights: Dictionary[String, int] = {}
	## CharacterState.asked_topics (打听 heard); empty for NPCs.
	var asked_topics: Dictionary[String, int] = {}
	## CharacterState.visited_maps, waypoint_map and waypoint_zone (地图页); empty for NPCs.
	var visited_maps: Dictionary[String, int] = {}
	var waypoint_map: StringName = &""
	var waypoint_zone: StringName = &""
	## CharacterState.milestones (A2 历练 rewards); empty for NPCs.
	var milestones: Dictionary[String, int] = {}
	## CharacterState.quests (任务系统); empty for NPCs.
	var quests: Dictionary[String, int] = {}
	## CharacterState.deeds (DeedLog); empty for NPCs.
	var deeds: Array[DeedLog.Deed] = []
	## CharacterState.bounty (A2 雪亭驿 board); default for NPCs.
	var bounty: BountyState = BountyState.new()
	## CharacterState.counters (taolin_steps); empty for most characters.
	var counters: Dictionary[String, int] = {}
	## CharacterState.ghost (damage.c); false for most characters.
	var ghost: bool = false
	## CharacterState.roads (RoadHappenings); empty for NPCs.
	var roads: Dictionary[String, int] = {}

	## A snapshot keeps copies of the parts it is given, so nothing that made them can change it
	## afterwards. `p_adopt`: the parts are new and nothing else holds them (a save capture's own,
	## made for this snapshot alone): they become its own as they are (手机试玩, 2026-11-20: each
	## NPC's record was copied over and over on the way into a save, most of a second on a phone).
	## The affiliation, a live state, is copied either way.
	func _init(
		p_gender: StringName = &"", p_attributes: BaseAttributesSnapshot = null,
		p_gin: ResourceTrackSnapshot = null, p_kee: ResourceTrackSnapshot = null, p_sen: ResourceTrackSnapshot = null,
		p_internal_resources: InternalResourcesSnapshot = null, p_progression: ProgressionSnapshot = null,
		p_skills: SkillStateSnapshot = null, p_conditions: Array[ConditionSnapshot] = [],
		p_family: FamilySnapshot = null, p_apprenticeship: ApprenticeshipSnapshot = null,
		p_affiliation: CharacterAffiliationState = null, p_adopt: bool = false,
	) -> void:
		gender = p_gender
		if p_adopt:
			attributes = BaseAttributesSnapshot.new() if p_attributes == null else p_attributes
			gin = ResourceTrackSnapshot.new() if p_gin == null else p_gin
			kee = ResourceTrackSnapshot.new() if p_kee == null else p_kee
			sen = ResourceTrackSnapshot.new() if p_sen == null else p_sen
			internal_resources = InternalResourcesSnapshot.new() if p_internal_resources == null else p_internal_resources
			progression = ProgressionSnapshot.new() if p_progression == null else p_progression
			skills = SkillStateSnapshot.new() if p_skills == null else p_skills
			_conditions = p_conditions
			family = FamilySnapshot.new() if p_family == null else p_family
			apprenticeship = ApprenticeshipSnapshot.new() if p_apprenticeship == null else p_apprenticeship
		else:
			attributes = BaseAttributesSnapshot.new() if p_attributes == null else p_attributes.duplicate_snapshot()
			gin = ResourceTrackSnapshot.new() if p_gin == null else p_gin.duplicate_snapshot()
			kee = ResourceTrackSnapshot.new() if p_kee == null else p_kee.duplicate_snapshot()
			sen = ResourceTrackSnapshot.new() if p_sen == null else p_sen.duplicate_snapshot()
			internal_resources = InternalResourcesSnapshot.new() if p_internal_resources == null else p_internal_resources.duplicate_snapshot()
			progression = ProgressionSnapshot.new() if p_progression == null else p_progression.duplicate_snapshot()
			skills = SkillStateSnapshot.new() if p_skills == null else p_skills.duplicate_snapshot()
			for record: ConditionSnapshot in p_conditions:
				_conditions.append(null if record == null else record.duplicate_snapshot())
			family = FamilySnapshot.new() if p_family == null else p_family.duplicate_snapshot()
			apprenticeship = ApprenticeshipSnapshot.new() if p_apprenticeship == null else p_apprenticeship.duplicate_snapshot()
		_conditions.sort_custom(_condition_before)
		affiliation =CharacterAffiliationState.legacy(not family.family_id.is_empty() or not apprenticeship.master_teacher_id.is_empty()) if p_affiliation == null else p_affiliation.duplicate_snapshot()

	func duplicate_snapshot() -> CharacterStateSnapshot:
		return CharacterStateSnapshot.new(gender, attributes, gin, kee, sen, internal_resources, progression, skills, _conditions, family, apprenticeship, affiliation).with_marks(marks).with_timed_applies(timed_applies).with_quest(quest).with_vendetta(vendetta).with_applies(applies).with_seen_npcs(seen_npcs).with_journal(journal, known_items).with_known_moves(known_moves, insights).with_atlas(visited_maps, waypoint_map, waypoint_zone).with_counters(counters).with_ghost(ghost).with_milestones(milestones).with_bounty(bounty).with_quests(quests).with_deeds(deeds).with_asked(asked_topics).with_roads(roads)

	func with_roads(p_roads: Dictionary[String, int]) -> CharacterStateSnapshot:
		roads = p_roads.duplicate()
		return self

	func with_milestones(p_milestones: Dictionary[String, int]) -> CharacterStateSnapshot:
		milestones = p_milestones.duplicate()
		return self

	func with_quests(p_quests: Dictionary[String, int]) -> CharacterStateSnapshot:
		quests = p_quests.duplicate()
		return self

	func with_deeds(p_deeds: Array[DeedLog.Deed]) -> CharacterStateSnapshot:
		deeds.clear()
		for deed: DeedLog.Deed in p_deeds:
			if deed != null:
				deeds.append(deed.duplicate_deed())
		return self

	func with_bounty(p_bounty: BountyState) -> CharacterStateSnapshot:
		bounty = BountyState.new() if p_bounty == null else p_bounty.duplicate_state()
		return self

	func with_marks(p_marks: Dictionary[String, int]) -> CharacterStateSnapshot:
		marks = p_marks.duplicate()
		return self

	func with_quest(p_quest: CharacterQuestState) -> CharacterStateSnapshot:
		quest = CharacterQuestState.new() if p_quest == null else p_quest.duplicate_state()
		return self

	func with_vendetta(p_vendetta: Dictionary[String, int]) -> CharacterStateSnapshot:
		vendetta = p_vendetta.duplicate()
		return self

	func with_applies(p_applies: Dictionary[String, int]) -> CharacterStateSnapshot:
		applies = p_applies.duplicate()
		return self

	func with_seen_npcs(p_seen: Dictionary[String, int]) -> CharacterStateSnapshot:
		seen_npcs = p_seen.duplicate()
		return self

	func with_journal(p_journal: Dictionary[String, int], p_known_items: Dictionary[String, int]) -> CharacterStateSnapshot:
		journal = p_journal.duplicate()
		known_items = p_known_items.duplicate()
		return self

	func with_known_moves(p_known_moves: Dictionary[String, int], p_insights: Dictionary[String, int] = {}) -> CharacterStateSnapshot:
		known_moves = p_known_moves.duplicate()
		insights = p_insights.duplicate()
		return self


	func with_asked(p_asked_topics: Dictionary[String, int]) -> CharacterStateSnapshot:
		asked_topics = p_asked_topics.duplicate()
		return self


	func with_atlas(p_visited_maps: Dictionary[String, int], p_waypoint_map: StringName, p_waypoint_zone: StringName) -> CharacterStateSnapshot:
		visited_maps = p_visited_maps.duplicate()
		waypoint_map = p_waypoint_map
		waypoint_zone = p_waypoint_zone
		return self

	func with_counters(p_counters: Dictionary[String, int]) -> CharacterStateSnapshot:
		counters = p_counters.duplicate()
		return self

	func with_ghost(p_ghost: bool) -> CharacterStateSnapshot:
		ghost = p_ghost
		return self

	func with_timed_applies(p_entries: Array[CharacterTimedApplies.Entry]) -> CharacterStateSnapshot:
		timed_applies.clear()
		for entry: CharacterTimedApplies.Entry in p_entries:
			timed_applies.append(null if entry == null else entry.duplicate_entry())
		return self

	static func _condition_before(left: ConditionSnapshot, right: ConditionSnapshot) -> bool:
		if left == null: return right != null
		if right == null: return false
		return String(left.condition_id) < String(right.condition_id)


class WorldLocationSnapshot extends RefCounted:
	var region_id: StringName
	var map_id: StringName
	var zone_id: StringName
	var combat_location_id: StringName

	func _init(p_region_id: StringName = &"", p_map_id: StringName = &"", p_zone_id: StringName = &"", p_combat_location_id: StringName = &"") -> void:
		region_id = p_region_id
		map_id = p_map_id
		zone_id = p_zone_id
		combat_location_id = p_combat_location_id

	func duplicate_snapshot() -> WorldLocationSnapshot:
		return WorldLocationSnapshot.new(region_id, map_id, zone_id, combat_location_id)


## An item lying on a map's floor away from any spawn marker (dropped, or
## carried off and dropped elsewhere): where its view stands. Its WORLD parent
## in the item records is the zone (`world_location`).
class FloorItemSnapshot extends RefCounted:
	var item_instance_id: StringName
	var world_location: WorldLocationSnapshot
	var map_position: MapPositionSnapshot

	func _init(p_item_instance_id: StringName = &"", p_world_location: WorldLocationSnapshot = null, p_map_position: MapPositionSnapshot = null) -> void:
		item_instance_id = p_item_instance_id
		world_location = WorldLocationSnapshot.new() if p_world_location == null else p_world_location.duplicate_snapshot()
		map_position = MapPositionSnapshot.new() if p_map_position == null else p_map_position.duplicate_snapshot()

	func duplicate_snapshot() -> FloorItemSnapshot:
		return FloorItemSnapshot.new(item_instance_id, world_location, map_position)


class MapPositionSnapshot extends RefCounted:
	var x: float
	var y: float

	func _init(p_x: float = 0.0, p_y: float = 0.0) -> void:
		x = p_x
		y = p_y

	func has_finite_coordinates() -> bool:
		return is_finite(x) and is_finite(y)

	func duplicate_snapshot() -> MapPositionSnapshot:
		return MapPositionSnapshot.new(x, y)


class PlayerIdentitySnapshot extends RefCounted:
	var display_name: String
	var title: String
	var age: int
	var race_id: StringName

	func _init(p_display_name: String, p_title: String, p_age: int, p_race_id: StringName) -> void:
		display_name = p_display_name
		title = p_title
		age = p_age
		race_id = p_race_id

	func duplicate_snapshot() -> PlayerIdentitySnapshot:
		return PlayerIdentitySnapshot.new(display_name, title, age, race_id)

	func is_legacy_technical() -> bool:
		return display_name == "Player" and title.is_empty() and age == 20 and race_id == &"human"


class PlayerBodySnapshot extends RefCounted:
	var body_weight: int
	var maximum_encumbrance: int

	func _init(p_body_weight: int = 0, p_maximum_encumbrance: int = 0) -> void:
		body_weight = p_body_weight
		maximum_encumbrance = p_maximum_encumbrance

	func duplicate_snapshot() -> PlayerBodySnapshot:
		return PlayerBodySnapshot.new(body_weight, maximum_encumbrance)


class PlayerRuntimeSnapshot extends RefCounted:
	var character_id: StringName
	var character: CharacterStateSnapshot
	var life_status: StringName
	var exists_in_world: bool
	var combat_available: bool
	var identity: PlayerIdentitySnapshot
	var body_facts: PlayerBodySnapshot
	var world_location: WorldLocationSnapshot
	var map_position: MapPositionSnapshot
	## The player's set_temp() flags (WorldPlayerRuntimeState.temp_marks): a quest chain's
	## steps (晚月庄's 竹蜻蜓 secret), a cup in hand; empty when there are none.
	var temps: Dictionary[String, int] = {}
	## The player's busy (ActionBusyState): the beats left and the interrupt value; 0 when free.
	var busy_value: int = 0
	var busy_interrupt: int = 0

	func _init(
		p_character_id: StringName = &"", p_character: CharacterStateSnapshot = null,
		p_life_status: StringName = &"active", p_exists_in_world: bool = true,
		p_combat_available: bool = true,
		p_world_location: WorldLocationSnapshot = null, p_map_position: MapPositionSnapshot = null,
		p_identity: PlayerIdentitySnapshot = null, p_body_facts: PlayerBodySnapshot = null,
		p_adopt: bool = false,
	) -> void:
		character_id = p_character_id
		life_status = p_life_status
		exists_in_world = p_exists_in_world
		combat_available = p_combat_available
		if p_adopt: # See CharacterStateSnapshot.
			character = CharacterStateSnapshot.new() if p_character == null else p_character
			identity = p_identity
			body_facts = p_body_facts
			world_location = WorldLocationSnapshot.new() if p_world_location == null else p_world_location
			map_position = MapPositionSnapshot.new() if p_map_position == null else p_map_position
			return
		character = CharacterStateSnapshot.new() if p_character == null else p_character.duplicate_snapshot()
		identity = null if p_identity == null else p_identity.duplicate_snapshot()
		body_facts = null if p_body_facts == null else p_body_facts.duplicate_snapshot()
		world_location = WorldLocationSnapshot.new() if p_world_location == null else p_world_location.duplicate_snapshot()
		map_position = MapPositionSnapshot.new() if p_map_position == null else p_map_position.duplicate_snapshot()

	func duplicate_snapshot() -> PlayerRuntimeSnapshot:
		var copy := PlayerRuntimeSnapshot.new(character_id, character, life_status, exists_in_world, combat_available, world_location, map_position, identity, body_facts)
		copy.temps = temps.duplicate()
		copy.busy_value = busy_value
		copy.busy_interrupt = busy_interrupt
		return copy


class NpcSpawnStateSnapshot extends RefCounted:
	var spawn_id: StringName
	var spawn_point_id: StringName
	var npc_definition_id: StringName
	var character_id: StringName
	var exists_in_world: bool
	var life_status: StringName
	var combat_available: bool
	var character: CharacterStateSnapshot
	var age: int
	var body_weight: int
	var maximum_encumbrance: int
	var world_location: WorldLocationSnapshot
	var map_position: MapPositionSnapshot
	var _live_loadout_item_ids: Array[StringName] = []
	var live_loadout_item_ids: Array[StringName]:
		get: return _live_loadout_item_ids.duplicate()
	## An unconscious NPC's pending revive, in ms; 0 when none is pending.
	var revive_in_ms: int = 0
	## What the NPC remembers (its object variables, NpcRuntimeState): its flags by name (true
	## or false), a chat chance a function changed (-1: the definition's), the pills it has
	## left (-1: not counted yet) and how often a thief was caught.
	var flags: Dictionary[StringName, bool] = {}
	var combat_chat_chance: int = -1
	## set("chat_chance", random(20)) drawn when it was made (walker.c); -1: the definition's.
	var chat_chance: int = -1
	var pills_left: int = -1
	## thief.c query("thief"): times caught (0: never).
	var times_caught: int = 0
	## sword_soul.c's chant under way: the stage it says next (-1: none) and the ms till then.
	var chant_stage: int = -1
	var chant_left_ms: int = 0
	## Its busy (ActionBusyState): the beats left and the interrupt value; 0 when free.
	var busy_value: int = 0
	var busy_interrupt: int = 0

	func _init(
		p_spawn_id: StringName = &"", p_spawn_point_id: StringName = &"",
		p_npc_definition_id: StringName = &"", p_character_id: StringName = &"",
		p_exists_in_world: bool = true, p_life_status: StringName = &"active",
		p_combat_available: bool = true, p_character: CharacterStateSnapshot = null,
		p_age: int = 0, p_body_weight: int = 0, p_maximum_encumbrance: int = 0,
		p_world_location: WorldLocationSnapshot = null, p_map_position: MapPositionSnapshot = null,
		p_live_loadout_item_ids: Array[StringName] = [],
		p_revive_in_ms: int = 0,
		p_adopt: bool = false,
	) -> void:
		revive_in_ms = p_revive_in_ms
		spawn_id = p_spawn_id
		spawn_point_id = p_spawn_point_id
		npc_definition_id = p_npc_definition_id
		character_id = p_character_id
		exists_in_world = p_exists_in_world
		life_status = p_life_status
		combat_available = p_combat_available
		age = p_age
		body_weight = p_body_weight
		maximum_encumbrance = p_maximum_encumbrance
		if p_adopt: # See CharacterStateSnapshot.
			character = CharacterStateSnapshot.new() if p_character == null else p_character
			world_location = WorldLocationSnapshot.new() if p_world_location == null else p_world_location
			map_position = MapPositionSnapshot.new() if p_map_position == null else p_map_position
			_live_loadout_item_ids = p_live_loadout_item_ids
		else:
			character = CharacterStateSnapshot.new() if p_character == null else p_character.duplicate_snapshot()
			world_location = WorldLocationSnapshot.new() if p_world_location == null else p_world_location.duplicate_snapshot()
			map_position = MapPositionSnapshot.new() if p_map_position == null else p_map_position.duplicate_snapshot()
			_live_loadout_item_ids = p_live_loadout_item_ids.duplicate()
		_live_loadout_item_ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))

	func duplicate_snapshot() -> NpcSpawnStateSnapshot:
		var copy := NpcSpawnStateSnapshot.new(spawn_id, spawn_point_id, npc_definition_id, character_id, exists_in_world, life_status, combat_available, character, age, body_weight, maximum_encumbrance, world_location, map_position, _live_loadout_item_ids, revive_in_ms)
		copy.flags = flags.duplicate()
		copy.combat_chat_chance = combat_chat_chance
		copy.chat_chance = chat_chance
		copy.pills_left = pills_left
		copy.times_caught = times_caught
		copy.chant_stage = chant_stage
		copy.chant_left_ms = chant_left_ms
		copy.busy_value = busy_value
		copy.busy_interrupt = busy_interrupt
		return copy

	## Whether there is any memory to write (a fresh NPC remembers nothing).
	func has_memory() -> bool:
		return not flags.is_empty() or combat_chat_chance >= 0 or chat_chance >= 0 or pills_left >= 0 or times_caught > 0 or chant_stage >= 0


class CorpseWornItemSnapshot extends RefCounted:
	var armor_type: StringName
	var item_instance_id: StringName

	func _init(p_armor_type: StringName = &"", p_item_instance_id: StringName = &"") -> void:
		armor_type = p_armor_type
		item_instance_id = p_item_instance_id

	func duplicate_snapshot() -> CorpseWornItemSnapshot:
		return CorpseWornItemSnapshot.new(armor_type, item_instance_id)


class CorpseSnapshot extends RefCounted:
	var corpse_item_instance_id: StringName
	var victim_character_id: StringName
	var victim_display_name: String
	var victim_gender: StringName
	var victim_age: int
	var decay_stage: int
	var maximum_contents_encumbrance: int
	var _worn_items: Array[CorpseWornItemSnapshot] = []
	var worn_items: Array[CorpseWornItemSnapshot]:
		get:
			var result: Array[CorpseWornItemSnapshot] = []
			for record: CorpseWornItemSnapshot in _worn_items:
				result.append(null if record == null else record.duplicate_snapshot())
			return result
	var world_location: WorldLocationSnapshot
	var map_position: MapPositionSnapshot
	## Milliseconds of world time since it was made (DECISIONS「尸体腐烂」); written when above 0.
	var age_ms: int = 0

	func _init(
		p_corpse_item_instance_id: StringName = &"", p_victim_character_id: StringName = &"",
		p_victim_display_name: String = "", p_victim_gender: StringName = &"",
		p_victim_age: int = 0, p_decay_stage: int = 0,
		p_maximum_contents_encumbrance: int = 0,
		p_worn_items: Array[CorpseWornItemSnapshot] = [], p_world_location: WorldLocationSnapshot = null,
		p_map_position: MapPositionSnapshot = null,
	) -> void:
		corpse_item_instance_id = p_corpse_item_instance_id
		victim_character_id = p_victim_character_id
		victim_display_name = p_victim_display_name
		victim_gender = p_victim_gender
		victim_age = p_victim_age
		decay_stage = p_decay_stage
		maximum_contents_encumbrance = p_maximum_contents_encumbrance
		for record: CorpseWornItemSnapshot in p_worn_items:
			_worn_items.append(null if record == null else record.duplicate_snapshot())
		_worn_items.sort_custom(func(left: CorpseWornItemSnapshot, right: CorpseWornItemSnapshot) -> bool: return String(left.armor_type) < String(right.armor_type))
		world_location = WorldLocationSnapshot.new() if p_world_location == null else p_world_location.duplicate_snapshot()
		map_position = MapPositionSnapshot.new() if p_map_position == null else p_map_position.duplicate_snapshot()

	func duplicate_snapshot() -> CorpseSnapshot:
		var copy := CorpseSnapshot.new(corpse_item_instance_id, victim_character_id, victim_display_name, victim_gender, victim_age, decay_stage, maximum_contents_encumbrance, _worn_items, world_location, map_position)
		copy.age_ms = age_ms
		return copy
