class_name ContentCatalog
extends RefCounted

## Read-only lookup over everything loaded from game/data/. Built only by
## ContentCatalogBuilder; definitions are immutable and shared.
const MONEY_DENOMINATIONS: Dictionary[StringName, CurrencyDenomination.Value] = {
	&"coin": CurrencyDenomination.Value.COIN,
	&"silver": CurrencyDenomination.Value.SILVER,
	&"gold": CurrencyDenomination.Value.GOLD,
}

var _items: Dictionary[StringName, ItemContentDefinition] = {}
var _npcs: Dictionary[StringName, NpcDefinition] = {}
## marks_lapsing(), worked out once ("" alone: none).
var _marks_lapsing: Dictionary[String, StringName] = {}
var _spawns: Dictionary[StringName, NpcSpawnDefinition] = {}
var _item_spawns: Dictionary[StringName, ItemSpawnDefinition] = {}
var _vendors: Dictionary[StringName, VendorDefinition] = {}
var _rooms: Dictionary[StringName, RoomDefinition] = {}
var _regions: Dictionary[StringName, RegionDefinition] = {}
var _maps: Dictionary[StringName, MapDefinition] = {}
var _zones: Dictionary[StringName, ZoneDefinition] = {}
var _portals: Dictionary[StringName, PortalDefinition] = {}
var _services: Dictionary[StringName, ServiceDefinition] = {}
var _doors: Dictionary[StringName, DoorDefinition] = {}
var _landmarks: Dictionary[StringName, WorldLandmarkDefinition] = {}
var _traps: Dictionary[StringName, RoomTrapDefinition] = {}
var _hazards: Dictionary[StringName, RoomHazardDefinition] = {}
var _winds: Dictionary[StringName, WindDefinition] = {}
var _road_tables: Dictionary[StringName, RoadHappeningTable] = {}
var _practice_spots: Dictionary[StringName, PracticeSpotDefinition] = {}
var _door_answers: Dictionary[StringName, DoorAnswerTable] = {}
var _called_over: Dictionary[StringName, Array] = {}
var _exit_rules: Dictionary[StringName, ZoneExitRuleDefinition] = {}
var _ways: WorldWays
var _pacing: PacingDefinition = PacingDefinition.new()
var _progression: ProgressionRules
var _bounties: BountyRules
var _quest_mercy: QuestMercy
var _opening: OpeningDefinition
var _tips: Array[TipDefinition] = []
var _training_paths: Array[TrainingPathDefinition] = []
var _loading_screen: LoadingScreenDefinition
var _title_screen: TitleScreenDefinition
var _zone_of_room: Dictionary[StringName, StringName] = {}
var _currency_items: Dictionary[CurrencyDenomination.Value, ItemContentDefinition] = {}
var _native_item_projections: NativeItemDefinitionProjections
var _loadout_item_definitions: Array[NpcLoadoutItemDefinition] = []
var _loadout_items_built: bool = false
var _loadout_items_by_id: Dictionary[StringName, NpcLoadoutItemDefinition] = {}
var _loadout_items_indexed: bool = false
var _skills: Dictionary[StringName, SkillDefinition] = {}
var _families: Dictionary[StringName, FamilyDefinition] = {}
var _family_arts: Dictionary[StringName, Dictionary] = {}
var _journal_chains: Array[JournalChainDefinition] = []
var _lodgers: Array[NpcSpawnDefinition] = []
var ladder := SparLadder.new()
var _readings: Dictionary[String, Array] = {}
var _greetings: Dictionary[StringName, Array] = {}
var _codex_topics: Array[CodexTopicDefinition] = []
var _day_phases: Array[DayPhaseDefinition] = []
var _sky_levels: Array[String] = []
var _combat_actions: CombatActionTables = CombatActionTables.new()
var _combat_styles: CombatStyleTable = CombatStyleTable.new()
var _stats_display: StatDisplayTable = StatDisplayTable.new()
var _atlas: AtlasTable = AtlasTable.new()
var _quest_tiers: Array[QuestTier] = []
var _quest_targets: Dictionary[String, bool] = {}
var _story_quests: Array[StoryQuestDefinition] = []
var _story_quests_by_id: Dictionary[StringName, StoryQuestDefinition] = {}
var _epilogues: Dictionary[StringName, EpilogueDefinition] = {}
var _factions: Array[FactionDefinition] = []
var _conditions: Dictionary[String, JournalEntryDefinition] = {}


