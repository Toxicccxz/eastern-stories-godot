class_name CodexContent
extends RefCounted

## The 百科's entries (界面重构 C), put together from the data and what the player has met:
## 江湖常识 are codex.json's topics, 入门 then 传说; 武学 the skills the player has
## learned, 物品 the items they have carried, 门派 the families whose people they have met
## or that they belong to, 人物 the people they have met. Nothing unmet is listed, so
## nothing is given away. 武学 and 门派 lead with what the art or the family is (their `summary`,
## `intro`; DECISIONS「百科重写」), a family's head only once met. Every text is in the shown language.

enum Section { LORE, ARTS, ITEMS, FAMILIES, PEOPLE }

## Section titles, in Section order.
const SECTION_TITLES: Array[String] = ["江湖常识", "武学", "物品", "门派", "人物"]


class Paragraph:
	extends RefCounted
	enum Kind { BODY, HEADING, NOTE, MOVES }
	## MOVES: what its tiles say, one line a move (the page shows the tiles).
	var text: String
	var kind: int
	## MOVES: a school's moves as the fight's tiles (BattleMoveRow).
	var pieces: Array[BattleMoveRow.Piece] = []

	func _init(p_text: String, p_kind: int = Kind.BODY) -> void:
		text = p_text
		kind = p_kind


class Entry:
	extends RefCounted
	var key: String
	var title: String
	## The heading it is listed under ("" none: the section is one list).
	var group: String = ""
	var paragraphs: Array[Paragraph] = []
	## Stable IDs for the bookmark, independent of language and how often a move was seen.
	var read_moves: Array[StringName] = []

	func _init(p_key: String, p_title: String) -> void:
		key = p_key
		title = p_title

	func add(text: String, kind: int = Paragraph.Kind.BODY) -> void:
		paragraphs.append(Paragraph.new(text, kind))

	## Every text of the entry, one per line (tests).
	func text() -> String:
		var lines: Array[String] = [title]
		for paragraph: Paragraph in paragraphs:
			lines.append(paragraph.text)
		return "\n".join(lines)


## Unopened chapters need just the keys and recognised moves. Use exactly the
## same discovery rules, without laying out articles or making pictures for them.
static func entries(section: int, state: CharacterState, catalog: ContentCatalog, index_only: bool = false) -> Array[Entry]:
	match section:
		Section.LORE:
			return _lore(catalog)
		Section.ARTS:
			return _arts(state, catalog, index_only)
		Section.ITEMS:
			return _items(state, catalog, index_only)
		Section.FAMILIES:
			return _families(state, catalog, index_only)
		Section.PEOPLE:
			return _people(state, catalog, index_only)
	return []


static func _lore(catalog: ContentCatalog) -> Array[Entry]:
	var result: Array[Entry] = []
	for topic: CodexTopicDefinition in catalog.codex_topics():
		var entry := Entry.new(String(topic.topic_id), _t(topic.title))
		entry.group = _t(topic.group)
		for index: int in topic.paragraphs.size():
			entry.add(_t(topic.paragraphs[index]), Paragraph.Kind.HEADING if topic.headings.has(index) else Paragraph.Kind.BODY)
		result.append(entry)
	var review: Entry = _tips_review(catalog)
	if review != null:
		# Last of 入门, before 传说.
		var at: int = result.size()
		for index: int in result.size():
			if result[index].group == review.group:
				at = index + 1
		result.insert(at, review)
	return result


## 提示回顾 (DECISIONS「新手提示」): the 新手提示 this machine has learned, as they read, the
## buttons written out on the input in use; none learned, no entry.
static func _tips_review(catalog: ContentCatalog) -> Entry:
	var lines: Array[String] = []
	for tip: TipDefinition in catalog.tips():
		if NewcomerTips.is_learned(tip.tip_id):
			lines.append(TipText.written(_t(tip.hint)))
	if lines.is_empty():
		return null
	var entry := Entry.new("tips.review", _t("提示回顾"))
	entry.group = _t("入门")
	for line: String in lines:
		entry.add(line)
	return entry


