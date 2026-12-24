class_name ContentCatalogBuilder
extends RefCounted

## Collects parsed data documents and cross-checks them. A document is one
## JSON object with any of the `items`, `npcs`, `spawns`, `item_spawns`,
## `vendors`, `rooms`, `regions`, `maps`, `zones`, `portals`, `services`,
## `doors`, `landmarks`, `traps`, `exit_rules`, `skills`, `families`, `race_actions`, `weapon_actions`,
## `quest_tiers`, `quests`, `journal_chains`, `codex_topics`, `day_phases` arrays, and at most one document
## has the `pacing` object (and at most one the `progression` object).
## build() returns null when anything was reported; errors() says what.
var _errors: Array[String] = []
var _items: Dictionary[StringName, ItemContentDefinition] = {}
var _npcs: Dictionary[StringName, NpcDefinition] = {}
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
# The NPCs a COMES step calls over (ContentCatalog.called_over()).
var _called_over: Dictionary[StringName, Array] = {}
## 过场演出 B: the map of each spawn point content knows (an NPC's, an item's, a passage's arrival),
## built on first use (_stage_points()).
var _stage_point_maps: Dictionary[StringName, StringName] = {}
var _exit_rules: Dictionary[StringName, ZoneExitRuleDefinition] = {}
var _skills: Dictionary[StringName, SkillDefinition] = {}
var _families: Dictionary[StringName, FamilyDefinition] = {}
var _combat_actions: CombatActionTables = CombatActionTables.new()
var _combat_styles: CombatStyleTable = CombatStyleTable.new()
var _stats_display: StatDisplayTable = StatDisplayTable.new()
var _atlas: AtlasTable = AtlasTable.new()
var _quest_tiers: Array[QuestTier] = []
var _journal_chains: Array[JournalChainDefinition] = []
var _journal_key_index: Dictionary[String, bool] = {}
var _story_quests: Array[StoryQuestDefinition] = []
var _epilogues: Dictionary[StringName, EpilogueDefinition] = {}
## Native (势力线; DECISIONS「具名条件」): the named conditions (`conditions`: {id, when}) a `cond` names.
var _conditions: Dictionary[String, JournalEntryDefinition] = {}
## Native (势力线; DECISIONS「势力名册」): the 声望 page's houses, in authored order.
var _factions: Array[FactionDefinition] = []
var _ladder := SparLadder.new()
var _readings: Array[ReadingDefinition] = []
var _codex_topics: Array[CodexTopicDefinition] = []
## 新手提示 (tips.json), in the order authored.
var _tips: Array[TipDefinition] = []
## 修炼帖 (training_paths.json), in the order offered.
var _training_paths: Array[TrainingPathDefinition] = []
var _day_phases: Array[DayPhaseDefinition] = []
var _sky_levels: Array[String] = []
var _pacing: PacingDefinition
var _progression: ProgressionRules
var _bounties: BountyRules
var _quest_mercy: QuestMercy
var _opening: OpeningDefinition
var _loading_screen: LoadingScreenDefinition
var _title_screen: TitleScreenDefinition
var _origins: Dictionary[StringName, String] = {}


func _init() -> void:
	# The `cond`s of a set of documents nobody built wait for nothing.
	JournalEntryDefinition.forget_unlinked()


func errors() -> Array[String]:
	return _errors.duplicate()


func report(message: String) -> void:
	_errors.append(message)


