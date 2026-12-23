extends RefCounted

## DECISIONS「主线卡死点」: two checks over the data, no session, run before a story package
## reaches the owner's playtest.
## 1. Every mark the data reads (a quest step's `done`, an act's or a call's condition, a rule's
##    asker_marks, a spawn's present / until …) is written somewhere in the data (a rule's
##    mark_asker, an act's `mark` step, a spawn's cleared_mark, a reward …) or by the code
##    (CODE_MARKS, CODE_PREFIXES). A mark read and never written is a way that never opens
##    (番坊 C's 站了浪人 was one: the fixtures wrote it, the game never did).
## 2. A step of the main story or of a faction line (a branch: every one of its options) does not
##    hang on one person who can be killed and is never made anew: for each mark (or `heard`, or an
##    item carried or worn) that does the step, some writer (some giver) does not need such a
##    person standing, nor a mark or an item only such a person gives (the writer rule's own
##    asker_marks, asker_carries, carries, the `when` of its branch or step, the `present` of its
##    spawn or of the writer's: each tree judged whole; for `heard`, what every rule of the topic
##    asks) — or the step (or a later one of its quest on its way:
##    not waiting for another option, `only_after`) `keeps` them (knocked down, never killed, until
##    it is done). One who never dies here: fight_deferred, spar_only or always_kept; one made anew: a spawn a
##    room reset remakes (not staged, or an ES2 resident on the stage: NpcSpawnDefinition.resident).
##    An act's branch that asks `present` / `by` of someone hangs on the one of them in that act's
##    room. A condition the check does not know how to judge is a failure, not a pass.
## 3. DECISIONS「说话的人得在场」: an NPC's act (its calls, a scene's above all) whose steps are spoken `by`
##    another person asks that person `present`, so it is never played to the air (黄霸 kneeling to a
##    霍铮 lost on the way) nor half played. Not asked: one the NPC's own acts bring into the room
##    (`comes`, `summon`; anyone after a `restage`, and in one act anyone after a step that brings people
##    on), and a `by` step with its own `when` (who came says
##    their line). Exempt as a kind, not one by one: a room's act service (world.json `services`) — the
##    player's own action comes first there and whoever speaks `by` after it only answers it; one not
##    there cuts the answer short (番坊's 对质: 安敦's thanks after 冯禄 has gone), it must not keep the
##    player from acting.
## Those of a spawn that only comes when called (`summoned`) hang on whoever calls it (an act's or a
## trap's `summon`): 踏平工地's 武官 came out only at 吕隼's word, and he could be dead by then.
## A step an earlier answer shuts out for good is story_order_reach_test's.
## The data is read raw (res://data/**/*.json) for who writes and reads what; the catalog for the
## quests, the NPCs and the spawns.

const DATA_ROOT: String = "res://data"
## Marks the code writes (WorldBounties: the 悬赏榜's taken / done).
const CODE_MARKS: Array[String] = ["a2_bounty_taken", "a2_bounty_done"]
## Mark families the code writes (CombatInsights.WOUNDED_BY: the last school that wounded the player).
const CODE_PREFIXES: Array[String] = ["wounded_by/"]
## Marks read and on purpose written by nothing: the wrong answer of a question (village/world.json's
## 璃虹: 商玦's telling of the 铜牒; niling/world.json's 跟诵: the wrong next line; the answers' `note`
## says so) never holds.
const NEVER_WRITTEN: Array[String] = ["信了商玦", "接错了经"]
## Keys whose value names items a writer gives (an act's give / drop, a rule's gives, a landmark's
## reward and what comes with it).
const GIVE_KEYS: Array[String] = ["gives", "give", "drop", "reward", "with"]
## Records under these keys give their `item` whoever is killed: a floor spawn, what an NPC carries
## (on their corpse), a vendor's goods. So do a container's `contains` and an NPC's `die_carries`.
const STURDY_GIVE_PARENTS: Array[String] = ["item_spawns", "carry", "goods"]
const STURDY_GIVE_KEYS: Array[String] = ["contains", "die_carries"]
## Keys of a rule (an act's branch) whose value names what the one doing it must already hold: its
## marks, the item it carries (an id or an alias).
const NEED_MARK_KEYS: Array[String] = ["asker_marks"]
const NEED_ITEM_KEYS: Array[String] = ["asker_carries", "carries"]
## And those naming marks they must not hold (story_order_reach_test).
const LACK_MARK_KEYS: Array[String] = ["asker_lacks", "unless_giver_mark", "giver_lacks", "not_mark", "unless_mark", "unless_marks"]
## Conditions a step may wait on that no killing takes away (walking somewhere, the clock, growing,
## one's family, the story so far, not holding something).
const ALWAYS_DOABLE: Array[int] = [
	JournalEntryDefinition.When.ZONE, JournalEntryDefinition.When.PHASE, JournalEntryDefinition.When.EXP_AT_LEAST,
	JournalEntryDefinition.When.SKILL_AT_LEAST, JournalEntryDefinition.When.FORCE_AT_LEAST, JournalEntryDefinition.When.FAMILY,
	JournalEntryDefinition.When.MILESTONE, JournalEntryDefinition.When.QUEST, JournalEntryDefinition.When.NOT,
]
## Keys whose value names marks a writer sets.
const WRITE_KEYS: Array[String] = [
	"teaches", "mark_asker", "marks_asker", "mark_giver", "marks_giver", "cleared_mark", "scene_mark", "set_mark", "also_mark", "once_mark",
	"die_marks_killer", "die_marks", "spar_won_mark", "spar_over_mark", "done_mark", "pass_mark", "fail_mark", "again_mark", "accept_marks", "refuse_marks", "mark_on_give",
	# A happening walked away from (RoadHappenings.walk_in: each later walk-in sets the next).
	"passes",
]
## Keys whose value names marks a condition reads.
const READ_KEYS: Array[String] = [
	"asker_marks", "asker_lacks", "giver_mark", "unless_giver_mark", "giver_marks", "giver_lacks", "not_mark", "confirm_marks",
	"confirm_lacks", "listed_marks", "listed_any", "forbids_marks", "unless_marks", "unless_mark",
	"attack_unless_marks", "attack_unless_mark",
]
## Under these keys a `mark` / `marks` is a condition (a journal `when`, an act's branch, a rule).
const CONDITION_PARENTS: Array[String] = [
	"any", "all", "not", "of", "when", "done", "present", "until", "if", "starts", "final", "ignores_when",
	"at_least", "unless", "exit_rules", "requires", "looks", "accept_fight", "rules", "calls", "acts",
	"shown_if", "checklist", "lapses_when",
]
## Under these keys a `mark` / `marks` is what happens (a trial passed, one spared, a way taken).
## (`practice_spots`: the first training the place helps sets its mark, PlayerMartialArts._at_spot.)
const WRITE_PARENTS: Array[String] = ["trials", "caught", "spared", "routes", "lapses", "lapses_also", "landmarks", "practice_spots"]

## Who writes a mark (gives an item): the file, the NPC whose record it is in ("" for none), the
## people an act's branch or a step's `by` needs standing first, the room of a world act, and what
## the rule asks of the one doing it (marks held, items carried).
class Source:
	extends RefCounted
	var origin: String = ""
	var npc: StringName = &""
	var gates: Array[StringName] = []
	## Those of them who speak (`by`) only when their step's own `when` holds.
	var sometimes: Array[StringName] = []
	var zone: StringName = &""
	var needs_marks: Array[String] = []
	var needs_items: Array[String] = []
	## The conditions the rule asks besides (a branch's or a step's `when`, a spawn's `present`), each
	## kept as the tree it is: an `any` is one need, not one need per part.
	var needs_when: Array[JournalEntryDefinition] = []
	## An item's giver that is a corpse: the NPC who carries it ("" for none).
	var carrier: StringName = &""
	## The spawn whose record it is in, when that comes only as it is called ("" for none).
	var summoned: StringName = &""
	## A quest's (a step's, an option's) reward.
	var quest_reward: bool = false
	## In a list whose first match answers (a topic's rules, an act's branches, the gifts taken): the
	## rules before this one that answer whoever holds their marks, each {marks, item}, and those that
	## answer whoever holds none of theirs (story_order_reach_test).
	var behind: Array[Dictionary] = []
	var behind_unless: Array[Dictionary] = []
	## The marks the one doing it must not hold (story_order_reach_test).
	var lacks_marks: Array[String] = []

	func _copy() -> Source:
		var source := Source.new()
		source.origin = origin
		source.npc = npc
		source.gates = gates.duplicate()
		source.sometimes = sometimes.duplicate()
		source.zone = zone
		source.needs_marks = needs_marks.duplicate()
		source.needs_items = needs_items.duplicate()
		source.needs_when = needs_when.duplicate()
		source.carrier = carrier
		source.summoned = summoned
		source.quest_reward = quest_reward
		source.behind = behind.duplicate()
		source.behind_unless = behind_unless.duplicate()
		source.lacks_marks = lacks_marks.duplicate()
		return source

	func with_gate(npc_id: StringName, only_sometimes: bool = false) -> Source:
		var source: Source = _copy()
		if not source.gates.has(npc_id):
			source.gates.append(npc_id)
			if only_sometimes:
				source.sometimes.append(npc_id)
		elif not only_sometimes:
			source.sometimes.erase(npc_id)
		return source

	func with_needs(marks: Array, items: Array) -> Source:
		var source: Source = _copy()
		for mark: Variant in marks:
			if mark is String and not source.needs_marks.has(mark):
				source.needs_marks.append(mark)
		for item: Variant in items:
			if item is String and not source.needs_items.has(item):
				source.needs_items.append(item)
		return source

	func with_when(conditions: Array[JournalEntryDefinition]) -> Source:
		var source: Source = _copy()
		source.needs_when.append_array(conditions)
		return source

	func with_behind(rules: Array[Dictionary], unless: Array[Dictionary]) -> Source:
		var source: Source = _copy()
		source.behind.append_array(rules)
		source.behind_unless.append_array(unless)
		return source

	func with_npc(npc_id: StringName, p_origin: String) -> Source:
		var source := Source.new()
		source.origin = p_origin
		source.npc = npc_id
		source.zone = zone
		return source

	func with_zone(zone_id: StringName, p_origin: String) -> Source:
		var source := Source.new()
		source.origin = p_origin
		source.npc = npc
		source.zone = zone_id
		return source