## Basic skills first, then the others, each by name as authored.
static func _arts(state: CharacterState, catalog: ContentCatalog, index_only: bool) -> Array[Entry]:
	var result: Array[Entry] = []
	if state == null:
		return result
	var skills: Array[SkillDefinition] = []
	for skill_id: StringName in state.skills.raw_skill_ids():
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill != null:
			skills.append(skill)
	skills.sort_custom(func(a: SkillDefinition, b: SkillDefinition) -> bool:
		return a.display_name < b.display_name if a.kind == b.kind else a.kind == SkillDefinition.Kind.BASIC)
	for skill: SkillDefinition in skills:
		if index_only:
			result.append(Entry.new(String(skill.skill_id), ""))
			continue
		var entry := Entry.new(String(skill.skill_id), _t(skill.display_name))
		if not skill.summary.is_empty():
			entry.add(_t(skill.summary))
		entry.add("{kind} · {type}".format({
			"kind": _t("基本功夫" if skill.kind == SkillDefinition.Kind.BASIC else "特殊技能"),
			"type": _t("知识" if skill.skill_type == SkillDefinition.Type.KNOWLEDGE else "武功"),
		}))
		var uses: Array[String] = []
		for use_id: StringName in skill.valid_enabled_uses():
			var basic: SkillDefinition = catalog.skill(use_id)
			if basic != null and use_id != skill.skill_id:
				uses.append(_t(basic.display_name))
		if not uses.is_empty():
			entry.add(_t("可以激发为：{uses}").format({"uses": _t("、").join(uses)}))
		var functions: Array[String] = []
		for function_id: StringName in skill.exert_functions:
			if skill.exerts(function_id, state) and ExertFunctions.LABELS.has(function_id):
				functions.append(_t(ExertFunctions.LABELS[function_id]))
		if not functions.is_empty():
			entry.add(_t("运功：{functions}").format({"functions": _t("、").join(functions)}))
		entry.add(_t("你的等级：{level}").format({"level": state.skills.raw_level(skill.skill_id)}), Paragraph.Kind.NOTE)
		result.append(entry)
	result.append_array(_schools_seen(state, catalog, index_only))
	return result


