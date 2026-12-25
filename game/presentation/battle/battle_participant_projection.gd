class_name BattleParticipantProjection
extends RefCounted

## Read-only value snapshot; retains no mutable gameplay authority.
var _participant_id: StringName
var participant_id: StringName:
	get: return _participant_id
var _display_name: String
var display_name: String:
	get: return _display_name
var roster_number: int = 0
var _side_id: StringName
var side_id: StringName:
	get: return _side_id
var _hostile_to_player: bool
var hostile_to_player: bool:
	get: return _hostile_to_player
var _current_target_id: StringName
var current_target_id: StringName:
	get: return _current_target_id
var _vitality: BattleResourceProjection
var vitality: BattleResourceProjection:
	get: return _vitality
var _essence: BattleResourceProjection
var essence: BattleResourceProjection:
	get: return _essence
var _spirit: BattleResourceProjection
var spirit: BattleResourceProjection:
	get: return _spirit
var _force: BattleResourceProjection
var force: BattleResourceProjection:
	get: return _force
var _mana: BattleResourceProjection
var mana: BattleResourceProjection:
	get: return _mana
var _atman: BattleResourceProjection
var atman: BattleResourceProjection:
	get: return _atman
var _busy_value: int
var busy_value: int:
	get: return _busy_value
var _life_status: int
var life_status: int:
	get: return _life_status
var _threshold: int
var threshold: int:
	get: return _threshold
var _available: bool
var _targetable: bool
var targetable: bool:
	get: return _targetable
var available: bool:
	get: return _available
var _gender: StringName
## The legacy "gender" value, for ES2's pronouns in the battle log.
var gender: StringName:
	get: return _gender
var _dodge_skill_id: StringName
## The skill mapped to dodge, whose query_dodge_msg() words a dodge.
var dodge_skill_id: StringName:
	get: return _dodge_skill_id
var _force_factor: int
## enforce.c's force_factor (hp.c's "(+N)" beside 内力).
var force_factor: int:
	get: return _force_factor
var _knockout: BattleKnockoutProjection
## Fell while the player's side was killing them and waits on 了结 / 放过; null otherwise.
var knockout: BattleKnockoutProjection:
	get: return _knockout
## 战斗决策层 1B (npc_telegraph): the tag of the move this one will use next (起手), &""
## when none is known; the special it announced for its next beat, "" when none.
var next_move_tag: StringName = &""
var telegraph: String = ""
## 战斗决策层 4 (DECISIONS「战斗内容」): whether the player reads that move's tag (识招; false:
## 「起手：？」), and whether this one will guard on its next beat instead (「起手：守势」).
var next_move_known: bool = true
var next_move_guard: bool = false
## 战斗拍数 A (DECISIONS「战斗拍数」): the tags of this one's planned beats (an NPC's plan: the
## first `beat_plan_confirmed` settled, the rest its read; a perform's beat is &"", a hold of
## the blade CombatBeatRules.COST_HOLD — 师娘彩蛋 番坊 G1), and its
## beats in the round that last ran (what each went on, what it won); 包 B draws them.
var beat_plan_tags: Array[StringName] = []
var beat_plan_confirmed: int = 0
var beats: CombatRoundBeats = null
## 战斗拍数 B: the 打法词 of the school this one fights with, once the player's 见识录 reads it
## ("" otherwise); whether a round runs now (the card's 剩 N 手 reads `beats` then).
var style_word: String = ""
var round_running: bool = false
## 战斗拍数 C: its school reads it as close to its target (柳家拳's state; the figures stand nearer).
var close: bool = false
## 战斗肢体 (DECISIONS「战斗肢体」): the skill of the weapon in its hand (sword, blade …; &""
## bare-handed), for the weapon its figure holds on guard.
var weapon_skill: StringName = &""
## 战斗绝招 (DECISIONS「战斗绝招」): the skill it has enabled for what is in its hand (封山剑法 for
## a sword, 柳家拳 for a bare hand; &"" none): its school's colour and figure in the scene.
var school: StringName = &""
## 战斗决策层 2 (DECISIONS「战斗界面」): the conditions on this one (ConditionIds, from
## state.conditions), which of 法力, 灵力 and 加力 the player's card shows (the rule of
## stats_display.json, DECISIONS「数值用到才出现」), and the 战前预判 of the player against this
## one alone (CombatForecast.Verdict, -1 when none: the player, an ally, the forecast off), with
## its full line for the hover.
var conditions: Array[StringName] = []
var show_mana: bool = false
var show_atman: bool = false
var show_enforce: bool = false
var strength: int = -1
var strength_line: String = ""


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): whether this one's settled next beat holds its
## blade (按刀).
func holds_next() -> bool:
	return not beat_plan_tags.is_empty() and beat_plan_tags[0] == CombatBeatRules.COST_HOLD


## The translated name for selection and orders. The narration keeps ES2's wording.
func fighter_name() -> String:
	var title: String = tr(display_name)
	return "%d %s" % [roster_number, title] if roster_number > 0 else title


func _init(
	p_participant_id: StringName = &"",
	p_display_name: String = "",
	p_side_id: StringName = &"",
	p_hostile_to_player: bool = false,
	p_current_target_id: StringName = &"",
	p_vitality: BattleResourceProjection = null,
	p_essence: BattleResourceProjection = null,
	p_spirit: BattleResourceProjection = null,
	p_force: BattleResourceProjection = null,
	p_mana: BattleResourceProjection = null,
	p_atman: BattleResourceProjection = null,
	p_busy_value: int = 0,
	p_life_status: int = 0,
	p_threshold: int = 0,
	p_available: bool = false,
	p_targetable: bool = false,
	p_gender: StringName = &"",
	p_dodge_skill_id: StringName = &"",
	p_force_factor: int = 0,
	p_knockout: BattleKnockoutProjection = null,
) -> void:
	_participant_id = p_participant_id
	_display_name = p_display_name
	_side_id = p_side_id
	_hostile_to_player = p_hostile_to_player
	_current_target_id = p_current_target_id
	_vitality = p_vitality
	_essence = p_essence
	_spirit = p_spirit
	_force = p_force
	_mana = p_mana
	_atman = p_atman
	_busy_value = p_busy_value
	_life_status = p_life_status
	_threshold = p_threshold
	_available = p_available
	_targetable = p_targetable
	_gender = p_gender
	_dodge_skill_id = p_dodge_skill_id
	_force_factor = p_force_factor
	_knockout = p_knockout