var _count: int = 0
var _failures: Array[String] = []
var _writers: Dictionary[String, Array] = {}
var _readers: Dictionary[String, Array] = {}
## Item id → its givers (Source).
var _givers: Dictionary[String, Array] = {}
## Spawn id → who calls it (Source).
var _callers: Dictionary[String, Array] = {}
## Marks a step takes back (`unmark`): held today, perhaps not tomorrow (story_order_reach_test).
var _taken_back: Dictionary[String, bool] = {}
## Who walks out for good (`leave`, a rule's `leaves`): NPC id → for each time, the marks that come with
## it (story_order_reach_test).
var _leavers: Dictionary[StringName, Array] = {}
## Conditions met that the check cannot judge (reported, never passed).
var _unjudged: Array[String] = []
## What is being judged now ("mark:<m>" / "item:<i>"), and how deep: a ring of rules is no way.
var _judging: Dictionary[String, int] = {}
## What was judged on the way (the same marks and people come up again and again), kept while one
## condition is judged. One judged through a ring on something still being judged is not kept: asked
## for elsewhere, it may be no ring there. _ring: how shallow a ring was met since it was last set.
var _settled: Dictionary[String, String] = {}
var _ring: int = NO_RING
const NO_RING: int = 1 << 30
## Someone of the data for the self-checks' made-up tables: staged, killable, not remade (as data stands).
const MORTAL: StringName = &"native.npc.andun"
## The marks the earlier steps on the way of the step judged now were done by (held_for()).
var _held: Dictionary[String, bool] = {}
## The spawns a writer's presence is judged by (null: the catalog's; the self-check's made-up ones).
var _spawns: Variant = null
## _spawns by NPC id, as asked.
var _spawns_of: Dictionary[StringName, Array] = {}


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	# The catalog first: building it forgets the `cond`s read before (JournalEntryDefinition._unlinked).
	var catalog: ContentCatalog = GameContent.catalog()
	scan(DATA_ROOT)
	link_conditions(catalog)
	_check(_writers.size() > 250 and _readers.size() > 250,"the data read: %d marks written, %d read" % [_writers.size(), _readers.size()])
	for problem: String in unwritten():
		_check(false, problem)
	for problem: String in hanging_steps(catalog):
		_check(false, problem)
	for problem: String in speakers_unasked(DATA_ROOT, catalog):
		_check(false, problem)
	_test_what_it_sees(catalog)
	_test_conditions_read(catalog)
	_test_speakers_seen(catalog)
	return {"assertions": _count, "failures": _failures}


## Check 3 over every NPC record of the data: "<file>:<npc>.<path> is spoken by <id> and does not ask them present".
func speakers_unasked(root: String, catalog: ContentCatalog) -> Array[String]:
	var problems: Array[String] = []
	for path: String in _json_files(root):
		if not path.ends_with("npcs.json"):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary or not data.get("npcs") is Array:
			continue
		for record: Variant in data["npcs"]:
			if record is Dictionary and record.get("id") is String:
				problems.append_array(speakers_unasked_in(record, path.trim_prefix(root + "/"), catalog))
	return problems


## Check 3 for one NPC record.
static func speakers_unasked_in(record: Dictionary, origin: String, catalog: ContentCatalog) -> Array[String]:
	var acts: Array = []
	_acts_in(record, record["id"], acts)
	# Who its own acts bring into the room: they are not there when the scene's calls are judged.
	var brought: Dictionary[String, bool] = {}
	var anyone: bool = false
	for found: Array in acts:
		for step: Variant in found[1]["steps"]:
			if not step is Dictionary:
				continue
			if step.get("comes") is String:
				brought[step["comes"]] = true
			if step.get("summon") is String:
				var spawn: NpcSpawnDefinition = catalog.spawn(StringName(step["summon"]))
				if spawn != null:
					brought[String(spawn.npc_definition_id)] = true
			if step.get("restage", false):
				anyone = true
	var problems: Array[String] = []
	for found: Array in acts:
		var act: Dictionary = found[1]
		var asked: Array = _strings(act.get("present"))
		var stirred: bool = false
		for step: Variant in act["steps"]:
			if not step is Dictionary:
				continue
			# After the act brings people on (a summon may stage more than its own spawn: 关北's riders
			# and 裴昭 with them), whoever speaks is one who came.
			if step.has("comes") or step.has("summon") or step.has("restage"):
				stirred = true
			if not step.get("by") is String or step.has("when"):
				continue
			var speaker: String = step["by"]
			if speaker != record["id"] and not asked.has(speaker) and not brought.has(speaker) and not anyone and not stirred:
				problems.append("%s:%s.%s is spoken by %s and does not ask them present" % [origin, record["id"], found[0], speaker])
	return problems


## Every act (a record with `steps`) under `value`, with where it is.
static func _acts_in(value: Variant, where: String, into: Array) -> void:
	if value is Array:
		for index: int in value.size():
			_acts_in(value[index], "%s[%d]" % [where, index], into)
	elif value is Dictionary:
		if value.get("steps") is Array:
			into.append([where, value])
		for key: Variant in value:
			if key != "steps":
				_acts_in(value[key], "%s.%s" % [where, key], into)


## Check 3 sees what it is meant to (made-up records): a call spoken by another who is not asked present,
## and not one who is asked, brought in by the NPC's own `comes`, or given a `when` of their own.
func _test_speakers_seen(catalog: ContentCatalog) -> void:
	var by_other: Array = [{"by": "t.npc.other"}, {"say": "一"}]
	_check(speakers_unasked_in({"id": "t.npc", "calls": [{"after": 1, "scene": true, "steps": by_other}]}, "t", catalog).size() == 1, "a call spoken by another, not asked present: caught")
	_check(speakers_unasked_in({"id": "t.npc", "calls": [{"after": 1, "scene": true, "present": "t.npc.other", "steps": by_other}]}, "t", catalog).is_empty(), "asked present: fine")
	_check(speakers_unasked_in({"id": "t.npc", "calls": [{"after": 1, "scene": true, "present": ["t.npc.x", "t.npc.other"], "steps": by_other}]}, "t", catalog).is_empty(), "asked among several: fine")
	_check(speakers_unasked_in({"id": "t.npc", "calls": [{"after": 1, "steps": [{"comes": "t.npc.other", "from": "t.zone"}]}, {"after": 2, "steps": by_other}]}, "t", catalog).is_empty(), "brought in by its own comes: fine")
	_check(speakers_unasked_in({"id": "t.npc", "calls": [{"after": 1, "steps": [{"by": "t.npc.other", "when": {"mark": "t:came"}}, {"say": "一"}]}]}, "t", catalog).is_empty(), "a by with its own when: fine")
	_check(speakers_unasked_in({"id": "t.npc", "calls": [{"after": 1, "steps": [{"by": "t.npc"}, {"say": "一"}]}]}, "t", catalog).is_empty(), "its own lines: fine")