func _init(
	p_items: Dictionary[StringName, ItemContentDefinition] = {},
	p_npcs: Dictionary[StringName, NpcDefinition] = {},
	p_spawns: Dictionary[StringName, NpcSpawnDefinition] = {},
	p_vendors: Dictionary[StringName, VendorDefinition] = {},
) -> void:
	_items = p_items.duplicate()
	_npcs = p_npcs.duplicate()
	_spawns = p_spawns.duplicate()
	_vendors = p_vendors.duplicate()
	for definition: ItemContentDefinition in _items.values():
		if MONEY_DENOMINATIONS.has(definition.money_id):
			_currency_items[MONEY_DENOMINATIONS[definition.money_id]] = definition


## Called once by ContentCatalogBuilder after cross-checking.
func set_world(
	p_rooms: Dictionary[StringName, RoomDefinition],
	p_regions: Dictionary[StringName, RegionDefinition],
	p_maps: Dictionary[StringName, MapDefinition],
	p_zones: Dictionary[StringName, ZoneDefinition],
	p_portals: Dictionary[StringName, PortalDefinition],
) -> void:
	_rooms = p_rooms.duplicate()
	_regions = p_regions.duplicate()
	_maps = p_maps.duplicate()
	_zones = p_zones.duplicate()
	_portals = p_portals.duplicate()
	_lodgers.clear()
	for spawn: NpcSpawnDefinition in _spawns.values():
		if not spawn.night_zone.is_empty():
			_lodgers.append(spawn)
	_zone_of_room.clear()
	for definition: ZoneDefinition in _zones.values():
		for room_id: StringName in definition.room_ids():
			_zone_of_room[room_id] = definition.zone_id


## Called once by ContentCatalogBuilder after cross-checking.
func set_places(
	p_services: Dictionary[StringName, ServiceDefinition],
	p_doors: Dictionary[StringName, DoorDefinition],
	p_landmarks: Dictionary[StringName, WorldLandmarkDefinition] = {},
	p_traps: Dictionary[StringName, RoomTrapDefinition] = {},
) -> void:
	_services = p_services.duplicate()
	_doors = p_doors.duplicate()
	_landmarks = p_landmarks.duplicate()
	_traps = p_traps.duplicate()


## Called once by ContentCatalogBuilder after cross-checking.
func set_exit_rules(p_exit_rules: Dictionary[StringName, ZoneExitRuleDefinition]) -> void:
	_exit_rules = p_exit_rules.duplicate()


## The valid_leave() rules on the way from one zone into another.
## Every exit rule, in catalog order.
func exit_rules() -> Array[ZoneExitRuleDefinition]:
	var result: Array[ZoneExitRuleDefinition] = []
	result.assign(_exit_rules.values())
	return result


func exit_rules_between(from_zone_id: StringName, to_zone_id: StringName) -> Array[ZoneExitRuleDefinition]:
	var result: Array[ZoneExitRuleDefinition] = []
	for rule: ZoneExitRuleDefinition in _exit_rules.values():
		if rule.from_zone_id == from_zone_id and rule.to_zone_id == to_zone_id:
			result.append(rule)
	return result


## Called once by ContentCatalogBuilder after cross-checking.
func set_item_spawns(p_item_spawns: Dictionary[StringName, ItemSpawnDefinition]) -> void:
	_item_spawns = p_item_spawns.duplicate()


## Called once by ContentCatalogBuilder after cross-checking.
func set_teaching(p_skills: Dictionary[StringName, SkillDefinition], p_families: Dictionary[StringName, FamilyDefinition]) -> void:
	_skills = p_skills.duplicate()
	_families = p_families.duplicate()
	_family_arts.clear()


## Called once by ContentCatalogBuilder.
func set_combat_actions(tables: CombatActionTables) -> void:
	_combat_actions = tables


## Called once by ContentCatalogBuilder.
func set_combat_styles(table: CombatStyleTable) -> void:
	_combat_styles = table


## The NPCs' fight styles (combat_styles.json; DECISIONS「战斗内容」).
func combat_styles() -> CombatStyleTable:
	return _combat_styles


## Called once by ContentCatalogBuilder.
func set_stats_display(table: StatDisplayTable) -> void:
	_stats_display = table


## The numbers the player reads, their names and hints (stats_display.json; DECISIONS「数值用到才出现」).
func stats_display() -> StatDisplayTable:
	return _stats_display


## Whether the number `stat_id` shows for `state` under the pacing in force.
func stat_shown(stat_id: StringName, state: CharacterState) -> bool:
	var stat: StatDisplayDefinition = _stats_display.stat(stat_id)
	return stat == null or not pacing().stats_appear_when_used or stat.shown(state)


## Called once by ContentCatalogBuilder.
func set_atlas(table: AtlasTable) -> void:
	_atlas = table


## The places on the 地图 page (atlas.json; DECISIONS「总图」).
func atlas() -> AtlasTable:
	return _atlas


