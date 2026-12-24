class_name StoryQuestLog
extends RefCounted

## Native (任务系统; DECISIONS「任务系统」): the player's quests (StoryQuestDefinition) on
## CharacterState.quests, a {key: order} ledger like the journal's: "<quest>#started" when it
## began, "<quest>/<step>" when a step was done, "<quest>/<step>/<option>" when a branch step
## was done by that option, "<quest>#done" when the quest ended, "<quest>#lapsed" when it was
## cut short (StoryQuestDefinition.lapses). Nothing is ever taken back.
## Only the current step's condition is looked at, in order (JournalLog.holds, with the
## zone the player stands in); an asked answer (heard()) and a chat line (chat_heard()) are
## looked at as they happen, as the journal's are. The runtime tells what was recorded
## (told_lines), gives the rewards (Fresh.reward) and writes the deeds.

enum Kind { STARTED, STEP, DONE, LAPSED }


## One thing just recorded.
class Fresh:
	extends RefCounted
	var kind: Kind
	var quest: StoryQuestDefinition
	## STEP: the step done; null otherwise.
	var step: StoryQuestDefinition.Step
	## STEP of a branch: the option taken; null otherwise.
	var option: StoryQuestDefinition.Option

	func _init(p_kind: Kind, p_quest: StoryQuestDefinition, p_step: StoryQuestDefinition.Step = null, p_option: StoryQuestDefinition.Option = null) -> void:
		kind = p_kind
		quest = p_quest
		step = p_step
		option = p_option

	## What this gives: the option's reward or the plain step's, the quest's at its end; null otherwise.
	func reward() -> StoryQuestDefinition.Reward:
		if kind == Kind.DONE:
			return quest.reward
		if option != null:
			return option.reward
		if step != null and not step.reward.is_empty():
			return step.reward
		return null

	## What the 任务 page records for it ("" for a start).
	func text() -> String:
		if option != null:
			return option.text
		return "" if step == null else step.text


## One quest as the 任务 page shows it.
class Shown:
	extends RefCounted
	var quest: StoryQuestDefinition
	var done: bool = false
	## Cut short (StoryQuestDefinition.lapses): over, with nothing more to do, and not done.
	var lapsed: bool = false
	## The step and option texts recorded, in the order they happened.
	var entries: Array[String] = []
	## The step each of `entries` was (the page's road: where it led, whom it was about); a lapsed
	## quest's last entry has none (null).
	var entry_steps: Array[StoryQuestDefinition.Step] = []
	## The step to do now; null once done or cut short.
	var current: StoryQuestDefinition.Step
	## What to do now ("" once done).
	var objective: String = ""
	## The quest's own checklist rows, then the current step's, as they stand now (only when shown()
	## is given a test).
	var checklist: Array[Checked] = []
	## Pinned and under way: first in its column (StoryQuestDefinition.pinned), the higher
	## `pin_rank` above.
	var pinned: bool = false
	var pin_rank: int = 0
	## The order of its newest record (quests with the newest news come first).
	var latest: int = 0


## One checklist row as it stands (StoryQuestDefinition.CheckRow): a note, or ticked or not.
class Checked:
	extends RefCounted
	enum Tick { NOTE, DONE, LACKING }
	var row: StoryQuestDefinition.CheckRow
	var tick: Tick = Tick.NOTE
	## A count row: how many of its parts hold, and how many are wanted.
	var have: int = 0
	var want: int = 0


## The rows of `step`'s checklist shown now, by `test` (a condition -> whether it holds for the
## player now: what JournalLog.holds says with their things, place and time).
static func checked(step: StoryQuestDefinition.Step, test: Callable) -> Array[Checked]:
	return checked_rows([] as Array[StoryQuestDefinition.CheckRow] if step == null else step.checklist, test)


## `rows` as they stand now, by `test` (checked(): a step's; the quest's own, DECISIONS「任务级清单」).
static func checked_rows(rows_of: Array[StoryQuestDefinition.CheckRow], test: Callable) -> Array[Checked]:
	var rows: Array[Checked] = []
	if not test.is_valid():
		return rows
	for row: StoryQuestDefinition.CheckRow in rows_of:
		if row.shown_if != null and not bool(test.call(row.shown_if)):
			continue
		var view := Checked.new()
		view.row = row
		if row.condition != null:
			view.tick = Checked.Tick.DONE if bool(test.call(row.condition)) else Checked.Tick.LACKING
			if row.counts:
				view.want = row.condition.amount
				for part: JournalEntryDefinition in row.condition.parts:
					if bool(test.call(part)):
						view.have += 1
		rows.append(view)
	return rows


