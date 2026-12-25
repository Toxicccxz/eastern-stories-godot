class_name MartialChart
extends RefCounted

## 武学谱 (DECISIONS「武学谱」): the player's martial arts as a tree, read from the rules as they
## stand — nothing here decides anything. One column per use (enable.c's 拳脚, 剑法 …) under its
## basic skill; under it the special skills enabled for that use first (skills.json `enable`), and
## under each special skill its 绝招 (`perform`), 运功 (`exert`), 神通 (`conjure`) and 法术
## (`cast`). The 内功 column, always there, ends in the maximum 内力 打坐 builds (CultivationService's bottleneck);
## basic skills no use has (读书识字, 音律 …) make the 杂学 column. A skill the player has not
## learned shows when someone they could ask teaches it: their own family's people always, anyone
## else once met (`seen_npcs`). A 绝招 whose `perform_rules.when` does not hold yet is shown without
## its name (另有机缘): ES2 never says how one comes by it. `next_steps()` is the page's 下一步
## (MartialSteps).

enum Kind { BASIC, SPECIAL, PERFORM, EXERT, CONJURE, CAST, CAP }
enum Status {
	## Learned (a skill with a level) or theirs to use (a 绝招 or 运功 the skill reaches).
	LEARNED,
	## Not theirs yet, and the chart says how: a teacher, or 激发 the skill it hangs on.
	OPEN,
	## Not theirs, and the chart does not say how (另有机缘).
	SEALED,
}

## The 杂学 column's use: basic skills enable.c has no use for.
const LORE: StringName = &"lore"
## The 内功 column's cap entry's id.
const FORCE_CAP: StringName = &"max_force"
## Ranks (cmds/usr/skills.c), one per ten levels.
const RANK_STEP: int = 10

# TRANSLATORS: the 武学谱's 杂学 column: basic skills no use takes (读书识字, 音律 …).
const LORE_TITLE: String = "杂学"
# TRANSLATORS: the 武学谱's node for the maximum 内力 打坐 builds.
const FORCE_CAP_NAME: String = "内力上限"
# TRANSLATORS: the 武学谱: a 绝招 the player has no way to yet that the game does not name (ES2 never says how).
const SEALED_NAME: String = "？？？"


class Entry:
	extends RefCounted
	## Unique on the chart: skill:<id>, perform:<skill>:<fn>, exert:<skill>:<fn>, conjure:<skill>:<fn>,
	## cast:<skill>:<fn>, cap:max_force, sealed:<skill> (the 绝招 not theirs yet, counted in `maximum`).
	var key: String = ""
	var kind: Kind = Kind.BASIC
	## The skill's id, or the function's.
	var id: StringName = &""
	## The skill the entry hangs on (a function's skill; a special skill's basic skill); &"" for a root.
	var skill_id: StringName = &""
	## Player text, untranslated (the skill's or function's own name; 「？？？」 when sealed).
	var name: String = ""
	var status: Status = Status.LEARNED
	var level: int = 0
	## learned progress towards the next level and what the next level needs ((level + 1)²).
	var progress: int = 0
	var needed: int = 1
	## The uses the skill can be enabled for (skills.json `enable`), the first one its column.
	var uses: Array[StringName] = []
	## The uses it is enabled for now.
	var mapped_uses: Array[StringName] = []
	## Who teaches it whom the player could ask: NPC definition ids, the master first.
	var teachers: Array[StringName] = []
	## The key of the entry it hangs under ("" for a column's root).
	var parent: String = ""
	## A cap entry: the maximum now and how far 打坐 takes it.
	var maximum: int = 0
	var cap: int = 0

	func rank_index() -> int:
		@warning_ignore("integer_division")
		return clampi(level / RANK_STEP, 0, 10)


class Column:
	extends RefCounted
	var use_id: StringName = &""
	## Player text, untranslated (拳脚, 剑法 …, 杂学).
	var title: String = ""
	## Top to bottom: the root (the basic skill; none for 杂学), each special skill followed by what
	## hangs on it, then the cap.
	var entries: Array[Entry] = []


var columns: Array[Column] = []
var _entries: Dictionary[String, Entry] = {}
var _state: CharacterState
var _catalog: ContentCatalog
var _modifiers: Dictionary[StringName, int] = {}


## The chart for `state`. `modifiers`: the apply/* bonus each use has now (PlayerMartialArts.apply_modifier),
## only for the effective levels the page shows.
static func of(state: CharacterState, catalog: ContentCatalog, modifiers: Dictionary[StringName, int] = {}) -> MartialChart:
	var chart := MartialChart.new()
	chart._state = state
	chart._catalog = catalog
	chart._modifiers = modifiers
	chart._build()
	return chart


