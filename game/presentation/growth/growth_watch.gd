class_name GrowthWatch
extends RefCounted

## 成长时刻 (DECISIONS「练功演出」): what the player gained since the last look, read off their own
## state — a skill's level, a skill first learned, a maximum of 内力 / 法力 / 灵力 raised, a master
## taken, a 绝招 taught, a quest begun, advanced or ended, a story's thing first come by. It asks no rule and no command what
## happened: whatever raised the number (a master's lesson, a blow in a fight, a book, a
## quest's reward) is seen the same way, and nothing has to remember to tell it.
## A skill counts as learned once it has a level or some progress (a first lesson refused leaves
## an empty entry behind).
## The first look only takes the state in (a journey begun or loaded gains nothing by it); a
## loss (a death's penalty) is taken in without a word. More than `bulk` of one kind at once is
## a set-up (a test's, a tool's), not a gain: none of that kind is told.
## Pure: it keeps what it saw and changes nothing.

const SKILL_LEVEL: StringName = &"skill_level"
const SKILL_LEARNED: StringName = &"skill_learned"
## A 绝招 a story's lesson gives (SkillDefinition.perform_when), its subject; `skill_id` whose it is.
const PERFORM_TAUGHT: StringName = &"perform_taught"
const MAXIMUM_UP: StringName = &"maximum_up"
const APPRENTICED: StringName = &"apprenticed"
const QUEST_STARTED: StringName = &"quest_started"
const QUEST_UPDATED: StringName = &"quest_updated"
const QUEST_LAPSED: StringName = &"quest_lapsed"
const QUEST_DONE: StringName = &"quest_done"
const KEY_ITEM: StringName = &"key_item"
## Every kind, in the order one look tells them. A handover reads before
## the new destination, so that destination is the last thing the player sees.
const KINDS: Array[StringName] = [APPRENTICED, SKILL_LEARNED, PERFORM_TAUGHT, SKILL_LEVEL, MAXIMUM_UP, KEY_ITEM, QUEST_DONE, QUEST_LAPSED, QUEST_STARTED, QUEST_UPDATED]
## The maxima watched (MAXIMUM_UP's subject).
const INNER_FORCE: StringName = &"inner_force"
const MANA: StringName = &"mana"
const ATMAN: StringName = &"atman"
## Lowest to highest precedence when the same action produces several records.
const QUEST_KINDS: Array[StringName] = [QUEST_UPDATED, QUEST_STARTED, QUEST_DONE, QUEST_LAPSED]


## One gain: what it is, whose (the skill's id, the maximum's name, the master's teacher id, the
## quest's id, the item's definition id), and its number now (the level, the maximum; else 0).
class Moment:
	extends RefCounted
	var kind: StringName
	var subject: StringName
	var value: int = 0
	## APPRENTICED: the family now (&"" none) and the master's name as the state keeps it.
	var family_id: StringName = &""
	var master_name: String = ""
	## PERFORM_TAUGHT: the skill it is used through.
	var skill_id: StringName = &""
	## A guide/errand on the same page as the story quests.
	var chain: JournalChainDefinition
	var entry: JournalEntryDefinition

	func _init(p_kind: StringName, p_subject: StringName, p_value: int = 0) -> void:
		kind = p_kind
		subject = p_subject
		value = p_value


var _seen: bool = false
var _levels: Dictionary[StringName, int] = {}
var _maxima: Dictionary[StringName, int] = {}
var _master: StringName = &""
var _journal_keys: int = -1
var _quest_keys: Dictionary[String, int] = {}
## Each story's thing held at some look since reset(): put down and picked up, it is no gain.
var _items: Dictionary[StringName, bool] = {}
## Each 绝招 taught as of some look since reset(): one a later lesson took the place of stays seen.
var _taught: Dictionary[StringName, bool] = {}


## What was seen is forgotten: the next look only takes the state in.
func reset() -> void:
	_seen = false
	_levels.clear()
	_maxima.clear()
	_master = &""
	_journal_keys = -1
	_quest_keys.clear()
	_items.clear()
	_taught.clear()


## A handover and its destination should be read together even on a look
## that would normally skip rebuilding the inventory.
func journal_changed(state: CharacterState) -> bool:
	return state.quests.size() != _quest_keys.size() or state.journal.size() != _journal_keys