static func key_started(quest: StoryQuestDefinition) -> String:
	return "%s#started" % quest.quest_id


static func key_done(quest: StoryQuestDefinition) -> String:
	return "%s#done" % quest.quest_id


static func key_lapsed(quest: StoryQuestDefinition) -> String:
	return "%s#lapsed" % quest.quest_id


static func key_step(quest: StoryQuestDefinition, step: StoryQuestDefinition.Step, option: StoryQuestDefinition.Option = null) -> String:
	if option != null:
		return "%s/%s/%s" % [quest.quest_id, step.step_id, option.option_id]
	return "%s/%s" % [quest.quest_id, step.step_id]


static func is_started(state: CharacterState, quest: StoryQuestDefinition) -> bool:
	return state != null and state.quests.has(key_started(quest))


static func is_done(state: CharacterState, quest: StoryQuestDefinition) -> bool:
	return state != null and state.quests.has(key_done(quest))


## Cut short before its end (DECISIONS「线断了」).
static func is_lapsed(state: CharacterState, quest: StoryQuestDefinition) -> bool:
	return state != null and state.quests.has(key_lapsed(quest))


## Started and neither done nor cut short.
static func is_active(state: CharacterState, quest: StoryQuestDefinition) -> bool:
	return is_started(state, quest) and not is_done(state, quest) and not is_lapsed(state, quest)


static func step_done(state: CharacterState, quest: StoryQuestDefinition, step: StoryQuestDefinition.Step) -> bool:
	if state == null:
		return false
	if state.quests.has(key_step(quest, step)):
		return true
	for option: StoryQuestDefinition.Option in step.options:
		if state.quests.has(key_step(quest, step, option)):
			return true
	return false


## The option a branch step was done by, or null.
static func option_taken(state: CharacterState, quest: StoryQuestDefinition, step: StoryQuestDefinition.Step) -> StoryQuestDefinition.Option:
	if state == null:
		return null
	for option: StoryQuestDefinition.Option in step.options:
		if state.quests.has(key_step(quest, step, option)):
			return option
	return null


## Whether the option `option_id` of some step of `quest` was taken.
static func took(state: CharacterState, quest: StoryQuestDefinition, option_id: StringName) -> bool:
	var step: StoryQuestDefinition.Step = quest.step_of_option(option_id)
	if step == null:
		return false
	var taken: StoryQuestDefinition.Option = option_taken(state, quest, step)
	return taken != null and taken.option_id == option_id


## Whether a line already begun shuts `quest` out (either side's `excludes`).
static func _excluded(state: CharacterState, quest: StoryQuestDefinition, quests: Array[StoryQuestDefinition]) -> bool:
	for other: StoryQuestDefinition in quests:
		if other != quest and is_started(state, other) and (quest.excludes.has(other.quest_id) or other.excludes.has(quest.quest_id)):
			return true
	return false


## The step to do now: the first not done whose `only_after` was taken; null once every
## step is done or skipped.
static func current_step(state: CharacterState, quest: StoryQuestDefinition) -> StoryQuestDefinition.Step:
	for step: StoryQuestDefinition.Step in quest.steps:
		if step_done(state, quest, step):
			continue
		if not step.only_after.is_empty() and not took(state, quest, step.only_after):
			continue
		return step
	return null


## Whether `quest` may begin: not begun, what it requires done, nothing it excludes (or
## that excludes it) begun.
static func can_start(state: CharacterState, quest: StoryQuestDefinition, quests: Array[StoryQuestDefinition]) -> bool:
	if state == null or is_started(state, quest):
		return false
	var by_id: Dictionary[StringName, StoryQuestDefinition] = {}
	for candidate: StoryQuestDefinition in quests:
		by_id[candidate.quest_id] = candidate
	for required: StringName in quest.requires:
		if not by_id.has(required) or not is_done(state, by_id[required]):
			return false
	for excluded: StringName in quest.excludes:
		if by_id.has(excluded) and is_started(state, by_id[excluded]):
			return false
	for other: StoryQuestDefinition in quests:
		if other != quest and other.excludes.has(quest.quest_id) and is_started(state, other):
			return false
	return true


