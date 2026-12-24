class_name NpcObjectRule
extends RefCounted

## One branch of an NPC's own accept_object(who, ob) (d/snow/npc/keeper.c and the
## like), tested by cmds/std/give.c before anything changes hands. The first rule
## whose conditions all hold decides; an NPC without rules has no accept_object()
## and takes nothing. Conditions: the item's value() range, its liquid type and how
## much is left, a flag of the NPC (drunk.c has_alcohol), a mark of the giver
## (marks/魏无极), the giver's gender and raw per (u/cloud girl.c), the item's name and
## the giver's family (u/cloud b_header.c: 忘忧草 from 振远镖局). The outcome: lines,
## accept or refuse, what it changes, and `kill`: a refusal that attacks the giver
## (u/cloud gangster.c kill_passenger()). Effects: keeper.c's donation, and `wager`:
## the money is a bet on the NPC's NpcWager (judge.c). The giver's marks also hold the
## set_temp() flags of d/green's 玉佩 chain (DECISIONS 青石村 B): `mark_giver` sets one,
## `unmark_giver` deletes some (shen.c's 想骗我啊?, also on a refusal), and `gives` is
## an item the NPC makes and hands to the giver (shen.c's 蒙汗药). d/latemoon's chain keeps
## its set_temp() flags as temps (saved since the owner's ruling after 乔阴 B): `giver_temp` asks one,
## `set_temps` sets them. `make` is what the NPC makes over the next seconds and hands over
## (NpcMaking: shaowei.c's 竹蜻蜓). `lines` are said in order, each in its colour, after
## the `line`/`emote`/`say`/`whisper` shorthands. Effect `pass_force` is old.c's: a
## giver below `giver_max_force_below` max_force gets some of it (pass_force()).
## `move` (a zone, on any map) to `point` takes the giver there once the gift is
## taken: the boater's boat to 江南渡口 (u/cloud/npc/boater.c, owner: 山烟寺 plan Q1).
## `unless_npc_flag` is an object variable of the NPC that must not be set (sergeant.c's
## chest_found); `forgets` are inquiry topics the NPC deletes (delete("inquiry/<topic>"),
## NpcRuntimeState.forget_topic()). `item_master` asks that the gift be the giver's own
## (query("master_id") == who->query("id"): the item's master form); `gives_master` makes
## the item the NPC hands over the giver's (letter->set("master_id", who->query("id"))).
## `tally` names what the giver has paid the NPC so far (d/canyon/npc/captain.c's 30 taels,
## owner: 天驼关 plan Q2): their earlier gifts kept under it (CharacterState counters
## `tally/<name>`) count with this one toward `value_at_least` and `value_at_most`; a rule
## with a tally that takes the gift adds it there, and one that also marks the giver
## settles it (the count goes). `item` asks for one blueprint (base_name(ob)): d/canyon's two
## 印鉴 differ only by the colour of their names (npc/general.c, seller.c). `unset_temps` are the
## giver's temps deleted (delete_temp(): seller.c's 将军/kick), and like `unmark_giver` and
## `set_temps` they change whether the gift is then taken or not; a refusal may also `move` the
## giver (general.c's fake 印鉴: set_temp("将军/kick"), move to camp2, return 0). `giver_carries`
## is an item the giver carries (present(), by its blueprint): with the temps saved, seller.c's
## 我已经给你了啊 holds only while the fake is still theirs (天驼关 B, 默认). `drops` takes the
## gift and puts it on the floor (d/city/npc/waiter.c's command("drop all"), owner: 京师 plan);
## `recruit` is the NPC's command("recruit") of the giver after it took the gift (d/city/npc/chen.c:
## 陈剑秋's letter), and `ask` the question the 背包 asks before such a gift (owner). `destroys`
## destructs the gift it took (ob->destruct(): d/city/npc/guard.c's 出城令牌).
const EFFECT_TEMPLE_DONATION: StringName = &"temple_donation"
const EFFECT_WAGER: StringName = &"wager"
const EFFECT_PASS_FORCE: StringName = &"pass_force"
const EFFECTS: Array[StringName] = [EFFECT_TEMPLE_DONATION, EFFECT_WAGER, EFFECT_PASS_FORCE]
const NO_BOUND: int = -1
const TALLY_PREFIX: String = "tally/"
## old.c accept_object(): the max_force its gift fills up to.
const PASS_FORCE_UP_TO: int = 160