## The gains since the last look, in KINDS' order. `key_items`: the definition ids of the
## story's things the player holds now. `taught`: the 绝招 a lesson has given them (id -> the skill it is
## used through; GrowthMoments). `always`: skills whose learning is told however many came at once
## (练功演出 has just shown the master go through them). `later`: skills he is still to go through: not
## taken in yet, looked at again.
func look(state: CharacterState, key_items: Array[StringName] = [], bulk: int = 3, chains: Array[JournalChainDefinition] = [], taught: Dictionary[StringName, StringName] = {}, always: Array[StringName] = [], later: Array[StringName] = []) -> Array[Moment]:
	var found: Array[Moment] = []
	if state == null:
		return found
	var first: bool = not _seen
	_seen = true
	# A master taken (or changed): the id the state keeps.
	var master: StringName = state.apprenticeship.master_teacher_id
	if master != _master and not master.is_empty():
		var taken := Moment.new(APPRENTICED, master)
		taken.family_id = state.family.family_id
		taken.master_name = state.apprenticeship.legacy_master_name
		found.append(taken)
	_master = master
	# Skills: one not seen before was learned; a level above the one seen was gained.
	var levels: Dictionary[StringName, int] = {}
	for skill_id: StringName in state.skills.raw_skill_ids():
		var level: int = state.skills.raw_level(skill_id)
		if not _levels.has(skill_id):
			# learn.c enters a new skill at level 0 before it asks whether the lesson can be had
			# (潜能, the teacher's 精): with nothing learned yet it is not learned, and is looked
			# at again.
			if level <= 0 and state.skills.learned_progress(skill_id) <= 0:
				continue
			if later.has(skill_id) and not first:
				continue
			found.append(Moment.new(SKILL_LEARNED, skill_id, level))
		elif level > _levels[skill_id]:
			found.append(Moment.new(SKILL_LEVEL, skill_id, level))
		levels[skill_id] = level
	_levels = levels
	var maxima: Dictionary[StringName, int] = {
		INNER_FORCE: state.recovery.inner_force.maximum, MANA: state.recovery.mana.maximum, ATMAN: state.recovery.atman.maximum,
	}
	for power: StringName in maxima:
		if maxima[power] > int(_maxima.get(power, maxima[power])):
			found.append(Moment.new(MAXIMUM_UP, power, maxima[power]))
	_maxima = maxima
	# Both ledgers number their entries from one and only append. A load/reset
	# takes a new baseline, even when the other journey had the same size.
	if state.quests.size() != _quest_keys.size():
		if not first:
			found.append_array(_story_changes(state, _quest_keys))
		_quest_keys = state.quests.duplicate()
	if not first and state.journal.size() > _journal_keys:
		for view: JournalLog.Shown in JournalLog.shown(state, chains):
			if view.latest <= _journal_keys:
				break
			var change := _errand_change(state, view, _journal_keys)
			if change != null:
				found.append(change)
	_journal_keys = state.journal.size()
	for item_id: StringName in key_items:
		if not _items.has(item_id):
			_items[item_id] = true
			found.append(Moment.new(KEY_ITEM, item_id))
	for perform_id: StringName in taught:
		if not _taught.has(perform_id):
			_taught[perform_id] = true
			var given := Moment.new(PERFORM_TAUGHT, perform_id)
			given.skill_id = taught[perform_id]
			found.append(given)
	if first:
		return []
	var counts: Dictionary[StringName, int] = {}
	for moment: Moment in found:
		counts[moment.kind] = int(counts.get(moment.kind, 0)) + 1
	var told: Array[Moment] = []
	for kind: StringName in KINDS:
		var many: bool = int(counts.get(kind, 0)) > bulk
		for moment: Moment in found:
			if moment.kind == kind and (not many or (kind == SKILL_LEARNED and always.has(moment.subject))):
				told.append(moment)
	return told


## StoryQuestLog keys: one notice for the whole change, even for a branch and
## several steps together. A terminal result takes precedence over a start.
static func _story_changes(state: CharacterState, previous: Dictionary[String, int]) -> Array[Moment]:
	var changes: Dictionary[StringName, Moment] = {}
	for key: String in state.quests:
		if previous.has(key):
			continue
		var id := StringName(key.get_slice("#", 0).get_slice("/", 0))
		var kind := QUEST_UPDATED
		if key.ends_with("#done"):
			kind = QUEST_DONE
		elif key.ends_with("#lapsed"):
			kind = QUEST_LAPSED
		elif key.ends_with("#started"):
			kind = QUEST_STARTED
		if not changes.has(id) or QUEST_KINDS.find(kind) > QUEST_KINDS.find(changes[id].kind):
			changes[id] = Moment.new(kind, id)
	return changes.values()


## Only actionable chains belong on a scroll. Seeing somebody (the opening
## greeting, for example) by itself gives no second scroll beside the main quest.
static func _errand_change(state: CharacterState, view: JournalLog.Shown, since: int) -> Moment:
	var chain := view.chain
	var entry: JournalEntryDefinition = view.entries[-1]
	if not announces(chain, entry):
		return null
	var kind := QUEST_STARTED
	for previous: JournalEntryDefinition in view.entries:
		if state.journal[chain.key_of(previous)] <= since and announces(chain, previous):
			if previous.final:
				return null
			kind = QUEST_UPDATED
	if JournalLog.finished(state, chain):
		kind = QUEST_DONE
	var change := Moment.new(kind, chain.chain_id)
	change.chain = chain
	change.entry = entry
	return change


static func announces(chain: JournalChainDefinition, entry: JournalEntryDefinition) -> bool:
	return (chain.guide or chain.line == StoryQuestDefinition.LINE_ERRAND) and entry.when != JournalEntryDefinition.When.SEEN
