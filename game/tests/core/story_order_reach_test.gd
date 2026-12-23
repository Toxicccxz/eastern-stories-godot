extends RefCounted

## DECISIONS「主线换个先后也走得通」: no answer the player may get early shuts a story step out for good.
## In a list whose first match answers (a topic's rules, an act's branches, the gifts an NPC takes) an
## earlier rule that asks nothing but marks the player holds answers every time, and those after it never
## do. So for each step done by a mark, in the main story and the faction and region lines: everything
## the story can come to while that mark is not written (a fixpoint over the data's writers and the
## quests; nothing taken away; every condition but marks, items, quests and who is on the stage taken to
## be met some day) — and if, holding all that, every rule that writes the mark stands behind one that
## answers first, the step is shut out: the player who did things in that order is stuck there (第四章's
## 冰匣 opened before 瑷伦 spoke of it, 第五章's hall entered with 陈显祖 already taken, 第六章's 卢卡 asked
## last). A branch is shut out only when every one of its options is; a step on one way of a branch is
## judged without the marks of its other ways, and an answer that comes with the line being cut short
## (the player's own choice, and the journal says so) stands in nobody's way.
##
## The data's writers are story_reach_test's (scan()).

const Reach := preload("res://tests/core/story_reach_test.gd")
const LINES: Array[String] = [StoryQuestDefinition.LINE_MAIN, StoryQuestDefinition.LINE_FACTION, StoryQuestDefinition.LINE_REGION]
## Steps the check calls shut out that are not ("<quest>/<step>"), each with what it does not see.
const NOT_SHUT_OUT: Dictionary[String, String] = {
	"faction.niling/word": "「虹台定了北麓」 writes 「余孽有了去处」 in the scene's next step, and that cuts the line short",
	"faction.court/badge": "赫造基 can be taken (「赫造基被拿下了」) only once cornered, a mood 「跟严廷殷整肃」 brings, a later step",
	"faction.court/seal": "the same",
	"region.taolin_ink/grind": "「草堂留下了」 is chosen at the end of the page that writes 「墨磨好了」 at its start",
}

var _count: int = 0
var _failures: Array[String] = []
## The steps done by a mark that the last shut_out() looked at.
var _judged: int = 0
var _reach: Reach
var _quests: Array[StoryQuestDefinition] = []
## [mark, its writer] for every writer but the quests' own rewards.
var _writers: Array[Array] = []
## Marks read that no data writes (the code does, or nothing: story_reach_test's unwritten()): held.
var _given: Dictionary[String, bool] = {}
## NPC id → when they are on the stage (Reach.spawn_presence), null for always.
var _present: Dictionary[StringName, JournalEntryDefinition] = {}
var _spawns: Array = []
## Item id or alias → who gives it (Reach.Source); and those asked about now (a ring gives nothing).
var _givers: Dictionary[String, Array] = {}
var _asking: Dictionary[String, bool] = {}


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	var catalog: ContentCatalog = GameContent.catalog()
	_reach = Reach.new()
	_reach.scan(Reach.DATA_ROOT)
	_reach.link_conditions(catalog)
	_read(catalog.story_quests(), catalog.spawns())
	var known: Dictionary[String, String] = NOT_SHUT_OUT.duplicate()
	for line: String in LINES:
		for problem: String in shut_out(line):
			var step: String = problem.get_slice(" ", 0)
			_check(NOT_SHUT_OUT.has(step), problem)
			known.erase(step)
		_check(_judged > 40, "%s: %d steps done by a mark looked at" % [line, _judged])
	_check(known.is_empty(), "NOT_SHUT_OUT names what the check no longer says: %s" % [known.keys()])
	_check(_writers.size() > 1000, "%d writers read" % _writers.size())
	_test_what_it_sees()
	return {"assertions": _count, "failures": _failures}