## 见识录 (识招, DECISIONS「战斗内容」; 战斗拍数 D, DECISIONS「战斗拍数 D」): one entry per school
## the player has met — its moves watched (MoveRecognition) or learned, only those, as the fight's
## own tiles (DECISIONS「别的界面用同一套画」): each in its tag's colour once read (grey under a 「？」
## until then), how many times it was watched in its corner, the tag that beats it on its slip;
## the school's way in one sentence once its style word is known; what the town
## said of it (CombatInsights: the hearsay heard), what its guide taught and showed (the
## lesson's verdict), and the beat habits read of the NPCs who fight with it. Nothing unmet
## is listed, and no count of what is left. The race's and the weapons' moves and the beasts'
## verbs count as schools here.
static func _schools_seen(state: CharacterState, catalog: ContentCatalog, index_only: bool = false) -> Array[Entry]:
	var result: Array[Entry] = []
	if state == null or catalog == null or catalog.pacing().decision_rules().recognise_after <= 0:
		return result
	var rules: CombatDecisionRules = catalog.pacing().decision_rules()
	var reader := MoveRecognition.Reader.new(state, rules, catalog)
	for rung: SparLadder.Rung in catalog.ladder.rungs:
		if state.marks.has(rung.victory()):
			if index_only:
				result.append(Entry.new(rung.victory(), ""))
				continue
			var name: String = _t(catalog.npc(rung.opponents[0]).display_name)
			var page := Entry.new(rung.victory(), ShownText.of(_t("较技 · {npc}").format({"npc": name})))
			page.add(_t(rung.line))
			result.append(page)
	var schools: Array = []
	for skill_id: StringName in catalog.skill_ids():
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill.action_set() != null:
			schools.append(["moves/%s" % skill_id, skill.display_name, skill.action_set(), skill])
	schools.append(["moves/race/human", _t("拳脚"), catalog.combat_actions().race_action_set(NpcCharacterStateFactory.HUMAN_RACE_ID), null, &"unarmed"])
	for skill_type: StringName in catalog.combat_actions().weapon_skill_types():
		var weapon: SkillDefinition = catalog.skill(skill_type)
		schools.append(["moves/weapon/%s" % skill_type, weapon.display_name if weapon != null else String(skill_type), catalog.combat_actions().weapon_action_set(skill_type), null, skill_type])
	var beast: Array[CombatActionDefinition] = []
	for verb: StringName in BeastCombatActionDefinitions.VERBS:
		beast.append(BeastCombatActionDefinitions.action(verb))
	schools.append(["moves/race/beast", _t("禽兽"), CombatActionSet.new(beast), null])
	for school: Array in schools:
		var set: CombatActionSet = school[2]
		if set == null or set.is_empty():
			continue
		var skill: SkillDefinition = school[3]
		var skill_id: StringName = skill.skill_id if skill != null else (school[4] if school.size() > 4 else &"")
		var watched: bool = false
		var lines: Array[String] = []
		var met: Array[CombatActionDefinition] = []
		var read_moves: Array[StringName] = []
		var known_all: bool = true
		for action: CombatActionDefinition in set.actions():
			var seen: int = MoveRecognition.times_seen(state, action.action_id)
			var own: bool = reader.is_own(action.action_id)
			if seen <= 0 and not own:
				continue
			watched = true
			var known: bool = reader.recognised(action)
			if known:
				read_moves.append(action.action_id)
			if index_only:
				continue
			met.append(action)
			known_all = known_all and known
			# Its name in the shown language (a 「」 name is taken from its text there: BattleNarrator).
			var name: String = BattleNarrator.shown_move_name(action)
			var parts: Array[String] = [name]
			if known:
				parts.append(CombatMoveTags.label(action.tag))
				var weakness: StringName = MoveRecognition.weakness(action.tag)
				if not weakness.is_empty():
					parts.append(_t("破绽：{tag}").format({"tag": CombatMoveTags.label(weakness)}))
			else:
				parts.append(_t("？"))
			if seen > 0:
				parts.append(_t("见过 {n} 次").format({"n": seen}))
			lines.append(_t(" · ").join(parts))
		var told: Array[String] = []
		if not index_only or not watched:
			told = _school_told(state, catalog, skill, skill_id)
		if not watched and told.is_empty():
			continue
		var entry := Entry.new(school[0], "")
		entry.read_moves = read_moves
		result.append(entry)
		if index_only:
			continue
		entry.title = _t("见识录 · {school}").format({"school": _t(school[1])})
		if watched:
			entry.add(_t("看熟一招（见过 {n} 次）就认得它的快、重、虚、守和破绽；自家门派的招一学就认得。").format({"n": rules.recognise_after}) if not known_all else _t("这一路的招你都认得。"))
		if skill != null and skill.skeleton != null and not skill.skeleton.style_line.is_empty() and reader.style_known(skill):
			# TRANSLATORS: a school's way on its 见识录 entry: {word} the style word (候隙), {line} the way in one sentence.
			entry.add(_t("打法 · {word}：{line}").format({"word": _t(skill.skeleton.style_word), "line": _t(skill.skeleton.style_line)}), Paragraph.Kind.HEADING)
		if watched:
			entry.add("\n".join(lines), Paragraph.Kind.MOVES)
			entry.paragraphs[-1].pieces = _seen_pieces(met, state, catalog, BattlePictures.shared().basic_of(skill) if skill != null else skill_id)
		for line: String in told:
			entry.add(line, Paragraph.Kind.NOTE)
	return result


## `met` as tiles: no key (nothing is played here), how often each was watched, and on the slip
## what beats it.
static func _seen_pieces(met: Array[CombatActionDefinition], state: CharacterState, catalog: ContentCatalog, basic: StringName) -> Array[BattleMoveRow.Piece]:
	var pieces: Array[BattleMoveRow.Piece] = BattleMoveRow.moves_of(met, state, catalog, basic, false)
	for piece: BattleMoveRow.Piece in pieces:
		piece.owned = true
		piece.seen = MoveRecognition.times_seen(state, piece.id)
		var weakness: StringName = MoveRecognition.weakness(piece.tag) if piece.read else &""
		if not weakness.is_empty():
			piece.text += "\n" + _t("破绽：{tag}").format({"tag": CombatMoveTags.label(weakness)})
		if piece.seen > 0:
			var watched: String = _t("见过 {n} 次").format({"n": piece.seen})
			# (What is said of one not read is a sentence: it comes last.)
			piece.sub = _t(" · ").join([piece.sub, watched] if piece.read else [watched, piece.sub])
	return pieces