## What joining another family would do to the lines (DECISIONS「改投提示」).
class FamilyChange:
	extends RefCounted
	## Lines under way that it cuts short for good (their `lapses` would hold).
	var ends: Array[StoryQuestDefinition] = []
	## The old school's lessons that keep their progress. A prior invitation may still be usable.
	var retained_lessons: Array[StoryQuestDefinition] = []
	## Lines not begun that could begin now and that a line it begins would exclude for good.
	var closes: Array[StoryQuestDefinition] = []
	## Lines walked to their end whose name and vote it takes back (`lapses.after_done`).
	var takes_back: Array[StoryQuestDefinition] = []
	## The new family's own lines that will not open: a line already begun excludes them (势力线复查).
	var blocked: Array[StoryQuestDefinition] = []
	## The new family's own lines that were cut short once: they do not begin twice.
	var gone: Array[StoryQuestDefinition] = []

	func is_empty() -> bool:
		return ends.is_empty() and retained_lessons.is_empty() and closes.is_empty() and takes_back.is_empty() and blocked.is_empty() and gone.is_empty()


## What becoming one of `family_id` would do to the lines (DECISIONS「改投提示」): the lines under way
## whose `lapses` would then hold (and do not now), and the lines not begun that a line the family
## begins would exclude. `test` tells whether a condition holds now (quest_condition_test()); the
## family is the only thing taken as changed. A line once cut short never opens again (_look()).
static func family_change(state: CharacterState, family_id: StringName, quests: Array[StoryQuestDefinition], test: Callable) -> FamilyChange:
	var change := FamilyChange.new()
	if state == null or not test.is_valid() or family_id == state.family.family_id:
		return change
	var as_family: Callable = func(condition: JournalEntryDefinition) -> bool:
		return _holds_as(condition, family_id, test)
	var begun: Array[StoryQuestDefinition] = []
	for quest: StoryQuestDefinition in quests:
		if is_active(state, quest):
			if _lapses_now(quest, as_family) and not _lapses_now(quest, test):
				change.ends.append(quest)
			elif quest.lesson_access != null and test.call(quest.lesson_access) and not as_family.call(quest.lesson_access):
				change.retained_lessons.append(quest)
		elif is_done(state, quest) and quest.lapses_after_done and int(state.marks.get(quest.lapsed_mark, 0)) == 0 and as_family.call(quest.lapses) and not test.call(quest.lapses):
			change.takes_back.append(quest)
		elif is_lapsed(state, quest) and quest.starts != null and as_family.call(quest.starts) and not test.call(quest.starts):
			change.gone.append(quest)
		elif not is_started(state, quest) and quest.starts != null and as_family.call(quest.starts) and not test.call(quest.starts):
			if can_start(state, quest, quests):
				begun.append(quest)
			elif _excluded(state, quest, quests):
				change.blocked.append(quest)
	for quest: StoryQuestDefinition in quests:
		if is_started(state, quest) or begun.has(quest) or not can_start(state, quest, quests):
			continue
		for other: StoryQuestDefinition in begun:
			if other.excludes.has(quest.quest_id) or quest.excludes.has(other.quest_id):
				change.closes.append(quest)
				break
	return change


## `condition` as it would hold were the player one of `family_id`: its family parts read that, the
## rest `test`.
static func _holds_as(condition: JournalEntryDefinition, family_id: StringName, test: Callable) -> bool:
	match condition.when:
		JournalEntryDefinition.When.FAMILY:
			return JournalLog.of_family(condition, family_id)
		JournalEntryDefinition.When.ANY:
			return condition.parts.any(func(part: JournalEntryDefinition) -> bool: return _holds_as(part, family_id, test))
		JournalEntryDefinition.When.ALL:
			return condition.parts.all(func(part: JournalEntryDefinition) -> bool: return _holds_as(part, family_id, test))
		JournalEntryDefinition.When.AT_LEAST:
			return condition.parts.filter(func(part: JournalEntryDefinition) -> bool: return _holds_as(part, family_id, test)).size() >= condition.amount
		JournalEntryDefinition.When.NOT:
			return not _holds_as(condition.parts[0], family_id, test)
	return bool(test.call(condition))


## Records what holds now: quests that begin, steps done, quests ended, in the order found.
## `temps` are the player's temp marks, `held` the item definitions carried, `zone_id` where
## the player stands, `worn` the item definitions worn (WEARING), `phase_id` the day's phase (PHASE).
static func record(state: CharacterState, temps: Dictionary[String, int], held: Dictionary[StringName, bool], zone_id: StringName, quests: Array[StoryQuestDefinition], worn: Dictionary[StringName, bool] = {}, phase_id: StringName = &"") -> Array[Fresh]:
	var test: Callable = func(condition: JournalEntryDefinition) -> bool:
		return JournalLog.holds(condition, state, temps, held, zone_id, worn, phase_id)
	return _look(state, quests, test)


