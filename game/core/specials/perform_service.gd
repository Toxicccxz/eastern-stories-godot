class_name PerformService
extends RefCounted

## cmds/std/perform.c, `perform <action> [<target>]`: the martial use is the wielded
## weapon's skill_type, else unarmed; the skill enabled for it names the file (its
## perform_action_file()), and when that has none or refuses, the basic skill of the
## use is tried. The last notify_fail() is the line a refusal shows. Use is practice:
## random(120) < query_skill(<enabled skill>) improves it, random(120) < the basic
## skill's raw level after the basic skill's file, both in weak mode (a player gains
## progress, never a level). A file no weapon use reaches is reached as `perform
## <martial>.<action>` through 行动 or 轻功 (help perform: 不属於拳脚跟武器技能的武功(如轻功)
## ... perform move.reflexion; 骆云舟's perform move.hasten): 步玄七诀's 「玄羽乱舞」. The
## weapon arts' files stay offered only with what is in hand (CombatPerformTacticalPolicy).
const UNARMED: StringName = &"unarmed"
const ROLL: int = 120
## The uses a <martial>. prefix names for a file the wielded weapon's use does not reach.
const PREFIXED_USES: Array[StringName] = [&"move", &"dodge"]


## The use perform.c reads with no <martial>. prefix: the wielded weapon's skill_type.
static func martial_of(character: CharacterState) -> StringName:
	var skill_type: StringName = character.equipment.primary_weapon_skill_type()
	return UNARMED if skill_type.is_empty() else skill_type


## The actions `perform` reaches with what is in hand or through 行动 and 轻功, in
## SpecialFunctions order.
static func offered(character: CharacterState, catalog: ContentCatalog) -> Array[StringName]:
	var out: Array[StringName] = []
	for function_id: StringName in SpecialFunctions.PERFORMS:
		if not martial_for(character, catalog, function_id).is_empty():
			out.append(function_id)
	return out


## Whether offered() has `function_id`, asked of that one file alone.
static func offers(character: CharacterState, catalog: ContentCatalog, function_id: StringName) -> bool:
	return SpecialFunctions.PERFORMS.has(function_id) and not martial_for(character, catalog, function_id).is_empty()


## The use perform.c reaches `function_id` through: the wielded weapon's (martial_of())
## when its enabled skill's file or its basic skill's is the one, else the first of
## PREFIXED_USES whose enabled skill (or the use's own) has it; &"" when none does.
static func martial_for(character: CharacterState, catalog: ContentCatalog, function_id: StringName) -> StringName:
	var martial: StringName = martial_of(character)
	var function: PerformFunction = SpecialFunctions.perform(function_id)
	if function != null and not function.cross_weapon_art.is_empty():
		if martial == UNARMED or not _has(catalog.skill(function.cross_weapon_art), function_id, character):
			return &""
		var mapped: StringName = character.skills.mapped_skill(martial)
		if mapped.is_empty() or character.skills.raw_level(mapped) <= 0:
			return &""
		# The art it was taught with is always one of them: a guardian whose school has no weapon
		# art, or who left it, still has the whip.
		return martial if mapped == function.cross_weapon_art or catalog.family_teaches(character.family.family_id, mapped) else &""
	if _reaches(character, catalog, martial, function_id):
		return martial
	for use: StringName in PREFIXED_USES:
		if use != martial and _reaches(character, catalog, use, function_id):
			return use
	return &""


static func _reaches(character: CharacterState, catalog: ContentCatalog, use: StringName, function_id: StringName) -> bool:
	var mapped: StringName = character.skills.mapped_skill(use)
	return not mapped.is_empty() and (_has(catalog.skill(mapped), function_id, character) or _has(catalog.skill(use), function_id, character))


## perform <function_id> for `context.me` (`context.target` the named target).
## Returns whether a file ran; its lines and attacks are in `context`, a refusal in
## `context.fail_line`.
static func perform(context: SpecialContext, function_id: StringName) -> bool:
	var me: SpecialSide = context.me
	var function: PerformFunction = SpecialFunctions.perform(function_id)
	# 师娘彩蛋第二批 B1: one played in another's busy (「回锋」 in 「玄羽乱舞」's) is let through; it asks that itself.
	if me.busy.is_busy() and (function == null or function.in_busy_of.is_empty()):
		return context.refuse("( 你上一个动作还没有完成，不能施用外功。)")
	var martial: StringName = martial_for(me.state, context.catalog, function_id)
	if function != null and not function.cross_weapon_art.is_empty():
		if martial.is_empty():
			return context.refuse("你所使用的外功中没有这种功能。")
		# A recovery, not a second attack or an opportunity to practise the weapon.
		return function.perform(context)
	if martial.is_empty():
		martial = martial_of(me.state)
	var mapped: StringName = me.state.skills.mapped_skill(martial)
	if mapped.is_empty():
		return context.refuse("你请先用 enable 指令选择你要使用的外功。")
	context.refuse("你所使用的外功中没有这种功能。")
	if function == null:
		return false
	if _has(context.catalog.skill(mapped), function_id, me.state) and function.perform(context):
		context.cooldown = context.catalog.skill(mapped).perform_cooldowns.get(function_id, -1)
		_left_busy(me, function)
		if context.random.call(ROLL) < me.query_skill(mapped):
			context.improve(mapped, 1, true)
		return true
	if _has(context.catalog.skill(martial), function_id, me.state) and function.perform(context):
		context.cooldown = context.catalog.skill(martial).perform_cooldowns.get(function_id, -1)
		_left_busy(me, function)
		if context.random.call(ROLL) < me.state.skills.raw_level(martial):
			context.improve(martial, 1, true)
		return true
	return false


## 师娘彩蛋第二批 B1: the busy a perform's own busy left (hasten.c's 3) is marked as its, for
## one that may be played in it (PerformFunction.in_busy_of).
static func _left_busy(me: SpecialSide, function: PerformFunction) -> void:
	if function.own_busy > 0 and me.busy.is_busy():
		me.busy.left_by = function.id


## Whether `skill`'s file is `function_id` for `character`: the skill lists it, and what it asks
## of them first (SkillDefinition.perform_when: 「点」字诀 is taught, DECISIONS「绝招要学过」) holds.
static func _has(skill: SkillDefinition, function_id: StringName, character: CharacterState) -> bool:
	return skill != null and skill.performs(function_id, character)