## The check sees what it is meant to (each on made-up tables, in a fresh copy of the check): an
## item only a mortal gives; a writer rule's own asker_marks and carries; a later step's keeps only on
## its own way; a condition it cannot judge, even inside an `any`; an answer's, a dance step's and a
## searched landmark's mark are read.
func _test_what_it_sees(catalog: ContentCatalog) -> void:
	var none: Dictionary[StringName, bool] = {}
	var check: Object = (get_script() as Script).new()
	_check(not check._sturdy(MORTAL, &"", catalog, none), "the made-up tables' mortal can be killed for good")
	# One kept only until something happened (`kept_when`: 吕隼 until the 工地 fight began) is there for whoever
	# has not come to that, and no more for one who has.
	_check(check._sturdy(&"native.npc.lu_sun", &"", catalog, none) and not check._sturdy(&"native.npc.lu_sun", &"", catalog, none, ["工地打起来了"] as Array[String]), "kept until the fight began: there before it, a mortal after")
	var mortal := Source.new()
	mortal.origin = "t"
	mortal.npc = MORTAL
	var anyone := Source.new()
	anyone.origin = "t"
	check._givers["t:item"] = [mortal]
	check._writers["t:mark"] = [mortal]
	_check(check._hangs(_when(JournalEntryDefinition.When.ITEM, "t:item"), catalog, none).contains(String(MORTAL)), "an item only a mortal gives hangs on them")
	check._givers["t:item"] = [mortal, anyone]
	_check(check._hangs(_when(JournalEntryDefinition.When.WEARING, "t:item"), catalog, none).is_empty(), "an item also given whoever is killed does not")
	_check(check._hangs(_when(JournalEntryDefinition.When.ITEM, "t:nobody's"), catalog, none).begins_with("nothing gives"), "an item nothing gives hangs")
	var asks := Source.new()
	asks.origin = "t"
	check._writers["t:asked"] = [asks.with_needs(["t:mark"], [])]
	_check(check._hangs(_when(JournalEntryDefinition.When.MARK, "t:asked"), catalog, none).contains("it needs a mark: 「t:mark」 only by " + String(MORTAL)), "a writer rule whose asker_marks only a mortal writes hangs on them")
	check._givers["t:item"] = [mortal]
	check._writers["t:asked"] = [asks.with_needs([], ["t:item"])]
	_check(check._hangs(_when(JournalEntryDefinition.When.MARK, "t:asked"), catalog, none).contains("it needs an item: the item t:item only from " + String(MORTAL)), "a writer rule whose carries only a mortal gives hangs on them")
	check._held["t:mark"] = true
	_check(check._hangs(_when(JournalEntryDefinition.When.MARK, "t:mark"), catalog, none).is_empty(), "a mark an earlier step on the way was done by is held")
	check._held.clear()
	# A condition it does not judge fails, inside an `any` too.
	var unknown: JournalEntryDefinition = _when(JournalEntryDefinition.When.ANY, "")
	unknown.parts.assign([_when(JournalEntryDefinition.When.ZONE, "t.zone"), _when(JournalEntryDefinition.When.TEMP, "t:temp")])
	_check(check._hangs(unknown, catalog, none, "t/step").is_empty() and check._unjudged.size() == 1 and check._unjudged[0].begins_with("t/step"), "a condition it cannot judge is reported, inside an any: %s" % [check._unjudged])
	# keeps only on the way: a later step waiting for another option keeps nobody here.
	var quest := StoryQuestDefinition.new()
	var choose := StoryQuestDefinition.Step.new()
	for option_id: StringName in [&"a", &"b"]:
		var option := StoryQuestDefinition.Option.new()
		option.option_id = option_id
		option.condition = _when(JournalEntryDefinition.When.MARK, "t:" + option_id)
		choose.options.append(option)
	var after_a := StoryQuestDefinition.Step.new()
	after_a.only_after = &"a"
	after_a.keeps.assign([&"t.npc.a"])
	var after_b := StoryQuestDefinition.Step.new()
	after_b.only_after = &"b"
	after_b.keeps.assign([&"t.npc.b"])
	var last := StoryQuestDefinition.Step.new()
	last.keeps.assign([&"t.npc.all"])
	quest.steps.assign([choose, after_a, after_b, last])
	_check(kept_for(quest, 0, [&"", &"a"]).keys() == [&"t.npc.a", &"t.npc.all"], "option a: kept by its own later step and the common one: %s" % [kept_for(quest, 0, [&"", &"a"]).keys()])
	_check(kept_for(quest, 1, [&"a"]).keys() == [&"t.npc.a", &"t.npc.all"] and kept_for(quest, 2, [&"b"]).keys() == [&"t.npc.b", &"t.npc.all"], "a step on one way is not kept by the other's")
	_check(held_for(quest, 2, [&"b"]).keys() == ["t:b"] and held_for(quest, 3, [&""]).is_empty(), "held: the option the way waits for, not the other")
	# What reads a mark.
	_check(_mark_role({"text": "x", "mark": "m"}, "mark", ["questions", "answers"], "answers") == "read", "an answer's mark is read")
	_check(_mark_role({"name": "x", "mark": "m"}, "mark", ["dance", "steps"], "steps") == "read", "a dance step's mark is read")
	_check(_mark_role({"policy": "search", "mark": "m"}, "mark", ["landmarks"], "landmarks") == "read", "a searched landmark's mark is read")
	_check(_mark_role({"mark": "m"}, "mark", ["steps"], "steps") == "write", "an act step's mark is written")
	# Walked from data: a carried thing comes off its carrier's corpse; a gift rule needs the gift and
	# the giver's mark; an act's branch needs the marks it is gated by.
	var walked: Object = (get_script() as Script).new()
	var from := Source.new()
	from.origin = "t/npcs.json"
	walked._walk({"npcs": [{
		"id": String(MORTAL), "carry": [{"item": "t:carried"}],
		"accept_object": [{"item": "t:gift", "giver_mark": "t:given", "accept": true, "mark_giver": "t:thanked"}],
		"acts": [{"mark": "t:gate", "steps": [{"mark": "t:after"}]}],
	}]}, [] as Array[String], from)
	var carried: Array = walked._givers.get("t:carried", [])
	_check(carried.size() == 1 and carried[0].carrier == MORTAL, "a carried thing's giver is its carrier's corpse")
	_check(walked._hangs(_when(JournalEntryDefinition.When.ITEM, "t:carried"), catalog, none).is_empty(), "one who can be killed gives what they carry")
	var keeping: Dictionary[StringName, bool] = {MORTAL: true}
	_check(walked._hangs(_when(JournalEntryDefinition.When.ITEM, "t:carried"), catalog, keeping).contains("not killed"), "one kept (never killed) does not")
	var thanked: Array = walked._writers.get("t:thanked", [])
	_check(thanked.size() == 1 and thanked[0].needs_items.has("t:gift") and thanked[0].needs_marks.has("t:given"), "a gift rule needs the gift and the giver's mark")
	var after: Array = walked._writers.get("t:after", [])
	_check(after.size() == 1 and after[0].needs_marks.has("t:gate"), "an act's branch needs the mark it is gated by")
	walked._walk({"services": [{"id": "t.floor", "zone": "t.zone", "dance": {"steps": [{"name": "舞", "mark": "t:learned", "act": {"steps": [{"mark": "t:danced"}]}}]}}]}, [] as Array[String], from)
	var danced: Array = walked._writers.get("t:danced", [])
	_check(danced.size() == 1 and danced[0].needs_marks.has("t:learned"), "a dance step needs the mark of having learned it")
	# One who comes only when called hangs on the caller; called by another too, or standing there, not.
	walked._walk({"npcs": [{"id": String(MORTAL), "calls": [{"steps": [{"summon": "t.called"}]}]}]}, [] as Array[String], from)
	var world := Source.new()
	world.origin = "t/world.json"
	walked._walk({"spawns": [
		{"id": "t.called", "npc": "t.npc", "summoned": true, "cleared_mark": "t:called.down"},
		{"id": "t.standing", "npc": "t.npc", "cleared_mark": "t:standing.down"},
	]}, [] as Array[String], world)
	_check(walked._hangs(_when(JournalEntryDefinition.When.MARK, "t:called.down"), catalog, none).contains("t.called comes only when called by " + String(MORTAL)), "a spawn only a mortal calls hangs on them")
	_check(walked._hangs(_when(JournalEntryDefinition.When.MARK, "t:standing.down"), catalog, none).is_empty(), "one that stands there does not")
	walked._walk({"spawns": [{"id": "t.uncalled", "npc": "t.npc", "summoned": true, "cleared_mark": "t:uncalled.down"}]}, [] as Array[String], world)
	_check(walked._hangs(_when(JournalEntryDefinition.When.MARK, "t:uncalled.down"), catalog, none).contains("t.uncalled, whom nobody calls"), "a spawn nobody calls never comes")
	walked._walk({"services": [{"id": "t.act", "zone": "t.zone", "act": {"acts": [{"steps": [{"summon": "t.called"}]}]}}]}, [] as Array[String], world)
	_check(walked._hangs(_when(JournalEntryDefinition.When.MARK, "t:called.down"), catalog, none).is_empty(), "nor one the player's own act calls too")