var value_at_least: int = NO_BOUND
var value_at_most: int = NO_BOUND
var liquid_type: StringName = &""
var liquid_remaining_at_most: int = NO_BOUND
var npc_flag: StringName = &""
var giver_mark: String = ""
## Native (主线 第四章; DECISIONS「第四章 宝衣」): a mark the giver must NOT have (the other side
## of a choice already made: the 宝衣 once carried out of the manor is not taken back).
var unless_giver_mark: String = ""
## Native (势力线第二批 晚月 A/B; DECISIONS「收东西看几枚印记」): `giver_marks`, marks the giver must all
## have, and `giver_lacks`, marks they must have none of (as a question's asker_marks / asker_lacks): the
## 老妇 takes her daughter's 令牌 as proof once the daughter told her story and it went nowhere else.
var giver_marks: Array[String] = []
var giver_lacks: Array[String] = []
var giver_gender: StringName = &""
var giver_per_below: int = NO_BOUND
## obj->query("name") as authored.
var item_name: String = ""
## obj->id(<alias>) (d/snow/npc/dog.c: id("bone")).
var item_alias: String = ""
## base_name(obj): the item definition (the blueprint), for names that differ only by colour.
var item: StringName = &""
## families.json ID of query("family/family_name").
var giver_family: StringName = &""
## query_temp(<flag>) of the giver (shaowei.c moon/竹子).
var giver_temp: String = ""
## An item definition the giver carries (directly).
var giver_carries: StringName = &""
## query("max_force") of the giver below this (old.c's 160).
var giver_max_force_below: int = NO_BOUND
var lines: Array[NpcLine] = []
var accept: bool = false
var mark_giver: String = ""
## Native (势力线第一批 天邪 B; DECISIONS「天邪 B」): more marks set on the giver with the gift taken (what
## 潘军禅 read the spy's letter as, beside the report it closes), as an inquiry rule's `marks_asker`.
var marks_giver: Array[String] = []
var unmark_giver: Array[String] = []
## The item definition new()'d and moved to the giver; empty for most rules.
var gives: StringName = &""
var set_temps: Array[String] = []
## delete_temp(<flag>) on the giver.
var unset_temps: Array[String] = []
var make: NpcMaking
var set_npc_flag: StringName = &""
var effect: StringName = &""
var kill: bool = false
var move_zone_id: StringName = &""
var move_point_id: StringName = &""
var unless_npc_flag: StringName = &""
var forgets: Array[String] = []
var item_master: bool = false
var gives_master: bool = false
var tally: String = ""
var drops: bool = false
var destroys: bool = false
var recruit: bool = false
var ask: String = ""
## Native (主线 第四章): the mood (NpcMood, the NPC's own) it goes into as it takes the gift
## (瑷伦 given the 宝衣 keeps it to the last day; 安妮儿 given it has found who she waited for).
var mood: String = ""


## What give.c knows about the gift and the two sides when it asks.
class Offer:
	extends RefCounted
	var value: int
	## "" when the item holds no liquid (feature/liquid.c liquid/type).
	var liquid_type: StringName
	var liquid_remaining: int
	var npc_flags: Dictionary[StringName, bool]
	var giver_marks: Dictionary[String, int]
	var giver_gender: StringName = &""
	## query("per"): the raw attribute.
	var giver_per: int = 0
	var item_name: String = ""
	## obj->id(): what the gift answers to.
	var item_aliases: Array[String] = []
	## base_name(obj): the gift's item definition.
	var item_id: StringName = &""
	var giver_family: StringName = &""
	var giver_temps: Dictionary[String, int] = {}
	## The item definitions the giver carries directly (base_name()s).
	var giver_carried: Array[StringName] = []
	var giver_max_force: int = 0
	## The gift is the giver's own (its master form).
	var item_mastered: bool = false
	## The giver's counters (CharacterState.counters): what a `tally` reads.
	var giver_counters: Dictionary[String, int] = {}

	func _init(p_value: int = 0, p_liquid_type: StringName = &"", p_liquid_remaining: int = 0, p_npc_flags: Dictionary[StringName, bool] = {}, p_giver_marks: Dictionary[String, int] = {}) -> void:
		value = p_value
		liquid_type = p_liquid_type
		liquid_remaining = p_liquid_remaining
		npc_flags = p_npc_flags
		giver_marks = p_giver_marks


