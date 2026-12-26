class_name SkillDefinition
extends RefCounted

enum Kind {
	BASIC,
	SPECIALIZED,
}

enum Type {
	MARTIAL,
	KNOWLEDGE,
}

var skill_id: StringName
## to_chinese(skill): chinesed.c's dictionary is not in the mudlib, so the name is authored.
var display_name: String
var kind: int
var skill_type: int
var is_force_style: bool
var legacy_source_path: String
## The skill inherits std/force.c and keeps its hit_ob(): combatd.c's force hit
## (StandardForceHitPolicy) when it is the mapped force.
var standard_force_hit: bool = false
## The skill defines its own hit_ob() (iceforce, spicyclaw, ts-fist), which is not
## ported: a fight that would call it stops instead of skipping it.
var has_own_hit_ob: bool = false
## What its hit_ob() adds after std/force.c's (iceforce.c's wound and iceshock), or null.
var force_hit_wound: ForceHitWound
## A martial art's own hit_ob() that wounds (spicyclaw.c's broken bones), or null.
var martial_hit_wound: MartialHitWound
## query_dodge_msg(): what a dodge with this skill looks like ($n dodges $N).
var dodge_messages: Array[String] = []
## parry.c query_parry_msg(weapon): against an armed and an unarmed attacker.
var parry_messages_armed: Array[String] = []
var parry_messages_unarmed: Array[String] = []
## practice_skill() (practice.c): what it writes when it lets the practice happen,
## and its notify_fail() when it does not ("" when it sets none); the one for the
## weapon in hand is apart (spring-blade.c checks the weapon before kee).
var practice_done: String = ""
var practice_fail: String = ""
var practice_weapon_fail: String = ""
## celestrike.c says another line when inner force is short ("" uses practice_fail).
var practice_force_fail: String = ""
## necromancy.c says its own line for mana and for sen (PracticePolicy.refusal() keys).
var practice_refusal_lines: Dictionary[StringName, String] = {}
## The 百科's 武学 entry (DECISIONS「百科重写」): what the art is, in a sentence or three (player
## text; "" none).
var summary: String = ""
## skill_improved(): the line it prints when its effect applies, in its colour.
var improved_line: String = ""
var improved_color: StringName = ColoredLine.PLAIN
## The line shows only on levels divisible by this (six-chaos-sword.c: every tenth);
## 0 shows it on every level skill_improved() runs.
var improved_every: int = 0
## The exert functions its exert_function_file() reaches (ExertFunctions ids).
var exert_functions: Array[StringName] = []
var exert_marks: Dictionary[String, String] = {}
## The perform actions and spells its perform_action_file() and cast_spell_file()
## reach (SpecialFunctions ids).
var perform_functions: Array[StringName] = []
## Native (势力线第一批 封山 B; DECISIONS「绝招要学过」「点字诀」): `perform_rules` {action: {when?,
## numbers?}}. `when` is a journal condition (a mark) perform.c asks of whoever would
## use that action through this skill: until it holds the action is not theirs (not offered, and
## refused as one the skill does not have). `numbers` are what the action's file reads
## (PerformFunction.number_keys), all of them, each 0 or more.
var perform_when: Dictionary[StringName, JournalEntryDefinition] = {}
var perform_cooldowns: Dictionary[StringName, int] = {}
var exert_numbers: Dictionary[StringName, Dictionary] = {}
var cast_numbers: Dictionary[StringName, Dictionary] = {}
var perform_numbers: Dictionary[StringName, Dictionary] = {}
var cast_functions: Array[StringName] = []
var cast_marks: Dictionary[String, String] = {}
## Native (茅山《莫回头》): the mark that lets a caster end a timed spell by casting it again.
var cast_end_marks: Dictionary[StringName, String] = {}
## The 符 its scribe_spell_file() reaches (SpecialFunctions.SCRIBES ids).
var scribe_functions: Array[StringName] = []
## The 神通 its conjure_magic_file() reaches (SpecialFunctions.CONJURES ids).
var conjure_functions: Array[StringName] = []
var conjure_marks: Dictionary[String, String] = {}
## Native (师娘线修补二 甲): `conjure_rules` {conjure: {numbers}} — what a native 神通's file reads
## (ConjureFunction.number_keys), all of them, each 0 or more.
var conjure_numbers: Dictionary[StringName, Dictionary] = {}
var _valid_enabled_uses: Array[StringName] = []
## 战斗拍数 A (DECISIONS「战斗拍数」): how this school wins its third beat and what it locks
## (`skeleton`); null: only the round's base beats.
var skeleton: CombatSchoolSkeleton = null
## 战斗拍数 B: the order of the moves' intent groups on the panel (`groups`; the moves' own
## `group` names them); empty: as the groups first appear.
var groups: Array[String] = []
var _actions: Array[CombatActionDefinition] = []
var _action_set: CombatActionSet
var _practice: PracticePolicy
## valid_learn()'s notify_fail() lines by the rule that refused (VALID_LEARN_KEYS).
var _valid_learn_lines: Dictionary[String, String] = {}
## Native (番坊 D; DECISIONS「番坊 D」): valid_learn() rules written in data, beside the LPC
## hooks' lines. `learn.requires_armor_type` (an armor type the student must wear: 铁盾剑法's
## shield) with its `armor_refusal`, and `learn.forbids_marks` (marks whose bearer is never
## taught: 鬼笠馆's men never learn 铁盾剑法) with its `forbidden_refusal`.
var learn_requires_armor_type: StringName = &""
var learn_armor_refusal: String = ""
var learn_forbids_marks: Array[String] = []
var learn_forbidden_refusal: String = ""