func entry(key: String) -> Entry:
	return _entries.get(key)


## `skill_id`'s entry, made for one the chart does not show (大乘佛法, which no use takes, before it is
## learned); null for a skill the game does not have.
func entry_of(skill_id: StringName) -> Entry:
	var shown: Entry = entry("skill:%s" % skill_id)
	var skill: SkillDefinition = _catalog.skill(skill_id)
	return shown if shown != null or skill == null else _skill_entry(skill, "", _teachers())


func entries() -> Array[Entry]:
	var out: Array[Entry] = []
	for column: Column in columns:
		out.append_array(column.entries)
	return out


## What hangs directly under `key`.
func children(key: String) -> Array[Entry]:
	var out: Array[Entry] = []
	for column: Column in columns:
		for item: Entry in column.entries:
			if item.parent == key:
				out.append(item)
	return out


## The entries from the column's root down to `key`.
func path_to(key: String) -> Array[Entry]:
	var out: Array[Entry] = []
	var at: Entry = entry(key)
	while at != null:
		out.push_front(at)
		at = entry(at.parent) if not at.parent.is_empty() else null
	return out


## The effective level of a use (enable.c: the basic skill's half plus the special skill's), with
## the apply/* bonus.
func effective_level(use_id: StringName) -> int:
	return _state.skills.effective_level(use_id, _modifiers.get(use_id, 0))


func modifier(use_id: StringName) -> int:
	return _modifiers.get(use_id, 0)


# --- building ---------------------------------------------------------------------------------

func _build() -> void:
	var teachers: Dictionary[StringName, Array] = _teachers()
	var placed: Dictionary[StringName, bool] = {}
	for use_id: StringName in SkillUseIds.KINDS:
		var basic: SkillDefinition = _catalog.skill(use_id)
		if basic == null:
			continue
		var column := Column.new()
		column.use_id = use_id
		column.title = SkillUseIds.KINDS[use_id]
		var root: Entry = _skill_entry(basic, "", teachers)
		var specials: Array[Entry] = []
		for skill_id: StringName in _catalog.skill_ids():
			var skill: SkillDefinition = _catalog.skill(skill_id)
			if skill.kind != SkillDefinition.Kind.SPECIALIZED or placed.has(skill_id) or skill.valid_enabled_uses().is_empty() or skill.valid_enabled_uses()[0] != use_id:
				continue
			var known: bool = _state.skills.raw_level(skill_id) > 0
			if not known and not teachers.has(skill_id):
				continue
			placed[skill_id] = true
			specials.append(_skill_entry(skill, root.key, teachers))
		# A use nothing is learned in shows when someone teaches it, or when what is worn or wielded
		# moves its effective level (enable.c lists it then: 轻功 -2 under a heavy sword).
		# 内功 is always there: its 内力上限 is where 打坐 is, whatever is learned yet.
		if use_id != SkillUseIds.FORCE and root.status != Status.LEARNED and specials.is_empty() and root.teachers.is_empty() and effective_level(use_id) == 0:
			continue
		specials.sort_custom(_before)
		column.entries.append(root)
		for special: Entry in specials:
			column.entries.append(special)
			column.entries.append_array(_functions(_catalog.skill(special.id), special))
		column.entries.append_array(_functions(basic, root))
		if use_id == SkillUseIds.FORCE:
			column.entries.append(_force_cap(root))
		columns.append(column)
	var lore := Column.new()
	lore.use_id = LORE
	lore.title = LORE_TITLE
	for skill_id: StringName in _catalog.skill_ids():
		var skill: SkillDefinition = _catalog.skill(skill_id)
		if skill.kind != SkillDefinition.Kind.BASIC or SkillUseIds.KINDS.has(skill_id) or _state.skills.raw_level(skill_id) <= 0:
			continue
		lore.entries.append(_skill_entry(skill, "", teachers))
	if not lore.entries.is_empty():
		lore.entries.sort_custom(_before)
		columns.append(lore)
	# Uses the player has learned something in first, in enable.c's order; the others after.
	var learned: Array[Column] = []
	var waiting: Array[Column] = []
	for column: Column in columns:
		if column.entries[0].status == Status.LEARNED:
			learned.append(column)
		else:
			waiting.append(column)
	columns.clear()
	columns.append_array(learned)
	columns.append_array(waiting)
	for column: Column in columns:
		for item: Entry in column.entries:
			_entries[item.key] = item


