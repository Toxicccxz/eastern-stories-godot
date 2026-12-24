class_name NpcRuntimeState
extends RefCounted

const NpcDefinitionType := preload("res://core/npcs/npc_definition.gd")
const CharacterStateType := preload("res://core/characters/character_state.gd")
const RuntimeLifeStatusType := preload(
	"res://runtime/characters/character_runtime_life_status.gd"
)
const RelationshipStateType := preload(
	"res://core/combat/relationship/combat_relationship_state.gd"
)
const BusyStateType := preload("res://core/combat/busy/action_busy_state.gd")
const ArmorStateType := preload("res://core/armor/armor_state.gd")
const WorldLocationStateType := preload("res://core/world/world_location_state.gd")
const ItemInstanceType := preload("res://core/items/item_instance.gd")
## The flag prefix of an inquiry topic the NPC deleted (forget_topic()).
const FORGOTTEN_TOPIC: String = "inquiry_deleted/"

var _character_id: StringName
var _definition: NpcDefinitionType
var _spawn_id: StringName
var _spawn_point_id: StringName
var _character_state: CharacterStateType
var _relationship: RelationshipStateType
var _busy: BusyStateType
var _armor: ArmorStateType
var _world_location: WorldLocationStateType
var _life_status: int
var _combat_available: bool
var _exists_in_map: bool
var _age: int
var _body_weight: int
var _maximum_encumbrance: int
var _loadout_items: Array[ItemInstance] = []
var _revive_in_ms: int = 0
## Object variables its create() sets (drunk.c has_alcohol) and what it does sets later (a
## toll-taker that fought the player, a dog given a bone, chest_found, a deleted topic).
## Saved (owner, 乔阴 B): Continue finds the NPC remembering; one made anew (its room's
## reset after it died) starts from create() again.
var _flags: Dictionary[StringName, bool] = {}
## set("chat_chance_combat") a chat function changed (woman1.c wield_weapon(): 10);
## -1 while the definition's holds. Saved with the flags.
var combat_chat_chance: int = -1
## set("chat_chance", random(20)) as create() drew it (walker.c: NpcTalk's chat_chance_roll);
## -1 while the definition's holds. Saved with the flags.
var chat_chance: int = -1
## oldman.c set("pills", 9): the pills it has left (NpcHooks), counted anew at its room's
## reset and when it wakes; -1 until first counted. Saved with the flags.
var pills_left: int = -1
## thief.c query("thief"): how often the player caught it stealing (NpcSteal). Saved with the flags.
var times_caught: int = 0
## sword_soul.c chant_sword(stage)'s next call_out: the stage it says next (NpcHooks chant,
## from 0; -1 while it does not chant) and the seconds till then. They count down on its
## map's running time only, so the chant waits while the player is on another map or out of
## the game and goes on where it stopped (owner, 乔阴 C: no catch-up). Saved with the flags.
var chant_stage: int = -1
var chant_left: float = 0.0


## The pills it has now (its hooks' count when not counted yet).
func pills() -> int:
	var hooks: NpcHooks = _definition.hooks() if _definition != null else null
	if hooks == null or hooks.pills <= 0:
		return 0
	return hooks.pills if pills_left < 0 else pills_left

var character_id: StringName:
	get:
		return _character_id
var definition_id: StringName:
	get:
		return &"" if _definition == null else _definition.definition_id
var spawn_id: StringName:
	get:
		return _spawn_id
var spawn_point_id: StringName:
	get:
		return _spawn_point_id
var character_state: CharacterStateType:
	get:
		return _character_state
var relationship: RelationshipStateType:
	get:
		return _relationship
var busy: BusyStateType:
	get:
		return _busy
var armor: ArmorStateType:
	get:
		return _armor
var life_status: int:
	get:
		return _life_status
var combat_available: bool:
	get:
		return _combat_available
var exists_in_map: bool:
	get:
		return _exists_in_map
var age: int:
	get:
		return _age
var body_weight: int:
	get:
		return _body_weight
var maximum_encumbrance: int:
	get:
		return _maximum_encumbrance