func add_document(document: Variant, origin: String) -> void:
	if not document is Dictionary:
		_errors.append("%s: expected a JSON object" % origin)
		return
	var reader: ContentRecordReader = ContentRecordReader.new(document, origin, _errors)
	for record: ContentRecordReader in reader.children("items"):
		var definition: ItemContentDefinition = ItemContentDefinition.from_record(record)
		if _claim(definition.item_definition_id, record):
			_items[definition.item_definition_id] = definition
	for record: ContentRecordReader in reader.children("npcs"):
		var definition: NpcDefinition = NpcContentRecords.npc_from_record(record)
		if _claim(definition.definition_id, record):
			_npcs[definition.definition_id] = definition
	for record: ContentRecordReader in reader.children("spawns"):
		var definition: NpcSpawnDefinition = NpcContentRecords.spawn_from_record(record)
		if _claim(definition.spawn_id, record):
			_spawns[definition.spawn_id] = definition
	for record: ContentRecordReader in reader.children("item_spawns"):
		var definition: ItemSpawnDefinition = ItemSpawnDefinition.from_record(record)
		if _claim(definition.spawn_id, record):
			_item_spawns[definition.spawn_id] = definition
	for record: ContentRecordReader in reader.children("vendors"):
		var definition: VendorDefinition = VendorDefinition.from_record(record)
		if _claim(definition.vendor_id, record):
			_vendors[definition.vendor_id] = definition
	for record: ContentRecordReader in reader.children("rooms"):
		var definition: RoomDefinition = RoomDefinition.from_record(record)
		if _claim(definition.room_id, record):
			_rooms[definition.room_id] = definition
	for record: ContentRecordReader in reader.children("regions"):
		var definition: RegionDefinition = RegionDefinition.from_record(record)
		if _claim(definition.region_id, record):
			_regions[definition.region_id] = definition
	for record: ContentRecordReader in reader.children("maps"):
		var definition: MapDefinition = MapDefinition.from_record(record)
		if _claim(definition.map_id, record):
			_maps[definition.map_id] = definition
	for record: ContentRecordReader in reader.children("zones"):
		var definition: ZoneDefinition = ZoneDefinition.from_record(record)
		if _claim(definition.zone_id, record):
			_zones[definition.zone_id] = definition
	for record: ContentRecordReader in reader.children("portals"):
		var definition: PortalDefinition = PortalDefinition.from_record(record)
		if _claim(definition.portal_id, record):
			_portals[definition.portal_id] = definition
	for record: ContentRecordReader in reader.children("services"):
		var definition: ServiceDefinition = ServiceDefinition.from_record(record)
		if _claim(definition.service_id, record):
			_services[definition.service_id] = definition
	for record: ContentRecordReader in reader.children("doors"):
		var definition: DoorDefinition = DoorDefinition.from_record(record)
		if _claim(definition.door_id, record):
			_doors[definition.door_id] = definition
	for record: ContentRecordReader in reader.children("landmarks"):
		var definition: WorldLandmarkDefinition = WorldLandmarkDefinition.from_record(record)
		if _claim(definition.landmark_id, record):
			_landmarks[definition.landmark_id] = definition
	for record: ContentRecordReader in reader.children("traps"):
		var definition: RoomTrapDefinition = RoomTrapDefinition.from_record(record)
		if _claim(definition.trap_id, record):
			_traps[definition.trap_id] = definition
	for record: ContentRecordReader in reader.children("hazards"):
		var definition: RoomHazardDefinition = RoomHazardDefinition.from_record(record)
		if _claim(definition.hazard_id, record):
			_hazards[definition.hazard_id] = definition
	for record: ContentRecordReader in reader.children("winds"):
		var definition: WindDefinition = WindDefinition.from_record(record)
		if _claim(definition.wind_id, record):
			_winds[definition.wind_id] = definition
	for record: ContentRecordReader in reader.children("road_happenings"):
		var definition: RoadHappeningTable = RoadHappeningTable.from_record(record)
		if _claim(definition.table_id, record):
			_road_tables[definition.table_id] = definition
	for record: ContentRecordReader in reader.children("door_answers"):
		var definition: DoorAnswerTable = DoorAnswerTable.from_record(record)
		if _claim(definition.table_id, record):
			_door_answers[definition.table_id] = definition
	for record: ContentRecordReader in reader.children("practice_spots"):
		var definition: PracticeSpotDefinition = PracticeSpotDefinition.from_record(record)
		if _claim(definition.spot_id, record):
			_practice_spots[definition.spot_id] = definition
	for record: ContentRecordReader in reader.children("exit_rules"):
		var definition: ZoneExitRuleDefinition = ZoneExitRuleDefinition.from_record(record)
		if _claim(definition.rule_id, record):
			_exit_rules[definition.rule_id] = definition
	for record: ContentRecordReader in reader.children("skills"):
		var definition: SkillDefinition = SkillDefinition.from_record(record)
		if _claim(definition.skill_id, record):
			_skills[definition.skill_id] = definition
	for record: ContentRecordReader in reader.children("families"):
		var definition: FamilyDefinition = FamilyDefinition.from_record(record)
		if _claim(definition.family_id, record):
			_families[definition.family_id] = definition
	for record: ContentRecordReader in reader.children("race_actions"):
		_combat_actions.add_race(record)
	for record: ContentRecordReader in reader.children("weapon_actions"):
		_combat_actions.add_weapon_actions(record)
	for record: ContentRecordReader in reader.children("combat_styles"):
		_combat_styles.add(CombatStyle.from_record(record), record)
	for record: ContentRecordReader in reader.children("stats_display"):
		_stats_display.add(StatDisplayDefinition.from_record(record), record)
	for record: ContentRecordReader in reader.children("atlas"):
		_atlas.add(AtlasCell.from_record(record), record)
	for record: ContentRecordReader in reader.children("quest_tiers"):
		_quest_tiers.append(QuestTier.from_record(record))
	for record: ContentRecordReader in reader.children("journal_chains"):
		_journal_chains.append(JournalChainDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("quests"):
		_story_quests.append(StoryQuestDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("conditions"):
		var id: String = record.required_text("id")
		# Traceability, as a quest's `sources`; never shown.
		record.text_list("sources")
		var condition := JournalEntryDefinition.new()
		JournalEntryDefinition.read_when(record, condition, "when")
		record.finish()
		if _conditions.has(id):
			record.fail("id", "duplicate condition '%s'" % id)
		_conditions[id] = condition
	for record: ContentRecordReader in reader.children("factions"):
		_factions.append(FactionDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("epilogues"):
		var epilogue: EpilogueDefinition = EpilogueDefinition.from_record(record)
		if _epilogues.has(epilogue.epilogue_id):
			record.fail("id", "duplicate epilogue '%s'" % epilogue.epilogue_id)
		_epilogues[epilogue.epilogue_id] = epilogue
	for record: ContentRecordReader in reader.children("spar_ladder"):
		_ladder.add(record)
	for record: ContentRecordReader in reader.children("readings"):
		_readings.append(ReadingDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("codex_topics"):
		_codex_topics.append(CodexTopicDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("tips"):
		_tips.append(TipDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("training_paths"):
		_training_paths.append(TrainingPathDefinition.from_record(record))
	for record: ContentRecordReader in reader.children("day_phases"):
		_day_phases.append(DayPhaseDefinition.from_record(record))
	if reader.has("sky_levels"):
		if not _sky_levels.is_empty():
			reader.fail("sky_levels", "sky_levels is already defined")
		_sky_levels = reader.text_list("sky_levels")
	var pacing: ContentRecordReader = reader.child("pacing")
	if pacing != null:
		if _pacing != null:
			pacing.fail("", "pacing is already defined")
		_pacing = PacingDefinition.from_record(pacing)
	var progression: ContentRecordReader = reader.child("progression")
	if progression != null:
		if _progression != null:
			progression.fail("", "progression is already defined")
		_progression = ProgressionRules.from_record(progression)
	var bounties: ContentRecordReader = reader.child("bounty_board")
	if bounties != null:
		if _bounties != null:
			bounties.fail("", "bounty_board is already defined")
		_bounties = BountyRules.from_record(bounties)
	var mercy: ContentRecordReader = reader.child("quest_mercy")
	if mercy != null:
		if _quest_mercy != null:
			mercy.fail("", "quest_mercy is already defined")
		_quest_mercy = QuestMercy.from_record(mercy)
	var opening: ContentRecordReader = reader.child("opening")
	if opening != null:
		if _opening != null:
			opening.fail("", "opening is already defined")
		_opening = OpeningDefinition.from_record(opening)
	var loading_screen: ContentRecordReader = reader.child("loading_screen")
	if loading_screen != null:
		if _loading_screen != null:
			loading_screen.fail("", "loading_screen is already defined")
		_loading_screen = LoadingScreenDefinition.from_record(loading_screen)
	var title_screen: ContentRecordReader = reader.child("title_screen")
	if title_screen != null:
		if _title_screen != null:
			title_screen.fail("", "title_screen is already defined")
		_title_screen = TitleScreenDefinition.from_record(title_screen)
	reader.finish()


func build() -> ContentCatalog:
	# First of all: every `cond` becomes the condition it names, so what follows reads none.
	JournalEntryDefinition.link_named(_conditions, _errors)
	for entry: ReadingDefinition in _readings:
		entry.link(_codex_topics, _journal_chains, _npcs, _errors)
	_add_named_npcs()
	_add_named_items()
	_add_mastered_items()
	# What a food that is a weapon leaves is that weapon still (it can break), and the
	# broken one is food still (it leaves its own): leftovers, breaks, then theirs.
	_add_leftovers()
	_add_broken_weapons()
	_add_leftovers()
	_add_haunting_sheets()
	_check_money()
	_check_npc_loadouts()
	_check_named_references()
	_resolve_npc_dealings()
	_check_spawns()
	_check_vendors()
	_check_maps()
	_resolve_zones()
	_resolve_portals()
	_check_spawn_locations()
	_resolve_services()
	_check_item_acts()
	_resolve_doors()
	_resolve_landmarks()
	_check_traps()
	_check_hazards()
	_check_winds()
	_check_roads()
	_check_door_answers()
	_check_exit_rules()
	_check_combat_data()
	_check_guides()
	_check_quest_tiers()
	_check_journal()
	_check_story_quests()
	_check_epilogues()
	_check_conditions_and_factions()
	_check_progression()
	_check_day_phases()
	_check_tips()
	_check_training_paths()
	if _pacing == null:
		_errors.append("pacing: no document defines it")
	if not _errors.is_empty():
		return null
	var catalog: ContentCatalog = ContentCatalog.new(_items, _npcs, _spawns, _vendors)
	catalog.set_world(_rooms, _regions, _maps, _zones, _portals)
	catalog.set_places(_services, _doors, _landmarks, _traps)
	catalog.set_hazards(_hazards)
	catalog.set_winds(_winds)
	catalog.set_roads(_road_tables, _practice_spots)
	catalog.set_door_answers(_door_answers)
	catalog.set_called_over(_called_over)
	catalog.set_exit_rules(_exit_rules)
	catalog.set_item_spawns(_item_spawns)
	catalog.set_pacing(_pacing)
	catalog.set_teaching(_skills, _families)
	catalog.set_combat_actions(_combat_actions)
	catalog.set_combat_styles(_combat_styles)
	catalog.set_stats_display(_stats_display)
	catalog.set_atlas(_atlas)
	catalog.set_quest_tiers(_quest_tiers)
	catalog.set_quest_mercy(_quest_mercy)
	catalog.set_journal(_journal_chains, _codex_topics)
	_ladder.validate(_npcs, _skills, _errors)
	catalog.ladder = _ladder
	catalog.set_readings(_readings)
	catalog.set_story_quests(_story_quests)
	catalog.set_epilogues(_epilogues)
	catalog.set_factions(_factions)
	catalog.set_conditions(_conditions)
	catalog.set_day_phases(_day_phases)
	catalog.set_sky_levels(_sky_levels)
	catalog.set_progression(_progression)
	catalog.set_bounties(_bounties)
	catalog.set_opening(_opening)
	catalog.set_tips(_tips)
	catalog.set_training_paths(_training_paths)
	catalog.set_loading_screen(_loading_screen)
	catalog.set_title_screen(_title_screen)
	# Backstop for role combinations the item rules cannot represent; saves
	# validate against these projections.
	if not catalog.native_item_projections().is_valid:
		_errors.append("items: item roles are inconsistent (NativeItemDefinitionProjections)")
		return null
	return catalog


## What each food leaves once eaten up (finish_eat()): a plain item of its own.
func _add_leftovers() -> void:
	for item: ItemContentDefinition in _items.values().duplicate():
		if not item.leftover_id().is_empty() and not _items.has(item.leftover_id()):
			var left: ItemContentDefinition = ItemContentDefinition.leftover(item)
			_items[left.item_definition_id] = left


## A 僵尸追魂符 for every NPC on every paper one draws 符 on (necromancy/haunt.c scribe()),
## so a drawn sheet keeps the name written on it. A raised NPC's name is its corpse's: no
## sheet names one.
func _add_haunting_sheets() -> void:
	for paper: ItemContentDefinition in _items.values().duplicate():
		if not paper.scribe:
			continue
		for npc: NpcDefinition in _npcs.values():
			if npc.raising() == null:
				var sheet: ItemContentDefinition = ItemContentDefinition.haunting_sheet(paper, npc)
				_items[sheet.item_definition_id] = sheet


## Each name a placed NPC's create() may draw (yamen_po.c) as a form of its own, so the name
## kept is saved (a save names the NPC's definition). A summoned one is never saved.
func _add_named_npcs() -> void:
	for spawn: NpcSpawnDefinition in _spawns.values():
		var npc: NpcDefinition = _npcs.get(spawn.npc_definition_id)
		if npc == null or spawn.summoned or npc.name_pick().is_empty() or npc.names_kept():
			continue
		npc.keep_names()
		for index: int in range(npc.name_pick().size()):
			var named: NpcDefinition = npc.named(index)
			_npcs[named.definition_id] = named
			_origins[named.definition_id] = _origins.get(npc.definition_id, "")


## Each name an item's create() may draw (book.c) as a form of its own, so the name kept is saved.
func _add_named_items() -> void:
	for item: ItemContentDefinition in _items.values().duplicate():
		for index: int in range(item.name_pick().size()):
			var named: ItemContentDefinition = ItemContentDefinition.named(item, index)
			_items[named.item_definition_id] = named


## The master form of each item that records who got it (set("master_id")), so the
## player's 忘忧草 stays theirs in a save.
func _add_mastered_items() -> void:
	for item: ItemContentDefinition in _items.values().duplicate():
		if item.masters:
			var form: ItemContentDefinition = ItemContentDefinition.mastered_form(item)
			_items[form.item_definition_id] = form


## Every weapon's broken form (weapond.c bash_weapon()), so a broken one keeps its identity.
func _add_broken_weapons() -> void:
	for item: ItemContentDefinition in _items.values().duplicate():
		if item.weapon_definition() != null and not _items.has(StringName(String(item.item_definition_id) + ItemContentDefinition.BROKEN_SUFFIX)):
			var broken: ItemContentDefinition = ItemContentDefinition.broken_weapon(item)
			_items[broken.item_definition_id] = broken


## A catalog that defines skills is a game's: its fights need the race and weapon
## moves and the dodge.c and parry.c lines every narration falls back to.
func _check_combat_data() -> void:
	if _skills.is_empty():
		return
	if _combat_actions.race_action_set(&"human") == null:
		_errors.append("race_actions: no moves for race 'human'")
	if not _combat_actions.weapon_action_set(&"").is_valid():
		_errors.append("weapon_actions: no 'slash' action")
	var dodge: SkillDefinition = _skills.get(&"dodge")
	if dodge == null or dodge.dodge_messages.is_empty():
		_errors.append("skills: 'dodge' needs dodge_messages")
	var parry: SkillDefinition = _skills.get(&"parry")
	if parry == null or parry.parry_messages_armed.is_empty() or parry.parry_messages_unarmed.is_empty():
		_errors.append("skills: 'parry' needs parry_messages armed and unarmed")
	# What a practice conjures is a conjured NPC, and its draw reads a skill (PracticeConjuring).
	for skill: SkillDefinition in _skills.values():
		var conjuring: PracticeConjuring = skill.practice_policy().conjuring
		if conjuring == null:
			continue
		if not _skills.has(conjuring.skill_id):
			_errors.append("skills: '%s' conjures by an unknown skill '%s'" % [skill.skill_id, conjuring.skill_id])
		for npc_id: StringName in conjuring.npc_ids:
			if not _npcs.has(npc_id) or _npcs[npc_id].conjuring() == null:
				_errors.append("skills: '%s' conjures '%s', which is no conjured NPC" % [skill.skill_id, npc_id])
			elif not _npcs[npc_id].loadout_entries().is_empty():
				# A save leaves a standing conjured NPC out: it must hold no item.
				_errors.append("skills: '%s' conjures '%s', which carries something" % [skill.skill_id, npc_id])


## 练功 四 (FamilyQuestion): the master takes apprentices and has the skill the question hangs
## on, the one who answers is an NPC, and the school it echoes in wins its beat by an enemy's
## miss (the answer is about a blow that missed).
func _check_question(origin: String, question: FamilyQuestion) -> void:
	if question == null:
		return
	var asker: NpcDefinition = _npcs.get(question.asker_id)
	if asker == null or asker.teaching() == null or asker.teaching().apprentice == null or not _npc_has_skill(asker, question.skill_id):
		_errors.append("%s.question: asker '%s' does not teach '%s'" % [origin, question.asker_id, question.skill_id])
	if not _npcs.has(question.answerer_id):
		_errors.append("%s.question: unknown answerer '%s'" % [origin, question.answerer_id])
	var school: SkillDefinition = _skills.get(question.echo_skill_id)
	if school == null or school.skeleton == null or school.skeleton.earn != CombatSchoolSkeleton.EARN_OPPONENT_MISSED:
		_errors.append("%s.question: echo_skill '%s' is no school that wins its beat by an enemy's miss" % [origin, question.echo_skill_id])


## 战斗拍数 D (FamilyDefinition): a school's guide is an NPC that speaks and has the school;
## its master takes apprentices; the hearsay hangs on NPCs that speak, on topics they do not
## answer with fixed lines (those would come first), and is put before their own rules.
func _check_guides() -> void:
	for family: FamilyDefinition in _families.values():
		var origin: String = _origins.get(family.family_id, String(family.family_id))
		if not family.head_id.is_empty() and not _npcs.has(family.head_id):
			_errors.append("%s.head: unknown NPC '%s'" % [origin, family.head_id])
		_check_question(origin, family.question)
		for guide: FamilyDefinition.SchoolGuide in family.guides:
			var skill: SkillDefinition = _skills.get(guide.skill_id)
			if skill == null:
				_errors.append("%s.guides: unknown skill '%s'" % [origin, guide.skill_id])
			elif skill.skeleton == null or skill.skeleton.style_line.is_empty():
				_errors.append("%s.guides: '%s' has no skeleton with a style_line to show" % [origin, guide.skill_id])
			if guide.when != null:
				_check_condition("%s.guides.%s.when" % [origin, guide.npc_id], guide.when)
				# Its 请教打法 topic is asked only by one holding the mark (an inquiry rule reads marks).
				if guide.when.when != JournalEntryDefinition.When.MARK:
					_errors.append("%s.guides.%s.when: a second guide's condition is one mark" % [origin, guide.npc_id])
			var npc: NpcDefinition = _npcs.get(guide.npc_id)
			if npc == null or not npc.can_speak():
				_errors.append("%s.guides: '%s' is no NPC that speaks" % [origin, guide.npc_id])
			elif skill != null and not _npc_has_skill(npc, guide.skill_id):
				_errors.append("%s.guides: %s does not have %s" % [origin, guide.npc_id, guide.skill_id])
			var master: NpcDefinition = _npcs.get(guide.master_id)
			if guide.master_id.is_empty() or master == null or master.teaching() == null or master.teaching().apprentice == null:
				_errors.append("%s.guides: master '%s' takes no apprentices" % [origin, guide.master_id])
			elif skill != null and not _npc_has_skill(master, guide.skill_id):
				_errors.append("%s.guides: master %s does not teach %s" % [origin, guide.master_id, guide.skill_id])
			# 师娘彩蛋 花紫会 H2: a lesson's zone and its goal's day phase are the world's.
			if not guide.at_zone.is_empty() and not _zones.has(guide.at_zone):
				_errors.append("%s.guides.%s.at_zone: unknown zone '%s'" % [origin, guide.npc_id, guide.at_zone])
			if guide.has_goal() and not _day_phases.any(func(phase: DayPhaseDefinition) -> bool: return phase.phase_id == guide.retry_at):
				_errors.append("%s.guides.%s.goal.retry_at: unknown day phase '%s'" % [origin, guide.npc_id, guide.retry_at])
			# 师娘彩蛋 番坊 T2: the one kind a guide keeps to is a kind of its school's moves.
			if not guide.guide_tag.is_empty() and skill != null and not skill.action_set().actions().any(func(move: CombatActionDefinition) -> bool: return move.tag == guide.guide_tag):
				_errors.append("%s.guides.%s.guide_moves: %s has no %s move" % [origin, guide.npc_id, guide.skill_id, guide.guide_tag])
			if npc == null or not npc.can_speak():
				continue
			if npc.talk().has_answer(guide.teach_topic):
				_errors.append("%s.guides: %s answers '%s' with its own lines already" % [origin, guide.npc_id, guide.teach_topic])
				continue
			# 请教打法 is the guide's own 打听 topic: its lines, the master's conditions filled in.
			var teach := NpcInquiryRule.new()
			for said: String in guide.teach:
				teach.lines.append(NpcLine.new(false, CombatInsights.fill(said, master)))
			# A second guide (one with `when`) is asked only by those it is offered to, and tells
			# no school hearsay of its own: taught/<skill> is the first guide's (the 见识录 quotes it).
			if guide.when == null:
				teach.hearsay = CombatInsights.TAUGHT + String(guide.skill_id)
			else:
				teach.asker_marks.append(guide.when.key)
			npc.talk().add_rule_first(guide.teach_topic, teach)
		for line: FamilyDefinition.Hearsay in family.hearsay:
			if not line.skill_id.is_empty() and not _skills.has(line.skill_id):
				_errors.append("%s.hearsay: unknown skill '%s'" % [origin, line.skill_id])
			if line.topic.strip_edges().is_empty() or NpcInquiry.ENGLISH_TOPICS.values().has(line.topic):
				_errors.append("%s.hearsay: '%s' is no topic to hang a line on" % [origin, line.topic])
			_add_hearsay(origin, family, line, line.npc_id)
			if not line.also_from.is_empty():
				_add_hearsay(origin, family, line, line.also_from)


func _add_hearsay(origin: String, family: FamilyDefinition, line: FamilyDefinition.Hearsay, speaker: StringName) -> void:
	var npc: NpcDefinition = _npcs.get(speaker)
	if npc == null or not npc.can_speak():
		_errors.append("%s.hearsay: '%s' is no NPC that speaks" % [origin, speaker])
		return
	if npc.talk().has_answer(line.topic):
		_errors.append("%s.hearsay: %s answers '%s' with its own lines already" % [origin, speaker, line.topic])
		return
	var guide: FamilyDefinition.SchoolGuide = family.guide_for(line.skill_id)
	var rule := NpcInquiryRule.new()
	rule.asker_marks = line.asker_marks.duplicate()
	rule.lines = [NpcLine.new(false, CombatInsights.fill(line.say, null if guide == null else _npcs.get(guide.master_id)))]
	rule.hearsay = line.key
	npc.talk().add_rule_first(line.topic, rule)


static func _npc_has_skill(npc: NpcDefinition, skill_id: StringName) -> bool:
	for level: NpcSkillLevelDefinition in npc.skill_levels():
		if level.skill_id == skill_id and level.raw_level > 0:
			return true
	return false


## god.c's levels rise; each is one qlist file.
func _check_quest_tiers() -> void:
	for index: int in range(1, _quest_tiers.size()):
		if _quest_tiers[index].min_exp <= _quest_tiers[index - 1].min_exp:
			_errors.append("quest_tiers: min_exp %d does not rise above %d" % [_quest_tiers[index].min_exp, _quest_tiers[index - 1].min_exp])
	# 朱鸿雪's deserving targets are some of her qlist targets (DECISIONS「朱鸿雪的差事分两档」).
	if _quest_mercy != null:
		_check_condition("quest_mercy.when", _quest_mercy.when)
		var targets: Dictionary[String, bool] = {}
		for tier: QuestTier in _quest_tiers:
			for quest: QuestDefinition in tier.quests:
				targets[quest.target] = true
		for target: String in _quest_mercy.deserving:
			if not targets.has(target):
				_errors.append("quest_mercy.deserving: '%s' is no quest target" % target)


## The 任务 page's chains name items, NPCs and topics the game has; the 百科's topics and
## the chains have unique IDs.
func _check_journal() -> void:
	var chains: Dictionary[StringName, bool] = {}
	for chain: JournalChainDefinition in _journal_chains:
		if chains.has(chain.chain_id):
			_errors.append("journal_chains: duplicate chain '%s'" % chain.chain_id)
		chains[chain.chain_id] = true
		for entry: JournalEntryDefinition in chain.entries:
			var origin: String = "journal_chains.%s" % chain.key_of(entry)
			_check_condition(origin + ".when", entry)
			if not entry.quote_npc.is_empty():
				var quoted: NpcDefinition = _npcs.get(entry.quote_npc)
				if quoted == null or not quoted.talk().has_answer(entry.quote_topic) or quoted.talk().answer(entry.quote_topic).is_empty():
					_errors.append("%s.quote: '%s' says nothing about '%s'" % [origin, entry.quote_npc, entry.quote_topic])
		for index: int in chain.advice.size():
			_check_advice("journal_chains.%s.advice[%d]" % [chain.chain_id, index], chain.advice[index])
	var topics: Dictionary[StringName, bool] = {}
	for topic: CodexTopicDefinition in _codex_topics:
		if topics.has(topic.topic_id):
			_errors.append("codex_topics: duplicate topic '%s'" % topic.topic_id)
		topics[topic.topic_id] = true


## What a guide chain asks for (DECISIONS「引路指第一件没做的事」): its conditions name what the game has
## and are answered by the character's state alone, and it leads to a zone of the map it names.
func _check_advice(origin: String, advice: JournalChainDefinition.Advice) -> void:
	for asked: JournalEntryDefinition in [advice.until, advice.condition]:
		if asked == null:
			continue
		_check_condition(origin, asked)
		var waiting: Array[JournalEntryDefinition] = [asked]
		while not waiting.is_empty():
			var part: JournalEntryDefinition = waiting.pop_back()
			waiting.append_array(part.parts)
			if part.when in JournalEntryDefinition.NOT_OF_STATE:
				_errors.append("%s: '%s' is not the character's own state" % [origin, JournalEntryDefinition.WHEN_KEYS.find_key(part.when)])
	if advice.target != null:
		var zone: ZoneDefinition = _zones.get(advice.target.zone_id)
		if zone == null or zone.map_id != advice.target.map_id:
			_errors.append("%s.target: no zone '%s' on '%s'" % [origin, advice.target.zone_id, advice.target.map_id])
		for npc_id: StringName in advice.target.npc_ids:
			if not _npcs.has(npc_id):
				_errors.append("%s.target: no NPC '%s'" % [origin, npc_id])


## A condition (a journal entry's `when`, a quest's `starts` or a step's `done`, an act's `when`,
## an NPC's `ignores_when`, a spawn's `present`...) names an item (carried or worn), NPC, topic,
## milestone kind, skill, family or zone the game has.
func _check_condition(origin: String, entry: JournalEntryDefinition) -> void:
	if entry == null:
		return
	for part: JournalEntryDefinition in entry.parts:
		_check_condition(origin, part)
	match entry.when:
		JournalEntryDefinition.When.ITEM:
			if not _items.has(StringName(entry.key)):
				_errors.append("%s.item: no item '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.WEARING:
			if not _items.has(StringName(entry.key)):
				_errors.append("%s.wearing: no item '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.SEEN:
			if not _npcs.has(StringName(entry.key)):
				_errors.append("%s.seen: no NPC '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.HEARD:
			var npc: NpcDefinition = _npcs.get(StringName(entry.key))
			if npc == null or not npc.talk().inquiry_topics().has(entry.topic):
				_errors.append("%s.heard: '%s' has no topic '%s'" % [origin, entry.key, entry.topic])
		JournalEntryDefinition.When.CHAT:
			if not _npcs.has(StringName(entry.key)):
				_errors.append("%s.chat: no NPC '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.MILESTONE:
			if not MilestoneRewards.KIND_NAMES.values().has(entry.key.get_slice("/", 0)) or entry.key.get_slice_count("/") < 2:
				_errors.append("%s.milestone: expected '<kind>/<id>', got '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.SKILL_AT_LEAST:
			if not _skills.has(StringName(entry.key)):
				_errors.append("%s.skill_at_least: no skill '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.ATTRIBUTE_AT_LEAST:
			if not CharacterBaseAttributes.KEYS.has(entry.key):
				_errors.append("%s.attribute_at_least: no attribute '%s' (one of %s)" % [origin, entry.key, CharacterBaseAttributes.KEYS])
		JournalEntryDefinition.When.ENABLED:
			if not _skills.has(StringName(entry.key)) or not SkillUseIds.KINDS.has(StringName(entry.topic)):
				_errors.append("%s.enabled: no skill '%s' for a use '%s'" % [origin, entry.key, entry.topic])
		JournalEntryDefinition.When.WIELDING:
			if not _skills.has(StringName(entry.key)):
				_errors.append("%s.wielding: no skill '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.FAMILY:
			if entry.key != JournalEntryDefinition.ANY_FAMILY and not _families.has(StringName(entry.key)):
				_errors.append("%s.family: no family '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.ZONE:
			if not _zones.has(StringName(entry.key)):
				_errors.append("%s.zone: no zone '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.RECORDED:
			if not _journal_keys().has(entry.key):
				_errors.append("%s.journal: no entry '%s' on the 任务 page" % [origin, entry.key])
		JournalEntryDefinition.When.HAPPENING:
			if not _road_happening_keys().has(entry.key):
				_errors.append("%s.happening: no road happening '%s'" % [origin, entry.key])
		JournalEntryDefinition.When.PHASE:
			for phase_id: StringName in entry.phases:
				if not _day_phases.any(func(phase: DayPhaseDefinition) -> bool: return phase.phase_id == phase_id):
					_errors.append("%s.phase: no day phase '%s'" % [origin, phase_id])


## Every road happening ("<map>/<happening>") of the tables, for a `happening` condition.
func _road_happening_keys() -> Dictionary[String, bool]:
	var keys: Dictionary[String, bool] = {}
	for table: RoadHappeningTable in _road_tables.values():
		for each: RoadHappeningTable.Happening in table.happenings:
			keys[RoadHappeningTable.key_of(table.map_id, each.happening_id)] = true
	return keys


## Every entry key of the 任务 page's chains ("<chain>/<entry>"), for a `journal` condition.
func _journal_keys() -> Dictionary[String, bool]:
	if _journal_key_index.is_empty():
		for chain: JournalChainDefinition in _journal_chains:
			for entry: JournalEntryDefinition in chain.entries:
				_journal_key_index[chain.key_of(entry)] = true
	return _journal_key_index


## The problems _check_condition() finds in a condition authored outside the catalog's own
## documents (a map layout's or a voxel config's `present` / `until`, read at run time by
## WorldStoryPresence), after build(): checked by content_loading_test.
func condition_problems(origin: String, entry: JournalEntryDefinition) -> Array[String]:
	var before: int = _errors.size()
	_check_condition(origin, entry)
	var found: Array[String] = _errors.slice(before)
	_errors.resize(before)
	return found


## The problems _check_cue() finds in a step's cue (过场演出 B) told by the NPC `teller_id` (&"":
## nobody's), after build(): scene_staging_test checks what a wrong name gives.
func cue_problems(origin: String, cue: SceneCue, teller_id: StringName = &"", room_map: StringName = &"") -> Array[String]:
	var before: int = _errors.size()
	_check_cue(cue, origin, _npcs.get(teller_id), room_map)
	var found: Array[String] = _errors.slice(before)
	_errors.resize(before)
	return found


## A reward's rank (DECISIONS「晋阶」) is in a family the game has.
func _check_reward(origin: String, reward: StoryQuestDefinition.Reward) -> void:
	if reward != null and not reward.rank_title.is_empty() and not _families.has(reward.rank_family):
		_errors.append("%s.rank: no family '%s'" % [origin, reward.rank_family])
	if reward != null and not reward.branch_to.is_empty():
		for family_id: StringName in [reward.branch_from, reward.branch_to]:
			if not _families.has(family_id):
				_errors.append("%s.branch: no family '%s'" % [origin, family_id])


## The named conditions and the 声望 page's houses name what the game has; a house has one id.
func _check_conditions_and_factions() -> void:
	for id: String in _conditions:
		_check_condition("conditions.%s" % id, _conditions[id])
	var seen: Dictionary[StringName, bool] = {}
	for faction: FactionDefinition in _factions:
		if seen.has(faction.faction_id):
			_errors.append("factions: duplicate faction '%s'" % faction.faction_id)
		seen[faction.faction_id] = true
		for index: int in faction.lines.size():
			_check_condition("factions.%s.lines[%d]" % [faction.faction_id, index], faction.lines[index].condition)
	# What a perform asks first (DECISIONS「绝招要学过」) names what the game has.
	for skill: SkillDefinition in _skills.values():
		for function_id: StringName in skill.perform_when:
			_check_condition("skills.%s.perform_rules.%s.when" % [skill.skill_id, function_id], skill.perform_when[function_id])


## The quests (任务系统) have unique IDs, name quests, zones and maps the game has, and
## their conditions name what the game has.
## An ending's places are maps of the world (DECISIONS「结局讲述」); its conditions as a quest's.
func _check_epilogues() -> void:
	for epilogue: EpilogueDefinition in _epilogues.values():
		var origin: String = "epilogues.%s" % epilogue.epilogue_id
		if epilogue.final != null:
			_check_condition(origin + ".final", epilogue.final)
		for card: EpilogueDefinition.Card in epilogue.cards:
			if not card.place.is_empty() and not _maps.has(card.place):
				_errors.append("%s.%s.place: unknown map '%s'" % [origin, card.card_id, card.place])
			for line: EpilogueDefinition.Line in card.lines:
				if line.condition != null:
					_check_condition("%s.%s" % [origin, card.card_id], line.condition)


func _check_story_quests() -> void:
	var quests: Dictionary[StringName, bool] = {}
	for quest: StoryQuestDefinition in _story_quests:
		if quests.has(quest.quest_id):
			_errors.append("quests: duplicate quest '%s'" % quest.quest_id)
		quests[quest.quest_id] = true
	for quest: StoryQuestDefinition in _story_quests:
		var origin: String = "quests.%s" % quest.quest_id
		if quest.starts != null:
			_check_condition(origin + ".starts", quest.starts)
		if quest.lesson_access != null:
			_check_condition(origin + ".lesson_access", quest.lesson_access)
		if quest.lapses != null:
			_check_condition(origin + ".lapses", quest.lapses)
		for lapse: StoryQuestDefinition.Lapse in quest.lapses_also:
			_check_condition(origin + ".lapses_also", lapse.when)
		_check_reward(origin + ".reward", quest.reward)
		_check_checklist(origin, quest.checklist)
		for other: StringName in quest.requires + quest.excludes:
			if other == quest.quest_id:
				_errors.append("%s: names itself" % origin)
			elif not quests.has(other):
				_errors.append("%s: no quest '%s'" % [origin, other])
		for step: StoryQuestDefinition.Step in quest.steps:
			var at: String = "%s.%s" % [origin, step.step_id]
			if step.condition != null:
				_check_condition(at + ".done", step.condition)
			for option: StoryQuestDefinition.Option in step.options:
				_check_condition("%s.%s.done" % [at, option.option_id], option.condition)
				_check_reward("%s.%s.reward" % [at, option.option_id], option.reward)
			_check_reward(at + ".reward", step.reward)
			_check_checklist(at, step.checklist)
			for npc: StringName in step.keeps:
				if not _npcs.has(npc):
					_errors.append("%s.keeps: no npc '%s'" % [at, npc])
			for pair: Array in [["target", step.target], ["target_after", step.target_after]]:
				var target: StoryQuestDefinition.Target = pair[1]
				if target == null:
					continue
				var zone: ZoneDefinition = _zones.get(target.zone_id)
				if not _maps.has(target.map_id):
					_errors.append("%s.%s: no map '%s'" % [at, pair[0], target.map_id])
				if zone == null:
					_errors.append("%s.%s: no zone '%s'" % [at, pair[0], target.zone_id])
				elif zone.map_id != target.map_id:
					_errors.append("%s.%s: zone '%s' is not on map '%s'" % [at, pair[0], target.zone_id, target.map_id])
				for npc: StringName in target.npc_ids:
					if not _npcs.has(npc):
						_errors.append("%s.%s: no npc '%s'" % [at, pair[0], npc])


## A step's or a quest's checklist rows (DECISIONS「任务清单」「任务级清单」) ask conditions the game has.
func _check_checklist(at: String, rows: Array[StoryQuestDefinition.CheckRow]) -> void:
	for row: StoryQuestDefinition.CheckRow in rows:
		_check_condition(at + ".checklist.when", row.condition)
		_check_condition(at + ".checklist.if", row.shown_if)
		# A count row may name its at_least (`cond`): it is one only now, linked.
		if row.counts and row.condition != null and row.condition.when != JournalEntryDefinition.When.AT_LEAST:
			_errors.append("%s.checklist: a count row's when is an at_least" % at)


## 新手提示: each once, and `after` names one of them.
func _check_training_paths() -> void:
	var seen: Array[StringName] = []
	for path: TrainingPathDefinition in _training_paths:
		if seen.has(path.path_id):
			_errors.append("training_paths: duplicate path '%s'" % path.path_id)
		seen.append(path.path_id)
		for use: StringName in path.uses:
			if not _skills.has(use):
				_errors.append("training_paths: '%s' names unknown use '%s'" % [path.path_id, use])


func _check_tips() -> void:
	var ids: Dictionary[StringName, bool] = {}
	for tip: TipDefinition in _tips:
		if ids.has(tip.tip_id):
			_errors.append("tips: duplicate tip '%s'" % tip.tip_id)
		ids[tip.tip_id] = true
	for tip: TipDefinition in _tips:
		if not tip.after.is_empty() and not ids.has(tip.after):
			_errors.append("tips: '%s' comes after unknown tip '%s'" % [tip.tip_id, tip.after])


## The progression table names NPCs, zones and chains the game has.
## natured.c turns through the phases in order, the day being their lengths' sum (1440).
func _check_day_phases() -> void:
	# natured.c's weather_msg: one line a level, SkyState.LEVELS of them.
	if not _sky_levels.is_empty() and _sky_levels.size() != SkyState.LEVELS:
		_errors.append("sky_levels: %d lines, not %d" % [_sky_levels.size(), SkyState.LEVELS])
	if _day_phases.is_empty():
		return
	var total: int = 0
	var seen: Dictionary[StringName, bool] = {}
	for phase: DayPhaseDefinition in _day_phases:
		total += phase.minutes
		if seen.has(phase.phase_id):
			_errors.append("day_phases: duplicate phase '%s'" % phase.phase_id)
		seen[phase.phase_id] = true
	if total != DayClock.DAY_MINUTES:
		_errors.append("day_phases: the phases add up to %d minutes, not %d" % [total, DayClock.DAY_MINUTES])


func _check_progression() -> void:
	if _progression == null:
		return
	for npc_id: StringName in _progression.notable_npcs:
		if not _npcs.has(npc_id):
			_errors.append("progression.notable_npcs: no NPC '%s'" % npc_id)
	for zone_id: StringName in _progression.places:
		if not _zones.has(zone_id):
			_errors.append("progression.places: no zone '%s'" % zone_id)
	var chains: Dictionary[StringName, bool] = {}
	for chain: JournalChainDefinition in _journal_chains:
		chains[chain.chain_id] = true
	for chain_id: StringName in _progression.chain_percent:
		if not chains.has(chain_id):
			_errors.append("progression.chain_percent: no chain '%s'" % chain_id)
	for chain_id: StringName in _progression.chain_levels:
		if not chains.has(chain_id):
			_errors.append("progression.chain_level: no chain '%s'" % chain_id)
	var quests: Dictionary[StringName, bool] = {}
	for quest: StoryQuestDefinition in _story_quests:
		quests[quest.quest_id] = true
	for quest_id: StringName in _progression.quest_percent:
		if not quests.has(quest_id):
			_errors.append("progression.quest_percent: no quest '%s'" % quest_id)
	if _bounties == null:
		return
	for tier: BountyRules.Tier in _bounties.tiers:
		var npc: NpcDefinition = _npcs.get(tier.npc_id)
		if npc == null or npc.native_role() != NpcDefinition.ROLE_BOUNTY_TARGET:
			_errors.append("bounty_board.tiers: '%s' is no NPC of native role bounty_target" % tier.npc_id)
	for place: BountyRules.Place in _bounties.places:
		var zone: ZoneDefinition = _zones.get(place.zone_id)
		if zone == null or zone.map_id != place.map_id:
			_errors.append("bounty_board.places: no zone '%s' on map '%s'" % [place.zone_id, place.map_id])


## IDs are unique across every kind, so one ID never means two things.
func _claim(id: StringName, record: ContentRecordReader) -> bool:
	if id.is_empty():
		return false
	if _origins.has(id):
		record.fail("id", "'%s' is already defined at %s" % [id, _origins[id]])
		return false
	_origins[id] = record.path
	return true


func _check_money() -> void:
	var seen: Dictionary[StringName, StringName] = {}
	for definition: ItemContentDefinition in _items.values():
		if definition.money_id.is_empty():
			continue
		var origin: String = _origins[definition.item_definition_id]
		if not ContentCatalog.MONEY_DENOMINATIONS.has(definition.money_id):
			_errors.append("%s.money.money_id: unsupported money '%s'" % [
				origin, definition.money_id,
			])
		elif seen.has(definition.money_id):
			_errors.append("%s.money.money_id: '%s' is already %s" % [
				origin, definition.money_id, seen[definition.money_id],
			])
		seen[definition.money_id] = definition.item_definition_id
	# feature/finance.c pays in gold, silver and coin; all three must exist.
	for money_id: StringName in ContentCatalog.MONEY_DENOMINATIONS:
		if not seen.has(money_id):
			_errors.append("items: no money item with money_id '%s'" % money_id)


func _check_npc_loadouts() -> void:
	for definition: NpcDefinition in _npcs.values():
		var origin: String = _origins[definition.definition_id]
		var entries: Array[NpcLoadoutEntry] = []
		for authored: NpcLoadoutEntry in definition.loadout_entries():
			entries.append_array(authored.possible_entries())
		for index: int in range(entries.size()):
			var entry: NpcLoadoutEntry = entries[index]
			var path: String = "%s.carry[%d]" % [origin, index]
			var item: ItemContentDefinition = _items.get(entry.item_definition_id)
			if item == null:
				_errors.append("%s.item: unknown item '%s'" % [path, entry.item_definition_id])
			elif not item.contains.is_empty():
				_errors.append("%s.item: '%s' is made holding things; an NPC's carried one is not yet" % [path, entry.item_definition_id])
			elif (
				entry.equipment_intent == NpcLoadoutEntry.EquipmentIntent.WIELD_PRIMARY
				and item.weapon_definition() == null
			):
				_errors.append("%s.equip: '%s' is not a weapon" % [path, entry.item_definition_id])
			elif (
				entry.equipment_intent == NpcLoadoutEntry.EquipmentIntent.WEAR
				and item.armor_definition() == null
			):
				_errors.append("%s.equip: '%s' is not armor" % [path, entry.item_definition_id])


## The names a record gives that another table defines: whom a no_drop item may still be given
## to (`give_to`) is an NPC; an NPC's own fighting style is in the style table; and, in a catalog
## that defines skills (a game's), an NPC's skills and the skills it maps, and a weapon's skill,
## are defined — save spider-array, a formation for eight that a game of one never uses
## (DECISIONS「审查收尾」, 四门基本技能: kept on the NPCs that know it, never defined or taught).
const UNDEFINED_NPC_SKILLS: Array[StringName] = [&"spider-array"]


func _check_named_references() -> void:
	for item: ItemContentDefinition in _items.values():
		var origin: String = _origins.get(item.item_definition_id, String(item.item_definition_id))
		for npc_id: StringName in item.give_to:
			if not _npcs.has(npc_id):
				_errors.append("%s.give_to: unknown NPC '%s'" % [origin, npc_id])
			elif not (_npcs[npc_id] as NpcDefinition).dealings().takes_gifts():
				# Its 给予 is never offered (DECISIONS「交互因人而异」): the thing could not be handed over.
				_errors.append("%s.give_to: NPC '%s' takes no gifts (no accept_object)" % [origin, npc_id])
		if not _skills.is_empty() and item.weapon_skill_type != &"" and not _skills.has(item.weapon_skill_type):
			_errors.append("%s.weapon.skill: unknown skill '%s'" % [origin, item.weapon_skill_type])
	# A drawn name's forms (_add_named_npcs) share their record: each problem is told once.
	var told: Dictionary[String, bool] = {}
	for npc: NpcDefinition in _npcs.values():
		var origin: String = _origins.get(npc.definition_id, String(npc.definition_id))
		var problems: Array[String] = []
		if not npc.fight_style.is_empty() and not _combat_styles.has(npc.fight_style):
			problems.append("%s.fight_style: unknown style '%s'" % [origin, npc.fight_style])
		if not _skills.is_empty():
			for level: NpcSkillLevelDefinition in npc.skill_levels():
				if not _skills.has(level.skill_id) and not UNDEFINED_NPC_SKILLS.has(level.skill_id):
					problems.append("%s.skills: unknown skill '%s'" % [origin, level.skill_id])
			var mapped: Dictionary[StringName, StringName] = npc.skill_map()
			for use_id: StringName in mapped:
				if not _skills.has(mapped[use_id]):
					problems.append("%s.skill_map.%s: unknown skill '%s'" % [origin, use_id, mapped[use_id]])
		for problem: String in problems:
			if not told.has(problem):
				told[problem] = true
				_errors.append(problem)


## A vendor NPC's goods exist; a family an NPC heads or rules test is defined.
## A constable's beat: known zones on one map, each next to the one before (a room's exit
## between them); its court a known zone.
func _check_patrol(origin: String, patrol: NpcPatrol) -> void:
	if patrol.arrest != null:
		_check_condition(origin + ".patrol.arrest.spares", patrol.arrest.spares)
	var map_id: StringName = &""
	for index: int in range(patrol.route.size()):
		var zone: ZoneDefinition = _zones.get(patrol.route[index])
		if zone == null:
			_errors.append("%s.patrol.route: unknown zone '%s'" % [origin, patrol.route[index]])
			return
		if map_id.is_empty():
			map_id = zone.map_id
		elif zone.map_id != map_id:
			_errors.append("%s.patrol.route: '%s' is not on %s" % [origin, zone.zone_id, map_id])
		if index > 0 and not _rooms_lead_between(_zones[patrol.route[index - 1]], zone):
			_errors.append("%s.patrol.route: no exit between '%s' and '%s'" % [origin, patrol.route[index - 1], zone.zone_id])
	if not _zones.has(patrol.arrest.court_zone_id):
		_errors.append("%s.patrol.arrest.court: unknown zone '%s'" % [origin, patrol.arrest.court_zone_id])


func _rooms_lead_between(a: ZoneDefinition, b: ZoneDefinition) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var to_rooms: Array[StringName] = (pair[1] as ZoneDefinition).room_ids()
		for room_id: StringName in (pair[0] as ZoneDefinition).room_ids():
			var room: RoomDefinition = _rooms.get(room_id)
			if room != null and room.exits().values().any(func(target: StringName) -> bool: return to_rooms.has(target)):
				return true
	return false


func _resolve_npc_dealings() -> void:
	for definition: NpcDefinition in _npcs.values():
		var origin: String = _origins[definition.definition_id]
		var vendor_id: StringName = definition.dealings().vendor_id
		if not vendor_id.is_empty() and not _vendors.has(vendor_id):
			_errors.append("%s.vendor: unknown vendor '%s'" % [origin, vendor_id])
		for rule: NpcObjectRule in definition.dealings().object_rules:
			if not rule.giver_family.is_empty() and not _families.has(rule.giver_family):
				_errors.append("%s.accept_object: unknown family '%s'" % [origin, rule.giver_family])
			if not rule.item_name.is_empty() and not _items.values().any(func(item: ItemContentDefinition) -> bool: return item.display_name == rule.item_name):
				_errors.append("%s.accept_object: no item named '%s'" % [origin, rule.item_name])
			if not rule.gives.is_empty() and not _items.has(rule.gives):
				_errors.append("%s.accept_object.gives: unknown item '%s'" % [origin, rule.gives])
			if rule.gives_master and not _items.has(ItemContentDefinition.master_id(rule.gives)):
				_errors.append("%s.accept_object.gives_master: '%s' records no master" % [origin, rule.gives])
			for topic: String in rule.forgets:
				if not definition.talk().inquiry_topics().has(topic):
					_errors.append("%s.accept_object.forgets: no inquiry '%s'" % [origin, topic])
			if not rule.move_zone_id.is_empty() and not _zones.has(rule.move_zone_id):
				_errors.append("%s.accept_object.move: unknown zone '%s'" % [origin, rule.move_zone_id])
			if rule.make != null and (rule.make.gives.is_empty() or not _items.has(rule.make.gives)):
				_errors.append("%s.accept_object.make: unknown item '%s'" % [origin, rule.make.gives])
			if not rule.item_alias.is_empty() and not _answers_to(rule.item_alias):
				_errors.append("%s.accept_object: no item answers to '%s'" % [origin, rule.item_alias])
			if not rule.item.is_empty() and not _items.has(rule.item):
				_errors.append("%s.accept_object.item: unknown item '%s'" % [origin, rule.item])
			if not rule.giver_carries.is_empty() and not _items.has(rule.giver_carries):
				_errors.append("%s.accept_object.giver_carries: unknown item '%s'" % [origin, rule.giver_carries])
		_check_condition(origin + ".ignores_when", definition.dealings().ignores_when)
		if definition.hooks() != null:
			_check_condition(origin + ".kept_when", definition.hooks().kept_when)
			# 修补 Z: a fight chant's mark lapses at a day phase the game has.
			for stage: NpcHooks.FightStage in definition.hooks().fight_chant_stages:
				if not stage.mark_lapses_at.is_empty() and not _day_phases.any(func(phase: DayPhaseDefinition) -> bool: return phase.phase_id == stage.mark_lapses_at):
					_errors.append("%s.fight_chant.mark_lapses_at: no day phase '%s'" % [origin, stage.mark_lapses_at])
		if definition.teaching() != null:
			_check_condition(origin + ".teaches_when", definition.teaching().when)
		var watch: NpcWatch = definition.dealings().watch
		if watch != null:
			for condition: JournalEntryDefinition in [watch.when, watch.unless, watch.dim_when]:
				_check_condition(origin + ".watch", condition)
		var patrol: NpcPatrol = definition.dealings().patrol
		if patrol != null:
			_check_patrol(origin, patrol)
		var sentence: NpcSentence = definition.dealings().sentence
		if sentence != null and not _zones.has(sentence.out_zone_id):
			_errors.append("%s.sentence.out: unknown zone '%s'" % [origin, sentence.out_zone_id])
		var settle: NpcSettle = definition.dealings().settle
		if settle != null and (not _items.has(settle.item_id) or _items[settle.item_id].value <= 0):
			_errors.append("%s.settle.item: '%s' is no item with a value" % [origin, settle.item_id])
		var hooks: NpcHooks = definition.hooks()
		if hooks != null and not hooks.die_item_id.is_empty():
			if not _items.has(hooks.die_item_id):
				_errors.append("%s.die_carries: unknown item '%s'" % [origin, hooks.die_item_id])
			elif hooks.die_item_master and not _items.has(ItemContentDefinition.master_id(hooks.die_item_id)):
				_errors.append("%s.die_carries: '%s' records no master" % [origin, hooks.die_item_id])
		if hooks != null:
			for index: int in hooks.calls.size():
				_check_act(hooks.calls[index].act, "%s.calls[%d]" % [origin, index], true, false, definition, null, true)
				if hooks.calls[index].act.moves_player():
					_errors.append("%s.calls[%d]: a call_out moves nobody" % [origin, index])
			for index: int in hooks.offers.size():
				_check_act(hooks.offers[index].act, "%s.offers[%d]" % [origin, index], true, false, definition, null, true)
				# A row marked scene is told as a room's own scene is (WorldMapNpcLife.take_offer()).
				_errors.append_array(_told_step_problems(hooks.offers[index].act, "%s.offers[%d]" % [origin, index]))
				for mood_name: String in [hooks.offers[index].mood, hooks.offers[index].not_mood]:
					if not mood_name.is_empty() and not hooks.moods.has(mood_name):
						_errors.append("%s.offers[%d]: '%s' is no mood of the NPC's" % [origin, index, mood_name])
				if hooks.offers[index].act.moves_player():
					_errors.append("%s.offers[%d]: an NPC's own row moves nobody" % [origin, index])
		var talk: NpcTalk = definition.talk()
		for topic: String in talk.inquiry_topics():
			for inquiry_rule: NpcInquiryRule in talk.inquiry_rules(topic):
				if not inquiry_rule.asker_family.is_empty() and not _families.has(inquiry_rule.asker_family):
					_errors.append("%s.inquiry.%s.asker_family: unknown family '%s'" % [origin, topic, inquiry_rule.asker_family])
				_check_condition("%s.inquiry.%s.asker_when" % [origin, topic], inquiry_rule.asker_when)
				if not inquiry_rule.also_leaves.is_empty() and not _npcs.has(inquiry_rule.also_leaves):
					_errors.append("%s.inquiry.%s.also_leaves: unknown NPC '%s'" % [origin, topic, inquiry_rule.also_leaves])
				if not inquiry_rule.epilogue.is_empty() and not _epilogues.has(inquiry_rule.epilogue):
					_errors.append("%s.inquiry.%s.epilogue: unknown ending '%s'" % [origin, topic, inquiry_rule.epilogue])
				# What a rule asks the asker to carry (or not) is an alias, as an act's `carries`.
				for alias: String in [inquiry_rule.asker_carries, inquiry_rule.asker_not_carries]:
					if not alias.is_empty() and not _answers_to(alias):
						_errors.append("%s.inquiry.%s: no item answers to '%s'" % [origin, topic, alias])
				if not inquiry_rule.gives.is_empty() and not _items.has(inquiry_rule.gives):
					_errors.append("%s.inquiry.%s.gives: unknown item '%s'" % [origin, topic, inquiry_rule.gives])
				for taken_id: StringName in inquiry_rule.takes:
					if not _items.has(taken_id):
						_errors.append("%s.inquiry.%s.takes: unknown item '%s'" % [origin, topic, taken_id])
				for forgotten: String in inquiry_rule.forgets:
					if not talk.inquiry_topics().has(forgotten):
						_errors.append("%s.inquiry.%s.forgets: no inquiry '%s'" % [origin, topic, forgotten])
				if inquiry_rule.make != null and not inquiry_rule.make.gives.is_empty() and not _items.has(inquiry_rule.make.gives):
					_errors.append("%s.inquiry.%s.make: unknown item '%s'" % [origin, topic, inquiry_rule.make.gives])
				if not inquiry_rule.hands_over.is_empty() and not _items.has(inquiry_rule.hands_over):
					_errors.append("%s.inquiry.%s.hands_over: unknown item '%s'" % [origin, topic, inquiry_rule.hands_over])
		for act: ScriptedAct in talk.greeting_choices():
			# A greeting draws its rolls from the NPCs' stream (WorldMapNpcLife._greet()).
			_check_act(act, "%s.greeting" % origin, true, true, definition)
		var teaching: NpcTeaching = definition.teaching()
		if teaching == null:
			continue
		if teaching.has_family():
			var family_id: StringName = &""
			for family: FamilyDefinition in _families.values():
				if family.display_name == teaching.family_name:
					family_id = family.family_id
			if family_id.is_empty():
				_errors.append("%s.family.name: no family named '%s' (families.json)" % [origin, teaching.family_name])
			teaching.family_id = family_id
		for rule: NpcTeaching.RecognizeRule in teaching.recognize_rules:
			if not rule.family_id.is_empty() and not _families.has(rule.family_id):
				_errors.append("%s.recognize_apprentice: unknown family '%s'" % [origin, rule.family_id])


func _check_spawns() -> void:
	var point_owners: Dictionary[StringName, StringName] = {}
	# A draw group is the spawns one room's reset() draws from: one zone, one room, two or more.
	var group_first: Dictionary[StringName, NpcSpawnDefinition] = {}
	var group_size: Dictionary[StringName, int] = {}
	for definition: NpcSpawnDefinition in _spawns.values():
		if not definition.drawn:
			continue
		var first: NpcSpawnDefinition = group_first.get(definition.draw_group, definition)
		group_first[definition.draw_group] = first
		group_size[definition.draw_group] = group_size.get(definition.draw_group, 0) + 1
		if first.zone_id != definition.zone_id or first.legacy_source_room_path != definition.legacy_source_room_path:
			_errors.append("%s.draw: '%s' spans more than one zone or room" % [_origins[definition.spawn_id], definition.draw_group])
	for group: StringName in group_size:
		if group_size[group] < 2:
			_errors.append("%s.draw: '%s' has nothing to draw from" % [_origins[group_first[group].spawn_id], group])
	for definition: NpcSpawnDefinition in _spawns.values():
		var origin: String = _origins[definition.spawn_id]
		_check_condition(origin + ".present", definition.present)
		_check_condition(origin + ".until", definition.until)
		if not definition.same_person.is_empty():
			# The same person elsewhere: one definition, one map, and no more of them than of the first.
			var first: NpcSpawnDefinition = _spawns.get(definition.same_person)
			if first == null or first == definition:
				_errors.append("%s.same_person: unknown spawn '%s'" % [origin, definition.same_person])
			elif first.npc_definition_id != definition.npc_definition_id or first.map_id != definition.map_id or first.quantity < definition.quantity or not first.same_person.is_empty():
				_errors.append("%s.same_person: '%s' is not the same NPC on the same map" % [origin, definition.same_person])
		if not _npcs.has(definition.npc_definition_id):
			_errors.append("%s.npc: unknown NPC '%s'" % [origin, definition.npc_definition_id])
		elif _npcs[definition.npc_definition_id].conjuring() != null:
			# Its create() reads who practised, and a save keeps none standing (NpcConjuring).
			_errors.append("%s.npc: '%s' is only conjured by a practice" % [origin, definition.npc_definition_id])
		elif definition.summoned and definition.until == null and (not definition.cleared_mark.is_empty() or _npcs[definition.npc_definition_id].has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE)):
			# DECISIONS「被放过的打手退场」: called out to fight the player (their fall clears the place, or
			# they fall on whoever comes by), and nothing takes them off once they are beaten (no `until`).
			# Spared, they come to and fight again whenever the player walks back in, alone by then: the
			# card says whether they go with the fight or that is meant.
			var hooks: NpcHooks = _npcs[definition.npc_definition_id].hooks()
			if hooks == null or not hooks.spared_leave_said:
				_errors.append("%s.npc: '%s' is called out to be beaten (summoned, no until; a cleared_mark or aggressive_on_player_presence): its `spared` says `leave` — true, gone once the fight is over; false, it comes to and fights again" % [origin, definition.npc_definition_id])
		elif definition.staged and not definition.resident and not definition.cleared_mark.is_empty() and _npcs[definition.npc_definition_id].has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE):
			# The same of one the story stands on a map to be beaten (`present` / `until`; its fall writes a
			# mark, it falls on whoever comes by). The stage is judged only as the player next comes onto the
			# map (WorldStoryPresence): spared, it lay where it fell, came to and fell on the player again
			# on the same visit, its mark saying it was beaten. Not a room's own people (`resident`: a reset
			# makes them anew, and they keep their post as the rest of their house does).
			var hooks: NpcHooks = _npcs[definition.npc_definition_id].hooks()
			if hooks == null or not hooks.spared_leave_said:
				_errors.append("%s.npc: '%s' stands on the story's stage to be beaten (present or until, no resident; a cleared_mark and aggressive_on_player_presence): its `spared` says `leave` — true, gone once the fight is over; false, it comes to where it fell" % [origin, definition.npc_definition_id])
		# DECISIONS「退场的话」: several of a kind who go together are told once, in what their card
		# tells of several (NpcHooks.parting_line()): one sentence of one of them would be read of three.
		if _npcs.has(definition.npc_definition_id) and definition.quantity > 1:
			var parting: NpcHooks = _npcs[definition.npc_definition_id].hooks()
			if parting != null and parting.spared_leave and parting.spared_line_many.is_empty():
				_errors.append("%s.npc: '%s' stands here as several and leaves when spared: its `spared` tells `line_many`, what is read as more than one of them go" % [origin, definition.npc_definition_id])
			# The same of several called to the player's side, who go home together as the fight is won
			# (WorldMapNpcs.dismiss_summoned()).
			if parting != null and definition.summoned and parting.fights_beside_player and parting.fights_beside_leaves_many.is_empty():
				_errors.append("%s.npc: '%s' is called here as several and fights beside the player: it tells `fights_beside_leaves_many`, what is read as more than one of them go home" % [origin, definition.npc_definition_id])
		for point_id: StringName in definition.spawn_point_ids():
			if point_owners.has(point_id):
				_errors.append("%s.points: '%s' is already used by %s" % [
					origin, point_id, point_owners[point_id],
				])
			if String(point_id).begins_with(SummonedNpc.PREFIX):
				_errors.append("%s.points: '%s' is named as a summoned NPC's" % [origin, point_id])
			point_owners[point_id] = definition.spawn_id
	for definition: ItemSpawnDefinition in _item_spawns.values():
		var origin: String = _origins[definition.spawn_id]
		_check_condition(origin + ".present", definition.present)
		_check_condition(origin + ".until", definition.until)
		var item: ItemContentDefinition = _items.get(definition.item_definition_id)
		if item == null:
			_errors.append("%s.item: unknown item '%s'" % [origin, definition.item_definition_id])
		elif not item.contains.is_empty():
			_errors.append("%s.item: '%s' is made holding things; one lying in a room is not yet" % [origin, definition.item_definition_id])
		for point_id: StringName in definition.spawn_point_ids():
			if point_owners.has(point_id):
				_errors.append("%s.points: '%s' is already used by %s" % [
					origin, point_id, point_owners[point_id],
				])
			point_owners[point_id] = definition.spawn_id


func _check_vendors() -> void:
	for definition: VendorDefinition in _vendors.values():
		var origin: String = _origins[definition.vendor_id]
		for key: String in definition.goods_keys():
			var item_id: StringName = definition.item_definition_id(key)
			if not _items.has(item_id):
				_errors.append("%s.goods.%s: unknown item '%s'" % [origin, key, item_id])
			elif not _items[item_id].contains.is_empty():
				_errors.append("%s.goods.%s: '%s' is made holding things; a bought one is not yet" % [origin, key, item_id])


func _check_maps() -> void:
	for definition: MapDefinition in _maps.values():
		if not _regions.has(definition.region_id):
			_errors.append("%s.region: unknown region '%s'" % [
				_origins[definition.map_id], definition.region_id,
			])


## Each room belongs to at most one zone; the zone takes its text from its
## first room.
func _resolve_zones() -> void:
	var room_owners: Dictionary[StringName, StringName] = {}
	for zone_id: StringName in _zones.keys():
		var definition: ZoneDefinition = _zones[zone_id]
		var origin: String = _origins[zone_id]
		if not _maps.has(definition.map_id):
			_errors.append("%s.map: unknown map '%s'" % [origin, definition.map_id])
		for room_id: StringName in definition.room_ids():
			if not _rooms.has(room_id):
				_errors.append("%s.rooms: unknown room '%s'" % [origin, room_id])
			elif room_owners.has(room_id):
				_errors.append("%s.rooms: '%s' is already in %s" % [origin, room_id, room_owners[room_id]])
			room_owners[room_id] = zone_id
		for link_id: StringName in definition.link_ids():
			var linked: ZoneDefinition = _zones.get(link_id)
			if linked == null or linked.map_id != definition.map_id or link_id == zone_id:
				_errors.append("%s.links: '%s' is not another zone of %s" % [origin, link_id, definition.map_id])
		var room_ids: Array[StringName] = definition.room_ids()
		if not room_ids.is_empty() and _rooms.has(room_ids[0]):
			_zones[zone_id] = definition.with_primary_room(_rooms[room_ids[0]])


func _resolve_portals() -> void:
	for portal_id: StringName in _portals.keys():
		var definition: PortalDefinition = _portals[portal_id]
		var origin: String = _origins[portal_id]
		var source: ZoneDefinition = _zones.get(definition.source_zone_id)
		var destination: ZoneDefinition = _zones.get(definition.destination_zone_id)
		if source == null:
			_errors.append("%s.from_zone: unknown zone '%s'" % [origin, definition.source_zone_id])
		if destination == null:
			_errors.append("%s.to_zone: unknown zone '%s'" % [origin, definition.destination_zone_id])
		if not _rooms.has(definition.legacy_room_id):
			_errors.append("%s.legacy_room: unknown room '%s'" % [origin, definition.legacy_room_id])
		if source != null and destination != null:
			_portals[portal_id] = definition.with_maps(source.map_id, destination.map_id)


func _check_spawn_locations() -> void:
	var places: Array[Array] = []
	for definition: NpcSpawnDefinition in _spawns.values():
		places.append([definition.spawn_id, definition.map_id, definition.zone_id])
		if not definition.night_zone.is_empty():
			var inn: ZoneDefinition = _zones.get(definition.night_zone)
			if inn == null or inn.map_id == definition.map_id or definition.staged or definition.summoned or definition.drawn or definition.starts_absent:
				_errors.append("%s.night_zone: an ordinary resident needs lodging on a different map" % _origins[definition.spawn_id])
	for definition: ItemSpawnDefinition in _item_spawns.values():
		places.append([definition.spawn_id, definition.map_id, definition.zone_id])
	for place: Array in places:
		var origin: String = _origins[place[0]]
		var zone: ZoneDefinition = _zones.get(place[2])
		if not _maps.has(place[1]):
			_errors.append("%s.map: unknown map '%s'" % [origin, place[1]])
		elif zone == null or zone.map_id != place[1]:
			_errors.append("%s.zone: '%s' is not a zone of %s" % [origin, place[2], place[1]])


func _resolve_services() -> void:
	for service_id: StringName in _services.keys():
		var definition: ServiceDefinition = _services[service_id]
		var origin: String = _origins[service_id]
		var zone: ZoneDefinition = _zones.get(definition.zone_id)
		if zone == null:
			_errors.append("%s.zone: unknown zone '%s'" % [origin, definition.zone_id])
			continue
		_services[service_id] = definition.with_map(zone.map_id)
		if definition.act != null:
			for act: ScriptedAct in definition.act.acts:
				_check_act(act, "%s.act" % origin, false, true, null, zone)
			var stronger: StringName = definition.act.stronger_npc_id
			if not stronger.is_empty() and (not _npcs.has(stronger) or not _zones.has(definition.act.stronger_zone_id)):
				_errors.append("%s.act.stronger: unknown NPC '%s' or zone '%s'" % [origin, stronger, definition.act.stronger_zone_id])
		_check_keeper(definition, origin, zone.map_id)
		var sought: ZoneDefinition = _zones.get(definition.sought_in)
		if not definition.sought_in.is_empty() and (sought == null or sought.map_id != zone.map_id or definition.act == null or not definition.act.moves()):
			_errors.append("%s.sought_in: the ground on its own map where one looks for a way that leads on" % origin)
		if definition.dance == null:
			continue
		# A dance moves the dancer through a portal leaving the dance floor's room, or acts
		# where they stand (第四章: the 冰匣's dance).
		for step: DanceDefinition.Step in definition.dance.steps:
			if step.act != null:
				continue
			var portal: PortalDefinition = _portals.get(step.portal_id)
			if portal == null:
				_errors.append("%s.dance: unknown portal '%s'" % [origin, step.portal_id])
			elif portal.source_zone_id != definition.zone_id:
				_errors.append("%s.dance: portal '%s' does not leave %s" % [origin, step.portal_id, definition.zone_id])


## A carried item's own command (bracelet.c pray) names what exists; what study.c teaches
## from an item is a skill the game has; what a container is made holding exists and fits.
func _check_item_acts() -> void:
	for item: ItemContentDefinition in _items.values():
		var origin: String = _origins.get(item.item_definition_id, String(item.item_definition_id))
		var held_weight: int = 0
		for held_id: StringName in item.contains:
			var held: ItemContentDefinition = _items.get(held_id)
			if held == null or held_id == item.item_definition_id:
				_errors.append("%s.contains: unknown item '%s'" % [origin, held_id])
			elif not held.contains.is_empty():
				_errors.append("%s.contains: '%s' holds things itself" % [origin, held_id])
			else:
				held_weight += held.own_weight
		if held_weight > item.max_encumbrance and not item.contains.is_empty():
			_errors.append("%s.contains: more than it holds (%d > %d)" % [origin, held_weight, item.max_encumbrance])
		if item.act != null:
			for act: ScriptedAct in item.act.acts:
				_check_act(act, "%s.act" % origin)
			if not item.act.stronger_npc_id.is_empty():
				_errors.append("%s.act.stronger: only a room's command asks so" % origin)
		# A catalog built without skills (a test's partial one) has none to check against.
		if item.study != null and not _skills.is_empty() and not _skills.has(item.study.skill_id):
			_errors.append("%s.study: unknown skill '%s'" % [origin, item.study.skill_id])


## Some item answers to `alias` (id()).
func _answers_to(alias: String) -> bool:
	return _items.values().any(func(item: ItemContentDefinition) -> bool: return item.aliases().has(alias))


func _resolve_doors() -> void:
	for door_id: StringName in _doors.keys():
		var definition: DoorDefinition = _doors[door_id]
		var origin: String = _origins[door_id]
		var maps: Dictionary[StringName, bool] = {}
		# Its first zone's map first.
		var ids: Array[StringName] = []
		for zone_id: StringName in definition.zone_ids():
			var zone: ZoneDefinition = _zones.get(zone_id)
			if zone == null:
				_errors.append("%s.zones: unknown zone '%s'" % [origin, zone_id])
			else:
				maps[zone.map_id] = true
				if not ids.has(zone.map_id):
					ids.append(zone.map_id)
		if not _rooms.has(definition.legacy_room_id):
			_errors.append("%s.legacy_room: unknown room '%s'" % [origin, definition.legacy_room_id])
		if not definition.found_by.is_empty() and not _mark_found_by_landmark(definition.found_by) and not _mark_of_a_scene(definition.found_by) and not _mark_of_an_act(definition.found_by):
			_errors.append("%s.found_by: no find_way landmark, scene or act gives the mark '%s'" % [origin, definition.found_by])
		if not definition.key.is_empty() and not _items.has(definition.key):
			_errors.append("%s.key: unknown item '%s'" % [origin, definition.key])
		if maps.size() > 1 and not _portal_joins(definition.zone_ids()):
			_errors.append("%s.zones: a door's zones share one map or a portal joins them" % origin)
		elif not maps.is_empty():
			_doors[door_id] = definition.with_maps(ids)


## A find_way landmark gives `mark` (a door's found_by has a clue that finds it).
func _mark_found_by_landmark(mark: String) -> bool:
	for landmark: WorldLandmarkDefinition in _landmarks.values():
		if landmark.policy == &"find_way" and landmark.mark == mark:
			return true
	return false


## An NPC's scene writes `mark` as it begins (NpcHooks.scene_mark: the 黑门 behind the 唤首 scene,
## 逆灵宫 C): a way such a mark finds opens with the scene.
func _mark_of_a_scene(mark: String) -> bool:
	for npc: NpcDefinition in _npcs.values():
		var hooks: NpcHooks = npc.hooks()
		if hooks != null and hooks.scene_mark == mark:
			return true
	return false


## An act service's step writes `mark` (ScriptedAct MARK: the 大皮鼓's 击了鼓 opening the 衙门大门,
## 主线 第五章): a way such a mark finds opens as the act runs (WorldMapActs open_found_ways()).
func _mark_of_an_act(mark: String) -> bool:
	for service: ServiceDefinition in _services.values():
		if service.act == null:
			continue
		for act: ScriptedAct in service.act.acts:
			for step: ScriptedAct.Step in act.steps:
				if step.kind == ScriptedAct.Kind.MARK and step.flag == mark:
					return true
	return false


## A portal leads from one of the two zones into the other (a building's door).
func _portal_joins(zone_ids: Array[StringName]) -> bool:
	for portal: PortalDefinition in _portals.values():
		if zone_ids.has(portal.source_zone_id) and zone_ids.has(portal.destination_zone_id) and portal.source_zone_id != portal.destination_zone_id:
			return true
	return false


## A hazard's room is its zone's, one hazard a zone; its act acts on the player alone.
func _check_hazards() -> void:
	var zones_taken: Dictionary[StringName, bool] = {}
	for hazard_id: StringName in _hazards.keys():
		var hazard: RoomHazardDefinition = _hazards[hazard_id]
		var origin: String = _origins[hazard_id]
		var zone: ZoneDefinition = _zones.get(hazard.zone_id)
		if zone == null:
			_errors.append("%s.zone: unknown zone '%s'" % [origin, hazard.zone_id])
		elif not zone.room_ids().has(hazard.room_id):
			_errors.append("%s.room: '%s' is not a room of %s" % [origin, hazard.room_id, hazard.zone_id])
		elif zones_taken.has(hazard.zone_id):
			_errors.append("%s.zone: %s has a hazard already" % [origin, hazard.zone_id])
		zones_taken[hazard.zone_id] = true
		for item_id: StringName in hazard.unless_wearing():
			if not _items.has(item_id):
				_errors.append("%s.unless_wearing: unknown item '%s'" % [origin, item_id])
		for act: ScriptedAct in hazard.acts():
			if act.moves_player():
				_errors.append("%s.act: a hazard does not move the player" % origin)
			# A native hazard's branches may ask of the player (the 内力 that holds the cold off, what
			# they wear: DECISIONS「寒气」); an ES2 hazard's one act falls on whoever stands there.
			if (not hazard.native and not act.applies_to(&"", &"")) or act.draws() or not act.ask.is_empty():
				_errors.append("%s.act: a hazard acts on whoever stands there (no %srolls or question)" % [origin, "" if hazard.native else "conditions, "])
			if act.steps.any(func(step: ScriptedAct.Step) -> bool: return step.kind in [ScriptedAct.Kind.COMES, ScriptedAct.Kind.QUESTIONS, ScriptedAct.Kind.CHOOSE]):
				_errors.append("%s.act: a hazard brings no NPC and asks nothing" % origin)
			_check_act(act, "%s.act" % origin)


## A service's keeper (DECISIONS「临街柜台」) is a spawn on its map, and a door's answers
## (DECISIONS「叩门」) are a table the game has, in day phases it has, on conditions that name what
## it has; a door somebody sells through has a keeper who sells.
func _check_keeper(definition: ServiceDefinition, origin: String, map_id: StringName) -> void:
	var keeper: NpcSpawnDefinition = _spawns.get(definition.keeper_spawn_id)
	if not definition.keeper_spawn_id.is_empty() and (keeper == null or keeper.map_id != map_id):
		_errors.append("%s.keeper: no spawn '%s' on %s" % [origin, definition.keeper_spawn_id, map_id])
	if definition.knock == null:
		return
	var answers: Array[DoorAnswerTable.Answer] = definition.knock.own.duplicate()
	if not _door_answers.has(definition.knock.answers_id):
		_errors.append("%s.knock.answers: no door answers '%s'" % [origin, definition.knock.answers_id])
	for answer: DoorAnswerTable.Answer in answers:
		_check_answer(answer, "%s.knock.own" % origin)
	if definition.knock.serves() and keeper != null:
		var npc: NpcDefinition = _npcs.get(keeper.npc_definition_id)
		if npc == null or npc.dealings().vendor_id.is_empty():
			_errors.append("%s.knock: its keeper '%s' sells nothing" % [origin, definition.keeper_spawn_id])


func _check_answer(answer: DoorAnswerTable.Answer, origin: String) -> void:
	_check_condition(origin + ".when", answer.when)
	for phase_id: StringName in answer.phases:
		if not _day_phases.any(func(phase: DayPhaseDefinition) -> bool: return phase.phase_id == phase_id):
			_errors.append("%s.phases: no day phase '%s'" % [origin, phase_id])


func _check_door_answers() -> void:
	for table_id: StringName in _door_answers.keys():
		for answer: DoorAnswerTable.Answer in _door_answers[table_id].answers:
			_check_answer(answer, "%s.answers" % _origins[table_id])
			if answer.serves:
				_errors.append("%s.answers: only a door's own answer sells (its keeper is the door's)" % _origins[table_id])


## A table of road happenings is one map's (one table a map; DECISIONS「路上的事」), its conditions name
## what the game has, and a happening never waits on itself; a practice spot stands in a zone, for
## skills the game has, in day phases it has (DECISIONS「练功的地方」).
func _check_roads() -> void:
	var maps_taken: Dictionary[StringName, bool] = {}
	for table_id: StringName in _road_tables.keys():
		var table: RoadHappeningTable = _road_tables[table_id]
		var origin: String = _origins[table_id]
		if not _maps.has(table.map_id):
			_errors.append("%s.map: unknown map '%s'" % [origin, table.map_id])
		elif maps_taken.has(table.map_id):
			_errors.append("%s.map: %s has a table of road happenings already" % [origin, table.map_id])
		maps_taken[table.map_id] = true
		for zone_id: StringName in table.zones:
			if not _zones.has(zone_id) or _zones[zone_id].map_id != table.map_id:
				_errors.append("%s.zones: no zone '%s' on %s" % [origin, zone_id, table.map_id])
		for each: RoadHappeningTable.Happening in table.happenings:
			var at: String = "%s.happenings.%s" % [origin, each.happening_id]
			if table.by_street() and (not _zones.has(each.at) or _zones[each.at].map_id != table.map_id):
				_errors.append("%s.at: no zone '%s' on %s" % [at, each.at, table.map_id])
			for zone_id: StringName in each.near:
				if not table.zones.has(zone_id) or zone_id == each.at:
					_errors.append("%s.near: '%s' is not another of the table's streets" % [at, zone_id])
			_check_condition(at + ".when", each.when)
			_check_condition(at + ".over", each.over)
			var own: String = RoadHappeningTable.key_of(table.map_id, each.happening_id)
			for condition: JournalEntryDefinition in [each.when, each.over]:
				if _names_happening(condition, own):
					_errors.append("%s: a happening's when and over cannot ask whether it is under way" % at)
	var keys: Dictionary[String, bool] = _road_happening_keys()
	for landmark: WorldLandmarkDefinition in _landmarks.values():
		for look: WorldLandmarkDefinition.Look in landmark.looks():
			if not look.happening.is_empty() and not keys.has(look.happening):
				_errors.append("%s.looks: no road happening '%s'" % [landmark.landmark_id, look.happening])
	for zone: ZoneDefinition in _zones.values():
		for look: WorldLandmarkDefinition.Look in zone.looks():
			if not look.happening.is_empty() and not keys.has(look.happening):
				_errors.append("%s.looks: no road happening '%s'" % [zone.zone_id, look.happening])
	for spot_id: StringName in _practice_spots.keys():
		var spot: PracticeSpotDefinition = _practice_spots[spot_id]
		var origin: String = _origins[spot_id]
		var zone: ZoneDefinition = _zones.get(spot.zone_id)
		if zone == null:
			_errors.append("%s.zone: unknown zone '%s'" % [origin, spot.zone_id])
			continue
		_practice_spots[spot_id] = spot.with_map(zone.map_id)
		for skill_id: StringName in spot.skill_ids:
			if not _skills.has(skill_id):
				_errors.append("%s.skills: no skill '%s'" % [origin, skill_id])
		for phase_id: StringName in spot.phases:
			if not _day_phases.any(func(phase: DayPhaseDefinition) -> bool: return phase.phase_id == phase_id):
				_errors.append("%s.phases: no day phase '%s'" % [origin, phase_id])


func _names_happening(condition: JournalEntryDefinition, key: String) -> bool:
	if condition == null:
		return false
	if condition.when == JournalEntryDefinition.When.HAPPENING and condition.key == key:
		return true
	return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _names_happening(part, key))


## A wind blows on one map (one wind a map), in zones of it; it is picked anew by portals into it;
## its bell is an item; its gale acts on whoever stands there as a native hazard does (DECISIONS「风」).
func _check_winds() -> void:
	var maps_taken: Dictionary[StringName, bool] = {}
	for wind_id: StringName in _winds.keys():
		var wind: WindDefinition = _winds[wind_id]
		var origin: String = _origins[wind_id]
		if not _maps.has(wind.map_id):
			_errors.append("%s.map: unknown map '%s'" % [origin, wind.map_id])
		elif maps_taken.has(wind.map_id):
			_errors.append("%s.map: %s has a wind already" % [origin, wind.map_id])
		maps_taken[wind.map_id] = true
		for zone_id: StringName in wind.zone_ids:
			var zone: ZoneDefinition = _zones.get(zone_id)
			if zone == null or zone.map_id != wind.map_id:
				_errors.append("%s.zones: '%s' is no zone of %s" % [origin, zone_id, wind.map_id])
		for portal_id: StringName in wind.enter_portal_ids:
			var portal: PortalDefinition = _portals.get(portal_id)
			if portal == null or portal.destination_map_id != wind.map_id:
				_errors.append("%s.enter_portals: '%s' is no way into %s" % [origin, portal_id, wind.map_id])
		var marks: Dictionary[String, bool] = {}
		var ids: Dictionary[StringName, bool] = {}
		for route: WindDefinition.Route in wind.routes:
			if marks.has(route.mark):
				_errors.append("%s.routes: two routes share the mark '%s'" % [origin, route.mark])
			if ids.has(route.route_id):
				_errors.append("%s.routes: two routes share the id '%s'" % [origin, route.route_id])
			marks[route.mark] = true
			ids[route.route_id] = true
		if not wind.bell_item_id.is_empty() and not _items.has(wind.bell_item_id):
			_errors.append("%s.bell: unknown item '%s'" % [origin, wind.bell_item_id])
		for act: ScriptedAct in wind.gale:
			if act.moves_player() or act.draws() or not act.ask.is_empty():
				_errors.append("%s.gale: a gale acts on whoever stands there (no move, rolls or question)" % origin)
			if act.steps.any(func(step: ScriptedAct.Step) -> bool: return step.kind in [ScriptedAct.Kind.COMES, ScriptedAct.Kind.QUESTIONS, ScriptedAct.Kind.CHOOSE]):
				_errors.append("%s.gale: a gale brings no NPC and asks nothing" % origin)
			_check_act(act, "%s.gale" % origin)


## A trap shuts a door a rule alone operates, between the zone it is left from
## and the one outside; what it calls in is a summoned spawn of that zone.
func _check_traps() -> void:
	for trap_id: StringName in _traps.keys():
		var trap: RoomTrapDefinition = _traps[trap_id]
		var origin: String = _origins[trap_id]
		var door: DoorDefinition = _doors.get(trap.door_id)
		if door == null:
			_errors.append("%s.door: unknown door '%s'" % [origin, trap.door_id])
		elif door.operable or not door.starts_open or not door.zone_ids().has(trap.from_zone_id):
			_errors.append("%s.door: '%s' must start open, be a rule's (operable false) and border %s" % [origin, trap.door_id, trap.from_zone_id])
		for zone_id: StringName in [trap.from_zone_id, trap.to_zone_id]:
			if not _zones.has(zone_id):
				_errors.append("%s: unknown zone '%s'" % [origin, zone_id])
		if not _rooms.has(trap.room_id):
			_errors.append("%s.room: unknown room '%s'" % [origin, trap.room_id])
		if not trap.summon_spawn_id.is_empty():
			var spawn: NpcSpawnDefinition = _spawns.get(trap.summon_spawn_id)
			if spawn == null or not spawn.summoned or spawn.zone_id != trap.from_zone_id:
				_errors.append("%s.summon: '%s' must be a summoned spawn of %s" % [origin, trap.summon_spawn_id, trap.from_zone_id])


## An exit rule refuses a way between two zones a room exit joins, in a room of the
## first: a walk on one map, or a portal between them; `present` and `npc` are NPCs that exist.
func _check_exit_rules() -> void:
	for rule_id: StringName in _exit_rules.keys():
		var rule: ZoneExitRuleDefinition = _exit_rules[rule_id]
		var origin: String = _origins[rule_id]
		for zone_id: StringName in [rule.from_zone_id, rule.to_zone_id]:
			if not _zones.has(zone_id):
				_errors.append("%s: unknown zone '%s'" % [origin, zone_id])
		var from_zone: ZoneDefinition = _zones.get(rule.from_zone_id)
		var to_zone: ZoneDefinition = _zones.get(rule.to_zone_id)
		if from_zone != null and not from_zone.room_ids().has(rule.room_id):
			_errors.append("%s.room: '%s' is not a room of %s" % [origin, rule.room_id, rule.from_zone_id])
		# The rule is checked where the player walks from one zone into the next on a map,
		# or takes a passage between them.
		var portal_between: bool = false
		for portal: PortalDefinition in _portals.values():
			portal_between = portal_between or (portal.source_zone_id == rule.from_zone_id and portal.destination_zone_id == rule.to_zone_id)
		if from_zone != null and to_zone != null and from_zone.map_id != to_zone.map_id and not portal_between:
			_errors.append("%s: %s and %s are not on one map and no portal joins them" % [origin, rule.from_zone_id, rule.to_zone_id])
		# The question puts the player inside by a move, which a passage's own bookkeeping
		# (its mark, its arrival) would miss: it guards a walk on one map only.
		if (rule.asks or rule.counts_tries) and (portal_between or (from_zone != null and to_zone != null and from_zone.map_id != to_zone.map_id)):
			_errors.append("%s: an ask or tries rule guards a walk between two zones of one map, not a passage" % origin)
		if (rule.condition in [ZoneExitRuleDefinition.Condition.WEAPON_IN_HAND, ZoneExitRuleDefinition.Condition.HELD] or not rule.present_npc_id.is_empty()) and not _npcs.has(rule.present_npc_id):
			_errors.append("%s.present: unknown NPC '%s'" % [origin, rule.present_npc_id])
		for npc_id: StringName in rule.present_npc_ids:
			if not _npcs.has(npc_id):
				_errors.append("%s.present: unknown NPC '%s'" % [origin, npc_id])
		if rule.condition == ZoneExitRuleDefinition.Condition.NOT_APPRENTICE_OF and not _npcs.has(rule.npc_id):
			_errors.append("%s.npc: unknown NPC '%s'" % [origin, rule.npc_id])
		if rule.condition == ZoneExitRuleDefinition.Condition.NOT_FAMILY and not _families.has(rule.family_id):
			_errors.append("%s.family: unknown family '%s'" % [origin, rule.family_id])
		if rule.condition == ZoneExitRuleDefinition.Condition.TAKES_BACK and rule.item_ids.is_empty() and not _items.has(rule.item_id):
			_errors.append("%s.item: unknown item '%s'" % [origin, rule.item_id])
		for item_id: StringName in rule.item_ids:
			if not _items.has(item_id):
				_errors.append("%s.items: unknown item '%s'" % [origin, item_id])


## What a ScriptedAct names exists: the item it gives, the zone it moves the player to,
## the condition it applies, an item that answers to what it `carries`, the NPC it asks
## to be `present`, the item it asks `exists`. Only an NPC's
## greeting (`by_npc`) closes doors, attacks or gains force; a move to another map ends an
## act, so it is its last step. A mood it puts on is one of the NPC's (`npc`), the item an NPC
## wields an item and the NPC that leaves with it an NPC. (Spawn points are the scene's: the
## map checks them.) `room`: the zone of a room's own command (null: the act is no room's), which
## alone besides an NPC's call (`call`) may be told as a scene (`scene`; DECISIONS「房间动作当过场」).
func _check_act(act: ScriptedAct, origin: String, by_npc: bool = false, drawn: bool = false, npc: NpcDefinition = null, room: ZoneDefinition = null, call: bool = false) -> void:
	var room_map: StringName = room.map_id if room != null else &""
	_check_told(act, origin, call, room_map)
	for entry: Array in act.ask_lines:
		if entry[1] != null:
			_check_condition(origin + ".ask_lines", entry[1])
	if act.draws() and not drawn:
		# Only a room's command (ActService) and a greeting draw for their branch; elsewhere the rolls would never be made.
		_errors.append("%s.kar_above: only a room's command or a greeting rolls" % origin)
	if not act.carries.is_empty() and not _answers_to(act.carries):
		_errors.append("%s.carries: no item answers to '%s'" % [origin, act.carries])
	# Worn things are read by their aliases as carried ones are (WorldMapActs.known()).
	if not act.wears.is_empty() and not _answers_to(act.wears):
		_errors.append("%s.wears: no item answers to '%s'" % [origin, act.wears])
	_check_condition(origin + ".when", act.when)
	if not act.exists.is_empty() and not _items.has(act.exists):
		_errors.append("%s.exists: unknown item '%s'" % [origin, act.exists])
	for npc_id: StringName in act.presents:
		if not _npcs.has(npc_id):
			_errors.append("%s.present: unknown NPC '%s'" % [origin, npc_id])
	if not act.npc_in.is_empty() and (not by_npc or not _zones.has(act.npc_in)):
		_errors.append("%s.npc_in: an NPC's own act, in a known zone ('%s')" % [origin, act.npc_in])
	for zone_id: StringName in act.not_came_from:
		if not _zones.has(zone_id):
			_errors.append("%s.not_came_from: unknown zone '%s'" % [origin, zone_id])
	if not act.present_in_npc.is_empty() and (not _npcs.has(act.present_in_npc) or not _zones.has(act.present_in_zone)):
		_errors.append("%s.present_in: unknown NPC '%s' or zone '%s'" % [origin, act.present_in_npc, act.present_in_zone])
	if act.draws() and not act.ask.is_empty():
		# The branch is drawn for when the command runs, after any question (ActService).
		_errors.append("%s: a branch that rolls asks nothing of its own" % origin)
	var acting: bool = by_npc
	# The NPC whose act it is (a `by` changes who speaks, not where the act plays).
	var teller: NpcDefinition = npc
	for index: int in act.steps.size():
		var step: ScriptedAct.Step = act.steps[index]
		# A room's act may send off one of a definition standing in it (`leave` naming it: the
		# 枷锁 opened, the 民夫 go), with no NPC of its own.
		var needs_npc: bool = step.kind in [ScriptedAct.Kind.CLOSE_DOOR, ScriptedAct.Kind.KILL, ScriptedAct.Kind.NPC_FORCE, ScriptedAct.Kind.NPC_WOUND, ScriptedAct.Kind.NPC_FLAG, ScriptedAct.Kind.NPC_MOOD, ScriptedAct.Kind.NPC_WIELD] or (step.kind == ScriptedAct.Kind.LEAVE and step.npc_id.is_empty())
		if not acting and needs_npc:
			_errors.append("%s: step %d needs the NPC of a greeting or one that came" % [origin, index])
		if step.only_when != null and step.only_when.when in [JournalEntryDefinition.When.HEARD, JournalEntryDefinition.When.CHAT]:
			# Heard and chat are recorded as they happen: a step can never ask them (DECISIONS「步骤条件」).
			_errors.append("%s: step %d's when asks what is only recorded as it happens (heard, chat)" % [origin, index])
		_check_condition("%s.steps[%d].when" % [origin, index], step.only_when)
		if not step.only_present.is_empty() and not _npcs.has(step.only_present):
			_errors.append("%s: step %d's present: unknown NPC '%s'" % [origin, index, step.only_present])
		_check_cue(step.cue, "%s.steps[%d]" % [origin, index], teller, room_map)
		# 过场演出 房间动作: with nobody acting yet (a room's own scene before its first `by`) an
		# action that names nobody would be done by nobody.
		if not acting and step.cue != null and step.cue.needs_own() and not step.kind in [ScriptedAct.Kind.COMES, ScriptedAct.Kind.SUMMON] and not (step.kind == ScriptedAct.Kind.LEAVE and not step.npc_id.is_empty()):
			_errors.append("%s.steps[%d].do: nobody acts here yet: say who does it" % [origin, index])
		if step.kind == ScriptedAct.Kind.BY:
			acting = true
			# The one standing by is the act's NPC from here on: a mood it puts on is one of his
			# (卧底 B: the jailer who drinks from the drugged jar).
			npc = _npcs.get(step.npc_id, npc)
		if step.kind == ScriptedAct.Kind.COMES:
			acting = true
			if not _called_over.has(step.npc_id):
				_called_over[step.npc_id] = []
			# A room can call someone across more than the adjoining portal. Preserve
			# the authored origin and destination, including calls inside choices.
			var route: Array[StringName] = [step.zone_id, room.zone_id if room != null else &""]
			if not _called_over[step.npc_id].has(route):
				_called_over[step.npc_id].append(route)
			if not _npcs.has(step.npc_id) or not _zones.has(step.zone_id):
				_errors.append("%s.comes: unknown NPC '%s' or zone '%s'" % [origin, step.npc_id, step.zone_id])
		if step.kind == ScriptedAct.Kind.REINCARNATE and index != act.steps.size() - 1:
			_errors.append("%s: reincarnate is the act's last step" % origin)
		if step.kind == ScriptedAct.Kind.MOVE and index != act.steps.size() - 1 and _zones.has(step.zone_id) and not by_npc:
			# A greeting's move stays on its NPC's map (WorldMapActs); a room's or an item's may
			# leave it, and nothing after it would happen there.
			_errors.append("%s: a move is the act's last step" % origin)
		match step.kind:
			ScriptedAct.Kind.GIVE:
				var given: Array[StringName] = step.pick.duplicate()
				if given.is_empty():
					given.append(step.item_id)
				for item_id: StringName in given:
					if not _items.has(item_id):
						_errors.append("%s.give: unknown item '%s'" % [origin, item_id])
			ScriptedAct.Kind.MOVE:
				if not _zones.has(step.zone_id):
					_errors.append("%s.move: unknown zone '%s'" % [origin, step.zone_id])
			ScriptedAct.Kind.TAKE:
				if not _items.has(step.item_id):
					_errors.append("%s.take: unknown item '%s'" % [origin, step.item_id])
			ScriptedAct.Kind.EPILOGUE:
				if not _epilogues.has(StringName(step.flag)):
					_errors.append("%s.epilogue: unknown ending '%s'" % [origin, step.flag])
			ScriptedAct.Kind.NPC_MOOD:
				if npc == null or npc.hooks() == null or not npc.hooks().moods.has(step.flag):
					_errors.append("%s.npc_mood: '%s' is no mood of the NPC's" % [origin, step.flag])
			ScriptedAct.Kind.NPC_WIELD:
				if not _items.has(step.item_id) or _items[step.item_id].weapon_definition() == null:
					_errors.append("%s.npc_wield: '%s' is no weapon" % [origin, step.item_id])
			ScriptedAct.Kind.LEAVE:
				if not step.npc_id.is_empty() and not _npcs.has(step.npc_id):
					_errors.append("%s.leave: unknown NPC '%s'" % [origin, step.npc_id])
			ScriptedAct.Kind.HOME:
				if not _npcs.has(step.npc_id):
					_errors.append("%s.home: unknown NPC '%s'" % [origin, step.npc_id])
			ScriptedAct.Kind.CONDITION:
				if not ConditionIds.ALL.has(step.condition_id):
					_errors.append("%s.condition: unknown condition '%s'" % [origin, step.condition_id])
			ScriptedAct.Kind.CHOOSE:
				# 大会 B (DECISIONS「台上的选择」): each option's conditions and steps are checked as the
				# act's own, with the NPC acting at that point.
				for choice: int in step.options.size():
					var option: ScriptedAct.Option = step.options[choice]
					var at: String = "%s.steps[%d].options[%d]" % [origin, index, choice]
					_check_condition(at + ".when", option.when)
					for locked: Array in option.locked:
						_check_condition(at + ".locked", locked[0])
					var picked := ScriptedAct.new()
					picked.steps = option.steps
					_check_act(picked, at, acting, drawn, npc, room)


## The steps a room's own scene does not take (told_problems()): the ones that wait on the player
## or take them or the day elsewhere, and the ones the telling itself would undo — a kept save (no
## save is written while a scene holds the world) and a restaging (it would move people before
## the first line is read).
const ROOM_SCENE_REFUSES: Array[ScriptedAct.Kind] = [
	ScriptedAct.Kind.QUESTIONS, ScriptedAct.Kind.CHOOSE, ScriptedAct.Kind.MOVE, ScriptedAct.Kind.REINCARNATE,
	ScriptedAct.Kind.EPILOGUE, ScriptedAct.Kind.UNTIL_PHASE, ScriptedAct.Kind.KEEP_SAVE, ScriptedAct.Kind.RESTAGE,
]


## 过场演出 房间动作 (DECISIONS「房间动作当过场」): what `scene` and the cues ask of where they stand. A
## branch is told as a scene only where something reads it so — a room's own command (ActService)
## or an NPC's call (NpcHooks.Call.scene, its own flag) — and a room's own told branch neither waits
## on the player nor takes them or the day elsewhere (its pages would be read after that). A room's
## own branch that shows something (`do`, `shot`, `fx`) says `scene`: untold, nothing would show it.
## Whoever a told branch sends off goes by a way that is shown (an exit, a dissolve): every step is
## settled before the first line is read, so one who simply left would be gone before anyone spoke.
## And whoever it brings in has no scene of their own: theirs would begin under the room's telling.
func _check_told(act: ScriptedAct, origin: String, call: bool, room_map: StringName) -> void:
	_errors.append_array(told_problems(act, origin, call, room_map))


func told_problems(act: ScriptedAct, origin: String, call: bool, room_map: StringName) -> Array[String]:
	var problems: Array[String] = []
	if act.scene and room_map.is_empty() and not call:
		problems.append("%s.scene: only a room's own command or an NPC's call is told as a scene" % origin)
	if room_map.is_empty():
		return problems
	problems.append_array(_told_step_problems(act, origin))
	return problems


## What a room's own scene (and an NPC's own row told as one) may not hold, step by step.
func _told_step_problems(act: ScriptedAct, origin: String) -> Array[String]:
	var problems: Array[String] = []
	for index: int in act.steps.size():
		var step: ScriptedAct.Step = act.steps[index]
		if act.scene and step.kind in ROOM_SCENE_REFUSES:
			problems.append("%s: step %d waits on the player, takes them elsewhere, keeps a save or restages: a room's scene does none of these" % [origin, index])
		if not act.scene and step.cue != null:
			problems.append("%s.steps[%d]: do, shot and fx are shown only in a branch marked scene" % [origin, index])
		if act.scene and step.kind == ScriptedAct.Kind.LEAVE and (step.cue == null or not step.cue.leaving()):
			problems.append("%s.steps[%d].leave: in a room's scene one leaves by an exit or a dissolve (he would be gone before the first line is read)" % [origin, index])
		if act.scene and _brings_a_scene(step):
			problems.append("%s.steps[%d]: who a room's scene brings in has no scene of their own (it would begin under this one)" % [origin, index])
	return problems


## Whether `step` brings in an NPC whose own calls are told as a scene.
func _brings_a_scene(step: ScriptedAct.Step) -> bool:
	var npc_id: StringName = &""
	if step.kind == ScriptedAct.Kind.COMES:
		npc_id = step.npc_id
	elif step.kind == ScriptedAct.Kind.SUMMON and _spawns.has(step.spawn_id):
		npc_id = _spawns[step.spawn_id].npc_definition_id
	var npc: NpcDefinition = _npcs.get(npc_id)
	if npc == null or npc.hooks() == null:
		return false
	return npc.hooks().calls.any(func(own: NpcHooks.Call) -> bool: return own.scene)


## 过场演出 B (DECISIONS「过场动作」): what a step's cue (SceneCue: `do`, `shot`, `fx`) names exists —
## who does it (the player or an NPC), the thing handed over, the 主线场面, and each place: the
## player, an NPC, a door or a spawn point (an NPC's, an item's, a passage's arrival). A name that
## is none of them fails, and one that is two of them (it could not be told which is meant); a
## door or a point lies on a map `teller` (the NPC whose act it is) is spawned on. A landmark is a
## place too (过场演出 房间动作: the 封坛, the 旋风 looked at); `room_map`: the map of a room's own
## command, where its places lie (&"": the teller's maps).
func _check_cue(cue: SceneCue, at: String, teller: NpcDefinition, room_map: StringName = &"") -> void:
	if cue == null:
		return
	for action: SceneCue.Action in cue.actions:
		if not action.who.is_empty() and action.who != SceneCue.PLAYER and not _npcs.has(action.who):
			_errors.append("%s.do.who: unknown NPC '%s'" % [at, action.who])
		if not action.item.is_empty() and not _items.has(action.item):
			_errors.append("%s.do.item: unknown item '%s'" % [at, action.item])
		if not action.look.is_empty() and not SceneStage.looks_of(String(action.act)).has(String(action.look)):
			_errors.append("%s.do.as: '%s' is no %s look of scene_stage.json (%s)" % [at, action.look, action.act, ", ".join(SceneStage.looks_of(String(action.act)))])
	var maps: Dictionary[StringName, bool] = {}
	if not room_map.is_empty():
		maps[room_map] = true
	elif teller != null:
		for spawn: NpcSpawnDefinition in _spawns.values():
			if NpcDefinition.unnamed_id(spawn.npc_definition_id) == NpcDefinition.unnamed_id(teller.definition_id) and _zones.has(spawn.zone_id):
				maps[_zones[spawn.zone_id].map_id] = true
	for named: Array in cue.places():
		var place: StringName = named[1]
		var kinds: Array[String] = []
		if place == SceneCue.PLAYER:
			kinds.append("the player")
		if _npcs.has(place):
			kinds.append("an NPC")
		if _doors.has(place):
			kinds.append("a door")
		if _stage_points().has(place):
			kinds.append("a spawn point")
		if _landmarks.has(place):
			kinds.append("a landmark")
		if kinds.is_empty():
			_errors.append("%s.%s: '%s' is not the player, an NPC, a door, a spawn point or a landmark" % [at, named[0], place])
		elif kinds.size() > 1:
			_errors.append("%s.%s: '%s' is %s at once" % [at, named[0], place, " and ".join(kinds)])
		elif bool(named[2]) and not kinds[0] in ["the player", "an NPC"]:
			_errors.append("%s.%s: '%s' is %s, not someone" % [at, named[0], place, kinds[0]])
		elif not maps.is_empty():
			var on: Array[StringName] = []
			if kinds[0] == "a door":
				for zone_id: StringName in _doors[place].zone_ids():
					if _zones.has(zone_id) and not on.has(_zones[zone_id].map_id):
						on.append(_zones[zone_id].map_id)
			elif kinds[0] == "a spawn point":
				on = [_stage_points()[place]]
			elif kinds[0] == "a landmark":
				on = [_map_of_zone(_landmarks[place].zone_id)]
			if not on.is_empty() and not on.any(func(map_id: StringName) -> bool: return maps.has(map_id)):
				_errors.append("%s.%s: '%s' is on %s, %s" % [at, named[0], place, on, "not on the command's own map" if not room_map.is_empty() else "where %s is never spawned" % teller.definition_id])
	if not cue.fx.is_empty() and not SceneStage.fx_names().has(cue.fx):
		_errors.append("%s.fx: '%s' is no scene of story_fx.json" % [at, cue.fx])


## The map of every spawn point content knows (the map of the zone it lies in).
func _stage_points() -> Dictionary[StringName, StringName]:
	if _stage_point_maps.is_empty():
		for spawn: NpcSpawnDefinition in _spawns.values():
			for point_id: StringName in spawn.spawn_point_ids():
				_stage_point_maps[point_id] = _map_of_zone(spawn.zone_id)
		for spawn: ItemSpawnDefinition in _item_spawns.values():
			for point_id: StringName in spawn.spawn_point_ids():
				_stage_point_maps[point_id] = _map_of_zone(spawn.zone_id)
		for portal: PortalDefinition in _portals.values():
			if not portal.destination_spawn_point_id.is_empty():
				_stage_point_maps[portal.destination_spawn_point_id] = _map_of_zone(portal.destination_zone_id)
	return _stage_point_maps


func _map_of_zone(zone_id: StringName) -> StringName:
	return _zones[zone_id].map_id if _zones.has(zone_id) else &""


## A note_maze's enter portal leads into its zone, and each note names a way out of it: a
## portal from the zone back into it on its map (its legacy_command the way).
func _resolve_note_maze(definition: WorldLandmarkDefinition, origin: String) -> void:
	var enter: PortalDefinition = _portals.get(definition.enter_portal_id)
	if enter == null or enter.destination_zone_id != definition.zone_id:
		_errors.append("%s.enter: '%s' must be a portal into %s" % [origin, definition.enter_portal_id, definition.zone_id])
	var ways: Array[StringName] = []
	for portal: PortalDefinition in _portals.values():
		if portal.source_zone_id == definition.zone_id and portal.destination_zone_id == definition.zone_id:
			ways.append(StringName(portal.legacy_command))
	for note: WorldLandmarkDefinition.MazeNote in definition.notes:
		if not ways.has(note.way):
			_errors.append("%s.notes: no way '%s' leads out of %s" % [origin, note.way, definition.zone_id])


## A landmark's portals leave from its own zone; a hidden passage's second
## portal is the way back, from where the first leads to the landmark's zone.
func _resolve_landmarks() -> void:
	var hidden_owners: Dictionary[StringName, StringName] = {}
	for landmark_id: StringName in _landmarks.keys():
		if not _landmarks[landmark_id].is_hidden_passage:
			for portal_id: StringName in _landmarks[landmark_id].portal_ids():
				hidden_owners[portal_id] = landmark_id
	for landmark_id: StringName in _landmarks.keys():
		var definition: WorldLandmarkDefinition = _landmarks[landmark_id]
		var origin: String = _origins[landmark_id]
		var zone: ZoneDefinition = _zones.get(definition.zone_id)
		if zone == null:
			_errors.append("%s.zone: unknown zone '%s'" % [origin, definition.zone_id])
			continue
		var portal_ids: Array[StringName] = definition.portal_ids()
		for index: int in portal_ids.size():
			var portal: PortalDefinition = _portals.get(portal_ids[index])
			if portal == null:
				_errors.append("%s.portals: unknown portal '%s'" % [origin, portal_ids[index]])
			elif definition.is_hidden_passage and index == 1:
				var down: PortalDefinition = _portals.get(portal_ids[0])
				if down != null and (portal.source_zone_id != down.destination_zone_id or portal.destination_zone_id != definition.zone_id):
					_errors.append("%s.portals: '%s' does not lead from %s back to %s" % [origin, portal.portal_id, down.destination_zone_id, definition.zone_id])
			elif portal.source_zone_id != definition.zone_id:
				_errors.append("%s.portals: '%s' does not leave from %s" % [origin, portal.portal_id, definition.zone_id])
			if definition.is_hidden_passage:
				# A hidden portal is closed until its one landmark opens it; no other landmark uses it.
				if hidden_owners.has(portal_ids[index]):
					_errors.append("%s.portals: '%s' is already used by %s" % [origin, portal_ids[index], hidden_owners[portal_ids[index]]])
				hidden_owners[portal_ids[index]] = landmark_id
		for role: String in ["buried", "reward"]:
			if not definition.item(role).is_empty() and not _items.has(definition.item(role)):
				_errors.append("%s.items: unknown item '%s'" % [origin, definition.item(role)])
		if not definition.guard_npc_id.is_empty() and not _npcs.has(definition.guard_npc_id):
			_errors.append("%s.guard: unknown NPC '%s'" % [origin, definition.guard_npc_id])
		if definition.policy == &"note_maze":
			_resolve_note_maze(definition, origin)
		if definition.policy == &"dial_below":
			# It stands where the dial's way down leads, by the way back up.
			var dial: WorldLandmarkDefinition = _landmarks.get(definition.opens)
			var up: PortalDefinition = null if dial == null or dial.policy != &"dial" else _portals.get(dial.portal_ids()[1])
			if up == null or up.source_zone_id != definition.zone_id:
				_errors.append("%s.opens: '%s' must be a dial whose way up leaves from %s" % [origin, definition.opens, definition.zone_id])
		if not definition.spawn_id.is_empty():
			var spawn: NpcSpawnDefinition = _spawns.get(definition.spawn_id)
			if spawn == null or not spawn.summoned or spawn.zone_id != definition.zone_id:
				_errors.append("%s.spawn: '%s' must be a summoned spawn of %s" % [origin, definition.spawn_id, definition.zone_id])
		_landmarks[landmark_id] = definition.with_map(zone.map_id)