func matches(offer: Offer) -> bool:
	var value: int = offer.value + tallied(offer.giver_counters)
	return (
		(value_at_least == NO_BOUND or value >= value_at_least)
		and (value_at_most == NO_BOUND or value <= value_at_most)
		and (liquid_type.is_empty() or offer.liquid_type == liquid_type)
		and (liquid_remaining_at_most == NO_BOUND or (not offer.liquid_type.is_empty() and offer.liquid_remaining <= liquid_remaining_at_most))
		and (npc_flag.is_empty() or offer.npc_flags.get(npc_flag, false))
		and (unless_npc_flag.is_empty() or not offer.npc_flags.get(unless_npc_flag, false))
		and (not item_master or offer.item_mastered)
		and (giver_mark.is_empty() or offer.giver_marks.get(giver_mark, 0) != 0)
		and (unless_giver_mark.is_empty() or offer.giver_marks.get(unless_giver_mark, 0) == 0)
		and giver_marks.all(func(mark: String) -> bool: return offer.giver_marks.get(mark, 0) != 0)
		and not giver_lacks.any(func(mark: String) -> bool: return offer.giver_marks.get(mark, 0) != 0)
		and (giver_gender.is_empty() or offer.giver_gender == giver_gender)
		and (giver_per_below == NO_BOUND or offer.giver_per < giver_per_below)
		and (item_name.is_empty() or offer.item_name == item_name)
		and (item_alias.is_empty() or offer.item_aliases.has(item_alias))
		and (item.is_empty() or offer.item_id == item)
		and (giver_family.is_empty() or offer.giver_family == giver_family)
		and (giver_temp.is_empty() or offer.giver_temps.get(giver_temp, 0) != 0)
		and (giver_carries.is_empty() or offer.giver_carried.has(giver_carries))
		and (giver_max_force_below == NO_BOUND or offer.giver_max_force < giver_max_force_below)
	)


## What the giver paid before under the rule's `tally` (0 without one).
func tallied(counters: Dictionary[String, int]) -> int:
	return 0 if tally.is_empty() else counters.get(tally_key(tally), 0)


static func tally_key(name: String) -> String:
	return TALLY_PREFIX + name


## old.c accept_object() for a giver of `max_force` and `karma` (query_kar()) below
## PASS_FORCE_UP_TO: random(50) when more than 50 short, else random(what is short), at
## most 20, times kar / 30 (C division). `draw` is MudOS random(n).
static func passed_force(max_force: int, karma: int, draw: Callable) -> int:
	var short: int = PASS_FORCE_UP_TO - max_force
	var amount: int = int(draw.call(50)) if short > 50 else int(draw.call(short))
	amount = mini(amount, 20)
	@warning_ignore("integer_division")
	return amount * karma / 30


## A gift of money that is more than the NPC asks (money_over()): `sum` 文 would get the same
## answer; `paid` 文 went toward it before (a `tally`: captain.c's thirty taels, in parts).
class Over:
	extends RefCounted
	var sum: int = 0
	var paid: int = 0