func _read(quests: Array[StoryQuestDefinition], spawns: Array) -> void:
	_quests = quests
	_spawns = spawns
	_writers.clear()
	_given.clear()
	_present.clear()
	_givers.clear()
	for mark: String in _reach._writers:
		for source: Reach.Source in _reach._writers[mark]:
			if not source.quest_reward:
				_writers.append([mark, source])
	for mark: String in _reach._readers:
		if not _reach._writers.has(mark) and not Reach.NEVER_WRITTEN.has(mark):
			_given[mark] = true


## "<quest>/<step> …" for each step of `line` that waits on a mark nobody can write any more once the
## player holds what they may come to without it.
func shut_out(line: String) -> Array[String]:
	var problems: Array[String] = []
	_judged = 0
	for quest: StoryQuestDefinition in _quests:
		if quest.line != line:
			continue
		for step: StoryQuestDefinition.Step in quest.steps:
			var ways: Array[JournalEntryDefinition] = [step.condition]
			if step.is_branch():
				ways.assign(step.options.map(func(option: StoryQuestDefinition.Option) -> JournalEntryDefinition: return option.condition))
			var never: Dictionary[String, bool] = {}
			for way: JournalEntryDefinition in ways:
				for wanted: Dictionary in marks_wanted(way):
					never.merge(wanted)
			if never.is_empty():
				continue
			_judged += 1
			# On one way of an earlier branch: its other ways were not taken.
			var branch: StoryQuestDefinition.Step = null if step.only_after.is_empty() else quest.step_of_option(step.only_after)
			if branch != null:
				for option: StoryQuestDefinition.Option in branch.options:
					if option.option_id != step.only_after:
						for wanted: Dictionary in marks_wanted(option.condition):
							never.merge(wanted)
			# A line cut short waits for nothing any more (and says so).
			var cut_short: Array[JournalEntryDefinition] = [quest.lapses]
			never[quest.lapsed_mark] = true
			for lapse: StoryQuestDefinition.Lapse in quest.lapses_also:
				cut_short.append(lapse.when)
				never[lapse.mark] = true
			var held: Dictionary[String, bool] = come_to(never)
			var whys: PackedStringArray = PackedStringArray()
			for way: JournalEntryDefinition in ways:
				var why: String = ""
				for wanted: Dictionary in marks_wanted(way):
					var behind: PackedStringArray = _all_behind(wanted, held, never, cut_short)
					if not behind.is_empty():
						why = "「%s」 (%s)" % ["」/「".join(wanted.keys()), "; ".join(behind)]
						break
				if why.is_empty():
					whys.clear()
					break
				whys.append(why)
			if not whys.is_empty():
				problems.append("%s/%s is shut out once the player holds what they may before it, another answer always coming first: %s" % [quest.quest_id, step.step_id, "; ".join(whys)])
	return problems


## The sets of marks `condition` wants, one of each set: a mark alone; an `any` of nothing but marks, one
## set; an `all`, each of its parts' sets. A part something besides a mark can meet wants none.
static func marks_wanted(condition: JournalEntryDefinition) -> Array[Dictionary]:
	var sets: Array[Dictionary] = []
	if condition == null:
		return sets
	match condition.when:
		JournalEntryDefinition.When.MARK:
			var one: Dictionary[String, bool] = {condition.key: true}
			sets.append(one)
		JournalEntryDefinition.When.ALL:
			for part: JournalEntryDefinition in condition.parts:
				sets.append_array(marks_wanted(part))
		JournalEntryDefinition.When.ANY:
			var either: Dictionary[String, bool] = {}
			for part: JournalEntryDefinition in condition.parts:
				if part.when != JournalEntryDefinition.When.MARK:
					return []
				either[part.key] = true
			sets.append(either)
	return sets


