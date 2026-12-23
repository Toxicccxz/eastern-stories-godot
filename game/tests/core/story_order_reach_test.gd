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
## An answer is no less out of reach when it is kept from one who holds such a mark (`asker_lacks`,
## `unless_giver_mark` …), or when whoever gives it has left for good by then, their every spawn off its
## stage (`until`: 莉维娅 gone with 铁盾会, her lesson half done). A mark something takes back (`unmark`)
## is nobody's for good.
##
## The data's writers are story_reach_test's (scan()).

const Reach := preload("res://tests/core/story_reach_test.gd")
const LINES: Array[String] = [StoryQuestDefinition.LINE_MAIN, StoryQuestDefinition.LINE_FACTION, StoryQuestDefinition.LINE_REGION]
## Steps the check would call shut out that are not: "<quest>/<step>" → the marks whose answer does not
## stand before it after all, each with what the check does not see.
const NOT_SHUT_OUT: Dictionary[String, Dictionary] = {
	"faction.niling/word": {
		"虹台定了北麓": "「余孽有了去处」 is written in the scene's next step, and that cuts the line short",
		"花匠上了北麓": "until he has talked them round up there: 「余孽有了去处」 again",
		"被识破": "only with three 疑点 against the wearer (niling.unmasking), and those cut the line short",
	},
	"faction.court/badge": {"赫造基被拿下了": "赫造基 can be taken only once cornered, a mood 「跟严廷殷整肃」 brings, a later step"},
	"faction.court/seal": {"赫造基被拿下了": "the same"},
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
## The writers that would write a mark not written yet: none of their other marks is, either.
var _barred: Dictionary[Reach.Source, bool] = {}
## The exceptions (NOT_SHUT_OUT) the last shut_out() needed: "<quest>/<step> <mark>".
var _excused: Dictionary[String, bool] = {}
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
	var idle: PackedStringArray = PackedStringArray()
	for step: String in NOT_SHUT_OUT:
		for mark: String in NOT_SHUT_OUT[step]:
			idle.append("%s %s" % [step, mark])
	for line: String in LINES:
		for problem: String in shut_out(line, NOT_SHUT_OUT):
			_check(false, problem)
		_check(_judged > 40, "%s: %d steps done by a mark looked at" % [line, _judged])
		for excused: String in _excused:
			idle.erase(excused)
	_check(idle.is_empty(), "NOT_SHUT_OUT names what the check no longer says: %s" % [idle])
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
## player holds what they may come to without it. `excused` as NOT_SHUT_OUT.
func shut_out(line: String, excused: Dictionary[String, Dictionary] = {}) -> Array[String]:
	var problems: Array[String] = []
	_judged = 0
	_excused.clear()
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
						never["quest:%s/%s/%s" % [quest.quest_id, branch.step_id, option.option_id]] = true
						for wanted: Dictionary in marks_wanted(option.condition):
							never.merge(wanted)
			# Nor was a line that never runs beside this one begun.
			for other: StoryQuestDefinition in _quests:
				if other != quest and (quest.excludes.has(other.quest_id) or other.excludes.has(quest.quest_id)):
					for wanted: Dictionary in marks_wanted(other.starts):
						never.merge(wanted)
			# A line cut short waits for nothing any more (and says so).
			var cut_short: Array[JournalEntryDefinition] = [quest.lapses]
			never[quest.lapsed_mark] = true
			for lapse: StoryQuestDefinition.Lapse in quest.lapses_also:
				cut_short.append(lapse.when)
				never[lapse.mark] = true
			var held: Dictionary[String, bool] = come_to(never)
			var where: String = "%s/%s" % [quest.quest_id, step.step_id]
			var forgiven: Dictionary = excused.get(where, {})
			var why: String = _shut(ways, held, never, cut_short, forgiven)
			if not why.is_empty():
				problems.append("%s is shut out once the player holds what they may before it: %s" % [where, why])
				continue
			for mark: String in forgiven:
				var others: Dictionary = forgiven.duplicate()
				others.erase(mark)
				if not _shut(ways, held, never, cut_short, others).is_empty():
					_excused["%s %s" % [where, mark]] = true
	return problems


## Why none of `ways` can be gone any more ("" when one can): the marks each wants, and what stands
## before every writer of them.
func _shut(ways: Array[JournalEntryDefinition], held: Dictionary[String, bool], never: Dictionary[String, bool], cut_short: Array[JournalEntryDefinition], forgiven: Dictionary) -> String:
	var whys: PackedStringArray = PackedStringArray()
	for way: JournalEntryDefinition in ways:
		var why: String = ""
		for wanted: Dictionary in marks_wanted(way):
			var behind: PackedStringArray = _all_behind(wanted, held, never, cut_short, forgiven)
			if not behind.is_empty():
				why = "「%s」 (%s)" % ["」/「".join(wanted.keys()), "; ".join(behind)]
				break
		if why.is_empty():
			return ""
		whys.append(why)
	return "; ".join(whys)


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
## nobody's way, nor do the marks `forgiven`.
func _all_behind(wanted: Dictionary, held: Dictionary[String, bool], never: Dictionary[String, bool], cut_short: Array[JournalEntryDefinition], forgiven: Dictionary) -> PackedStringArray:
	var why: PackedStringArray = PackedStringArray()
	for mark: String in wanted:
		var sources: Array = _reach._writers.get(mark, [])
		if sources.is_empty():
			return PackedStringArray()
		for source: Reach.Source in sources:
			var before: String = ""
			for rule: Dictionary in source.behind:
				if _same_gift(rule, source) and _for_good(rule["marks"], held, never, cut_short, forgiven):
					before = "「%s」 answers first" % "+".join(rule["marks"])
					break
			for lacked: String in source.lacks_marks:
				if before.is_empty() and _for_good([lacked], held, never, cut_short, forgiven):
					before = "not to one who holds 「%s」" % lacked
			if before.is_empty():
				before = _gone(source, held, never, cut_short, forgiven)
			if before.is_empty():
				return PackedStringArray()
			why.append("%s at %s" % [before, source.origin])
	return why


## Whether the player may come to hold `marks` and then does for good, the line still running.
func _for_good(marks: Array, held: Dictionary[String, bool], never: Dictionary[String, bool], cut_short: Array[JournalEntryDefinition], forgiven: Dictionary) -> bool:
	for mark: String in marks:
		if not held.has(mark) or never.has(mark) or forgiven.has(mark) or _reach._taken_back.has(mark):
			return false
	var with_it: Dictionary[String, bool] = _written_with(marks)
	return not cut_short.any(func(lapse: JournalEntryDefinition) -> bool: return _met_by(lapse, with_it))


## Who `source` needs standing there and the story has taken away for good, their every spawn off its
## stage (`until`); "" when nobody.
func _gone(source: Reach.Source, held: Dictionary[String, bool], never: Dictionary[String, bool], cut_short: Array[JournalEntryDefinition], forgiven: Dictionary) -> String:
	var needed: Array[StringName] = source.gates.duplicate()
	if not source.npc.is_empty():
		needed.append(source.npc)
	for npc_id: StringName in needed:
		var why: String = ""
		for spawn: NpcSpawnDefinition in _spawns:
			if spawn.npc_definition_id != npc_id or not _holds(spawn.present, held):
				continue
			var ends: PackedStringArray = PackedStringArray()
			for marks: Array in _ways_met(spawn.until):
				if _for_good(marks, held, never, cut_short, forgiven):
					ends.append("+".join(marks))
			if ends.is_empty():
				why = ""
				break
			why = "%s is gone after 「%s」" % [npc_id, "」/「".join(ends)]
		if not why.is_empty():
			return why
	return ""


## The sets of marks each of which alone meets `condition`, whatever else is so: a mark; each of an
## `any`'s; an `all`'s, all of its parts' (none when a part asks something but a mark).
static func _ways_met(condition: JournalEntryDefinition) -> Array[Array]:
	var sets: Array[Array] = []
	if condition == null:
		return sets
	match condition.when:
		JournalEntryDefinition.When.MARK:
			sets.append([condition.key])
		JournalEntryDefinition.When.ANY:
			for part: JournalEntryDefinition in condition.parts:
				sets.append_array(_ways_met(part))
		JournalEntryDefinition.When.ALL:
			var all: Array = []
			for part: JournalEntryDefinition in condition.parts:
				var ways: Array[Array] = _ways_met(part)
				if ways.is_empty():
					return sets
				all.append_array(ways[0])
			sets.append(all)
	return sets


## `marks`, and those each of their writers leaves with them.
func _written_with(marks: Array) -> Dictionary[String, bool]:
	var all: Dictionary[String, bool] = {}
	for mark: String in marks:
		all[mark] = true
		for writer: Array in _writers:
			if _reach._writers.get(mark, []).has(writer[1]):
				all[writer[0]] = true
	return all


## Whether the marks `held` alone meet `condition` (anything else it asks: no; what it asks not to be
## held is taken to be so, but asks nothing by itself).
static func _met_by(condition: JournalEntryDefinition, held: Dictionary[String, bool]) -> bool:
	if condition == null:
		return false
	match condition.when:
		JournalEntryDefinition.When.MARK:
			return held.has(condition.key)
		JournalEntryDefinition.When.ALL:
			var asked: Array = condition.parts.filter(func(part: JournalEntryDefinition) -> bool: return part.when != JournalEntryDefinition.When.NOT)
			return not asked.is_empty() and asked.all(func(part: JournalEntryDefinition) -> bool: return _met_by(part, held))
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
	_barred.clear()
	for writer: Array in _writers:
		if never.has(writer[0]):
			_barred[writer[1]] = true
	var waiting: Array[Array] = _writers.filter(func(writer: Array) -> bool: return not _barred.has(writer[1]))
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
	var given: bool = _givers[item].any(func(giver: Reach.Source) -> bool: return not _barred.has(giver) and _open(giver, held))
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
				if not held.has(taken) and not never.has(taken) and _holds(option.condition, held):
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
## can have first is shut out, or who gives it goes away, or wants them not to hold it; not when that one
## waits for the step itself, asks something more, or takes another gift, nor when the mark can be had
## elsewhere or another mark does the step too, nor when it ends the line or can be taken back.
func _test_what_it_sees() -> void:
	const TOLD: String = "t:told"
	const MARK: int = JournalEntryDefinition.When.MARK
	var topic := func(rules: Array) -> Dictionary:
		return {"npcs": [{"id": "t.npc", "inquiry": {"事": {"rules": rules}}}]}
	var told: Dictionary = {"say": "我告诉你。", "mark_asker": TOLD}
	var early: Dictionary = {"asker_marks": ["t:early"], "say": "事情过去了。"}
	var writes_early: Dictionary = {"services": [{"id": "t.act", "zone": "t.zone", "act": {"acts": [{"steps": [{"mark": "t:early"}]}]}}]}
	var late: Dictionary = {"services": [{"id": "t.act", "zone": "t.zone", "act": {"acts": [{"mark": TOLD, "steps": [{"mark": "t:early"}]}]}}]}
	var elsewhere: Dictionary = {"services": [{"id": "t.other", "zone": "t.zone", "act": {"acts": [{"steps": [{"mark": TOLD}]}]}}]}
	var gifts := func(first: Dictionary) -> Dictionary:
		return {"npcs": [{"id": "t.npc", "accept_object": [first, {"item": "t:letter", "accept": true, "mark_giver": TOLD}]}]}
	var gone := func(until: String, id: StringName = &"t.spawn") -> NpcSpawnDefinition:
		return NpcSpawnDefinition.new(id, &"t.npc", &"t.map", &"t.zone", [StringName(id + ".1")], 1, "t", 1).with_presence(null, null if until.is_empty() else Reach._when(MARK, until))
	var nots: JournalEntryDefinition = Reach._when(JournalEntryDefinition.When.ALL, "")
	nots.parts.assign([Reach._joined(JournalEntryDefinition.When.NOT, [Reach._when(MARK, "t:a"), Reach._when(MARK, "t:b")] as Array[JournalEntryDefinition])])
	var beside := StoryQuestDefinition.new()
	beside.quest_id = &"t.beside"
	beside.line = StoryQuestDefinition.LINE_FACTION
	beside.starts = Reach._when(MARK, "t:early")
	beside.excludes.assign([&"t.quest"])
	# [what it is, the records, the marks any of which does the step, shut out, more: the line's `lapses`,
	# the `spawns`, a line `beside` it]
	var rows: Array = [
		["an answer the player can have first stands before it", [topic.call([early, told]), writes_early], [TOLD], true],
		["it comes only after the step", [topic.call([early, told]), late], [TOLD], false],
		["it stands after it", [topic.call([told, early]), writes_early], [TOLD], false],
		["it asks something more", [topic.call([early.merged({"asker_carries": "t:item"}), told]), writes_early], [TOLD], false],
		["the code writes what it asks (no data does)", [topic.call([early, told])], [TOLD], true],
		["what it asks can be taken back", [topic.call([early, told]), writes_early, {"services": [{"id": "t.back", "zone": "t.zone", "act": {"acts": [{"steps": [{"unmark": "t:early"}]}]}}]}], [TOLD], false],
		["what it asks comes only with the step's own mark", [topic.call([early, told.merged({"marks_asker": ["t:early"]})])], [TOLD], false],
		["the mark can be had elsewhere", [topic.call([early, told]), writes_early, elsewhere], [TOLD], false],
		["another mark does the step too", [topic.call([early, told]), writes_early], [TOLD, "t:early"], false],
		["an act's branch before it", [{"services": [{"id": "t.a", "zone": "t.zone", "act": {"acts": [{"mark": "t:early", "steps": [{"line": "x"}]}, {"steps": [{"mark": TOLD}]}]}}]}, writes_early], [TOLD], true],
		["one before it turns away whoever was not told first", [
			{"npcs": [{"id": "t.npc", "inquiry": {"事": {"rules": [early, told]}}, "accept_object": [{"item": "t:robe", "unless_giver_mark": TOLD, "accept": false}, {"item": "t:robe", "accept": true, "mark_giver": "t:early"}]}]},
		], [TOLD], false],
		["the same gift taken before it", [gifts.call({"item": "t:letter", "giver_mark": "t:early", "accept": true}), writes_early], [TOLD], true],
		["another gift taken before it", [gifts.call({"item": "t:other", "giver_mark": "t:early", "accept": true}), writes_early], [TOLD], false],
		["it wants one who does not hold it", [topic.call([told.merged({"asker_lacks": ["t:early"]})]), writes_early], [TOLD], true],
		["who tells it goes away for good", [topic.call([told]), writes_early], [TOLD], true, {"spawns": [gone.call("t:early")]}],
		["who tells it goes away, another of them stays", [topic.call([told]), writes_early], [TOLD], false, {"spawns": [gone.call("t:early"), gone.call("", &"t.other")]}],
		["who tells it goes away once it is told", [topic.call([told]), writes_early], [TOLD], false, {"spawns": [gone.call(TOLD)]}],
		["it ends the line", [topic.call([early, told]), writes_early], [TOLD], false, {"lapses": Reach._when(MARK, "t:early")}],
		["the line ends with something else", [topic.call([early, told]), writes_early], [TOLD], true, {"lapses": nots}],
		["it begins a line that never runs beside this one", [topic.call([early, told]), writes_early], [TOLD], false, {"beside": beside}],
	]
	for row: Array in rows:
		var more: Dictionary = row[4] if row.size() > 4 else {}
		var made: Object = _made(row[1], row[2], more)
		var found: Array[String] = made.shut_out(StoryQuestDefinition.LINE_MAIN)
		_check(found.size() == (1 if row[3] else 0) and made._judged == 1, "%s: %s (%s)" % [row[0], "shut out" if row[3] else "open", found])
	# An exception is for one step and one mark: another mark before it is still told.
	var forgiven: Dictionary[String, Dictionary] = {"t.quest/ask": {"t:early": "t"}}
	var one: Object = _made([topic.call([early, told]), writes_early], [TOLD])
	_check(one.shut_out(StoryQuestDefinition.LINE_MAIN, forgiven).is_empty() and one._excused.has("t.quest/ask t:early"), "an exception lets its own mark by, and is needed: %s" % [one._excused])
	var two: Object = _made([topic.call([early, {"asker_marks": ["t:too"], "say": "早说过了。"}, told]), writes_early, {"services": [{"id": "t.too", "zone": "t.zone", "act": {"acts": [{"steps": [{"mark": "t:too"}]}]}}]}], [TOLD])
	_check(two.shut_out(StoryQuestDefinition.LINE_MAIN, forgiven).size() == 1, "another mark before it is still told")


## The check over made-up `records`, one line of one step done by any of `marks`.
func _made(records: Array, marks: Array, more: Dictionary = {}) -> Object:
	var made: Object = (get_script() as Script).new()
	made._reach = Reach.new()
	for record: Dictionary in records:
		var from := Reach.Source.new()
		from.origin = "t/npcs.json" if record.has("npcs") else "t/world.json"
		made._reach._walk(record, [] as Array[String], from)
	var step := StoryQuestDefinition.Step.new()
	step.step_id = &"ask"
	var parts: Array[JournalEntryDefinition] = []
	for mark: String in marks:
		parts.append(Reach._when(JournalEntryDefinition.When.MARK, mark))
	step.condition = Reach._joined(JournalEntryDefinition.When.ANY, parts)
	var quest := StoryQuestDefinition.new()
	quest.quest_id = &"t.quest"
	quest.steps.assign([step])
	quest.lapses = more.get("lapses")
	var quests: Array[StoryQuestDefinition] = [quest]
	if more.has("beside"):
		quests.append(more["beside"])
	made._read(quests, more.get("spawns", []))
	return made


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("story order: " + label)