## feature/damage.c unconcious(): the revive call_out still to run, in ms. Only
## an unconscious NPC has one; it is saved.
var revive_in_ms: int:
	get:
		return _revive_in_ms


func _init(
	p_character_id: StringName = &"",
	p_definition: NpcDefinitionType = null,
	p_spawn_id: StringName = &"",
	p_spawn_point_id: StringName = &"",
	p_character_state: CharacterStateType = null,
	p_relationship: RelationshipStateType = null,
	p_busy: BusyStateType = null,
	p_armor: ArmorStateType = null,
	p_world_location: WorldLocationStateType = null,
	p_life_status: int = RuntimeLifeStatusType.Value.ACTIVE,
	p_combat_available: bool = true,
	p_exists_in_map: bool = true,
	p_age: int = 0,
	p_body_weight: int = 0,
	p_maximum_encumbrance: int = 0,
	p_loadout_items: Array[ItemInstance] = [],
) -> void:
	_character_id = p_character_id
	_definition = p_definition
	_spawn_id = p_spawn_id
	_spawn_point_id = p_spawn_point_id
	_character_state = p_character_state
	_relationship = p_relationship
	_busy = p_busy
	_armor = p_armor
	_world_location = (
		null if p_world_location == null else p_world_location.duplicate_snapshot()
	)
	_life_status = p_life_status
	_combat_available = p_combat_available
	_exists_in_map = p_exists_in_map
	_age = p_age
	_body_weight = p_body_weight
	_maximum_encumbrance = p_maximum_encumbrance
	for item: ItemInstanceType in p_loadout_items:
		if item != null:
			_loadout_items.append(
				ItemInstanceType.new(item.item_instance_id, item.item_definition_id)
			)
	if _definition != null:
		for flag: StringName in _definition.dealings().initial_flags:
			_flags[flag] = true


func definition() -> NpcDefinitionType:
	return _definition


func world_location() -> WorldLocationStateType:
	return null if _world_location == null else _world_location.duplicate_snapshot()


func set_world_location(value: WorldLocationStateType) -> bool:
	if value == null or not value.is_valid():
		return false
	_world_location = value.duplicate_snapshot()
	return true


func loadout_items() -> Array[ItemInstance]:
	var result: Array[ItemInstance] = []
	for item: ItemInstanceType in _loadout_items:
		result.append(ItemInstanceType.new(item.item_instance_id, item.item_definition_id))
	return result


func set_life_status(value: int) -> bool:
	if not RuntimeLifeStatusType.is_valid(value):
		return false
	_life_status = value
	# Only the unconscious wait for revive(); die() destructs the object and its
	# call_out with it.
	if value != RuntimeLifeStatusType.Value.UNCONSCIOUS:
		_revive_in_ms = 0
	return true


func flags() -> Dictionary[StringName, bool]:
	return _flags.duplicate()


func has_flag(flag: StringName) -> bool:
	return _flags.get(flag, false)


func set_flag(flag: StringName, value: bool) -> void:
	_flags[flag] = value


## Its card's `spared` as 放过 would act on it now: null when the card has none, names a mood it is
## not in (`spared.only_in_mood`: 刘安禄 before he is revealed) or one it is in (`spared.not_in_mood`:
## the day jailer dead drunk).
func spared_hooks() -> NpcHooks:
	var hooks: NpcHooks = definition().hooks()
	if hooks == null or not hooks.has_spared():
		return null
	if not hooks.spared_only_in_mood.is_empty() and not has_flag(StringName(NpcMood.FLAG_PREFIX + hooks.spared_only_in_mood)):
		return null
	if not hooks.spared_not_in_mood.is_empty() and has_flag(StringName(NpcMood.FLAG_PREFIX + hooks.spared_not_in_mood)):
		return null
	return hooks


## delete() of an object variable: as never set.
func clear_flag(flag: StringName) -> void:
	_flags.erase(flag)


## delete("inquiry/<topic>"): the NPC no longer answers it (an object variable: saved, made
## anew with the NPC).
func forget_topic(topic: String) -> void:
	_flags[StringName(FORGOTTEN_TOPIC + topic)] = true