## What stands before each writer of `wanted` for one who holds `held`; empty when one of them is not
## behind anything (or the code writes it). What cuts the line short itself (`cut_short`) stands in
## nobody's way.
func _all_behind(wanted: Dictionary, held: Dictionary[String, bool], never: Dictionary[String, bool], cut_short: Array[JournalEntryDefinition]) -> PackedStringArray:
	var why: PackedStringArray = PackedStringArray()
	for mark: String in wanted:
		var sources: Array = _reach._writers.get(mark, [])
		if sources.is_empty():
			return PackedStringArray()
		for source: Reach.Source in sources:
			var before: String = ""
			for rule: Dictionary in source.behind:
				var marks: Array = rule["marks"]
				if not _same_gift(rule, source) or not marks.all(func(asked: String) -> bool: return held.has(asked) and not never.has(asked)):
					continue
				var with_it: Dictionary[String, bool] = _written_with(marks)
				if not cut_short.any(func(lapse: JournalEntryDefinition) -> bool: return _met_by(lapse, with_it)):
					before = "+".join(rule["marks"])
					break
			if before.is_empty():
				return PackedStringArray()
			why.append("「%s」 at %s" % [before, source.origin])
	return why


## `marks`, and those each of their writers leaves with them.
func _written_with(marks: Array) -> Dictionary[String, bool]:
	var all: Dictionary[String, bool] = {}
	for mark: String in marks:
		all[mark] = true
		for writer: Array in _writers:
			if _reach._writers.get(mark, []).has(writer[1]):
				all[writer[0]] = true
	return all


## Whether the marks `held` alone meet `condition` (anything else it asks: no).
static func _met_by(condition: JournalEntryDefinition, held: Dictionary[String, bool]) -> bool:
	if condition == null:
		return false
	match condition.when:
		JournalEntryDefinition.When.MARK:
			return held.has(condition.key)
		JournalEntryDefinition.When.ALL:
			return condition.parts.all(func(part: JournalEntryDefinition) -> bool: return part.when == JournalEntryDefinition.When.NOT or _met_by(part, held))
		JournalEntryDefinition.When.ANY:
			return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _met_by(part, held))
	return false


## Whether `rule`, before `source` in its list, answers what `source` answers (a gift rule: that gift).
static func _same_gift(rule: Dictionary, source: Reach.Source) -> bool:
	return (rule["item"] as String).is_empty() or source.needs_items.has(rule["item"])


## All the player may come to while no mark of `never` is written: marks, and the quest ledger's keys
## ("quest:<key>").
func come_to(never: Dictionary[String, bool]) -> Dictionary[String, bool]:
	var held: Dictionary[String, bool] = _given.duplicate()
	var waiting: Array[Array] = _writers
	var further: bool = true
	while further:
		further = false
		var still: Array[Array] = []
		for writer: Array in waiting:
			var mark: String = writer[0]
			if held.has(mark) or never.has(mark):
				continue
			if _open(writer[1], held):
				held[mark] = true
				further = true
			else:
				still.append(writer)
		waiting = still
		for quest: StoryQuestDefinition in _quests:
			if _go_on(quest, held, never):
				further = true
	return held


func _open(source: Reach.Source, held: Dictionary[String, bool]) -> bool:
	for mark: String in source.needs_marks:
		if not held.has(mark):
			return false
	for item: String in source.needs_items:
		if not _given_by_any(item, held):
			return false
	for condition: JournalEntryDefinition in source.needs_when:
		if not _holds(condition, held):
			return false
	# One before it turns away whoever holds none of its marks (瑷伦 takes no 宝衣 before she spoke of it).
	for rule: Dictionary in source.behind_unless:
		if _same_gift(rule, source) and not (rule["marks"] as Array).any(func(asked: String) -> bool: return held.has(asked)):
			return false
	# A spawn that comes only when called, called by nobody yet.
	if not source.summoned.is_empty() and not _reach._callers.get(String(source.summoned), []).any(func(caller: Reach.Source) -> bool: return _open(caller, held)):
		return false
	if source.npc.is_empty():
		return true
	if not _present.has(source.npc):
		_present[source.npc] = Reach.spawn_presence(source.npc, &"", _spawns)
	return _holds(_present[source.npc], held)