## Called once by ContentCatalogBuilder.
func set_quest_tiers(tiers: Array[QuestTier]) -> void:
	_quest_tiers = tiers.duplicate()
	_quest_targets.clear()
	for spawn: NpcSpawnDefinition in _spawns.values():
		var npc: NpcDefinition = _npcs.get(spawn.npc_definition_id)
		if npc != null and not npc.dealings().is_fight_deferred():
			_quest_targets[npc.display_name] = true


func set_quest_mercy(value: QuestMercy) -> void:
	_quest_mercy = value


## 朱鸿雪's two kinds of target (quests.json `quest_mercy`; DECISIONS「朱鸿雪的差事分两档」); null for none.
func quest_mercy() -> QuestMercy:
	return _quest_mercy


## god.c's levels with their qlist quests (quests.json), min_exp rising.
func quest_tiers() -> Array[QuestTier]:
	return _quest_tiers.duplicate()


## A quest target the game has: some NPC of that name is placed (a spawn) and can be
## fought. killer_reward() compares victim->name(1), so any of them will do.
func quest_target_available(target: String) -> bool:
	return _quest_targets.has(target)


## Race and weapon attack actions (combat_actions.json).
func combat_actions() -> CombatActionTables:
	return _combat_actions


## A skill the game defines (skills.json); null for one it does not model yet.
func skill(skill_id: StringName) -> SkillDefinition:
	return _skills.get(skill_id)


## Every skill the game defines, in the data's order.
func skill_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_skills.keys())
	return ids


func family(family_id: StringName) -> FamilyDefinition:
	return _families.get(family_id)


## 练功 四 (FamilyQuestion): every family's question, in the families' order.
func questions() -> Array[FamilyQuestion]:
	var out: Array[FamilyQuestion] = []
	for definition: FamilyDefinition in _families.values():
		if definition.question != null:
			out.append(definition.question)
	return out


## The family whose ES2 family_name is `display_name`; null when none is defined.
func family_named(display_name: String) -> FamilyDefinition:
	for definition: FamilyDefinition in _families.values():
		if definition.display_name == display_name:
			return definition
	return null


## The school's weapon arts come from the same teachers as the martial chart.
func family_teaches(family_id: StringName, skill_id: StringName) -> bool:
	var school: FamilyDefinition = family(family_id)
	if school == null:
		return false
	if not _family_arts.has(family_id):
		var arts: Dictionary[StringName, bool] = {}
		for master: NpcDefinition in _npcs.values():
			var teaching: NpcTeaching = master.teaching()
			if teaching != null and teaching.family_name == school.display_name:
				for taught: StringName in NpcTeacher.teachable_skills(master, self):
					arts[taught] = true
		_family_arts[family_id] = arts
	return _family_arts[family_id].has(skill_id)


## 战斗拍数 D: the guide of the school `skill_id` (families.json `guides`), or null.
func guide_for(skill_id: StringName) -> FamilyDefinition.SchoolGuide:
	for definition: FamilyDefinition in _families.values():
		var guide: FamilyDefinition.SchoolGuide = definition.guide_for(skill_id)
		if guide != null:
			return guide
	return null


## The school the NPC `npc_id` guides, or null.
func guide_of_npc(npc_id: StringName) -> FamilyDefinition.SchoolGuide:
	for definition: FamilyDefinition in _families.values():
		for guide: FamilyDefinition.SchoolGuide in definition.guides:
			if guide.npc_id == npc_id:
				return guide
	return null


## The town's hearsay about the school `skill_id`, in the data's order.
func hearsay_for(skill_id: StringName) -> Array[FamilyDefinition.Hearsay]:
	var lines: Array[FamilyDefinition.Hearsay] = []
	for definition: FamilyDefinition in _families.values():
		for line: FamilyDefinition.Hearsay in definition.hearsay:
			if line.skill_id == skill_id:
				lines.append(line)
	return lines


## Called once by ContentCatalogBuilder.
func set_journal(chains: Array[JournalChainDefinition], topics: Array[CodexTopicDefinition]) -> void:
	_journal_chains = chains.duplicate()
	_codex_topics = topics.duplicate()


func set_readings(entries: Array[ReadingDefinition]) -> void:
	for entry: ReadingDefinition in entries:
		if not _readings.has(entry.series):
			_readings[entry.series] = []
		_readings[entry.series].append(entry)
		for speaker: String in entry.speakers:
			var id := StringName(speaker)
			if not _greetings.has(id):
				_greetings[id] = []
			_greetings[id].append(entry)


func has_salutation(id: StringName) -> bool:
	return _greetings.has(id)


func greeting_for(id: StringName, state: CharacterState, holds: Callable) -> String:
	for entry: ReadingDefinition in _greetings.get(id, []):
		if entry.available(state, holds):
			return entry.line if entry.notice.is_empty() else entry.notice
	return ""


