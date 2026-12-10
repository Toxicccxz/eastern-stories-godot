class_name NpcInquiryRule
extends RefCounted

## One branch of an inquiry answered by a function that acts (d/green/npc/shen.c
## give_jade(), sell_drug()): the first rule whose `asker_marks` the asker all has
## decides. It says its lines, sets `mark_asker` on the asker and makes `gives`, an
## item the NPC hands over (give.c); an F_UNIQUE item that already exists somewhere
## (violate_unique()) is not made, and `taken_lines` are said instead, without the mark.
## No rule matching is the function printing nothing (command("?")): ask.c goes on to
## its own lines. The marks hold d/green's set_temp() flags (DECISIONS 青石村 B).
## A rule with a `chance` (chess_player.c play_chess(): random(100) < 50) draws once
## when its marks match; a miss goes on to the next rule. `lines` may be a list in the
## order the function prints them (say, write, say). `hands_over` is something the NPC
## carries (command("give …")), `amount` of it, told by give.c's line; `after` is said
## once it was handed over, `after_empty` when the NPC has none left.
## daemon/class/bonze/master.c ask_for_join() asks the asker's query("class") and
## query("gender") (`asker_class`, `asker_gender`: "" any) and set_temp()s a flag
## (`temp_asker`: a temp, not kept by a save, DECISIONS 晚月庄 A). `forgets` are the topics
## the NPC deletes once it answered (d/choyin/npc/girl.c's delete("inquiry/游晋")).
## `make` is what the NPC tells over the next seconds (NpcMaking: d/canyon/npc/captain.c's
## tell_story(), call_out("make_stage", 2, who, 0)); it said nothing at once.
## d/snow/npc/guard.c ask_me() (DECISIONS「刘安禄的揭露」): `asker_exp_at_least` is the
## asker's combat_exp the function wants; `npc_flag` / `unless_npc_flag` an object variable
## of the NPC (query("revealed")); `mood` the NpcMood (its hooks' `moods`) it puts itself in;
## `attacks` kill_ob() on the asker.
var asker_exp_at_least: int = 0
var npc_flag: StringName = &""
var unless_npc_flag: StringName = &""
var mood: String = ""
var attacks: bool = false
## Native (主线 第五章; DECISIONS「第五章 人证」): once it has answered, the NPC leaves for good
## (an act's `leave`: 陈显祖 told 走吧 takes his box and is not seen again).
var leaves: bool = false
## Native (势力线第一批 天邪 A; DECISIONS「拿错了人」): an NPC definition the first of which, standing in
## the asked one's room, leaves for good with this answer (an act's `leave` naming an NPC: the spy
## who slips away while the wrong man is held); "" none.
var also_leaves: StringName = &""
## Native (势力线第二批 晚月 B; DECISIONS「演完回屋」): once it has answered, the stage of the asked one's map is
## judged again in front of the player (as an act's `restage`): one the answer takes off goes, one it brings on comes.
var restage: bool = false
## Native (终章 C; DECISIONS「结局讲述」): once it has answered, this ending is told (the player who
## stays in the ice: 璃虹's 我留下); "" for none.
var epilogue: StringName = &""
## Native (势力线第二批 晚月 A; DECISIONS「问话给头衔」): the title the answer gives the asker (an act's
## `title`, ES2's set("title")): 蓝止萍's word makes one 晚月庄护法; "" for none.
var title: String = ""
## Native (势力线第二批 花紫会 B; DECISIONS「问话清偷窃记录」): the answer clears the asker's caught steals (CrimeRecord
## thief, ES2's query("thief")): 认了二十三个结, the 真龙头's word with the 衙门 wipes the record.
var pardons_thief: bool = false
var asker_marks: Array[String] = []
## Native (主线 A; DECISIONS「剧情演出」): an alias something the asker carries answers to
## (present(id, me), as ScriptedAct's `carries`): a letter of introduction shown, a token in hand.
## The catalog checks some item answers to it (DECISIONS「任务物品不丢」).
var asker_carries: String = ""
## Native (主线物品; DECISIONS「任务物品不丢」): an alias nothing the asker carries answers to (the
## letter lost, stolen or burnt: the one who wrote it writes another).
var asker_not_carries: String = ""
## Native (主线 B): marks the asker must NOT have (the other side of a choice already made).
var asker_lacks: Array[String] = []
var asker_class: StringName = &""
var asker_gender: StringName = &""
## Native (势力线第一批; DECISIONS「问话看门派」): the family the asker must be of (FamilyState.family_id;
## NpcObjectRule's `giver_family` on the asking side): what a master says to its own only.
var asker_family: StringName = &""
## Native (势力线第二批 官府 A; DECISIONS「问话看偷窃记录」): the asker's caught steals (CrimeRecord.thief, ES2's
## query("thief")) must be more than this for the rule to match (程不平 will not make a 惯窃 his 捕快:
## rankd.c's 惯窃 is above 10); -1 for none.
var asker_thief_above: int = -1
## Native (志怪甲; DECISIONS「志怪甲」): any condition the rule asks of the asker besides (a `when`
## as a journal entry's: at_least so many clues written on the 任务 page before the 老太婆 hears).
## Judged by the caller's `holds` (NpcInquiry.Asker.holds); with none it holds for nobody. null: none.
var asker_when: JournalEntryDefinition = null
var lines: Array[NpcLine] = []
var mark_asker: String = ""
## Native (主线 第四章): more marks set on the asker at once (an answer that is both a choice
## recorded and a thing told: 瑷伦's answer to 你拿它去做什么 and where the 冰匣 is).
var marks_asker: Array[String] = []
var temp_asker: String = ""
var gives: StringName = &""
## Native (势力线第一批 东方神教 B; DECISIONS「收走」): items (by definition) the asker carries that the
## answer takes, one of each (an act's `take` on the asking side: the 黑木令 handed back for the 赤铜令,
## the 冰凿 shown as the proof of a deed); one not carried is passed over.
var takes: Array[StringName] = []
var taken_lines: Array[NpcLine] = []
var chance_below: int = 0
var chance_of: int = 0
var hands_over: StringName = &""
var amount: int = 0
## 战斗拍数 D: the CombatInsights key the asker gets for hearing this rule (hearsay/<skill>/<n>,
## taught/<skill>; FamilyDefinition); "" for the NPC's own rules. Set by the catalog builder,
## not read from a record.
var hearsay: String = ""
var after: Array[NpcLine] = []
var after_empty: Array[NpcLine] = []
## feature/vendor.c do_vendor_list() (a vendor's `(: do_vendor_list :)` topic): the
## vendor's goods and prices, write()n to the asker.
var vendor_list: bool = false
var forgets: Array[String] = []
var make: NpcMaking