## The mood it is in (NpcMood, an act's `npc_mood`), null when none.
func mood() -> NpcMood:
	var hooks: NpcHooks = null if _definition == null else _definition.hooks()
	if hooks == null:
		return null
	for mood_name: String in hooks.moods:
		if has_flag(hooks.moods[mood_name].flag()):
			return hooks.moods[mood_name]
	return null


## oldliu.c killhim(): set("title"), set_temp("apply/…"), a new chat and kill_ob()'s hatred.
## The one it was in goes first.
func put_in_mood(next: NpcMood) -> void:
	end_mood()
	set_flag(next.flag(), true)
	for key: String in next.applies:
		_character_state.applies[key] = _character_state.applies.get(key, 0) + next.applies[key]
	for flag: StringName in next.flags:
		set_flag(flag, true)
	if next.combat_exp >= 0:
		_character_state.progression.combat_experience = next.combat_exp
	for skill: String in next.skills:
		_character_state.skills.set_raw_level(StringName(skill), next.skills[skill])


## Its room's reset (owner, 黑松山 plan M7, 默认): the mood is over, what it added goes.
## A lasting one (guard.c's revealed) stays through a reset (`on_reset`).
func end_mood(on_reset: bool = false) -> void:
	var current: NpcMood = mood()
	if current == null or (on_reset and current.lasting):
		return
	clear_flag(current.flag())
	for key: String in current.applies:
		var left: int = _character_state.applies.get(key, 0) - current.applies[key]
		if left == 0:
			_character_state.applies.erase(key)
		else:
			_character_state.applies[key] = left
	for flag: StringName in current.flags:
		clear_flag(flag)
	# The record's own strength back (a drawn combat_exp is not kept: the record's base).
	if current.combat_exp >= 0:
		_character_state.progression.combat_experience = _definition.combat_experience
	for skill: String in current.skills:
		_character_state.skills.remove_skill(StringName(skill))
		for level: NpcSkillLevelDefinition in _definition.skill_levels():
			if level.skill_id == StringName(skill):
				_character_state.skills.set_raw_level(level.skill_id, level.raw_level)


## What the player reads of it: name.c short(), its mood's title instead of its own.
func short_name() -> String:
	var current: NpcMood = mood()
	return _definition.short_name("" if current == null else current.title, "" if current == null else current.nickname)


## What npc.c chat() says now: its mood's chat, else its own.
func chat_talk() -> NpcTalk:
	var current: NpcMood = mood()
	return _definition.talk() if current == null or current.talk == null else current.talk


## What it says in a fight (chat_msg_combat): its mood's when the mood replaces it, else its own.
func combat_talk() -> NpcTalk:
	var current: NpcMood = mood()
	return _definition.talk() if current == null or not current.has_combat_chat() else current.talk


## The inquiry topics this NPC deleted.
func forgotten_topics() -> Array[String]:
	var topics: Array[String] = []
	for flag: StringName in _flags:
		if _flags[flag] and String(flag).begins_with(FORGOTTEN_TOPIC):
			topics.append(String(flag).trim_prefix(FORGOTTEN_TOPIC))
	return topics


## Every flag as it stands (true or false), for the save.
func memory_flags() -> Dictionary[StringName, bool]:
	return _flags.duplicate()


## Continue: the flags the save holds replace create()'s.
func restore_memory_flags(saved: Dictionary[StringName, bool]) -> void:
	_flags = saved.duplicate()


func set_revive_in_ms(value: int) -> void:
	_revive_in_ms = maxi(value, 0)


func set_combat_available(value: bool) -> void:
	_combat_available = value


func set_exists_in_map(value: bool) -> void:
	_exists_in_map = value


func is_valid() -> bool:
	return (
		not _character_id.is_empty()
		and _definition != null
		and _definition.is_valid()
		and not _spawn_id.is_empty()
		and not _spawn_point_id.is_empty()
		and _character_state != null
		and _relationship != null
		and _relationship.is_valid()
		and _relationship.owner_character_id == _character_id
		and _busy != null
		and _armor != null
		and _world_location != null
		and _world_location.is_valid()
		and RuntimeLifeStatusType.is_valid(_life_status)
	)