## Only eligible slips enter the draw. Looking in the cylinder takes no money and no RNG.
func available_readings(series: String, state: CharacterState, holds: Callable) -> Array[ReadingDefinition]:
	var result: Array[ReadingDefinition] = []
	for entry: ReadingDefinition in _readings.get(series, []):
		if entry.available(state, holds):
			result.append(entry)
	return result


func read_series(series: String, state: CharacterState, holds: Callable) -> Array[String]:
	var lines: Array[String] = []
	for entry: ReadingDefinition in _readings.get(series, []):
		if entry.available(state, holds):
			lines.append_array(entry.read(state))
			if not entry.more:
				break
	return lines


## The 任务 page's story chains (journal.json), in authored order.
func journal_chains() -> Array[JournalChainDefinition]:
	return _journal_chains


## Called once by ContentCatalogBuilder.
func set_story_quests(quests: Array[StoryQuestDefinition]) -> void:
	_story_quests = quests.duplicate()
	_story_quests_by_id.clear()
	for quest: StoryQuestDefinition in _story_quests:
		_story_quests_by_id[quest.quest_id] = quest


## The quests (任务系统: data/story and the regions' quests.json), in authored order.
func set_epilogues(epilogues: Dictionary[StringName, EpilogueDefinition]) -> void:
	_epilogues = epilogues.duplicate()


## An ending told over the 沙盘 (EpilogueDefinition; DECISIONS「结局讲述」), or null.
## Native (势力线; DECISIONS「具名条件」): the named conditions, for a `when` read after the catalog
## was built (a stage prop's look): JournalEntryDefinition.link_named() with these.
func set_conditions(conditions: Dictionary[String, JournalEntryDefinition]) -> void:
	_conditions = conditions.duplicate()


func conditions() -> Dictionary[String, JournalEntryDefinition]:
	return _conditions


## Native (势力线; DECISIONS「势力名册」): the 声望 page's houses, in authored order.
func set_factions(factions: Array[FactionDefinition]) -> void:
	_factions = factions.duplicate()


func factions() -> Array[FactionDefinition]:
	return _factions


func epilogue(epilogue_id: StringName) -> EpilogueDefinition:
	return _epilogues.get(epilogue_id)


func story_quests() -> Array[StoryQuestDefinition]:
	return _story_quests


func story_quest(quest_id: StringName) -> StoryQuestDefinition:
	return _story_quests_by_id.get(quest_id)


## The 百科's 江湖常识 (codex.json), in authored order.
func codex_topics() -> Array[CodexTopicDefinition]:
	return _codex_topics


## Called once by ContentCatalogBuilder.
func set_day_phases(phases: Array[DayPhaseDefinition]) -> void:
	_day_phases = phases.duplicate()


## The day's phases (day_phases.json, natured.c's day_phase table) in order; empty when no
## document has them (the day then has no phases and no light of its own).
func day_phases() -> Array[DayPhaseDefinition]:
	return _day_phases


## Called once by ContentCatalogBuilder.
func set_sky_levels(lines: Array[String]) -> void:
	_sky_levels = lines.duplicate()


## natured.c's weather_msg (day_phases.json `sky_levels`, DECISIONS「天气」): the line on the
## cloud for each SkyState level, 万里无云 to 乌云密布; empty when no document has them.
func sky_levels() -> Array[String]:
	return _sky_levels


## Called once by ContentCatalogBuilder (after the NPCs and exit rules), and by suites that pace the
## game otherwise (Es2Pacing). The checks that name an experience gate (an exit rule's combat_exp_below,
## a master's apprentice check) take its threshold from `value` (DECISIONS「绝尘的经验门槛」).
func set_pacing(value: PacingDefinition) -> void:
	_pacing = value
	for rule: ZoneExitRuleDefinition in _exit_rules.values():
		rule.apply_exp_gate(value)
	for npc: NpcDefinition in _npcs.values():
		for definition: NpcDefinition in [npc, npc.es2_variant()]:
			if definition != null and definition.teaching() != null:
				definition.teaching().apply_exp_gates(value)


## Game-wide timing (combat rounds); an empty catalog has none (0 s).
## The native progression table (A2), or null when no document has one (rewards off).
func set_progression(value: ProgressionRules) -> void:
	_progression = value


func progression() -> ProgressionRules:
	return _progression


## The 雪亭驿 bounty board (A2), or null when no document has one.
func set_bounties(value: BountyRules) -> void:
	_bounties = value


func bounties() -> BountyRules:
	return _bounties


## New Game's opening card (opening.json; DECISIONS「开场卡片」), or null when no document has one.
func set_opening(value: OpeningDefinition) -> void:
	_opening = value


func opening() -> OpeningDefinition:
	return _opening