## The conditions a writer waits on are read whole (each on made-up tables, in fresh copies of the
## check): a branch's and a step's `when` (all / any / at_least kept as trees, never one need per
## part), a spawn's `present` (an NPC's, a floor item's), a `cond`; and a heard topic hangs on what
## every one of its rules asks.
func _test_conditions_read(catalog: ContentCatalog) -> void:
	const MARK: int = JournalEntryDefinition.When.MARK
	var none: Dictionary[StringName, bool] = {}
	var mortal := Source.new()
	mortal.origin = "t"
	mortal.npc = MORTAL
	var anyone := Source.new()
	anyone.origin = "t"
	# A branch's when, a step's when, a spawn's present, a floor item's present: [what the record
	# writes or gives, the condition its writer waits on, whether it hangs on the mortal].
	var check: Object = (get_script() as Script).new()
	check._writers["t:mortal"] = [mortal]
	check._writers["t:open"] = [anyone]
	var named: Array = catalog.conditions().keys()
	var three: Array = [{"mark": "t:mortal"}, {"mark": "t:open"}, {"quest": "t#done"}]
	var from := Source.new()
	from.origin = "t/world.json"
	check._walk({
		"acts": [
			{"when": {"all": [{"mark": "t:mortal"}, {"zone": "t.zone"}]}, "steps": [{"mark": "t:w.all"}]},
			{"when": {"any": [{"mark": "t:mortal"}, {"phase": ["night"]}]}, "steps": [{"mark": "t:w.any"}]},
			{"when": {"at_least": {"n": 2, "of": three}}, "steps": [{"mark": "t:w.two"}]},
			{"when": {"at_least": {"n": 3, "of": three}}, "steps": [{"mark": "t:w.three"}]},
			{"steps": [{"say": "x"}, {"mark": "t:w.step", "when": {"mark": "t:mortal"}}, {"mark": "t:w.after"}]},
			{"when": {"cond": named[0] if not named.is_empty() else "t"}, "steps": [{"mark": "t:w.cond"}]},
		],
		"spawns": [{"id": "t.spawn", "npc": "t.npc", "present": {"mark": "t:mortal"}, "cleared_mark": "t:w.present"}],
		"item_spawns": [
			{"item": "t:floor.gated", "present": {"mark": "t:mortal"}},
			{"item": "t:floor.any", "present": {"any": [{"mark": "t:mortal"}, {"not": {"mark": "t:open"}}]}},
		],
	}, [] as Array[String], from)
	check.link_conditions(catalog)
	_check(check._failures.is_empty(), "the made-up conditions read: %s" % [check._failures])
	var rows: Array = [
		["t:w.all", "all(mark t:mortal, zone t.zone)", true],
		["t:w.any", "any(mark t:mortal, phase)", false],
		["t:w.two", "at_least 2(mark t:mortal, mark t:open, quest t#done)", false],
		["t:w.three", "at_least 3(mark t:mortal, mark t:open, quest t#done)", true],
		["t:w.step", "mark t:mortal", true],
		["t:w.after", "", false],
		["t:w.present", "mark t:mortal", true],
		["t:floor.gated", "mark t:mortal", true],
		["t:floor.any", "any(mark t:mortal, not(mark t:open))", false],
	]
	for row: Array in rows:
		var item: bool = String(row[0]).begins_with("t:floor")
		var sources: Array = (check._givers if item else check._writers).get(row[0], [])
		var shapes := PackedStringArray()
		if sources.size() == 1:
			for condition: JournalEntryDefinition in sources[0].needs_when:
				shapes.append(_shape(condition))
		_check(sources.size() == 1 and ", ".join(shapes) == row[1], "%s: its writer waits on %s: %s" % [row[0], row[1], shapes])
		var why: String = check._hangs(_when(JournalEntryDefinition.When.ITEM if item else MARK, row[0]), catalog, none)
		_check(why.contains(String(MORTAL)) == row[2], "%s %s on the mortal: %s" % [row[0], "hangs" if row[2] else "does not hang", why])
	var linked: Array = check._writers.get("t:w.cond", [])
	_check(not named.is_empty() and linked.size() == 1 and linked[0].needs_when[0].when != JournalEntryDefinition.When.COND, "a writer's cond is linked to the condition it names")
	# A condition it does not judge in a writer's when is reported (by the writer's file), not passed.
	var temp: Array[JournalEntryDefinition] = [_when(JournalEntryDefinition.When.TEMP, "t:temp")]
	check._writers["t:w.temp"] = [anyone.with_when(temp)]
	_check(not check._hangs(_when(MARK, "t:w.temp"), catalog, none).is_empty() and check._unjudged.any(func(each: String) -> bool: return each.begins_with("t: ") and each.contains("TEMP")), "an unknown condition in a writer's when is reported: %s" % [check._unjudged])
	# Presence: [the spawns of t.npc.x ([zone, present]), the zone asked, the condition, hangs].
	var presence: Array = [
		[[["t.a", {"mark": "t:mortal"}]], "", "mark t:mortal", true],
		[[["t.a", {"mark": "t:mortal"}], ["t.b", {}]], "", "", false],
		[[["t.a", {"mark": "t:mortal"}], ["t.b", {"mark": "t:open"}]], "", "any(mark t:mortal, mark t:open)", false],
		[[["t.a", {"mark": "t:mortal"}], ["t.b", {}]], "t.a", "mark t:mortal", true],
	]
	for row: Array in presence:
		var spawns: Array[NpcSpawnDefinition] = []
		for made: Array in row[0]:
			var spawn := NpcSpawnDefinition.new(&"t.spawn", &"t.npc.x", &"t.map", StringName(made[0]), [] as Array[StringName], 0, "native", 0, NpcSpawnDefinition.InitialSpawnPolicy.INITIAL_ONLY)
			spawns.append(spawn.with_presence(check._read_condition({"present": made[1]}, "present", "t") if not made[1].is_empty() else null, null))
		check._spawns = spawns
		check._spawns_of.clear()
		var shape: String = _shape(spawn_presence(&"t.npc.x", StringName(row[1]), spawns))
		var why: String = check._presence_hangs(&"t.npc.x", StringName(row[1]), catalog, none, "t")
		_check(shape == row[2] and why.contains(String(MORTAL)) == row[3], "t.npc.x in %s is there when %s (%s): %s / %s" % [row[1], row[2], "hangs" if row[3] else "open", shape, why])
	check._spawns = [check._spawns[0]]
	check._spawns_of.clear()
	var writer: Source = anyone.with_gate(&"t.npc.x")
	_check(check._fragile_need(writer, catalog, none).contains("t.npc.x is there only when"), "a writer gated by one there only when a mortal's mark holds hangs")
	writer = anyone.with_npc(&"t.npc.x", "t")
	_check(check._fragile_need(writer, catalog, none).contains("t.npc.x is there only when"), "a writer NPC there only when a mortal's mark holds hangs")
	# Heard: [topic, what hearing it asks, hangs on the mortal].
	var rule := func(marks: Array, carries: String) -> NpcInquiryRule:
		var made := NpcInquiryRule.new()
		made.asker_marks.assign(marks)
		made.asker_carries = carries
		return made
	var rules: Dictionary[String, Array] = {
		"gated": [rule.call(["t:mortal"], ""), rule.call([], "t:mortal_item")],
		"open": [rule.call(["t:mortal"], ""), rule.call([], "")],
		"either": [rule.call(["t:mortal"], ""), rule.call(["t:open"], "")],
		"both": [rule.call(["t:mortal", "t:open"], "")],
	}
	var lines: Dictionary[String, PackedStringArray] = {"plain": PackedStringArray(["x"]), "listed": PackedStringArray(["x"])}
	var no_marks: Dictionary[String, Array] = {}
	var listed: Dictionary[String, Array] = {"listed": ["t:mortal"]}
	var talk: NpcTalk = NpcTalk.new(lines).with_actions(no_marks, rules, no_marks).with_listed_marks(listed)
	check._givers["t:mortal_item"] = [mortal]
	var heard: Array = [
		["plain", "", false],
		["gated", "any(mark t:mortal, item t:mortal_item)", true],
		["open", "", false],
		["either", "any(mark t:mortal, mark t:open)", false],
		["both", "all(mark t:mortal, mark t:open)", true],
		["listed", "mark t:mortal", true],
	]
	for row: Array in heard:
		var shape: String = _shape(heard_condition(talk, row[0]))
		var why: String = check._talk_hangs(talk, row[0], "t.npc", catalog, none, "t")
		_check(shape == row[1] and why.contains(String(MORTAL)) == row[2], "heard 「%s」 asks %s (%s): %s / %s" % [row[0], row[1], "hangs" if row[2] else "open", shape, why])