## Native (DECISIONS「多给先问」): give.c destructs the whole of the money an NPC takes, however
## much more it is than its accept_object() asked. What `offer` (money) is over: the least sum
## that the rule deciding it would also decide, when that is less than what is offered and more
## than a single coin. Null when nothing is over: the gift is handed back (a refusal) or put down
## at the giver's feet, it is a donation or a bet (its size is the point), or the rule takes any
## sum at all. A sum taken only exactly (seller.c's three hundred taels) is never over: more
## than it is another rule's to decide.
static func money_over(rules: Array[NpcObjectRule], offer: Offer) -> Over:
	var given: int = offer.value
	var decided: NpcObjectRule = decide(rules, offer)
	if given <= 1 or decided == null or not decided.accept or decided.drops or decided.effect in EFFECTS:
		return null
	# Where the answer can change: each rule's bounds, less what the giver paid toward them.
	var sums: Array[int] = [1]
	for rule: NpcObjectRule in rules:
		var paid: int = rule.tallied(offer.giver_counters)
		if rule.value_at_least != NO_BOUND:
			sums.append(rule.value_at_least - paid)
		if rule.value_at_most != NO_BOUND:
			sums.append(rule.value_at_most + 1 - paid)
	sums.sort()
	var least: int = given
	for sum: int in sums:
		if sum < 1 or sum >= given:
			continue
		# The same offer with that sum, then as it was.
		offer.value = sum
		var same: bool = decide(rules, offer) == decided
		offer.value = given
		if same:
			least = sum
			break
	if least <= 1 or least >= given:
		return null
	var over := Over.new()
	over.sum = least
	over.paid = decided.tallied(offer.giver_counters)
	return over


## Native (DECISIONS「多给先问」): money that is too little, where too little costs the giver.
## True when the rule deciding `offer` (money) refuses it and does more than hand it back
## (costs_giver(): gangster.c's kill_passenger(), shen.c's 想骗我啊? deleting what the giver had
## earned), while a larger sum would be taken (a rule's `value_at_least`, less what was paid
## toward it, is decided by one that accepts). The 给予 page says so first, never the sum: the
## NPC may not have named it.
static func money_short(rules: Array[NpcObjectRule], offer: Offer) -> bool:
	var given: int = offer.value
	var decided: NpcObjectRule = decide(rules, offer)
	if given < 1 or decided == null or decided.accept or not decided.costs_giver():
		return false
	var enough: bool = false
	for rule: NpcObjectRule in rules:
		if rule.value_at_least == NO_BOUND:
			continue
		var sum: int = rule.value_at_least - rule.tallied(offer.giver_counters)
		if sum <= given:
			continue
		# The same offer with that sum, then as it was.
		offer.value = sum
		var taken: NpcObjectRule = decide(rules, offer)
		offer.value = given
		if taken != null and taken.accept:
			enough = true
			break
	return enough


## Whether this rule, refusing a gift, does more than say so and hand it back (what give.c and
## the map do on a refusal): it attacks the giver, deletes their marks, deletes or sets their
## temps, or moves them.
func costs_giver() -> bool:
	return kill or not unmark_giver.is_empty() or not unset_temps.is_empty() or not set_temps.is_empty() or not move_zone_id.is_empty()


## The first matching rule, or null: accept_object() returned 0.
static func decide(rules: Array[NpcObjectRule], offer: Offer) -> NpcObjectRule:
	for rule: NpcObjectRule in rules:
		if rule.matches(offer):
			return rule
	return null