## The SkillLearnPolicyResult reasons whose valid_learn() line skills.json can author.
const VALID_LEARN_KEYS: Dictionary[String, Array] = {
	"max_force": [SkillLearnPolicyResult.Reason.MAXIMUM_INNER_FORCE_TOO_LOW],
	"mapped": [SkillLearnPolicyResult.Reason.MAPPED_SKILL_MISMATCH],
	"weapon": [
		SkillLearnPolicyResult.Reason.PRIMARY_WEAPON_MISSING,
		SkillLearnPolicyResult.Reason.PRIMARY_WEAPON_SKILL_TYPE_MISMATCH,
	],
	"empty_hands": [SkillLearnPolicyResult.Reason.WEAPON_REFERENCES_NOT_EMPTY],
	"bellicosity": [SkillLearnPolicyResult.Reason.BELLICOSITY_TOO_LOW],
	"max_bellicosity": [SkillLearnPolicyResult.Reason.BELLICOSITY_TOO_HIGH],
	"max_mana": [SkillLearnPolicyResult.Reason.MAXIMUM_MANA_TOO_LOW],
	"raw_skill": [SkillLearnPolicyResult.Reason.RAW_SKILL_TOO_LOW],
	"gender": [SkillLearnPolicyResult.Reason.GENDER_MISMATCH],
	"spi": [SkillLearnPolicyResult.Reason.BASE_SPIRITUALITY_TOO_LOW],
	"strength": [SkillLearnPolicyResult.Reason.STRENGTH_AND_INNER_FORCE_TOO_LOW],
	"effective_skill": [SkillLearnPolicyResult.Reason.EFFECTIVE_SKILL_TOO_LOW],
}


func _init(
	p_skill_id: StringName = &"",
	p_kind: int = Kind.BASIC,
	p_skill_type: int = Type.MARTIAL,
	p_is_force_style: bool = false,
	p_valid_enabled_uses: Array[StringName] = [],
	p_legacy_source_path: String = "",
) -> void:
	skill_id = p_skill_id
	kind = p_kind
	skill_type = p_skill_type
	is_force_style = p_is_force_style
	## Definitions may be shared, so never retain or expose a caller-owned
	## mutable collection.
	_valid_enabled_uses = p_valid_enabled_uses.duplicate()
	legacy_source_path = p_legacy_source_path


func can_enable_for(use_id: StringName) -> bool:
	return _valid_enabled_uses.has(use_id)


func valid_enabled_uses() -> Array[StringName]:
	return _valid_enabled_uses.duplicate()


## query_action(): the moves a mapped martial art draws from (combatd.c do_attack);
## null when the skill has none.
func action_set() -> CombatActionSet:
	return _action_set


## practice_skill() as a rule. A skill daemon without one makes practice.c's
## call return 0: the practice never happens.
func practice_policy() -> PracticePolicy:
	return _practice if _practice != null else UnpracticeablePracticePolicy.new(skill_id)