## The player asked `npc_id` about `topic` and was answered.
static func heard(state: CharacterState, npc_id: StringName, topic: String, quests: Array[StoryQuestDefinition]) -> Array[Fresh]:
	var test: Callable = func(condition: JournalEntryDefinition) -> bool:
		# The speaker may have been met on this very question. The next periodic
		# check cannot replay HEARD, so resolve their SEEN condition in this pass.
		if condition.when == JournalEntryDefinition.When.SEEN:
			return StringName(condition.key) == npc_id and state.seen_npcs.has(condition.key)
		return condition.when == JournalEntryDefinition.When.HEARD and StringName(condition.key) == npc_id and condition.topic == topic
	return _look(state, quests, test)


## Whether `npc_id`'s answer about `topic` would start a quest or do its current step (heard()
## without recording: the 打听 list marks the topic, DECISIONS「打听话题」).
static func waits_for_heard(state: CharacterState, npc_id: StringName, topic: String, quests: Array[StoryQuestDefinition]) -> bool:
	if state == null:
		return false
	var test: Callable = func(condition: JournalEntryDefinition) -> bool:
		return condition != null and condition.when == JournalEntryDefinition.When.HEARD and StringName(condition.key) == npc_id and condition.topic == topic
	for quest: StoryQuestDefinition in quests:
		if not is_started(state, quest) and can_start(state, quest, quests) and quest.starts != null and test.call(quest.starts):
			return true
		if not is_active(state, quest):
			continue
		var step: StoryQuestDefinition.Step = current_step(state, quest)
		if step == null:
			continue
		if step.is_branch():
			if step.options.any(func(option: StoryQuestDefinition.Option) -> bool: return test.call(option.condition)):
				return true
		elif test.call(step.condition):
			return true
	return false


## The player heard `npc_id` say `text`.
static func chat_heard(state: CharacterState, npc_id: StringName, text: String, quests: Array[StoryQuestDefinition]) -> Array[Fresh]:
	if text.is_empty():
		return []
	var test: Callable = func(condition: JournalEntryDefinition) -> bool:
		return condition.when == JournalEntryDefinition.When.CHAT and StringName(condition.key) == npc_id and text.contains(condition.topic)
	return _look(state, quests, test)


static func _look(state: CharacterState, quests: Array[StoryQuestDefinition], test: Callable) -> Array[Fresh]:
	var recorded: Array[Fresh] = []
	if state == null:
		return recorded
	for quest: StoryQuestDefinition in quests:
		if not is_started(state, quest) and can_start(state, quest, quests) and (quest.starts == null or test.call(quest.starts)):
			_write(state, key_started(quest))
			recorded.append(Fresh.new(Kind.STARTED, quest))
		# Walked to its end, then walked out of (`lapses.after_done`): the mark alone, the quest stays done.
		if quest.lapses_after_done and is_done(state, quest) and int(state.marks.get(quest.lapsed_mark, 0)) == 0 and test.call(quest.lapses):
			state.marks[quest.lapsed_mark] = 1
		if not is_active(state, quest):
			continue
		if _lapse(state, quest, test, recorded):
			continue
		while true:
			var step: StoryQuestDefinition.Step = current_step(state, quest)
			if step == null:
				_write(state, key_done(quest))
				_mark(state, quest.reward)
				recorded.append(Fresh.new(Kind.DONE, quest))
				break
			var fresh: Fresh = null
			if step.is_branch():
				for option: StoryQuestDefinition.Option in step.options:
					if test.call(option.condition):
						_write(state, key_step(quest, step, option))
						_mark(state, option.reward)
						fresh = Fresh.new(Kind.STEP, quest, step, option)
						break
			elif test.call(step.condition):
				_write(state, key_step(quest, step))
				_mark(state, step.reward)
				fresh = Fresh.new(Kind.STEP, quest, step)
			if fresh == null:
				break
			recorded.append(fresh)
		# A choice that ends the line (花紫会 A's 密信 given to 程不平; DECISIONS「选了就断」): the option and its
		# deed are written first, then the line is cut short when its lapses read that option's key.
		if is_active(state, quest):
			_lapse(state, quest, test, recorded)
	return recorded