static func from_record(reader: ContentRecordReader) -> NpcObjectRule:
	var rule := NpcObjectRule.new()
	rule.value_at_least = reader.integer("value_at_least", NO_BOUND)
	rule.value_at_most = reader.integer("value_at_most", NO_BOUND)
	rule.liquid_type = StringName(reader.text("liquid"))
	rule.liquid_remaining_at_most = reader.integer("liquid_remaining_at_most", NO_BOUND)
	rule.npc_flag = StringName(reader.text("npc_flag"))
	rule.giver_mark = reader.text("giver_mark")
	rule.unless_giver_mark = reader.text("unless_giver_mark")
	rule.giver_marks = reader.text_list("giver_marks")
	rule.giver_lacks = reader.text_list("giver_lacks")
	rule.giver_gender = StringName(reader.text("giver_gender"))
	rule.giver_per_below = reader.integer("giver_per_below", NO_BOUND)
	rule.item_name = reader.text("item_name")
	rule.item_alias = reader.text("item_alias")
	rule.item = StringName(reader.text("item"))
	rule.giver_family = StringName(reader.text("giver_family"))
	rule.giver_temp = reader.text("giver_temp")
	rule.giver_carries = StringName(reader.text("giver_carries"))
	rule.giver_max_force_below = reader.integer("giver_max_force_below", NO_BOUND)
	rule.kill = reader.boolean("kill", false)
	rule.lines = NpcLine.optional_lines(reader)
	for record: ContentRecordReader in reader.children("lines"):
		var said: NpcLine = NpcLine.from_record(record, true)
		record.finish()
		if said != null:
			rule.lines.append(said)
	rule.accept = reader.boolean("accept", false)
	rule.mark_giver = reader.text("mark_giver")
	rule.marks_giver = reader.text_list("marks_giver")
	rule.unmark_giver = reader.text_list("unmark_giver")
	rule.gives = StringName(reader.text("gives"))
	rule.set_temps = reader.text_list("set_temps")
	rule.unset_temps = reader.text_list("unset_temps")
	var make: ContentRecordReader = reader.child("make")
	if make != null:
		rule.make = NpcMaking.from_record(make)
	rule.set_npc_flag = StringName(reader.text("set_npc_flag"))
	rule.effect = StringName(reader.text("effect"))
	rule.move_zone_id = StringName(reader.text("move"))
	rule.move_point_id = StringName(reader.text("point"))
	rule.unless_npc_flag = StringName(reader.text("unless_npc_flag"))
	rule.forgets = reader.text_list("forgets")
	rule.item_master = reader.boolean("item_master", false)
	rule.gives_master = reader.boolean("gives_master", false)
	rule.tally = reader.text("tally")
	rule.drops = reader.boolean("drops", false)
	rule.destroys = reader.boolean("destroys", false)
	if rule.destroys and (not rule.accept or rule.drops):
		reader.fail("destroys", "goes with a gift that is taken and kept")
	rule.recruit = reader.boolean("recruit", false)
	rule.ask = reader.text("ask")
	rule.mood = reader.text("mood")
	if not rule.mood.is_empty() and not rule.accept:
		reader.fail("mood", "goes with a gift that is taken")
	if (rule.drops or rule.recruit or not rule.ask.is_empty()) and not rule.accept:
		reader.fail("accept", "drops, recruit and ask go with a gift that is taken")
	if rule.drops and (not rule.effect.is_empty() or not rule.gives.is_empty() or rule.make != null or not rule.move_zone_id.is_empty()):
		reader.fail("drops", "a gift put on the floor does nothing else")
	if rule.gives_master and rule.gives.is_empty():
		reader.fail("gives_master", "names what is given")
	if rule.move_zone_id.is_empty() != rule.move_point_id.is_empty():
		reader.fail("move", "a move names its zone and its point")
	if not reader.has("accept"):
		reader.fail("accept", "is required")
	if not rule.effect.is_empty() and not EFFECTS.has(rule.effect):
		reader.fail("effect", "unsupported effect '%s'" % rule.effect)
	if not rule.liquid_type.is_empty() and not LiquidState.LEGACY_TYPES.has(rule.liquid_type):
		reader.fail("liquid", "unsupported liquid type '%s'" % rule.liquid_type)
	if not rule.accept and (not rule.mark_giver.is_empty() or not rule.marks_giver.is_empty() or not rule.set_npc_flag.is_empty() or not rule.effect.is_empty() or not rule.gives.is_empty() or rule.make != null or not rule.forgets.is_empty()):
		reader.fail("accept", "a refusal changes nothing but the giver's flags and where they stand")
	if rule.kill and rule.accept:
		reader.fail("kill", "only a refusal attacks the giver")
	if rule.effect == EFFECT_WAGER and rule.value_at_least < 1:
		reader.fail("value_at_least", "a bet is money: value_at_least must be at least 1")
	if rule.effect == EFFECT_PASS_FORCE and rule.giver_max_force_below != PASS_FORCE_UP_TO:
		reader.fail("giver_max_force_below", "old.c passes force only below %d max_force" % PASS_FORCE_UP_TO)
	reader.finish()
	return rule
