class_name CharacterState
extends RefCounted

## Minimal native composition for the character state shared by the original
## CHARACTER features. It remains pure domain state and contains no training,
## combat, inventory, NPC, or world behavior.

const CharacterBaseAttributesType := preload(
	"res://core/characters/character_base_attributes.gd"
)
const CharacterResourceStateType := preload(
	"res://core/characters/character_resource_state.gd"
)
const CharacterRecoveryStateType := preload(
	"res://core/characters/character_recovery_state.gd"
)
const CharacterConditionStateType := preload(
	"res://core/conditions/character_condition_state.gd"
)
const CharacterSkillStateType := preload("res://core/skills/character_skill_state.gd")
const CharacterProgressionStateType := preload(
	"res://core/characters/character_progression_state.gd"
)
const FamilyStateType := preload("res://core/relationships/family_state.gd")
const ApprenticeshipStateType := preload(
	"res://core/relationships/apprenticeship_state.gd"
)
const EquipmentStateType := preload("res://core/equipment/equipment_state.gd")

enum LifeThreshold {
	ACTIVE,
	UNCONSCIOUS,
	DEAD,
}

## Canonical authored values of the legacy persistent "gender" field.
## The domain remains open: absent and custom StringName values are preserved.
const GENDER_MALE: StringName = &"男性"
const GENDER_FEMALE: StringName = &"女性"
const GENDER_ANIMAL_MALE: StringName = &"雄性"
const GENDER_ANIMAL_FEMALE: StringName = &"雌性"

## Legacy resource mappings:
## essence  -> gin / eff_gin / max_gin
## vitality -> kee / eff_kee / max_kee
## spirit   -> sen / eff_sen / max_sen
## gender   -> gender; empty means unresolved or absent legacy state.
var gender: StringName = &""
var attributes: CharacterBaseAttributesType
var essence: CharacterResourceStateType
var vitality: CharacterResourceStateType
var spirit: CharacterResourceStateType
var recovery: CharacterRecoveryStateType
var conditions: CharacterConditionStateType
var skills: CharacterSkillStateType
var progression: CharacterProgressionStateType
var family: FamilyStateType
var apprenticeship: ApprenticeshipStateType
var affiliation: CharacterAffiliationState
var equipment: EquipmentStateType
## LPC marks/<name>: what NPCs have noted about this character (d/snow/npc/teacher.c
## marks/魏无极 once tuition is paid). Saved.
var marks: Dictionary[String, int] = {}
## Applies a special added for a while (powerup): query_temp("apply/*") until its
## call_out() takes them back. Saved.
var timed_applies := CharacterTimedApplies.new()
## The task 朱鸿雪 gave (god.c quest, task_time, quest_factor, tfinished). Saved.
var quest := CharacterQuestState.new()
## LPC vendetta/<mark>: kills of NPCs with that vendetta_mark (combatd.c
## killer_reward()); their kind attacks on sight (attack.c init()). Death clears it. Saved.
var vendetta: Dictionary[String, int] = {}
## set_temp("apply/<key>") an NPC's create() draws (d/green/npc/kid2.c: 3 + random(2)
## dodge) and nothing takes back; empty for most characters. Saved.
var applies: Dictionary[String, int] = {}
## The NPC definitions the player has met in a room (游识神通's list: owner, DECISIONS
## 山烟寺 A Q3), each with the order it was first met in (1 the first). Saved; empty
## for NPCs.
var seen_npcs: Dictionary[String, int] = {}
## The 任务 page's entries the player has lived (JournalLog, data/common/journal.json:
## "<chain>/<entry>"), each with the order it was recorded in (1 the first). Saved; empty
## for NPCs.
var journal: Dictionary[String, int] = {}
## The item definitions the player has carried (百科's 物品), each with the order it was
## first carried in. Saved; empty for NPCs.
var known_items: Dictionary[String, int] = {}
## 识招 (MoveRecognition, DECISIONS「战斗内容」): the enemy moves the player has watched in
## fights they were in, each with how many times. Native. Saved; empty for NPCs.
var known_moves: Dictionary[String, int] = {}
## 战斗拍数 D (CombatInsights, DECISIONS「战斗拍数 D」): what the player has learned of the schools
## besides their moves — the hearsay heard (hearsay/<skill>/<n>), the guides' lessons taken
## (lesson/<skill>), the NPCs' beat habits (habit/<npc>/<skill>/<beat>/<tag>: a count). Native.
## Saved; empty for NPCs.
var insights: Dictionary[String, int] = {}
## The 打听 topics the player has heard answered (NpcInquiry.heard_key(): "<npc>/<topic>"), each
## with which of the NPC's answers it would get once heard (NpcInquiry.answer_id_of()): one that
## would be answered that way again is shown dimmed (DECISIONS「打听话题」). Native. Saved; empty for NPCs.
var asked_topics: Dictionary[String, int] = {}
## The maps the player has stood on (地图页; DECISIONS「总图」), each with the order it was first
## reached in. Native. Saved; empty for NPCs.
var visited_maps: Dictionary[String, int] = {}
## Where the player asked to be shown the way (指路): a map and, for a place on it, a zone; ""
## none. The voxel view's marker follows it before the quest's. Native. Saved; empty for NPCs.
var waypoint_map: StringName = &""
var waypoint_zone: StringName = &""
## The one-time 历练 rewards given (MilestoneRewards, "<kind>/<id>"), each with the order
## it was given in. Native (A2). Saved; empty for NPCs.
var milestones: Dictionary[String, int] = {}
## The player's quests (StoryQuestLog, data/story: "<quest>#started", "<quest>/<step>",
## "<quest>/<step>/<option>", "<quest>#done"), each with the order it was recorded in.
## Native (任务系统). Saved; empty for NPCs.
var quests: Dictionary[String, int] = {}
## What the player did, where and who saw it (DeedLog), in the order it happened. Native
## (任务系统). Saved; empty for NPCs.
var deeds: Array[DeedLog.Deed] = []
## The 雪亭驿 bounty board as this player sees it (BountyBoard). Native (A2). Saved while
## something was posted; empty for NPCs.
var bounty := BountyState.new()
## LPC set("<name>", n) a room keeps on the character outside marks/ (d/choyin/entrance.c
## taolin_steps: how far the 桃林's way out is). Saved; empty for most characters.
var counters: Dictionary[String, int] = {}
## Native (路甲; DECISIONS「路上的事」): what the roads keep of this player (RoadHappenings): each
## map's draws so far, the happening under way on it and the ones that ended. Saved; empty for NPCs.
var roads: Dictionary[String, int] = {}
## feature/damage.c `ghost`: die() makes a player a ghost, reincarnate() a living one again
## (is_ghost()). Saved (save_object() keeps it; logind.c starts a ghost at DEATH_ROOM).
## NPC ghosts are their definition's (NpcHooks ghost).
var ghost: bool = false
## query_temp("apply/astral_vision"): 阴阳眼 (AstralVisionSpell) runs, a timed apply.
const ASTRAL_VISION: StringName = &"astral_vision"