## Cut short when its `lapses` holds (or one of `lapses_also`, asked in order after it): "#lapsed",
## that way's mark, a LAPSED fresh. False when none holds.
static func _lapse(state: CharacterState, quest: StoryQuestDefinition, test: Callable, recorded: Array[Fresh]) -> bool:
	var mark: String = ""
	if quest.lapses != null and test.call(quest.lapses):
		mark = quest.lapsed_mark
	else:
		var other: StoryQuestDefinition.Lapse = null
		for lapse: StoryQuestDefinition.Lapse in quest.lapses_also:
			if test.call(lapse.when):
				other = lapse
				break
		if other == null:
			return false
		mark = other.mark
	_write(state, key_lapsed(quest))
	if not mark.is_empty():
		state.marks[mark] = 1
	recorded.append(Fresh.new(Kind.LAPSED, quest))
	return true


## Whether the quest would be cut short as `test` judges its conditions.
static func _lapses_now(quest: StoryQuestDefinition, test: Callable) -> bool:
	if quest.lapses != null and test.call(quest.lapses):
		return true
	for lapse: StoryQuestDefinition.Lapse in quest.lapses_also:
		if test.call(lapse.when):
			return true
	return false


## What the 任务 page says of a quest cut short: the text of the way it was (`lapses_also` by its
## mark), else `lapses`' own.
static func lapsed_text(state: CharacterState, quest: StoryQuestDefinition) -> String:
	for lapse: StoryQuestDefinition.Lapse in quest.lapses_also:
		if state != null and int(state.marks.get(lapse.mark, 0)) != 0:
			return lapse.text
	return quest.lapsed_text


static func _write(state: CharacterState, key: String) -> void:
	if not state.quests.has(key):
		state.quests[key] = state.quests.size() + 1


static func _mark(state: CharacterState, reward: StoryQuestDefinition.Reward) -> void:
	if reward == null:
		return
	for mark: String in reward.marks:
		state.marks[mark] = 1
	# 晋阶 (DECISIONS「晋阶」): only one of that family rises in it.
	if not reward.rank_title.is_empty() and state.family.family_id == reward.rank_family and state.affiliation.has_family_rank:
		state.affiliation.family_title = reward.rank_title
	# 分宗 (DECISIONS「分宗」): the same generation in the branch, no master, no betrayal.
	if not reward.branch_to.is_empty() and state.family.family_id == reward.branch_from and state.affiliation.has_family_rank:
		state.family = FamilyState.new(reward.branch_to, state.family.generation)
		state.apprenticeship.master_teacher_id = &""
		state.apprenticeship.legacy_master_name = ""
		state.affiliation.family_title = reward.branch_title


## The quest the 目标 row and the marker follow: an active main-line quest, else the active
## quest begun last; null when none is active.
static func tracked(state: CharacterState, quests: Array[StoryQuestDefinition]) -> StoryQuestDefinition:
	if state == null:
		return null
	var best: StoryQuestDefinition = null
	var best_order: int = -1
	var best_leads: bool = false
	for quest: StoryQuestDefinition in quests:
		if not is_active(state, quest):
			continue
		var main: bool = quest.line == StoryQuestDefinition.LINE_MAIN
		var order: int = int(state.quests[key_started(quest)])
		# Native (势力线第一批 大会 A): of the other lines, one whose step leads somewhere comes before one
		# that only waits (the 虹台大会 begins with every 势力 line, waiting on the 终章).
		var step: StoryQuestDefinition.Step = current_step(state, quest)
		var leads: bool = main or (step != null and step.target != null)
		var best_main: bool = best != null and best.line == StoryQuestDefinition.LINE_MAIN
		if best == null or (main and not best_main) or (main == best_main and (leads and not best_leads or leads == best_leads and order > best_order)):
			best = quest
			best_order = order
			best_leads = leads
	return best


## What to do now: the tracked quest's current step; "" when no quest is active.
static func objective(state: CharacterState, quests: Array[StoryQuestDefinition]) -> String:
	var quest: StoryQuestDefinition = tracked(state, quests)
	var step: StoryQuestDefinition.Step = null if quest == null else current_step(state, quest)
	return "" if step == null else step.objective