## The line valid_learn() sets when `result` refused, or "" when it sets none and
## the command's own notify_fail() stays (MudOS: the last call wins).
func valid_learn_line(result: SkillLearnPolicyResult) -> String:
	if result == null:
		return ""
	for key: String in _valid_learn_lines:
		if VALID_LEARN_KEYS[key].has(result.reason):
			return _valid_learn_lines[key]
	return ""


## A skills.json record: {id, name, kind basic|specialized, type martial|knowledge,
## enable?: [use], legacy_source, actions?: [action], dodge_messages?: [line],
## parry_messages?: {armed, unarmed}, standard_force_hit?, force_hit_wound?: ForceHitWound, hit_ob?,
## practice?: {kee?, force?, mana?, sen?, sen_first?, weapon?, done?, fail?, force_fail?, mana_fail?, sen_fail?, weapon_fail?, water_fail?,
## refuses?, conjure?: PracticeConjuring}, valid_learn?: {key: line},
## improved_line?, improved_color?, improved_every?, exert?: [function], perform?: [action], cast?: [spell]}.
static func from_record(reader: ContentRecordReader) -> SkillDefinition:
	var kinds: Dictionary[String, int] = {"basic": Kind.BASIC, "specialized": Kind.SPECIALIZED}
	var types: Dictionary[String, int] = {"martial": Type.MARTIAL, "knowledge": Type.KNOWLEDGE}
	var kind_text: String = reader.required_text("kind")
	var type_text: String = reader.required_text("type")
	var uses: Array[StringName] = []
	for use: String in reader.text_list("enable"):
		uses.append(StringName(use))
	var definition := SkillDefinition.new(
		StringName(reader.required_text("id")), kinds.get(kind_text, Kind.BASIC), types.get(type_text, Type.MARTIAL),
		false, uses, reader.required_text("legacy_source"),
	)
	definition.display_name = reader.required_text("name")
	definition.standard_force_hit = reader.boolean("standard_force_hit", false)
	definition.has_own_hit_ob = reader.boolean("hit_ob", false)
	if definition.standard_force_hit and definition.has_own_hit_ob:
		reader.fail("hit_ob", "a skill with its own hit_ob() is not std/force.c's")
	var wound: ContentRecordReader = reader.child("force_hit_wound")
	if wound != null:
		definition.force_hit_wound = ForceHitWound.from_record(wound)
		if not definition.standard_force_hit:
			reader.fail("force_hit_wound", "goes after std/force.c's hit_ob(): needs standard_force_hit")
	var hit_wound: ContentRecordReader = reader.child("hit_wound")
	if hit_wound != null:
		definition.martial_hit_wound = MartialHitWound.from_record(hit_wound)
		if definition.standard_force_hit or definition.has_own_hit_ob:
			reader.fail("hit_wound", "is a martial art's own hit_ob(): neither std/force.c's nor an unported one")
	definition.dodge_messages = reader.text_list("dodge_messages")
	var parry: ContentRecordReader = reader.child("parry_messages")
	if parry != null:
		definition.parry_messages_armed = parry.text_list("armed")
		definition.parry_messages_unarmed = parry.text_list("unarmed")
		parry.finish()
	var practice: ContentRecordReader = reader.child("practice")
	if practice != null:
		definition.practice_done = practice.text("done")
		definition.practice_fail = practice.text("fail")
		definition.practice_weapon_fail = practice.text("weapon_fail")
		definition.practice_force_fail = practice.text("force_fail")
		if practice.boolean("refuses", false):
			definition._practice = UnpracticeablePracticePolicy.new(definition.skill_id)
			# kee, force and weapon stay unread (finish() reports them); weapon_fail was read above.
			if practice.has("weapon_fail"):
				practice.fail("weapon_fail", "a skill that refuses practice checks no weapon")
		else:
			var kee: int = practice.integer("kee")
			var force: int = practice.integer("force")
			var mana: int = practice.integer("mana")
			var sen: int = practice.integer("sen")
			for key: String in ["mana", "sen"]:
				var line: String = practice.text(key + "_fail")
				if line.is_empty():
					continue
				if practice.integer(key) <= 0:
					practice.fail(key + "_fail", "goes with " + key)
				definition.practice_refusal_lines[StringName(key)] = line
			var weapon: StringName = StringName(practice.text("weapon"))
			if not weapon.is_empty() and not SkillUseIds.is_enable_command_use(weapon):
				practice.fail("weapon", "not a skill_type enable.c knows")
			if weapon.is_empty() != definition.practice_weapon_fail.is_empty():
				practice.fail("weapon_fail", "goes with weapon")
			if not definition.practice_force_fail.is_empty() and force <= 0:
				practice.fail("force_fail", "goes with force")
			# practice_skill(): the weapon, then kee, force and sen each at least the cost (sen
			# first for tenderzhi.c), then all spent.
			var sen_first: bool = practice.boolean("sen_first", false)
			if sen_first and sen <= 0:
				practice.fail("sen_first", "goes with sen")
			definition._practice = VitalityInnerForcePracticePolicy.new(definition.skill_id, kee, kee, force, force, weapon).with_mana(mana, mana).with_spirit(sen, sen).with_spirit_first(sen_first)
			# serpentforce.c: environment(me)->query("resource/water") before anything else.
			var water_line: String = practice.text("water_fail")
			if not water_line.is_empty():
				definition._practice.needs_water = true
				definition.practice_refusal_lines[&"water"] = water_line
			var conjure: ContentRecordReader = practice.child("conjure")
			if conjure != null:
				definition._practice.conjuring = PracticeConjuring.from_record(conjure)
		practice.finish()
	definition._valid_learn_lines = reader.text_map("valid_learn")
	var learn: ContentRecordReader = reader.child("learn")
	if learn != null:
		definition.learn_requires_armor_type = StringName(learn.text("requires_armor_type"))
		definition.learn_armor_refusal = learn.text("armor_refusal")
		if definition.learn_requires_armor_type.is_empty() != definition.learn_armor_refusal.is_empty():
			learn.fail("requires_armor_type", "an armor type to wear and what the master says without it go together")
		definition.learn_forbids_marks = learn.text_list("forbids_marks")
		definition.learn_forbidden_refusal = learn.text("forbidden_refusal")
		if definition.learn_forbids_marks.is_empty() != definition.learn_forbidden_refusal.is_empty():
			learn.fail("forbids_marks", "forbidden marks and what the master says to their bearer go together")
		learn.finish()
	for key: String in definition._valid_learn_lines:
		if not VALID_LEARN_KEYS.has(key):
			reader.fail("valid_learn", "unknown rule %s (expected %s)" % [key, ", ".join(VALID_LEARN_KEYS.keys())])
	definition.summary = reader.text("summary")
	definition.improved_line = reader.text("improved_line")
	definition.improved_color = StringName(reader.text("improved_color"))
	definition.improved_every = reader.integer("improved_every")
	if definition.improved_every < 0 or (definition.improved_every > 0 and definition.improved_line.is_empty()):
		reader.fail("improved_every", "a period of 0 or more, for an improved_line")
	if definition.improved_color != ColoredLine.PLAIN and not ColoredLine.COLORS.has(definition.improved_color):
		reader.fail("improved_color", "expected one of %s" % ", ".join(ColoredLine.COLORS))
	for function_id: String in reader.text_list("exert"):
		if not ExertFunctions.has(StringName(function_id)):
			reader.fail("exert", "no exert function %s (expected %s)" % [function_id, ", ".join(ExertFunctions.ORDER)])
		definition.exert_functions.append(StringName(function_id))
	definition.exert_marks = reader.text_map("exert_marks")
	for function_id: String in definition.exert_marks:
		if not definition.exert_functions.has(StringName(function_id)) or definition.exert_marks[function_id].is_empty():
			reader.fail("exert_marks", "%s must name an exert of this skill and a required mark" % function_id)
	for function_id: String in reader.text_list("perform"):
		if not SpecialFunctions.PERFORMS.has(StringName(function_id)):
			reader.fail("perform", "no perform action %s (expected %s)" % [function_id, ", ".join(SpecialFunctions.PERFORMS)])
		definition.perform_functions.append(StringName(function_id))
	_read_perform_rules(reader, definition)
	for function_id: String in reader.text_list("cast"):
		if not SpecialFunctions.CASTS.has(StringName(function_id)):
			reader.fail("cast", "no spell %s (expected %s)" % [function_id, ", ".join(SpecialFunctions.CASTS)])
		definition.cast_functions.append(StringName(function_id))
	definition.cast_marks = reader.text_map("cast_marks")
	for function_id: String in definition.cast_marks:
		if not definition.cast_functions.has(StringName(function_id)) or definition.cast_marks[function_id].is_empty():
			reader.fail("cast_marks", "%s must name a spell of this skill and a required mark" % function_id)
	var end_marks: Dictionary[String, String] = reader.text_map("cast_end_marks")
	for function_id: String in end_marks:
		var spell: CastFunction = SpecialFunctions.cast(StringName(function_id))
		if spell == null or spell.effect_id.is_empty() or not definition.cast_functions.has(spell.id):
			reader.fail("cast_end_marks", "%s must be a timed spell of this skill" % function_id)
			continue
		definition.cast_end_marks[spell.id] = end_marks[function_id]
	for function_id: String in reader.text_list("scribe"):
		if not SpecialFunctions.SCRIBES.has(StringName(function_id)):
			reader.fail("scribe", "no scribe file %s (expected %s)" % [function_id, ", ".join(SpecialFunctions.SCRIBES)])
		definition.scribe_functions.append(StringName(function_id))
	for function_id: String in reader.text_list("conjure"):
		if not SpecialFunctions.CONJURES.has(StringName(function_id)):
			reader.fail("conjure", "no conjure file %s (expected %s)" % [function_id, ", ".join(SpecialFunctions.CONJURES)])
		definition.conjure_functions.append(StringName(function_id))
	definition.conjure_marks = reader.text_map("conjure_marks")
	for function_id: String in definition.conjure_marks:
		if not definition.conjure_functions.has(StringName(function_id)) or definition.conjure_marks[function_id].is_empty():
			reader.fail("conjure_marks", "%s must name a conjure of this skill and a required mark" % function_id)
	_read_action_rules(reader, "conjure_rules", definition.conjure_functions, definition.conjure_numbers, SpecialFunctions.conjure)
	_read_action_rules(reader, "cast_rules", definition.cast_functions, definition.cast_numbers, SpecialFunctions.cast)
	_read_action_rules(reader, "exert_rules", definition.exert_functions, definition.exert_numbers, ExertFunctions.find)
	var id_prefix: String = "es2:%s/" % definition.legacy_source_path.trim_suffix(".c")
	for action: ContentRecordReader in reader.children("actions"):
		definition._actions.append(CombatActionDefinition.from_record(action, id_prefix))
	if not definition._actions.is_empty():
		definition._action_set = CombatActionSet.new(definition._actions)
		if not definition._action_set.is_valid():
			reader.fail("actions", "action IDs must be unique")
	for group: String in reader.text_list("groups"):
		definition.groups.append(group)
	var skeleton_reader: ContentRecordReader = reader.child("skeleton")
	if skeleton_reader != null:
		var action_ids: Array[StringName] = []
		for action: CombatActionDefinition in definition._actions:
			action_ids.append(action.action_id)
		definition.skeleton = CombatSchoolSkeleton.from_record(skeleton_reader, definition.skill_id, id_prefix, action_ids)
	if not kinds.has(kind_text):
		reader.fail("kind", "expected basic or specialized")
	if not types.has(type_text):
		reader.fail("type", "expected martial or knowledge")
	if (definition.kind == Kind.SPECIALIZED) == uses.is_empty():
		reader.fail("enable", "a specialized skill is enabled for a use, a basic one for none")
	reader.finish()
	return definition