func matches(marks: Dictionary[String, int], class_id: StringName = &"", gender: StringName = &"", combat_exp: int = 0, npc_flags: Dictionary[StringName, bool] = {}, carried: Array[String] = [], family_id: StringName = &"", thief: int = 0, holds: Callable = Callable()) -> bool:
	if asker_when != null and not (holds.is_valid() and holds.call(asker_when)):
		return false
	if (not asker_class.is_empty() and class_id != asker_class) or (not asker_gender.is_empty() and gender != asker_gender):
		return false
	if not asker_family.is_empty() and family_id != asker_family:
		return false
	if not asker_carries.is_empty() and not carried.has(asker_carries):
		return false
	if not asker_not_carries.is_empty() and carried.has(asker_not_carries):
		return false
	for mark: String in asker_lacks:
		if marks.get(mark, 0) != 0:
			return false
	if combat_exp < asker_exp_at_least:
		return false
	if asker_thief_above >= 0 and thief <= asker_thief_above:
		return false
	if (not npc_flag.is_empty() and not npc_flags.get(npc_flag, false)) or (not unless_npc_flag.is_empty() and npc_flags.get(unless_npc_flag, false)):
		return false
	for mark: String in asker_marks:
		if marks.get(mark, 0) == 0:
			return false
	return true


static func decide(rules: Array[NpcInquiryRule], marks: Dictionary[String, int], random: WorldInteractionRandomSource = null, class_id: StringName = &"", gender: StringName = &"", combat_exp: int = 0, npc_flags: Dictionary[StringName, bool] = {}, carried: Array[String] = [], family_id: StringName = &"", thief: int = 0, holds: Callable = Callable()) -> NpcInquiryRule:
	for rule: NpcInquiryRule in rules:
		if not rule.matches(marks, class_id, gender, combat_exp, npc_flags, carried, family_id, thief, holds):
			continue
		if rule.chance_of > 0 and (random == null or random.legacy_random(rule.chance_of) >= rule.chance_below):
			continue
		return rule
	return null