## Learned first, higher first; then by name.
static func _before(a: Entry, b: Entry) -> bool:
	if (a.status == Status.LEARNED) != (b.status == Status.LEARNED):
		return a.status == Status.LEARNED
	if a.level != b.level:
		return a.level > b.level
	return a.name < b.name


func _skill_entry(skill: SkillDefinition, parent: String, teachers: Dictionary[StringName, Array]) -> Entry:
	var item := Entry.new()
	item.key = "skill:%s" % skill.skill_id
	item.kind = Kind.BASIC if skill.kind == SkillDefinition.Kind.BASIC else Kind.SPECIAL
	item.id = skill.skill_id
	item.skill_id = StringName(parent.get_slice(":", 1)) if not parent.is_empty() else &""
	item.name = skill.display_name
	item.parent = parent
	item.level = _state.skills.raw_level(skill.skill_id)
	item.progress = _state.skills.learned_progress(skill.skill_id)
	item.needed = (item.level + 1) * (item.level + 1)
	item.status = Status.LEARNED if item.level > 0 else Status.OPEN
	item.uses = skill.valid_enabled_uses()
	# In enable.c's order of uses (剑法 before 招架), whatever order the mappings were made in.
	for use_id: StringName in SkillUseIds.KINDS:
		if _state.skills.mapped_skill(use_id) == skill.skill_id:
			item.mapped_uses.append(use_id)
	for teacher: StringName in teachers.get(skill.skill_id, []):
		item.teachers.append(teacher)
	return item


## 师娘彩蛋精修: only the original move counts as a secret. A renamed version extends it
## (e.g. 「敛翼」 extends 「展翼」) and knowing that version also uncovers the original.
func _counts_as_secret(skill: SkillDefinition, function_id: StringName) -> bool:
	var this: PerformFunction = SpecialFunctions.perform(function_id)
	if this == null:
		return true
	for other_id: StringName in skill.perform_functions:
		if other_id == function_id:
			continue
		var other: PerformFunction = SpecialFunctions.perform(other_id)
		if other == null:
			continue
		if is_instance_of(this, other.get_script()):
			return false
		if is_instance_of(other, this.get_script()) and skill.performs(other_id, _state):
			return false
	return true


## What hangs on `skill`: its 绝招, 运功, 神通 and 法术.
func _functions(skill: SkillDefinition, under: Entry) -> Array[Entry]:
	var out: Array[Entry] = []
	if skill == null:
		return out
	var lists: Array = [
		[Kind.PERFORM, "perform", skill.perform_functions],
		[Kind.EXERT, "exert", skill.exert_functions],
		[Kind.CONJURE, "conjure", skill.conjure_functions],
		[Kind.CAST, "cast", skill.cast_functions],
	]
	var sealed: int = 0
	for list: Array in lists:
		for function_id: StringName in list[2]:
			if list[0] == Kind.CONJURE and not skill.conjures(function_id, _state):
				continue
			if list[0] == Kind.CAST and not skill.casts(function_id, _state):
				continue
			if list[0] == Kind.EXERT and not skill.exerts(function_id, _state):
				continue
			if list[0] == Kind.PERFORM and not skill.performs(function_id, _state):
				if _counts_as_secret(skill, function_id):
					sealed += 1
				continue
			var item := Entry.new()
			item.kind = list[0]
			item.id = function_id
			item.skill_id = skill.skill_id
			item.key = "%s:%s:%s" % [list[1], skill.skill_id, function_id]
			item.parent = under.key
			item.name = _function_name(item.kind, function_id)
			if item.name.is_empty():
				continue
			var move: PerformFunction = SpecialFunctions.perform(function_id) if item.kind == Kind.PERFORM else null
			var needs_mapping: bool = move == null or move.cross_weapon_art.is_empty()
			if under.status != Status.LEARNED or (needs_mapping and under.kind == Kind.SPECIAL and under.mapped_uses.is_empty()):
				# Learn the skill, or 激发 it: then the function is there.
				item.status = Status.OPEN
			out.append(item)
	if sealed > 0:
		# The 绝招 not theirs yet, one entry for all of them: how many, never which.
		var hidden := Entry.new()
		hidden.kind = Kind.PERFORM
		hidden.id = &""
		hidden.skill_id = skill.skill_id
		hidden.key = "sealed:%s" % skill.skill_id
		hidden.parent = under.key
		hidden.name = SEALED_NAME
		hidden.status = Status.SEALED
		hidden.maximum = sealed
		out.append(hidden)
	return out