## The number `key` of this skill's perform `function_id` (`perform_rules.<id>.numbers`); 0 when
## the record gives none.
func perform_number(function_id: StringName, key: String) -> int:
	var numbers: Dictionary = perform_numbers.get(function_id, {})
	return int(numbers.get(key, 0))


## The number `key` of this skill's 神通 `function_id` (`conjure_rules.<id>.numbers`); 0 when the
## record gives none.
func conjure_number(function_id: StringName, key: String) -> int:
	var numbers: Dictionary = conjure_numbers.get(function_id, {})
	return int(numbers.get(key, 0))


## A spell taught separately needs its lesson as well as the school.
func casts(function_id: StringName, state: CharacterState) -> bool:
	var mark: String = cast_marks.get(String(function_id), "")
	return cast_functions.has(function_id) and (mark.is_empty() or (state != null and state.marks.has(mark)))


func conjures(function_id: StringName, state: CharacterState) -> bool:
	var mark: String = conjure_marks.get(String(function_id), "")
	return conjure_functions.has(function_id) and (mark.is_empty() or (state != null and state.marks.has(mark)))


## Some native exert techniques are taught separately from their force skill.
func exerts(function_id: StringName, state: CharacterState) -> bool:
	var mark: String = exert_marks.get(String(function_id), "")
	return exert_functions.has(function_id) and (mark.is_empty() or (state != null and state.marks.has(mark)))