## 战斗拍数 D: what the player was told and shown of the school `skill` (`skill_id` for a
## weapon's or the race's moves): the hearsay heard, each with who said it; the guide's 打法
## taught; the lesson's verdict; the beat habits read of the NPCs fighting with it.
static func _school_told(state: CharacterState, catalog: ContentCatalog, skill: SkillDefinition, skill_id: StringName) -> Array[String]:
	var told: Array[String] = []
	if skill_id.is_empty():
		return told
	if skill != null:
		var guide: FamilyDefinition.SchoolGuide = catalog.guide_for(skill_id)
		var master: NpcDefinition = null if guide == null else catalog.npc(guide.master_id)
		for line: FamilyDefinition.Hearsay in catalog.hearsay_for(skill_id):
			if not CombatInsights.has_heard(state, line.key):
				continue
			var npc: NpcDefinition = catalog.npc(line.npc_id)
			# Credit someone the player actually asked, even when the stalls close.
			if not line.also_from.is_empty():
				var other := catalog.npc(line.also_from)
				if other != null and state.asked_topics.has(NpcInquiry.heard_key(other, line.topic)):
					npc = other
			# TRANSLATORS: a line of hearsay on a 见识录 entry: {npc} who said it, {line} what.
			told.append(_t("{npc}说过：{line}").format({"npc": npc.short_name() if npc != null else String(line.npc_id), "line": CombatInsights.fill(line.say, master).replace("$RESPECT", "")}))
		if guide != null:
			var npc: NpcDefinition = catalog.npc(guide.npc_id)
			var name: String = npc.short_name() if npc != null else String(guide.npc_id)
			if CombatInsights.taught(state, skill_id) and not guide.teach.is_empty():
				# TRANSLATORS: the guide's teaching on a 见识录 entry: {npc} the guide, {line} their first line.
				told.append(_t("{npc}讲过：{line}").format({"npc": name, "line": CombatInsights.fill(guide.teach[0], master)}))
			var verdict: int = CombatInsights.lesson_verdict(state, skill_id)
			if verdict != 0:
				# TRANSLATORS: the guide's verdict after their lesson, on a 见识录 entry: {npc} the guide, {line} the verdict.
				told.append(_t("{npc}拆过招，说：{line}").format({"npc": name, "line": CombatInsights.fill(CombatInsights.verdict_line(guide, verdict), master)}))
	for habit: CombatInsights.Habit in CombatInsights.habits_of_school(state, skill_id):
		var npc: NpcDefinition = catalog.npc(habit.npc_id)
		var name: String = npc.short_name() if npc != null else String(habit.npc_id)
		# TRANSLATORS: a move of that tag in a beat habit: {tag} 快 / 重 / 虚 / 守 / 平.
		var what: String = _t("绝招") if habit.tag == &"perform" else _t("{tag}招").format({"tag": CombatMoveTags.label(habit.tag) if habit.tag != CombatBeatRules.COST_PLAIN else _t("平")})
		if habit.always():
			# TRANSLATORS: a beat habit read of an NPC: {npc} who, {beat} which beat of a round (1 the first), {tag} 快 / 重 / 虚 / 守 / 绝招.
			told.append(_t("{npc}的第 {beat} 拍总是{tag}（看过 {n} 回）。").format({"npc": name, "beat": habit.beat, "tag": what, "n": habit.total}))
		else:
			# TRANSLATORS: the same, most of the time.
			told.append(_t("{npc}的第 {beat} 拍多半是{tag}（{m} 回里有 {n} 回）。").format({"npc": name, "beat": habit.beat, "tag": what, "m": habit.total, "n": habit.count}))
	return told