## A condition tree written out: "all(mark m, any(zone z, phase))", "at_least 2(…)".
static func _shape(condition: JournalEntryDefinition) -> String:
	if condition == null:
		return ""
	var name: String = String(JournalEntryDefinition.When.keys()[condition.when]).to_lower()
	if condition.parts.is_empty():
		return name if condition.key.is_empty() else "%s %s" % [name, condition.key]
	var parts := PackedStringArray()
	for part: JournalEntryDefinition in condition.parts:
		parts.append(_shape(part))
	var amount: String = " %d" % condition.amount if condition.when == JournalEntryDefinition.When.AT_LEAST else ""
	return "%s%s(%s)" % [name, amount, ", ".join(parts)]


static func _when(kind: int, key: String) -> JournalEntryDefinition:
	var condition := JournalEntryDefinition.new()
	condition.when = kind
	condition.key = key
	return condition


## Reads every data file under `root` into the writer and reader tables.
func scan(root: String) -> void:
	_writers.clear()
	_readers.clear()
	_givers.clear()
	_callers.clear()
	_leavers.clear()
	for path: String in _json_files(root):
		var text: String = FileAccess.get_file_as_string(path)
		var data: Variant = JSON.parse_string(text)
		if data == null:
			_failures.append("story reach: %s does not parse" % path)
			continue
		var source := Source.new()
		source.origin = path.trim_prefix(root + "/")
		_walk(data, [], source)


## Makes each `cond` a writer's condition names the condition it names (data/story/conditions.json),
## as the catalog builder does; a name it cannot link is a failure.
func link_conditions(catalog: ContentCatalog) -> void:
	var errors: Array[String] = []
	JournalEntryDefinition.link_named(catalog.conditions(), errors)
	for error: String in errors:
		_failures.append("story reach: " + error)


## `record[field]` (a branch's or a step's `when`, a spawn's `present`) read as the game reads it
## (JournalEntryDefinition.read_when: the whole tree, its all / any / at_least / not kept), or null
## when it is no object; one that does not read is a failure.
func _read_condition(record: Dictionary, field: String, origin: String) -> JournalEntryDefinition:
	if not record.get(field) is Dictionary:
		return null
	var errors: Array[String] = []
	var condition := JournalEntryDefinition.new()
	JournalEntryDefinition.read_when(ContentRecordReader.new(record, origin, errors), condition, field)
	if not errors.is_empty():
		_failures.append("story reach: %s.%s does not read as a condition: %s" % [origin, field, errors])
		return null
	return condition


## "<mark> is read (<where>) and nothing writes it" for each such mark, sorted.
func unwritten() -> Array[String]:
	# SparLadder.enter and win write exactly these marks, derived from the authored rungs.
	var code_marks: Array[String] = []
	for rung: SparLadder.Rung in GameContent.catalog().ladder.rungs:
		code_marks.append_array([rung.invitation(), rung.victory(), rung.ranked()])
	# A family's question (练功 四) keeps its three marks from code as each is told: TeacherService
	# the asking, CombatEncounterCoordinator the answer and the echo.
	for question: FamilyQuestion in GameContent.catalog().questions():
		code_marks.append_array([question.asked_mark, question.answered_mark, question.echoed_mark])
	var problems: Array[String] = []
	var marks: Array = _readers.keys()
	marks.sort()
	for mark: String in marks:
		if _writers.has(mark) or code_marks.has(mark) or CODE_MARKS.has(mark) or NEVER_WRITTEN.has(mark) or CODE_PREFIXES.any(func(prefix: String) -> bool: return mark.begins_with(prefix)):
			continue
		var where: PackedStringArray = PackedStringArray()
		for origin: String in _readers[mark].slice(0, 3):
			where.append(origin)
		problems.append("「%s」 is read (%s) and nothing writes it" % [mark, ", ".join(where)])
	return problems


## "<quest>/<step>[/<option>]: …" for each main-story or faction step whose doing hangs on one
## who can be killed for good.
func hanging_steps(catalog: ContentCatalog) -> Array[String]:
	var problems: Array[String] = []
	_unjudged.clear()
	for quest: StoryQuestDefinition in catalog.story_quests():
		if quest.line != StoryQuestDefinition.LINE_MAIN and quest.line != StoryQuestDefinition.LINE_FACTION:
			continue
		for index: int in quest.steps.size():
			var step: StoryQuestDefinition.Step = quest.steps[index]
			var where: String = "%s/%s" % [quest.quest_id, step.step_id]
			_held = held_for(quest, index, [step.only_after])
			if not step.is_branch():
				var why: String = _hangs(step.condition, catalog, kept_for(quest, index, [step.only_after]), where)
				if not why.is_empty():
					problems.append("%s hangs on one who can be killed for good: %s" % [where, why])
				continue
			# A branch is stuck only when no option is left (one way closed by a killing is a choice made).
			var whys: PackedStringArray = PackedStringArray()
			for option: StoryQuestDefinition.Option in step.options:
				var why: String = _hangs(option.condition, catalog, kept_for(quest, index, [step.only_after, option.option_id]), "%s/%s" % [where, option.option_id])
				if why.is_empty():
					whys.clear()
					break
				whys.append("%s: %s" % [option.option_id, why])
			if not whys.is_empty():
				problems.append("%s hangs on one who can be killed for good: %s" % [where, "; ".join(whys)])
	_held = {}
	problems.append_array(_unjudged)
	return problems


## The marks held by the time the step at `index` of `quest` waits: those that did the earlier steps
## on its way (a plain step's marks; of a branch, the option `ways` names: the one it waits for).
static func held_for(quest: StoryQuestDefinition, index: int, ways: Array) -> Dictionary[String, bool]:
	var held: Dictionary[String, bool] = {}
	for earlier: int in range(index - 1, -1, -1):
		var step: StoryQuestDefinition.Step = quest.steps[earlier]
		if not step.only_after.is_empty() and not ways.has(step.only_after):
			continue
		if not step.is_branch():
			_held_marks(step.condition, held)
			continue
		for option: StoryQuestDefinition.Option in step.options:
			if ways.has(option.option_id):
				_held_marks(option.condition, held)
	return held


static func _held_marks(condition: JournalEntryDefinition, held: Dictionary[String, bool]) -> void:
	if condition == null:
		return
	if condition.when == JournalEntryDefinition.When.MARK:
		held[condition.key] = true
	elif condition.when == JournalEntryDefinition.When.ALL:
		for part: JournalEntryDefinition in condition.parts:
			_held_marks(part, held)


## The people kept while the step at `index` of `quest` waits: its own `keeps` and those of the
## later steps on its way — waiting for no option (`only_after` ""), or for one of `ways` (the option
## the step itself waits for; the branch's option being judged). A later step waiting for another
## option keeps nobody on this way (StoryKeeps: its keeps lapse when that option was not taken).
static func kept_for(quest: StoryQuestDefinition, index: int, ways: Array) -> Dictionary[StringName, bool]:
	var kept: Dictionary[StringName, bool] = {}
	for later: int in range(index, quest.steps.size()):
		var step: StoryQuestDefinition.Step = quest.steps[later]
		if later != index and not step.only_after.is_empty() and not ways.has(step.only_after):
			continue
		for npc_id: StringName in step.keeps:
			kept[npc_id] = true
	return kept