## Whether perform.c reaches `function_id` through this skill for `state`: the skill has the
## action, and its `when` (none: anyone) holds for them.
func performs(function_id: StringName, state: CharacterState) -> bool:
	if not perform_functions.has(function_id):
		return false
	var when: JournalEntryDefinition = perform_when.get(function_id)
	if when == null:
		return true
	var no_temps: Dictionary[String, int] = {}
	var nothing_held: Dictionary[StringName, bool] = {}
	return state != null and JournalLog.holds(when, state, no_temps, nothing_held)


static func _read_action_rules(reader: ContentRecordReader, group: String, actions: Array[StringName], values: Dictionary[StringName, Dictionary], lookup: Callable) -> void:
	var rules: ContentRecordReader = reader.child(group) if reader.has(group) else null
	var ruled: Array[String] = []
	if rules != null:
		ruled = rules.keys()
	for function_id: String in ruled:
		if not actions.has(StringName(function_id)):
			rules.fail(function_id, "the skill has no such action")
			continue
		var rule: ContentRecordReader = rules.child(function_id)
		if rule == null:
			continue
		var numbers: ContentRecordReader = rule.child("numbers") if rule.has("numbers") else null
		if numbers != null:
			var read: Dictionary = {}
			for key: String in numbers.keys():
				read[key] = numbers.required_integer(key)
				if int(read[key]) < 0:
					numbers.fail(key, "must be 0 or more")
			numbers.finish()
			values[StringName(function_id)] = read
		rule.finish()
	if rules != null:
		rules.finish()
	for function_id: StringName in actions:
		var function: Variant = lookup.call(function_id)
		var given: Dictionary = values.get(function_id, {})
		if function == null:
			continue
		for key: String in function.number_keys:
			if not given.has(key):
				reader.fail(group, "%s needs the number '%s'" % [function_id, key])