## 新手提示 (tips.json; DECISIONS「新手提示」), in the order authored.
func set_tips(value: Array[TipDefinition]) -> void:
	_tips = value.duplicate()


func tips() -> Array[TipDefinition]:
	return _tips


func tip(tip_id: StringName) -> TipDefinition:
	for definition: TipDefinition in _tips:
		if definition.tip_id == tip_id:
			return definition
	return null


## 修炼帖 (training_paths.json; DECISIONS「修炼帖」): the roads a 请教 page offers, in their order.
func set_training_paths(value: Array[TrainingPathDefinition]) -> void:
	_training_paths = value.duplicate()


func training_paths() -> Array[TrainingPathDefinition]:
	return _training_paths


## What covers the view while a map's world is built (loading_screen.json; DECISIONS「加载画面」);
## a plain dark screen when no document has one.
func set_loading_screen(value: LoadingScreenDefinition) -> void:
	_loading_screen = value


func loading_screen() -> LoadingScreenDefinition:
	return _loading_screen


## The title screen's places, weather and logo (title_screen.json; DECISIONS「标题画面」); a
## plain one when no document has one.
func set_title_screen(value: TitleScreenDefinition) -> void:
	_title_screen = value


func title_screen() -> TitleScreenDefinition:
	return _title_screen


func pacing() -> PacingDefinition:
	return _pacing


func landmark(landmark_id: StringName) -> WorldLandmarkDefinition:
	return _landmarks.get(landmark_id)


## Every landmark of the world, in catalog order.
func landmarks() -> Array[WorldLandmarkDefinition]:
	var result: Array[WorldLandmarkDefinition] = []
	result.assign(_landmarks.values())
	return result


func landmarks_for_map(map_id: StringName) -> Array[WorldLandmarkDefinition]:
	var result: Array[WorldLandmarkDefinition] = []
	for definition: WorldLandmarkDefinition in _landmarks.values():
		if definition.map_id == map_id:
			result.append(definition)
	return result


## The hidden_passage (or dial) landmark that opens `portal_id`; null for a portal that is always open.
func hidden_passage_for_portal(portal_id: StringName) -> WorldLandmarkDefinition:
	for definition: WorldLandmarkDefinition in _landmarks.values():
		if definition.is_hidden_passage and definition.portal_ids().has(portal_id):
			return definition
	return null


func traps() -> Array[RoomTrapDefinition]:
	var result: Array[RoomTrapDefinition] = []
	for definition: RoomTrapDefinition in _traps.values():
		result.append(definition)
	return result


## Called once by ContentCatalogBuilder after cross-checking.
func set_hazards(p_hazards: Dictionary[StringName, RoomHazardDefinition]) -> void:
	_hazards = p_hazards.duplicate()


## Called once by ContentCatalogBuilder after cross-checking.
func set_winds(p_winds: Dictionary[StringName, WindDefinition]) -> void:
	_winds = p_winds.duplicate()


## Called once by ContentCatalogBuilder after cross-checking.
func set_roads(p_tables: Dictionary[StringName, RoadHappeningTable], p_spots: Dictionary[StringName, PracticeSpotDefinition]) -> void:
	_road_tables = p_tables.duplicate()
	_practice_spots = p_spots.duplicate()


## Called once by ContentCatalogBuilder after cross-checking.
func set_door_answers(p_tables: Dictionary[StringName, DoorAnswerTable]) -> void:
	_door_answers = p_tables.duplicate()


## What a kind of house answers to a knock (DECISIONS「叩门」), or null.
func door_answers(table_id: StringName) -> DoorAnswerTable:
	return _door_answers.get(table_id)


## The table of road happenings of a map (one at most, DECISIONS「路上的事」), or null.
func road_table_for_map(map_id: StringName) -> RoadHappeningTable:
	for table: RoadHappeningTable in _road_tables.values():
		if table.map_id == map_id:
			return table
	return null


func road_tables() -> Array[RoadHappeningTable]:
	var result: Array[RoadHappeningTable] = []
	result.assign(_road_tables.values())
	return result


## The practice spots of a map (DECISIONS「练功的地方」), in ID order.
func practice_spots_for_map(map_id: StringName) -> Array[PracticeSpotDefinition]:
	var result: Array[PracticeSpotDefinition] = []
	for spot: PracticeSpotDefinition in _practice_spots.values():
		if spot.map_id == map_id:
			result.append(spot)
	result.sort_custom(func(a: PracticeSpotDefinition, b: PracticeSpotDefinition) -> bool: return String(a.spot_id) < String(b.spot_id))
	return result


func practice_spots() -> Array[PracticeSpotDefinition]:
	var result: Array[PracticeSpotDefinition] = []
	result.assign(_practice_spots.values())
	return result