## Why `condition` cannot be done once someone is killed ("" when it always can). `where`: the step
## (or option) judged, named when the condition is one the check does not know.
func _hangs(condition: JournalEntryDefinition, catalog: ContentCatalog, kept: Dictionary[StringName, bool], where: String = "") -> String:
	if condition == null:
		return ""
	match condition.when:
		JournalEntryDefinition.When.ALL:
			for part: JournalEntryDefinition in condition.parts:
				var why: String = _hangs(part, catalog, kept, where)
				if not why.is_empty():
					return why
			return ""
		JournalEntryDefinition.When.ANY, JournalEntryDefinition.When.AT_LEAST:
			# ANY wants one part doable, AT_LEAST its amount. Every part is judged (an unknown one is
			# reported even when another part would do).
			var wanted: int = 1 if condition.when == JournalEntryDefinition.When.ANY else condition.amount
			var doable: int = 0
			var whys: PackedStringArray = PackedStringArray()
			for part: JournalEntryDefinition in condition.parts:
				var why: String = _hangs(part, catalog, kept, where)
				if why.is_empty():
					doable += 1
				else:
					whys.append(why)
			return "" if doable >= wanted else " / ".join(whys)
		JournalEntryDefinition.When.HEARD, JournalEntryDefinition.When.SEEN, JournalEntryDefinition.When.CHAT:
			var npc_id := StringName(condition.key)
			if not _sturdy(npc_id, &"", catalog, kept):
				return "heard %s" % npc_id
			var absent: String = _presence_hangs(npc_id, &"", catalog, kept, where)
			if not absent.is_empty():
				return absent
			if condition.when != JournalEntryDefinition.When.HEARD:
				return ""
			# Heard only once answered: a topic every rule of which asks a mark (an item) hangs on it.
			var npc: NpcDefinition = catalog.npc(npc_id)
			return "" if npc == null else _talk_hangs(npc.talk(), condition.topic, String(npc_id), catalog, kept, where)
		JournalEntryDefinition.When.MARK:
			return _mark_hangs(condition.key, catalog, kept)
		JournalEntryDefinition.When.ITEM, JournalEntryDefinition.When.WEARING:
			return _item_hangs(condition.key, catalog, kept)
	if ALWAYS_DOABLE.has(condition.when):
		return ""
	var unjudged: String = "%s: a condition the check cannot judge (%s %s): teach story_reach_test it" % [where, JournalEntryDefinition.When.keys()[condition.when], condition.key]
	if not _unjudged.has(unjudged):
		_unjudged.append(unjudged)
	return "a condition the check cannot judge"


## Why the mark `mark` cannot be written once someone is killed ("" when it always can).
func _mark_hangs(mark: String, catalog: ContentCatalog, kept: Dictionary[StringName, bool]) -> String:
	if _held.has(mark):
		return ""  # an earlier step on the way was done by it
	var sources: Array = _writers.get(mark, [])
	if sources.is_empty():
		return ""  # unwritten() says so (or the code writes it)
	return _sources_hang("mark:" + mark, "「%s」 only by" % mark, sources, catalog, kept)


## Why the item `item` (an id or an alias) cannot be had once someone is killed ("" when it always can).
func _item_hangs(item: String, catalog: ContentCatalog, kept: Dictionary[StringName, bool]) -> String:
	var sources: Array = []
	for id: String in item_ids(item, catalog):
		sources.append_array(_givers.get(id, []))
	if sources.is_empty():
		return "nothing gives the item %s" % item
	return _sources_hang("item:" + item, "the item %s only from" % item, sources, catalog, kept)


## "" when one of `sources` needs nothing a killing takes away; else `label` and what each needs.
func _sources_hang(judging: String, label: String, sources: Array, catalog: ContentCatalog, kept: Dictionary[StringName, bool]) -> String:
	var met: Variant = _met(judging, judging)
	if met != null:
		return met
	var outer: int = _begin(judging)
	var needs: PackedStringArray = PackedStringArray()
	for source: Source in sources:
		var fragile: String = _fragile_need(source, catalog, kept)
		if fragile.is_empty():
			needs.clear()
			break
		needs.append("%s (%s)" % [fragile, source.origin])
	return _end(judging, judging, "" if needs.is_empty() else "%s %s" % [label, ", ".join(needs)], outer)


## The answer to `judging` when it is in hand: a ring (asked while it is being judged), or judged
## already on this condition's way (as `settled`); null when it is still to judge.
func _met(judging: String, settled: String) -> Variant:
	if _judging.is_empty():
		_settled.clear()
	if _judging.has(judging):
		_ring = mini(_ring, _judging[judging])
		return "%s again (a ring)" % judging
	return _settled.get(settled)


## Starts judging `judging`; what _end() needs back.
func _begin(judging: String) -> int:
	var outer: int = _ring
	_judging[judging] = _judging.size()
	_ring = NO_RING
	return outer


## `why` judged for `judging`, kept as `settled` unless it stands only for the way it was asked on.
func _end(judging: String, settled: String, why: String, outer: int) -> String:
	var depth: int = _judging[judging]
	_judging.erase(judging)
	if why.is_empty() or _ring >= depth:
		_settled[settled] = why
	_ring = mini(outer, NO_RING if _ring >= depth else _ring)
	return why


## The item definitions `item` names: an alias or a name names every item that has it; anything else
## is an id (given under that id, or by nothing).
static func item_ids(item: String, catalog: ContentCatalog) -> Array[String]:
	var ids: Array[String] = []
	if catalog.item(StringName(item)) == null:
		for definition: ItemContentDefinition in catalog.items():
			if definition.aliases().has(item) or definition.display_name == item:
				ids.append(String(definition.item_definition_id))
	if ids.is_empty():
		ids.append(item)
	return ids


## What `source` needs that a killing can take away for good — one standing, or a mark or an item
## its rule asks for that only such a one writes or gives — or "".
func _fragile_need(source: Source, catalog: ContentCatalog, kept: Dictionary[StringName, bool]) -> String:
	if not source.carrier.is_empty():
		# Off the corpse of one who is never killed (or kept, knocked down, while the step waits): never.
		var carrier: NpcDefinition = catalog.npc(source.carrier)
		if carrier == null or kept.has(source.carrier) or carrier.dealings().is_fight_deferred() or carrier.spar_only():
			return "carried by %s, who is not killed" % source.carrier
		var away: String = _presence_hangs(source.carrier, &"", catalog, kept, source.origin)
		if not away.is_empty():
			return away
	if not source.summoned.is_empty():
		if not _callers.has(String(source.summoned)):
			return "%s, whom nobody calls" % source.summoned
		var uncalled: String = _sources_hang("call:" + String(source.summoned), "%s comes only when called by" % source.summoned, _callers.get(String(source.summoned), []), catalog, kept)
		if not uncalled.is_empty():
			return uncalled
	if not source.npc.is_empty():
		var absent: String = _presence_hangs(source.npc, &"", catalog, kept, source.origin)
		if not absent.is_empty():
			return absent
		if not _sturdy(source.npc, &"", catalog, kept, source.needs_marks):
			return String(source.npc)
	for npc_id: StringName in source.gates:
		if npc_id == source.npc:
			continue
		var absent: String = _presence_hangs(npc_id, source.zone, catalog, kept, source.origin)
		if not absent.is_empty():
			return absent
		if not _sturdy(npc_id, source.zone, catalog, kept, source.needs_marks):
			return String(npc_id)
	for condition: JournalEntryDefinition in source.needs_when:
		var why: String = _hangs(condition, catalog, kept, source.origin)
		if not why.is_empty():
			return "it waits on: " + why
	for mark: String in source.needs_marks:
		var why: String = _mark_hangs(mark, catalog, kept)
		if not why.is_empty():
			return "it needs a mark: " + why
	for item: String in source.needs_items:
		var why: String = _item_hangs(item, catalog, kept)
		if not why.is_empty():
			return "it needs an item: " + why
	return ""


## Whether the NPC `npc_id` (the one of them in `zone_id`, unless "") is always there when wanted:
## never killed (fight_deferred, spar_only, kept by the step) or made anew by a room reset. `asked`: the
## marks one who needs them holds by then (one kept only until something happened, `kept_when`, is
## there for whoever does not hold that yet).
static func _sturdy(npc_id: StringName, zone_id: StringName, catalog: ContentCatalog, kept: Dictionary[StringName, bool], asked: Array[String] = []) -> bool:
	var npc: NpcDefinition = catalog.npc(npc_id)
	if npc == null:
		return false
	# always_kept (DECISIONS「总是只能击倒」): knocked down, never killed, whatever step is waiting (StoryKeeps.keeps).
	if kept.has(npc_id) or npc.dealings().is_fight_deferred() or npc.spar_only() or (npc.hooks() != null and npc.hooks().always_kept):
		return true
	if npc.hooks() != null and npc.hooks().kept_when != null:
		var asker := CharacterState.new()
		for mark: String in asked:
			asker.marks[mark] = 1
		if JournalLog.holds(npc.hooks().kept_when, asker, {}, {}):
			return true
	for spawn: NpcSpawnDefinition in catalog.spawns():
		if spawn.npc_definition_id != npc_id or (not zone_id.is_empty() and spawn.zone_id != zone_id):
			continue
		if spawn.remade_by_reset():
			return true
	return false