## In the order first carried.
static func _items(state: CharacterState, catalog: ContentCatalog, index_only: bool) -> Array[Entry]:
	var result: Array[Entry] = []
	if state == null:
		return result
	for item_id: String in _in_order(state.known_items):
		var content: ItemContentDefinition = catalog.item(StringName(item_id))
		if content == null:
			continue
		if index_only:
			result.append(Entry.new(item_id, ""))
			continue
		var entry := Entry.new(item_id, _t(content.display_name))
		var description: String = content.shown_description().strip_edges()
		if description.is_empty():
			entry.add(_t("没有什么特别之处。"), Paragraph.Kind.NOTE)
		else:
			entry.add(description)
		result.append(entry)
	return result


## The player's own family first, then by when one of its people was first met.
static func _families(state: CharacterState, catalog: ContentCatalog, index_only: bool) -> Array[Entry]:
	var result: Array[Entry] = []
	if state == null:
		return result
	var order: Array[StringName] = []
	var members: Dictionary[StringName, Array] = {}
	var own: StringName = state.family.family_id
	if not own.is_empty() and catalog.family(own) != null:
		order.append(own)
		members[own] = []
	for npc_id: String in _in_order(state.seen_npcs):
		var npc: NpcDefinition = catalog.npc(StringName(npc_id))
		var family: FamilyDefinition = null if npc == null else _family_of(npc, catalog)
		if family == null:
			continue
		if not members.has(family.family_id):
			order.append(family.family_id)
			members[family.family_id] = []
		if not index_only:
			members[family.family_id].append(npc.short_name())
	for family_id: StringName in order:
		if index_only:
			result.append(Entry.new(String(family_id), ""))
			continue
		var family: FamilyDefinition = catalog.family(family_id)
		var entry := Entry.new(String(family_id), _t(family.display_name))
		if not family.intro.is_empty():
			entry.add(_t(family.intro))
		var head: NpcDefinition = null if family.head_id.is_empty() or not state.seen_npcs.has(String(family.head_id)) else catalog.npc(family.head_id)
		if head != null:
			# TRANSLATORS: a family's head on its 百科 entry, once met: {head} their name, {seat} where they sit.
			entry.add(_t("为首的是{head}，在{seat}。").format({"head": head.short_name(), "seat": _t(family.seat)}), Paragraph.Kind.NOTE)
		if family_id == own:
			entry.add(_t("你是{family}的弟子。").format({"family": _t(family.display_name)}))
		var names: Array[String] = []
		for name: String in members[family_id]:
			names.append(name)
		if not names.is_empty():
			entry.add(_t("你见过的门人：{names}").format({"names": _t("、").join(names)}))
		result.append(entry)
	return result


## In the order first met.
static func _people(state: CharacterState, catalog: ContentCatalog, index_only: bool) -> Array[Entry]:
	var result: Array[Entry] = []
	if state == null:
		return result
	for npc_id: String in _in_order(state.seen_npcs):
		var npc: NpcDefinition = catalog.npc(StringName(npc_id))
		if npc == null:
			continue
		if index_only:
			result.append(Entry.new(npc_id, ""))
			continue
		var entry := Entry.new(npc_id, npc.short_name())
		var description: String = _t(npc.description).strip_edges()
		if description.is_empty():
			entry.add(_t("你没有特别留意过此人的模样。"), Paragraph.Kind.NOTE)
		else:
			entry.add(description)
		var family: FamilyDefinition = _family_of(npc, catalog)
		if family != null:
			entry.add(_t("门派：{family}").format({"family": _t(family.display_name)}), Paragraph.Kind.NOTE)
		result.append(entry)
	return result


static func _family_of(npc: NpcDefinition, catalog: ContentCatalog) -> FamilyDefinition:
	var teaching: NpcTeaching = npc.teaching()
	if teaching == null or not teaching.has_family():
		return null
	return catalog.family_named(teaching.family_name)


## The keys of an {id: order} record, by order.
static func _in_order(counts: Dictionary[String, int]) -> Array[String]:
	var keys: Array[String] = []
	keys.assign(counts.keys())
	keys.sort_custom(func(a: String, b: String) -> bool: return counts[a] < counts[b])
	return keys


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