## The wind of a map (one at most, DECISIONS「风」), or null.
func wind_for_map(map_id: StringName) -> WindDefinition:
	for definition: WindDefinition in _winds.values():
		if definition.map_id == map_id:
			return definition
	return null


func set_called_over(p_called_over: Dictionary[StringName, Array]) -> void:
	_called_over = p_called_over.duplicate(true)


## Whether some act's COMES step calls an NPC of `npc_id` over from its room (the 瓜农).
func called_over(npc_id: StringName) -> bool:
	return _called_over.has(npc_id)


## [from_zone, to_zone] pairs named by COMES. Only a room command fixes a destination.
func call_routes(npc_id: StringName) -> Array:
	return _called_over[npc_id].duplicate(true) if _called_over.has(npc_id) else []


func hazards() -> Array[RoomHazardDefinition]:
	var result: Array[RoomHazardDefinition] = []
	for definition: RoomHazardDefinition in _hazards.values():
		result.append(definition)
	return result


## The hazard of a zone (one at most), or null.
func hazard_in(zone_id: StringName) -> RoomHazardDefinition:
	for definition: RoomHazardDefinition in _hazards.values():
		if definition.zone_id == zone_id:
			return definition
	return null


func hidden_passages() -> Array[WorldLandmarkDefinition]:
	var result: Array[WorldLandmarkDefinition] = []
	for definition: WorldLandmarkDefinition in _landmarks.values():
		if definition.is_hidden_passage:
			result.append(definition)
	return result


## The dial_below landmark that opens `dial_id` from below; null when nothing does.
func opener_below(dial_id: StringName) -> WorldLandmarkDefinition:
	for definition: WorldLandmarkDefinition in _landmarks.values():
		if definition.policy == &"dial_below" and definition.opens == dial_id:
			return definition
	return null


func item(item_definition_id: StringName) -> ItemContentDefinition:
	return _items.get(item_definition_id)


## All items in authored (manifest, then file) order.
func items() -> Array[ItemContentDefinition]:
	var result: Array[ItemContentDefinition] = []
	result.assign(_items.values())
	return result


## The NPC's definition; under es2_npc_values (DECISIONS「战斗数值」: ES2's numbers) the record's
## `classic` block laid over it, where it has one.
func npc(npc_definition_id: StringName) -> NpcDefinition:
	return npc_under(_pacing, npc_definition_id)


## npc() as `pacing` has it, whatever the catalog stands on now: a save is read and checked
## under one pacing (OldPineWorldRestoreComposition).
func npc_under(pacing: PacingDefinition, npc_definition_id: StringName) -> NpcDefinition:
	var definition: NpcDefinition = _npcs.get(npc_definition_id)
	if definition != null and pacing != null and pacing.es2_npc_values and definition.es2_variant() != null:
		return definition.es2_variant()
	return definition


func npcs() -> Array[NpcDefinition]:
	var result: Array[NpcDefinition] = []
	result.assign(_npcs.values())
	return result


## Native (步玄 A; DECISIONS「打着念」): the marks that lapse as a day phase begins — {mark: phase id}, from
## every NPC's fight chant lines that say so (the 问剑's 剑灵回了剑: tonight's try is spent, the next night is new),
## and every guide's lesson goal failed (师娘彩蛋 花紫会 H2: 七娘's 「讨三手」 is tried again the next night).
func marks_lapsing() -> Dictionary[String, StringName]:
	if _marks_lapsing.is_empty():
		for definition: NpcDefinition in _npcs.values():
			var hooks: NpcHooks = definition.hooks()
			if hooks == null:
				continue
			for stage: NpcHooks.FightStage in hooks.fight_chant_stages:
				if not stage.mark_lapses_at.is_empty():
					_marks_lapsing[stage.mark] = stage.mark_lapses_at
		for family: FamilyDefinition in _families.values():
			for guide: FamilyDefinition.SchoolGuide in family.guides:
				if guide.has_goal():
					_marks_lapsing[guide.fail_mark] = guide.retry_at
		if _marks_lapsing.is_empty():
			_marks_lapsing[""] = &""
	var result: Dictionary[String, StringName] = _marks_lapsing.duplicate()
	result.erase("")
	return result


func spawn(spawn_id: StringName) -> NpcSpawnDefinition:
	return _spawns.get(spawn_id)


## All spawns in authored order. The order is significant: NPCs are created in
## it, which fixes their random draws and loadout item identities.
## A spawn a pacing knob places (A2's 木人) is left out while the knob is off.
func spawns() -> Array[NpcSpawnDefinition]:
	return spawns_under(_pacing)