## Whether something may give `item` to one who holds `held` (what nothing in the data gives: some day).
func _given_by_any(item: String, held: Dictionary[String, bool]) -> bool:
	if _asking.has(item):
		return false
	if not _givers.has(item):
		var givers: Array = []
		for id: String in Reach.item_ids(item, GameContent.catalog()):
			givers.append_array(_reach._givers.get(id, []))
		_givers[item] = givers
	if _givers[item].is_empty():
		return true
	_asking[item] = true
	var given: bool = _givers[item].any(func(giver: Reach.Source) -> bool: return _open(giver, held))
	_asking.erase(item)
	return given


## Whether `condition` may be met by one who holds `held` (what is no mark and no quest: some day).
func _holds(condition: JournalEntryDefinition, held: Dictionary[String, bool]) -> bool:
	if condition == null:
		return true
	match condition.when:
		JournalEntryDefinition.When.MARK:
			return held.has(condition.key)
		JournalEntryDefinition.When.QUEST:
			return held.has("quest:" + condition.key)
		JournalEntryDefinition.When.ALL:
			return condition.parts.all(func(part: JournalEntryDefinition) -> bool: return _holds(part, held))
		JournalEntryDefinition.When.ANY:
			return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _holds(part, held))
		JournalEntryDefinition.When.AT_LEAST:
			return condition.parts.filter(func(part: JournalEntryDefinition) -> bool: return _holds(part, held)).size() >= condition.amount
	return true


## Starts `quest` and does its steps as far as `held` goes, as StoryQuestLog does; whether it went on.
func _go_on(quest: StoryQuestDefinition, held: Dictionary[String, bool], never: Dictionary[String, bool]) -> bool:
	var done: String = "quest:%s#done" % quest.quest_id
	if held.has(done):
		return false
	var started: String = "quest:%s#started" % quest.quest_id
	var further: bool = false
	if not held.has(started):
		if not quest.requires.all(func(before: StringName) -> bool: return held.has("quest:%s#done" % before)) or not _holds(quest.starts, held):
			return false
		held[started] = true
		further = true
	for step: StoryQuestDefinition.Step in quest.steps:
		var key: String = "quest:%s/%s" % [quest.quest_id, step.step_id]
		if not step.only_after.is_empty():
			var branch: StoryQuestDefinition.Step = quest.step_of_option(step.only_after)
			if branch != null and not held.has("quest:%s/%s/%s" % [quest.quest_id, branch.step_id, step.only_after]):
				continue
		if step.is_branch():
			for option: StoryQuestDefinition.Option in step.options:
				var taken: String = "%s/%s" % [key, option.option_id]
				if not held.has(taken) and _holds(option.condition, held):
					held[taken] = true
					held[key] = true
					further = true
					_reward(option.reward, held, never)
		elif not held.has(key) and _holds(step.condition, held):
			held[key] = true
			further = true
			_reward(step.reward, held, never)
		if not held.has(key):
			return further
	held[done] = true
	_reward(quest.reward, held, never)
	return true


static func _reward(reward: StoryQuestDefinition.Reward, held: Dictionary[String, bool], never: Dictionary[String, bool]) -> void:
	if reward == null:
		return
	for mark: String in reward.marks:
		if not never.has(mark):
			held[mark] = true