static func _function_name(kind: Kind, function_id: StringName) -> String:
	match kind:
		Kind.PERFORM:
			var perform: PerformFunction = SpecialFunctions.perform(function_id)
			return perform.label if perform != null else ""
		Kind.EXERT:
			return ExertFunctions.LABELS.get(function_id, "")
		Kind.CONJURE:
			var conjure: ConjureFunction = SpecialFunctions.conjure(function_id)
			return conjure.label if conjure != null else ""
		Kind.CAST:
			var spell: CastFunction = SpecialFunctions.cast(function_id)
			return spell.label if spell != null else ""
	return ""


func _force_cap(root: Entry) -> Entry:
	var item := Entry.new()
	item.kind = Kind.CAP
	item.id = FORCE_CAP
	item.key = "cap:%s" % FORCE_CAP
	item.name = FORCE_CAP_NAME
	item.parent = root.key
	item.skill_id = root.id
	item.maximum = _state.recovery.inner_force.maximum
	item.cap = CultivationService.exercise_cap(_state, modifier(SkillUseIds.FORCE))
	item.level = item.maximum
	item.status = Status.LEARNED if item.maximum > 0 or item.cap > 0 else Status.OPEN
	return item


## Who would teach the player each skill if asked (learn.c's admission, LearnService.admit): skill
## id -> NPC definition ids, their master first; then their family's people with full privileges
## (unmet too), and anyone met whose recognition rule accepts them for that skill. Anyone else would
## refuse 请教 (拜师 is another matter), so is not named. Cached by what it reads: the page refreshes
## ten times a second and this walks every NPC.
static var _teacher_cache: Dictionary[StringName, Array] = {}
static var _teacher_key: String = ""


func _teachers() -> Dictionary[StringName, Array]:
	var key: String = "%d|%d|%s|%s|%d|%d|%d" % [_catalog.get_instance_id(), _state.get_instance_id(), _state.family.family_id, _state.apprenticeship.master_teacher_id, _state.family.generation, _state.seen_npcs.keys().hash(), _state.marks.keys().hash()]
	if key == _teacher_key:
		return _teacher_cache
	var out: Dictionary[StringName, Array] = {}
	var master: StringName = _state.apprenticeship.master_teacher_id
	var family: StringName = _state.family.family_id
	var master_definition: NpcDefinition = _catalog.npc(master) if not master.is_empty() else null
	if master_definition != null:
		for skill_id: StringName in NpcTeacher.teachable_skills(master_definition, _catalog):
			_add_teacher(out, skill_id, master_definition.definition_id)
	for npc: NpcDefinition in _catalog.npcs():
		var teaching: NpcTeaching = npc.teaching()
		if npc == master_definition or teaching == null or not teaching.can_teach() or not teaching.teaches_for(_state):
			continue
		var full_family: bool = not family.is_empty() and teaching.family_id == family and teaching.family_privileges == -1
		if not full_family and not _state.seen_npcs.has(String(npc.definition_id)):
			continue
		for skill_id: StringName in NpcTeacher.teachable_skills(npc, _catalog):
			if full_family:
				_add_teacher(out, skill_id, npc.definition_id)
				continue
			var rule: NpcTeaching.RecognizeRule = teaching.recognize(family, _state.marks, skill_id)
			if rule != null and rule.accept:
				_add_teacher(out, skill_id, npc.definition_id)
	_teacher_key = key
	_teacher_cache = out
	return out


## Everybody the chart names as a teacher of something.
func teachers() -> Array[StringName]:
	var out: Array[StringName] = []
	for of_skill: Array in _teachers().values():
		for teacher: StringName in of_skill:
			if not out.has(teacher):
				out.append(teacher)
	return out


static func _add_teacher(out: Dictionary[StringName, Array], skill_id: StringName, teacher: StringName) -> void:
	if not out.has(skill_id):
		out[skill_id] = []
	if not out[skill_id].has(teacher):
		out[skill_id].append(teacher)


## How far `teacher` takes `skill_id` at most (learn.c: never past the teacher's own level).
func teacher_level(teacher: StringName, skill_id: StringName) -> int:
	var npc: NpcDefinition = _catalog.npc(teacher)
	if npc == null:
		return 0
	for skill: NpcSkillLevelDefinition in npc.skill_levels():
		if skill.skill_id == skill_id:
			return skill.raw_level
	return 0


# --- 下一步 -------------------------------------------------------------------------------------

## The page's 下一步: up to `most` steps (MartialSteps). `worn`: the armor types the player wears;
## `away`: the teachers who are nowhere to be found now; `offers`: what the page's plates come to.
func next_steps(most: int = 2, worn: Array[StringName] = [], away: Array[StringName] = [], offers: TrainingOffers = null) -> Array[MartialSteps.Step]:
	return MartialSteps.of(self, _state, _catalog, worn, most, away, offers)