static func _read_perform_rules(reader: ContentRecordReader, definition: SkillDefinition) -> void:
	var rules: ContentRecordReader = reader.child("perform_rules") if reader.has("perform_rules") else null
	var ruled: Array[String] = []
	if rules != null:
		ruled = rules.keys()
	for function_id: String in ruled:
		if not definition.perform_functions.has(StringName(function_id)):
			rules.fail(function_id, "the skill has no such perform")
			continue
		var rule: ContentRecordReader = rules.child(function_id)
		if rule == null:
			continue
		if rule.has("cooldown"):
			var cooldown: int = rule.required_integer("cooldown")
			if cooldown < 0:
				rule.fail("cooldown", "must be 0 or more")
			definition.perform_cooldowns[StringName(function_id)] = cooldown
		if rule.has("when"):
			var when := JournalEntryDefinition.new()
			JournalEntryDefinition.read_when(rule, when)
			definition.perform_when[StringName(function_id)] = when
		var numbers: ContentRecordReader = rule.child("numbers") if rule.has("numbers") else null
		if numbers != null:
			var read: Dictionary = {}
			for key: String in numbers.keys():
				read[key] = numbers.required_integer(key)
				if int(read[key]) < 0:
					numbers.fail(key, "must be 0 or more")
			numbers.finish()
			definition.perform_numbers[StringName(function_id)] = read
		rule.finish()
	if rules != null:
		rules.finish()
	for function_id: StringName in definition.perform_functions:
		var function: PerformFunction = SpecialFunctions.perform(function_id)
		var given: Dictionary = definition.perform_numbers.get(function_id, {})
		if function == null:
			continue
		for key: String in function.number_keys:
			if not given.has(key):
				reader.fail("perform_rules", "%s needs the number '%s'" % [function_id, key])