## The check sees what it is meant to, on made-up data: a step whose answer stands behind one the player
## can have first is shut out; not when that one waits for the step itself, asks something more, or takes
## another gift, nor when the mark can be had elsewhere or another mark does the step too.
func _test_what_it_sees() -> void:
	const TOLD: String = "t:told"
	var topic := func(rules: Array) -> Dictionary:
		return {"npcs": [{"id": "t.npc", "inquiry": {"事": {"rules": rules}}}]}
	var told: Dictionary = {"say": "我告诉你。", "mark_asker": TOLD}
	var early: Dictionary = {"asker_marks": ["t:early"], "say": "事情过去了。"}
	var writes_early: Dictionary = {"services": [{"id": "t.act", "zone": "t.zone", "act": {"acts": [{"steps": [{"mark": "t:early"}]}]}}]}
	var late: Dictionary = {"services": [{"id": "t.act", "zone": "t.zone", "act": {"acts": [{"mark": TOLD, "steps": [{"mark": "t:early"}]}]}}]}
	var elsewhere: Dictionary = {"services": [{"id": "t.other", "zone": "t.zone", "act": {"acts": [{"steps": [{"mark": TOLD}]}]}}]}
	var gifts := func(first: Dictionary) -> Dictionary:
		return {"npcs": [{"id": "t.npc", "accept_object": [first, {"item": "t:letter", "accept": true, "mark_giver": TOLD}]}]}
	# [what it is, the records, the marks any of which does the step, shut out]
	var rows: Array = [
		["an answer the player can have first stands before it", [topic.call([early, told]), writes_early], [TOLD], true],
		["it comes only after the step", [topic.call([early, told]), late], [TOLD], false],
		["it stands after it", [topic.call([told, early]), writes_early], [TOLD], false],
		["it asks something more", [topic.call([early.merged({"asker_carries": "t:item"}), told]), writes_early], [TOLD], false],
		["nothing writes what it asks", [topic.call([early, told])], [TOLD], false],
		["the mark can be had elsewhere", [topic.call([early, told]), writes_early, elsewhere], [TOLD], false],
		["another mark does the step too", [topic.call([early, told]), writes_early], [TOLD, "t:early"], false],
		["an act's branch before it", [{"services": [{"id": "t.a", "zone": "t.zone", "act": {"acts": [{"mark": "t:early", "steps": [{"line": "x"}]}, {"steps": [{"mark": TOLD}]}]}}]}, writes_early], [TOLD], true],
		["one before it turns away whoever was not told first", [
			{"npcs": [{"id": "t.npc", "inquiry": {"事": {"rules": [early, told]}}, "accept_object": [{"item": "t:robe", "unless_giver_mark": TOLD, "accept": false}, {"item": "t:robe", "accept": true, "mark_giver": "t:early"}]}]},
		], [TOLD], false],
		["the same gift taken before it", [gifts.call({"item": "t:letter", "giver_mark": "t:early", "accept": true}), writes_early], [TOLD], true],
		["another gift taken before it", [gifts.call({"item": "t:other", "giver_mark": "t:early", "accept": true}), writes_early], [TOLD], false],
	]
	for row: Array in rows:
		var made: Object = (get_script() as Script).new()
		made._reach = Reach.new()
		for record: Dictionary in row[1]:
			var from := Reach.Source.new()
			from.origin = "t/npcs.json" if record.has("npcs") else "t/world.json"
			made._reach._walk(record, [] as Array[String], from)
		var step := StoryQuestDefinition.Step.new()
		step.step_id = &"ask"
		var parts: Array[JournalEntryDefinition] = []
		for mark: String in row[2]:
			parts.append(Reach._when(JournalEntryDefinition.When.MARK, mark))
		step.condition = Reach._joined(JournalEntryDefinition.When.ANY, parts)
		var quest := StoryQuestDefinition.new()
		quest.quest_id = &"t.quest"
		quest.steps.assign([step])
		var quests: Array[StoryQuestDefinition] = [quest]
		made._read(quests, [])
		made._given.erase("t:early")
		var found: Array[String] = made.shut_out(StoryQuestDefinition.LINE_MAIN)
		_check(found.size() == (1 if row[3] else 0) and made._judged == 1, "%s: %s (%s)" % [row[0], "shut out" if row[3] else "open", found])


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("story order: " + label)