## spawns() as `pacing` has them (npc_under()).
func spawns_under(pacing: PacingDefinition) -> Array[NpcSpawnDefinition]:
	var result: Array[NpcSpawnDefinition] = []
	for definition: NpcSpawnDefinition in _spawns.values():
		if _placed(definition, pacing):
			result.append(definition)
	return result


func lodgers() -> Array[NpcSpawnDefinition]:
	return _lodgers.duplicate()


func spawns_for_map(map_id: StringName) -> Array[NpcSpawnDefinition]:
	var result: Array[NpcSpawnDefinition] = []
	for definition: NpcSpawnDefinition in _spawns.values():
		if definition.map_id == map_id and _placed(definition, _pacing):
			result.append(definition)
	return result


func _placed(spawn: NpcSpawnDefinition, pacing: PacingDefinition) -> bool:
	match spawn.pacing:
		&"":
			return true
		&"training_dummies":
			return pacing.training_dummies
	return false


func item_spawn(spawn_id: StringName) -> ItemSpawnDefinition:
	return _item_spawns.get(spawn_id)


## Items lying on the floor of `map_id` at world creation, in authored order.
func item_spawns() -> Array[ItemSpawnDefinition]:
	var result: Array[ItemSpawnDefinition] = []
	result.assign(_item_spawns.values())
	return result


func item_spawns_for_map(map_id: StringName) -> Array[ItemSpawnDefinition]:
	var result: Array[ItemSpawnDefinition] = []
	for definition: ItemSpawnDefinition in _item_spawns.values():
		if definition.map_id == map_id:
			result.append(definition)
	return result


func vendor(vendor_id: StringName) -> VendorDefinition:
	return _vendors.get(vendor_id)


func vendors() -> Array[VendorDefinition]:
	var result: Array[VendorDefinition] = []
	result.assign(_vendors.values())
	return result


func room(room_id: StringName) -> RoomDefinition:
	return _rooms.get(room_id)


## True when any room of the zone is a no_fight room (kill.c, fight.c).
func zone_forbids_fighting(zone_id: StringName) -> bool:
	var definition: ZoneDefinition = zone(zone_id)
	if definition == null:
		return false
	for room_id: StringName in definition.room_ids():
		var room_definition: RoomDefinition = room(room_id)
		if room_definition != null and room_definition.no_fight:
			return true
	return false


## True when any room of the zone is a no_magic room (cast.c).
func zone_forbids_magic(zone_id: StringName) -> bool:
	var definition: ZoneDefinition = zone(zone_id)
	if definition == null:
		return false
	for room_id: StringName in definition.room_ids():
		var room_definition: RoomDefinition = room(room_id)
		if room_definition != null and room_definition.no_magic:
			return true
	return false


func region(region_id: StringName) -> RegionDefinition:
	return _regions.get(region_id)


func map(map_id: StringName) -> MapDefinition:
	return _maps.get(map_id)


func maps() -> Array[MapDefinition]:
	var result: Array[MapDefinition] = []
	result.assign(_maps.values())
	return result


func zone(zone_id: StringName) -> ZoneDefinition:
	return _zones.get(zone_id)


func zones() -> Array[ZoneDefinition]:
	var result: Array[ZoneDefinition] = []
	result.assign(_zones.values())
	return result


func zones_for_map(map_id: StringName) -> Array[ZoneDefinition]:
	var result: Array[ZoneDefinition] = []
	for definition: ZoneDefinition in _zones.values():
		if definition.map_id == map_id:
			result.append(definition)
	return result


func portal(portal_id: StringName) -> PortalDefinition:
	return _portals.get(portal_id)


func portals() -> Array[PortalDefinition]:
	var result: Array[PortalDefinition] = []
	result.assign(_portals.values())
	return result


func portals_for_map(map_id: StringName) -> Array[PortalDefinition]:
	var result: Array[PortalDefinition] = []
	for definition: PortalDefinition in _portals.values():
		if definition.source_map_id == map_id:
			result.append(definition)
	return result


func service(service_id: StringName) -> ServiceDefinition:
	return _services.get(service_id)


func services() -> Array[ServiceDefinition]:
	var result: Array[ServiceDefinition] = []
	result.assign(_services.values())
	return result


func services_for_map(map_id: StringName) -> Array[ServiceDefinition]:
	var result: Array[ServiceDefinition] = []
	for definition: ServiceDefinition in _services.values():
		if definition.map_id == map_id:
			result.append(definition)
	return result


## The zone has a water service (a room with resource/water: serpentforce.c's practice).
func zone_has_water(zone_id: StringName) -> bool:
	for definition: ServiceDefinition in _services.values():
		if definition.kind == &"water" and definition.zone_id == zone_id:
			return true
	return false


func door(door_id: StringName) -> DoorDefinition:
	return _doors.get(door_id)


func doors() -> Array[DoorDefinition]:
	var result: Array[DoorDefinition] = []
	result.assign(_doors.values())
	return result