## When the NPC `npc_id` (the one of them in `zone_id`, unless "") is on its map at all: null when
## one of its spawns among `spawns` has no `present` (or it has no spawn: made by a scene); else the
## one spawn's `present`, or an `any` of them (NpcSpawnDefinition.present: off the stage, not there).
static func spawn_presence(npc_id: StringName, zone_id: StringName, spawns: Array) -> JournalEntryDefinition:
	var presents: Array[JournalEntryDefinition] = []
	for spawn: NpcSpawnDefinition in spawns:
		if spawn.npc_definition_id != npc_id or (not zone_id.is_empty() and spawn.zone_id != zone_id):
			continue
		if spawn.present == null:
			return null
		presents.append(spawn.present)
	if presents.size() <= 1:
		return null if presents.is_empty() else presents[0]
	var any: JournalEntryDefinition = _when(JournalEntryDefinition.When.ANY, "")
	any.parts.assign(presents)
	return any


## Why the NPC `npc_id` (in `zone_id`, unless "") is never there once someone is killed: its spawns'
## `present` hangs ("" when it does not, or nothing asks it).
func _presence_hangs(npc_id: StringName, zone_id: StringName, catalog: ContentCatalog, kept: Dictionary[StringName, bool], where: String) -> String:
	if not _spawns is Array:
		_spawns = catalog.spawns()
	if not _spawns_of.has(npc_id):
		_spawns_of[npc_id] = (_spawns as Array).filter(func(spawn: NpcSpawnDefinition) -> bool: return spawn.npc_definition_id == npc_id)
	var present: JournalEntryDefinition = spawn_presence(npc_id, zone_id, _spawns_of[npc_id])
	if present == null:
		return ""
	var judging: String = "present:" + String(npc_id)
	var settled: String = "%s:%s" % [judging, zone_id]
	var met: Variant = _met(judging, settled)
	if met != null:
		return met
	var outer: int = _begin(judging)
	var why: String = _hangs(present, catalog, kept, where)
	return _end(judging, settled, "" if why.is_empty() else "%s is there only when: %s" % [npc_id, why], outer)


## What one asking `talk` about `topic` must hold to be answered (heard): null for a topic answered
## to all (its lines; one of its rules asks nothing); else, kept as a tree, every mark its
## `listed_marks` names and an `any` over its rules, each the `all` of its asker_marks and
## asker_carries (NpcInquiry.answer: a rules topic is answered only when a rule matches).
static func heard_condition(talk: NpcTalk, topic: String) -> JournalEntryDefinition:
	var needs: Array[JournalEntryDefinition] = []
	# TEST reads the topic's list condition (NpcTalk.listed_for() asks it of the marks held).
	for mark: Variant in talk._listed_marks.get(topic, []):
		needs.append(_when(JournalEntryDefinition.When.MARK, mark))
	var listed_any: Array[JournalEntryDefinition] = []
	for mark: Variant in talk._listed_any.get(topic, []):
		listed_any.append(_when(JournalEntryDefinition.When.MARK, mark))
	if not listed_any.is_empty():
		needs.append(_joined(JournalEntryDefinition.When.ANY, listed_any))
	if not talk.has_answer(topic):
		var ways: Array[JournalEntryDefinition] = []
		for rule: NpcInquiryRule in talk.inquiry_rules(topic):
			var asks: Array[JournalEntryDefinition] = []
			for mark: String in rule.asker_marks:
				asks.append(_when(JournalEntryDefinition.When.MARK, mark))
			if not rule.asker_carries.is_empty():
				asks.append(_when(JournalEntryDefinition.When.ITEM, rule.asker_carries))
			if asks.is_empty():
				ways.clear()
				break
			ways.append(_joined(JournalEntryDefinition.When.ALL, asks))
		if not ways.is_empty():
			needs.append(_joined(JournalEntryDefinition.When.ANY, ways))
	return null if needs.is_empty() else _joined(JournalEntryDefinition.When.ALL, needs)


## Why `topic` of `talk` (the NPC `npc_id`) is never answered once someone is killed, or "".
func _talk_hangs(talk: NpcTalk, topic: String, npc_id: String, catalog: ContentCatalog, kept: Dictionary[StringName, bool], where: String) -> String:
	var asks: JournalEntryDefinition = heard_condition(talk, topic)
	if asks == null:
		return ""
	var why: String = _hangs(asks, catalog, kept, where)
	return "" if why.is_empty() else "%s answers 「%s」 only to one who holds: %s" % [npc_id, topic, why]


## The one part itself, or `kind` (ALL / ANY) joining `parts`.
static func _joined(kind: int, parts: Array[JournalEntryDefinition]) -> JournalEntryDefinition:
	if parts.size() == 1:
		return parts[0]
	var joined: JournalEntryDefinition = _when(kind, "")
	joined.parts.assign(parts)
	return joined


func _walk(value: Variant, path: Array[String], source: Source) -> void:
	if value is Array:
		var steps: bool = not path.is_empty() and path[-1] in ["steps", "true", "false"]
		var first_answers: bool = is_first_match_list(path)
		var before: Array[Dictionary] = []
		var unless: Array[Dictionary] = []
		var running: Source = source
		if steps:
			_note_leaving(value, source.npc)
		for element: Variant in value:
			if steps and element is Dictionary and element.get("by") is String:
				running = running.with_gate(StringName(element["by"]), element.has("when"))
			_walk(element, path, running if before.is_empty() and unless.is_empty() else running.with_behind(before, unless))
			if first_answers and element is Dictionary:
				var item: String = element.get("item", "") if path[-1] == "accept_object" else ""
				var held: Array[String] = []
				var lacking: Array[String] = []
				var rule: Dictionary = element.duplicate()
				rule.erase("when")
				if not asks_only_marks(rule, held, lacking):
					continue
				if element.has("when"):
					# Its condition met by marks alone: each way to meet it answers every time too.
					if lacking.is_empty():
						for marks: Array in ways_met(_read_condition(element, "when", source.origin)):
							before.append({"marks": held + marks, "item": item})
				elif lacking.is_empty() and not held.is_empty():
					before.append({"marks": held, "item": item})
				elif held.is_empty() and not lacking.is_empty():
					unless.append({"marks": lacking, "item": item})
		return
	if not value is Dictionary:
		return
	var record: Dictionary = value
	var here: Source = source
	var last: String = "" if path.is_empty() else path[-1]
	# An NPC's record: what it says and does is its own.
	if path == ["npcs"] and record.get("id") is String and source.origin.ends_with("npcs.json"):
		here = source.with_npc(StringName(record["id"]), "%s:%s" % [source.origin.get_slice(":", 0), record["id"]])
	# A world service (an act, a landmark …) in a room.
	elif path.size() == 1 and record.get("id") is String and record.get("zone") is String:
		here = source.with_zone(StringName(record["zone"]), "%s:%s" % [source.origin.get_slice(":", 0), record["id"]])
	if last == "spawns" and record.get("summoned", false) and record.get("id") is String:
		here = here._copy()
		here.summoned = StringName(record["id"])
	elif last == "reward" and path[0] == "quests":
		here = here._copy()
		here.quest_reward = true
	# An act's branch for one standing there.
	if record.get("present") is String:
		here = here.with_gate(StringName(record["present"]))
	elif record.get("present") is Array and record.has("steps"):
		for npc_id: Variant in record["present"]:
			if npc_id is String:
				here = here.with_gate(StringName(npc_id))
	# A topic asked only once it is listed (NpcTalk.listed_for).
	if path.size() > 1 and path[-2] == "inquiry":
		here = here.with_needs(_strings(record.get("listed_marks")), [])
		var listed: Array[JournalEntryDefinition] = []
		for mark: Variant in _strings(record.get("listed_any")):
			listed.append(_when(JournalEntryDefinition.When.MARK, mark))
		if not listed.is_empty():
			here = here.with_when([_joined(JournalEntryDefinition.When.ANY, listed)] as Array[JournalEntryDefinition])
	# What the rule (the branch) asks of the one doing it.
	var need_marks: Array = []
	var need_items: Array = []
	for key: String in NEED_MARK_KEYS:
		need_marks.append_array(_strings(record.get(key)))
	for key: String in NEED_ITEM_KEYS:
		need_items.append_array(_strings(record.get(key)))
	# A gift rule (accept_object) wants the thing given and the giver's marks.
	if last == "accept_object":
		need_items.append_array(_strings(record.get("item")))
		need_items.append_array(_strings(record.get("giver_carries")))
		need_marks.append_array(_strings(record.get("giver_mark")))
		need_marks.append_array(_strings(record.get("giver_marks")))
	# An act's branch gated by marks the player holds (`mark`, `marks` beside its `steps`).
	if record.has("steps"):
		need_marks.append_array(_strings(record.get("mark")))
		need_marks.append_array(_strings(record.get("marks")))
	# A dance step is danced by one who has its mark.
	if path.slice(-2) == ["dance", "steps"]:
		need_marks.append_array(_strings(record.get("mark")))
	if not need_marks.is_empty() or not need_items.is_empty():
		here = here.with_needs(need_marks, need_items)
	var lacks: Array = []
	for key: String in LACK_MARK_KEYS:
		lacks.append_array(_strings(record.get(key)))
	if not lacks.is_empty():
		here = here._copy()
		here.lacks_marks.append_array(lacks)
	# What the rule (the branch, the step, a watch …) waits on (`when`), and when the spawn (a floor
	# item's, an NPC's) is on the stage (`present`): each a tree, judged whole (_hangs).
	var conditions: Array[JournalEntryDefinition] = []
	for field: String in ["when", "present"]:
		var condition: JournalEntryDefinition = _read_condition(record, field, here.origin)
		if condition != null:
			conditions.append(condition)
	if not conditions.is_empty():
		here = here.with_when(conditions)
	if record.get("leaves") is bool and record["leaves"]:
		_note_leaver(here.npc, _strings(record.get("mark_asker")) + _strings(record.get("marks_asker")))
	var anyone := Source.new()
	anyone.origin = here.origin
	anyone.needs_when = conditions
	if STURDY_GIVE_PARENTS.has(last) and record.get("item") is String:
		# What an NPC carries comes off their corpse: given only by one who can be killed.
		var giver: Source = anyone
		if last == "carry" and not here.npc.is_empty():
			giver = Source.new()
			giver.origin = here.origin
			giver.carrier = here.npc
			giver.needs_when = conditions
		_note(_givers, record["item"], giver)
	for key: Variant in record:
		var child: Variant = record[key]
		var name: String = str(key)
		if name == "summon":
			_note(_callers, child, here)
		elif name == "unmark":
			for mark: String in _strings(child):
				_taken_back[mark] = true
		if GIVE_KEYS.has(name):
			_note(_givers, child, here)
		elif STURDY_GIVE_KEYS.has(name):
			_note(_givers, child, anyone)
		if WRITE_KEYS.has(name):
			_note(_writers, child, _scene_source(record, here) if name == "scene_mark" else here)
		elif READ_KEYS.has(name):
			_note(_readers, child, here.origin)
		elif name == "any" and last == "answers":
			_note(_readers, child, here.origin)
		elif name == "mark" or name == "marks":
			match _mark_role(record, name, path, last):
				"write":
					_note(_writers, child, here)
				"read":
					_note(_readers, child, here.origin)
		if child is Dictionary or child is Array:
			var deeper: Array[String] = path.duplicate()
			deeper.append(name)
			_walk(child, deeper, here)


