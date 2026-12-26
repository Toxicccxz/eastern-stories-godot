class_name ConjureService
extends RefCounted

## cmds/std/conjure.c, `conjure <神通> [on <target>]`: not while busy, not in a no_magic
## room, and only through the magic skill enabled (its conjure_magic_file(); std/skill.c
## conjure_magic() says 你所选用的法术系中没有这种法术 for a file it has not). The file's own
## notify_fail() is the line a refusal shows. Conjuring improves nothing.
const MAGIC: StringName = &"magic"
## conjure.c in a no_magic room.
const NO_MAGIC_LINE: String = "这里无法使用神通。"


## The 神通 the enabled magic skill reaches, in SpecialFunctions order.
static func offered(character: CharacterState, catalog: ContentCatalog) -> Array[StringName]:
	var out: Array[StringName] = []
	var mapped: StringName = character.skills.mapped_skill(MAGIC)
	var skill: SkillDefinition = null if mapped.is_empty() else catalog.skill(mapped)
	if skill == null:
		return out
	for function_id: StringName in SpecialFunctions.CONJURES:
		if skill.conjures(function_id, character):
			out.append(function_id)
	return out


## Whether offered() has `function_id`, asked of that one file alone.
static func offers(character: CharacterState, catalog: ContentCatalog, function_id: StringName) -> bool:
	var mapped: StringName = character.skills.mapped_skill(MAGIC)
	var skill: SkillDefinition = null if mapped.is_empty() else catalog.skill(mapped)
	return skill != null and SpecialFunctions.CONJURES.has(function_id) and skill.conjures(function_id, character)


## conjure <function_id> for `context.me` (`context.target` the one named) in a room that is
## `no_magic` or not. Returns whether the file ran; its lines and what it did are in
## `context`, a refusal in `context.fail_line`.
static func conjure(context: SpecialContext, function_id: StringName, no_magic: bool) -> bool:
	var me: SpecialSide = context.me
	var function: ConjureFunction = SpecialFunctions.conjure(function_id)
	# 师娘线修补二 甲: one conjured in a busy (「寂识·止念」 in one an enemy left) is let through; it asks that itself.
	if me.busy.is_busy() and (function == null or function.in_busy_of.is_empty()):
		return context.refuse("( 你上一个动作还没有完成，不能施展神通。)")
	if no_magic:
		return context.refuse(NO_MAGIC_LINE)
	var mapped: StringName = me.state.skills.mapped_skill(MAGIC)
	if mapped.is_empty():
		return context.refuse("你请先用 enable 指令选择你要使用的神通系。")
	context.refuse("你所选用的法术系中没有这种法术。")
	var skill: SkillDefinition = context.catalog.skill(mapped)
	if function == null or skill == null or not skill.conjures(function_id, me.state):
		return false
	return function.conjure(context)