## Where the tracked quest's current step leads; null when none or it names no place.
static func target(state: CharacterState, quests: Array[StoryQuestDefinition]) -> StoryQuestDefinition.Target:
	var quest: StoryQuestDefinition = tracked(state, quests)
	var step: StoryQuestDefinition.Step = null if quest == null else current_step(state, quest)
	return null if step == null else step.target_for(state.marks)


## The quests begun, of `line` ("" for every line), the one with the newest record first.
## `test` (a condition -> whether it holds now) fills the current step's checklist; without one
## it stays empty.
static func shown(state: CharacterState, quests: Array[StoryQuestDefinition], line: String = "", test: Callable = Callable()) -> Array[Shown]:
	var result: Array[Shown] = []
	if state == null:
		return result
	for quest: StoryQuestDefinition in quests:
		if not is_started(state, quest) or (not line.is_empty() and quest.line != line):
			continue
		var view := Shown.new()
		view.quest = quest
		view.done = is_done(state, quest)
		view.lapsed = is_lapsed(state, quest)
		view.latest = int(state.quests[key_done(quest) if view.done else key_lapsed(quest) if view.lapsed else key_started(quest)])
		var recorded: Array[Array] = []
		for step: StoryQuestDefinition.Step in quest.steps:
			var option: StoryQuestDefinition.Option = option_taken(state, quest, step)
			var key: String = key_step(quest, step, option)
			if state.quests.has(key):
				var text: String = option.text if option != null else step.text
				recorded.append([int(state.quests[key]), text, step])
				view.latest = maxi(view.latest, int(state.quests[key]))
		recorded.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		for entry: Array in recorded:
			view.entries.append(entry[1])
			view.entry_steps.append(entry[2])
		if view.lapsed:
			view.entries.append(lapsed_text(state, quest))
			view.entry_steps.append(null)
		elif not view.done:
			var step: StoryQuestDefinition.Step = current_step(state, quest)
			view.current = step
			view.objective = "" if step == null else step.objective
			view.checklist = checked_rows(quest.checklist, test) + checked(step, test)
			view.pinned = quest.pinned
			view.pin_rank = quest.pin_rank
		result.append(view)
	# A pinned quest under way first, the higher rank above (DECISIONS「任务级清单」), then the newest news.
	result.sort_custom(func(a: Shown, b: Shown) -> bool:
		var rank_a: int = a.pin_rank if a.pinned else 0
		var rank_b: int = b.pin_rank if b.pinned else 0
		return rank_a > rank_b or rank_a == rank_b and a.latest > b.latest)
	return result


## The lines that tell what was recorded: a quest begun (its title and sentence), a step done
## (【见闻】 and, `with_next`, what to do next), a quest ended.
static func told_lines(fresh: Fresh, with_next: bool, state: CharacterState) -> Array[ColoredLine]:
	var lines: Array[ColoredLine] = []
	match fresh.kind:
		Kind.STARTED:
			# TRANSLATORS: native (任务系统): a quest began: {title} its name, {summary} its sentence on the 任务 page.
			lines.append(ColoredLine.new(_t("【任务】{title}：{summary}").format({"title": _t(fresh.quest.title), "summary": _t(fresh.quest.summary)}), ColoredLine.HIW))
		Kind.STEP:
			# TRANSLATORS: native (任务系统): a quest step was done: {text} what the 任务 page records.
			lines.append(ColoredLine.new(_t("【见闻】{text}").format({"text": _t(fresh.text())}), ColoredLine.HIG))
			var step: StoryQuestDefinition.Step = current_step(state, fresh.quest)
			# A line the same choice cut short (DECISIONS「选了就断」) has no next step to tell.
			if with_next and step != null and not is_lapsed(state, fresh.quest):
				# TRANSLATORS: native (任务系统): under a quest's 【见闻】 line, {next} what to do next.
				lines.append(ColoredLine.new(_t("下一步：{next}").format({"next": _t(step.objective)}), ColoredLine.HIG))
		Kind.DONE:
			# TRANSLATORS: native (任务系统): a quest ended: {title} its name.
			lines.append(ColoredLine.new(_t("【任务完成】{title}").format({"title": _t(fresh.quest.title)}), ColoredLine.HIW))
		Kind.LAPSED:
			# TRANSLATORS: native (任务系统, 线断了): a quest was cut short: {title} its name, {text} why.
			lines.append(ColoredLine.new(_t("【任务中止】{title}：{text}").format({"title": _t(fresh.quest.title), "text": _t(lapsed_text(state, fresh.quest))}), ColoredLine.HIW))
	return lines


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
