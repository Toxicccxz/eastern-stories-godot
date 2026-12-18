class_name ConjureFunction
extends RefCounted

## One 神通 file (conjure <id>, a magic skill's conjure_magic_file():
## daemon/class/bonze/essencemagic/): conjure() returns 1 after its effect, or
## notify_fail() and 0.
var id: StringName
## Its name as a button (doc/skill/essencemagic: 心识, 游识, 空识 and 神通).
var label: String
## It works on the one named (heart_sense.c: conjure heart_sense on <target>); the
## others refuse a target.
var targets_other: bool = false
## Only offered by the battle panel, never the out-of-combat martial page.
var combat_only: bool = false
## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): the busy it may be conjured in
## (ActionBusyState.left_by: 「寂识·止念」 in one an enemy left, ActionBusyState.BY_FOE), &"" for
## none: such a one is conjured only there, the busy does not hold it back, and under 战斗拍数 it
## costs no hand (it is played in a hand that busy took).
var in_busy_of: StringName = &""
## 师娘线修补二 甲: the numbers a native 神通 reads from its skill's record
## (`conjure_rules.<id>.numbers`; SkillDefinition.conjure_number()), every one required.
var number_keys: Array[String] = []


func conjure(_context: SpecialContext) -> bool:
	return false


## 师娘线修补二 甲: why one with `state` and `relationship` could not conjure it in the busy it
## answers (spent for this fight, what it costs not there), in the battle button's words; "" when
## they could. The fight waits on a busy only for one that could be conjured.
func refusal(_state: CharacterState, _relationship: CombatRelationshipState, _catalog: ContentCatalog) -> String:
	return ""


## What it does and costs, for its battle button's hover; "" for one whose hover is elsewhere.
func hint(_catalog: ContentCatalog) -> String:
	return ""