static func from_record(reader: ContentRecordReader) -> NpcInquiryRule:
	var rule := NpcInquiryRule.new()
	rule.asker_marks = reader.text_list("asker_marks")
	rule.asker_carries = reader.text("asker_carries")
	rule.asker_not_carries = reader.text("asker_not_carries")
	rule.asker_lacks = reader.text_list("asker_lacks")
	rule.asker_exp_at_least = reader.integer("asker_exp_at_least", 0)
	rule.asker_thief_above = reader.integer("asker_thief_above", -1)
	if reader.has("asker_when"):
		rule.asker_when = JournalEntryDefinition.new()
		JournalEntryDefinition.read_when(reader, rule.asker_when, "asker_when")
	rule.npc_flag = StringName(reader.text("npc_flag"))
	rule.unless_npc_flag = StringName(reader.text("unless_npc_flag"))
	rule.mood = reader.text("mood")
	rule.attacks = reader.boolean("attacks", false)
	rule.leaves = reader.boolean("leaves", false)
	rule.also_leaves = StringName(reader.text("also_leaves"))
	rule.restage = reader.boolean("restage", false)
	rule.epilogue = StringName(reader.text("epilogue"))
	rule.title = reader.text("title")
	rule.pardons_thief = reader.boolean("pardons_thief", false)
	if rule.leaves and rule.attacks:
		reader.fail("leaves", "one that leaves does not attack")
	rule.asker_class = StringName(reader.text("asker_class"))
	rule.asker_family = StringName(reader.text("asker_family"))
	rule.asker_gender = StringName(reader.text("asker_gender"))
	if not rule.asker_gender.is_empty() and not NpcTeaching.GENDERS.has(rule.asker_gender):
		reader.fail("asker_gender", "expected one of %s" % [NpcTeaching.GENDERS])
	if reader.has("lines"):
		for line: ContentRecordReader in reader.children("lines"):
			var parsed: NpcLine = NpcLine.from_record(line)
			line.finish()
			if parsed != null:
				rule.lines.append(parsed)
	else:
		rule.lines = NpcLine.optional_lines(reader)
	var chance: ContentRecordReader = reader.child("chance")
	if chance != null:
		rule.chance_below = chance.required_integer("below")
		rule.chance_of = chance.required_integer("of")
		chance.finish()
		if rule.chance_of < 1 or rule.chance_below < 0 or rule.chance_below > rule.chance_of:
			reader.fail("chance", "needs 0 <= below <= of, of > 0")
	rule.hands_over = StringName(reader.text("hands_over"))
	rule.amount = reader.integer("amount", 0)
	for key: String in ["after", "after_empty"]:
		var said: Array[NpcLine] = []
		if reader.has(key):
			for line: ContentRecordReader in reader.children(key):
				var parsed: NpcLine = NpcLine.from_record(line)
				line.finish()
				if parsed != null:
					said.append(parsed)
		if key == "after":
			rule.after = said
		else:
			rule.after_empty = said
	if rule.hands_over.is_empty() and (rule.amount != 0 or not rule.after.is_empty() or not rule.after_empty.is_empty()):
		reader.fail("hands_over", "amount, after and after_empty go with hands_over")
	rule.vendor_list = reader.boolean("vendor_list", false)
	rule.mark_asker = reader.text("mark_asker")
	rule.marks_asker = reader.text_list("marks_asker")
	rule.temp_asker = reader.text("temp_asker")
	rule.gives = StringName(reader.text("gives"))
	for item_id: String in reader.text_list("takes"):
		rule.takes.append(StringName(item_id))
	rule.forgets = reader.text_list("forgets")
	var make: ContentRecordReader = reader.child("make")
	if make != null:
		rule.make = NpcMaking.from_record(make)
	var taken: ContentRecordReader = reader.child("taken")
	if taken != null:
		rule.taken_lines = NpcLine.optional_lines(taken)
		taken.finish()
		if rule.gives.is_empty():
			reader.fail("taken", "is said only instead of `gives`")
	reader.finish()
	if rule.lines.is_empty() and rule.gives.is_empty() and rule.hands_over.is_empty() and not rule.vendor_list and rule.make == null and rule.mood.is_empty() and not rule.attacks:
		reader.fail("", "says or gives something")
	return rule