func _init(
	p_attributes: CharacterBaseAttributesType = null,
	p_essence: CharacterResourceStateType = null,
	p_vitality: CharacterResourceStateType = null,
	p_spirit: CharacterResourceStateType = null,
	p_recovery: CharacterRecoveryStateType = null,
	p_conditions: CharacterConditionStateType = null,
	p_skills: CharacterSkillStateType = null,
	p_progression: CharacterProgressionStateType = null,
	p_family: FamilyStateType = null,
	p_apprenticeship: ApprenticeshipStateType = null,
	p_equipment: EquipmentStateType = null,
	p_affiliation: CharacterAffiliationState = null,
) -> void:
	attributes = p_attributes if p_attributes != null else CharacterBaseAttributesType.new()
	essence = p_essence if p_essence != null else CharacterResourceStateType.new()
	vitality = p_vitality if p_vitality != null else CharacterResourceStateType.new()
	spirit = p_spirit if p_spirit != null else CharacterResourceStateType.new()
	recovery = p_recovery if p_recovery != null else CharacterRecoveryStateType.new()
	conditions = p_conditions if p_conditions != null else CharacterConditionStateType.new()
	skills = p_skills if p_skills != null else CharacterSkillStateType.new()
	progression = (
		p_progression
		if p_progression != null
		else CharacterProgressionStateType.new()
	)
	family = p_family if p_family != null else FamilyStateType.new()
	apprenticeship = (
		p_apprenticeship
		if p_apprenticeship != null
		else ApprenticeshipStateType.new()
	)
	equipment = p_equipment if p_equipment != null else EquipmentStateType.new()
	affiliation = p_affiliation if p_affiliation != null else CharacterAffiliationState.legacy(family.has_family() or apprenticeship.has_master())


## What a stand-in owns for itself (stand_in()): what a lesson and what follows from it write
## (learn.c: gin, learned_points, the skill; skill_improved(): an attribute; enable.c: the mapping
## and the 内力, 灵力 or 法力 it resets).
const STAND_IN_OWN: Array[StringName] = [&"attributes", &"essence", &"vitality", &"spirit", &"skills", &"progression", &"recovery"]


## Native (请教一页 一; DECISIONS「请教的价钱是准的」): this character once more, to try on what a
## rule would do without doing it (LessonTrial: lessons taken on it say what they cost). Its
## attributes, 精, 气, 神, skills, progression and recovery are its own (a run reckoned on it
## stands as its steps and rests would leave it: RestLedger.put_on()); everything else is this
## character's own (every member, whatever is added later), read by what is tried, never written.
func stand_in() -> CharacterState:
	var other := CharacterState.new()
	for property: Dictionary in get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			other.set(property["name"], get(property["name"]))
	other.attributes = attributes.copy()
	other.essence = essence.copy()
	other.vitality = vitality.copy()
	other.spirit = spirit.copy()
	other.skills = skills.copy()
	other.progression = progression.copy()
	other.recovery = recovery.copy()
	return other


## std/char.c checks effective values first, so death takes precedence when
## both effective and current values have crossed their thresholds.
func life_threshold() -> int:
	if is_death_threshold_reached():
		return LifeThreshold.DEAD
	if is_unconscious_threshold_reached():
		return LifeThreshold.UNCONSCIOUS
	return LifeThreshold.ACTIVE


func is_unconscious_threshold_reached() -> bool:
	return (
		essence.is_unconscious_threshold_reached()
		or vitality.is_unconscious_threshold_reached()
		or spirit.is_unconscious_threshold_reached()
	)


## damage.c unconcious() called by a file (powerfade.c in a fight): sen drops below
## zero, so the next life check (the fight's after the action, std/char.c's heart
## beat outside one) makes the character fall, zeroing gin, kee and sen as
## unconcious() does.
func fall_unconscious() -> void:
	spirit.current = CharacterResourceStateType.INCAPACITATED_FLOOR


## char.c visible() of a ghost: a ghost sees ghosts, and so does one with apply/astral_vision.
func sees_ghosts() -> bool:
	return ghost or timed_applies.value(ASTRAL_VISION) > 0


func is_death_threshold_reached() -> bool:
	return (
		essence.is_death_threshold_reached()
		or vitality.is_death_threshold_reached()
		or spirit.is_death_threshold_reached()
	)


func resources_have_valid_invariants() -> bool:
	return (
		essence.has_valid_invariants()
		and vitality.has_valid_invariants()
		and spirit.has_valid_invariants()
	)