## Notes who walks out for good in `steps` (an act's: `own` says and does what no `by` gives to another),
## with the marks those write whatever else is so.
func _note_leaving(steps: Array, own: StringName) -> void:
	var marks: Array = []
	for step: Variant in steps:
		if step is Dictionary and not step.has("when"):
			marks.append_array(_strings(step.get("mark")))
	var speaker: StringName = own
	for step: Variant in steps:
		if not step is Dictionary:
			continue
		if step.get("by") is String:
			speaker = StringName(step["by"])
		if step.has("leave") and not step.has("when"):
			_note_leaver(StringName(step["leave"]) if step["leave"] is String else speaker, marks)


func _note_leaver(npc_id: StringName, marks: Array) -> void:
	if not npc_id.is_empty() and not marks.is_empty():
		_leavers.get_or_add(npc_id, []).append(marks)


## Who writes an NPC's `scene_mark`: they, once the scene has played: what its first call asks.
func _scene_source(record: Dictionary, source: Source) -> Source:
	if not record.get("calls") is Array:
		return source
	for call: Variant in record["calls"]:
		if call is Dictionary and call.get("scene", false):
			var asked: Source = source.with_needs(_strings(call.get("mark")) + _strings(call.get("marks")), [])
			var condition: JournalEntryDefinition = _read_condition(call, "when", source.origin)
			return asked if condition == null else asked.with_when([condition] as Array[JournalEntryDefinition])
	return source


## Whether the array at `path` is asked in order and only its first match answers: a topic's rules
## (NpcInquiry.answer), an act's branches, the gifts an NPC takes.
static func is_first_match_list(path: Array[String]) -> bool:
	return not path.is_empty() and (path[-1] == "acts" or path[-1] == "accept_object" or (path[-1] == "rules" and path.has("inquiry")))


## Whether `rule` of such a list asks nothing but marks: those to hold into `held`, those not to into
## `lacking`. It answers whoever fits every time, and the rules after it never do. False when it asks
## something besides, that may or may not be so (a flag, the hour, something carried).
static func asks_only_marks(rule: Dictionary, held: Array[String], lacking: Array[String]) -> bool:
	const HELD: Array[String] = ["asker_marks", "giver_mark", "giver_marks"]
	const LACKING: Array[String] = ["asker_lacks", "unless_giver_mark", "giver_lacks", "not_mark"]
	const ASKS: Array[String] = ["when", "present", "present_in", "carries", "wears", "phase", "temp", "room", "exists", "at_least",
		"thirsty", "after_nights", "ghost", "sees_ghosts", "npc_flag", "chance", "gender", "per_below", "item_alias", "item_name",
		"item_master", "liquid", "liquid_remaining_at_most"]
	const ASKS_PREFIXES: Array[String] = ["asker_", "giver_", "unless_", "not_", "kar_", "value_"]
	for key: String in rule:
		if HELD.has(key) or (rule.has("steps") and (key == "mark" or key == "marks")):
			held.append_array(_strings(rule[key]))
		elif LACKING.has(key):
			lacking.append_array(_strings(rule[key]))
		elif ASKS.has(key) or ASKS_PREFIXES.any(func(prefix: String) -> bool: return key.begins_with(prefix)):
			return false
	return true


## The sets of marks each of which alone meets `condition`, whatever else is so: a mark; each of an
## `any`'s; an `all`'s, all of its parts' (none when a part asks something but a mark).
static func ways_met(condition: JournalEntryDefinition) -> Array[Array]:
	var sets: Array[Array] = []
	if condition == null:
		return sets
	match condition.when:
		JournalEntryDefinition.When.MARK:
			sets.append([condition.key])
		JournalEntryDefinition.When.ANY:
			for part: JournalEntryDefinition in condition.parts:
				sets.append_array(ways_met(part))
		JournalEntryDefinition.When.ALL:
			var all: Array = []
			for part: JournalEntryDefinition in condition.parts:
				var ways: Array[Array] = ways_met(part)
				if ways.is_empty():
					return sets
				all.append_array(ways[0])
			sets.append(all)
	return sets


## Whether a `mark` / `marks` in `record` writes ("write"), reads ("read") or labels ("": a
## picture's glyph). A question's answer reads its marks (ScriptedAct.Answer.is_true: the true
## answer is the one the player's marks bear out); so do a dance step (danced by one who has its
## mark) and a searched landmark (policy search: searched by one who has it).
static func _mark_role(record: Dictionary, name: String, path: Array[String], last: String) -> String:
	if not (record[name] is String or record[name] is Array):
		return ""
	if path.has("draw"):
		return ""
	if last == "answers" or path.slice(-2) == ["dance", "steps"] or record.get("policy") == "search":
		return "read"
	if name == "marks" and last == "reward":
		return "write"
	if last in ["steps", "true", "false"] and not record.has("steps"):
		return "write"
	# A fight chant's line (NpcHooks.fight_chant, 步玄 A) sets its mark as it is said.
	if path.slice(-2) == ["fight_chant", "stages"]:
		return "write"
	if WRITE_PARENTS.has(last):
		return "write"
	# A year's row (pacing.json): the player who comes to that age is left its mark
	# (PlayerAging.marks_due; DECISIONS「师娘线修补一」成年看年龄).
	if last == "player_age_by_exp":
		return "write"
	if CONDITION_PARENTS.has(last) or record.has("steps"):
		return "read"
	return "read"


static func _strings(value: Variant) -> Array:
	if value is String:
		return [value]
	if value is Array:
		return value.filter(func(each: Variant) -> bool: return each is String)
	return []


func _note(table: Dictionary[String, Array], value: Variant, what: Variant) -> void:
	var marks: Array = []
	if value is String:
		marks = [value]
	elif value is Array:
		marks = value.filter(func(each: Variant) -> bool: return each is String)
	for mark: String in marks:
		if not table.has(mark):
			table[mark] = []
		table[mark].append(what)


static func _json_files(root: String) -> Array[String]:
	var files: Array[String] = []
	var dir: DirAccess = DirAccess.open(root)
	if dir == null:
		return files
	for name: String in dir.get_directories():
		if name == "voxel":
			continue
		files.append_array(_json_files(root.path_join(name)))
	for name: String in dir.get_files():
		if name.ends_with(".json") and name != "item_looks.json":
			files.append(root.path_join(name))
	return files


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("story reach: " + label)