func doors_for_map(map_id: StringName) -> Array[DoorDefinition]:
	var result: Array[DoorDefinition] = []
	for definition: DoorDefinition in _doors.values():
		if definition.map_ids().has(map_id):
			result.append(definition)
	return result


## The zone holding an ES2 room, or null when the room is not migrated.
func zone_of_room(room_id: StringName) -> ZoneDefinition:
	return _zones.get(_zone_of_room.get(room_id, &""))


## The parts of every map one walks without a gate and the ways between them, for WorldRoute: made
## the first time they are asked for.
func ways() -> WorldWays:
	if _ways == null:
		_ways = WorldWays.new(self)
	return _ways


## Two zones touch when a room of one has an ES2 exit into a room of the other.
func zones_adjacent(from_zone_id: StringName, to_zone_id: StringName) -> bool:
	if from_zone_id == to_zone_id:
		return false
	if _has_exit_into(from_zone_id, to_zone_id) or _has_exit_into(to_zone_id, from_zone_id):
		return true
	var first: ZoneDefinition = _zones.get(from_zone_id)
	var second: ZoneDefinition = _zones.get(to_zone_id)
	return (first != null and first.link_ids().has(to_zone_id)) or (second != null and second.link_ids().has(from_zone_id))


func _has_exit_into(from_zone_id: StringName, to_zone_id: StringName) -> bool:
	var from_zone: ZoneDefinition = _zones.get(from_zone_id)
	if from_zone == null:
		return false
	for room_id: StringName in from_zone.room_ids():
		for target: StringName in _rooms[room_id].exits().values():
			if _zone_of_room.get(target, &"") == to_zone_id:
				return true
	return false


func currency_item(denomination: CurrencyDenomination.Value) -> ItemContentDefinition:
	return _currency_items.get(denomination)


func denomination_of(item_definition_id: StringName) -> CurrencyDenomination.Value:
	var definition: ItemContentDefinition = _items.get(item_definition_id)
	if definition == null:
		return CurrencyDenomination.Value.UNSUPPORTED
	return MONEY_DENOMINATIONS.get(definition.money_id, CurrencyDenomination.Value.UNSUPPORTED)


## Every item's loadout content. The projections are immutable, so they are built
## once and shared; the list is the caller's own.
func loadout_item_definitions() -> Array[NpcLoadoutItemDefinition]:
	if not _loadout_items_built:
		for definition: ItemContentDefinition in _items.values():
			_loadout_item_definitions.append(definition.loadout_item_definition())
		_loadout_items_built = true
	return _loadout_item_definitions.duplicate()


## loadout_item_definitions() by item id (NpcLoadoutItemDefinition.by_id()), made once: going
## through every item of the game for each NPC made was a third of a journey's start. Shared,
## so read only.
func loadout_items_by_id() -> Dictionary[StringName, NpcLoadoutItemDefinition]:
	if not _loadout_items_indexed:
		_loadout_items_by_id = NpcLoadoutItemDefinition.by_id(loadout_item_definitions())
		_loadout_items_by_id.make_read_only()
		_loadout_items_indexed = true
	return _loadout_items_by_id


## Every authored item role plus the rule-created corpse item. The projection
## object is immutable, so one instance is shared.
func native_item_projections() -> NativeItemDefinitionProjections:
	if _native_item_projections == null:
		_native_item_projections = _build_native_item_projections()
	return _native_item_projections


func _build_native_item_projections() -> NativeItemDefinitionProjections:
	var item_definitions: Array[ItemDefinition] = []
	var weapons: Array[WeaponDefinition] = []
	var armor: Array[ArmorDefinition] = []
	var stacks: Array[CombinedStackDefinition] = []
	var foods: Array[FoodDefinition] = []
	var liquids: Array[LiquidDefinition] = []
	var powders: Array[StringName] = []
	for definition: ItemContentDefinition in _items.values():
		item_definitions.append(definition.item_definition())
		if definition.weapon_definition() != null:
			weapons.append(definition.weapon_definition())
		if definition.armor_definition() != null:
			armor.append(definition.armor_definition())
		if definition.stack_definition() != null:
			stacks.append(definition.stack_definition())
		if definition.food_definition() != null:
			foods.append(definition.food_definition())
		if definition.liquid_definition() != null:
			liquids.append(definition.liquid_definition())
		if definition.pour != null:
			powders.append(definition.item_definition_id)
	item_definitions.append(
		ItemDefinition.new(CorpseState.ITEM_DEFINITION_ID, CorpseState.LEGACY_SOURCE_PATH)
	)
	return NativeItemDefinitionProjections.new(
		item_definitions, weapons, armor, stacks, foods, liquids, powders,
	)
